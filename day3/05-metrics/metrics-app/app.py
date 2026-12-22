#!/usr/bin/env python3
"""metrics-app: a web page with log buttons, and every Prometheus metric type.

Standard library HTTP server plus prometheus_client. Nothing else.

Routes:
  GET  /           the page with the buttons
  GET  /metrics    Prometheus scrape endpoint
  GET  /healthz    health check
  POST /log        write log lines (form field: action)
  POST /simulation pause or resume the background simulation
"""
import logging
import os
import random
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs

from prometheus_client import (
    CONTENT_TYPE_LATEST,
    Counter,
    Enum,
    Gauge,
    Histogram,
    Info,
    Summary,
    generate_latest,
)

# ---------------------------------------------------------------- logging
# Python has no FATAL level. Level 60 sits above CRITICAL (50), and is printed as FATAL.
# A FATAL line does NOT stop the app: a crash would restart the pod and hide the test.
FATAL = 60
logging.addLevelName(FATAL, "FATAL")
logging.basicConfig(
    stream=sys.stdout,
    level=logging.DEBUG,
    format="%(asctime)s %(levelname)s %(message)s",
)
log = logging.getLogger("metrics-app")

LEVELS = {
    "debug": logging.DEBUG,
    "info": logging.INFO,
    "warning": logging.WARNING,
    "error": logging.ERROR,
    "fatal": FATAL,
}

# ---------------------------------------------------------------- metrics
# 1. Info: static facts. One series, value always 1. Exposed as app_info{...}.
APP_INFO = Info("app", "Build information about this app")
APP_INFO.info({"version": "1.0.0", "python": sys.version.split()[0]})

# 2. Counter: only goes up (until restart). Exposed as *_total.
CAT_DISTANCE = Counter("cat_distance_meters", "Distance the cat has walked, in meters")
LOG_LINES = Counter("app_log_lines", "Log lines written, by level", ["level"])
BUTTON_CLICKS = Counter("app_button_clicks", "Button presses, by button", ["button"])

# 3. Gauge: goes up and down.
CAT_SPEED = Gauge("cat_speed_kmh", "Current speed of the cat, in km/h")
CAT_ENERGY = Gauge("cat_energy_percent", "Energy left in the cat, in percent")
SIMULATION_ON = Gauge("app_simulation_enabled", "1 while the background simulation runs")

# 4. Histogram: counts observations in buckets, so you can ask for quantiles.
NAP_SECONDS = Histogram(
    "cat_nap_duration_seconds",
    "How long each nap lasted",
    buckets=(1, 5, 10, 30, 60, 120, 300),
)
REQUEST_SECONDS = Histogram(
    "app_request_duration_seconds",
    "Time to answer an HTTP request",
    ["endpoint"],
    buckets=(0.001, 0.005, 0.01, 0.05, 0.1, 0.5, 1),
)

# 5. Summary: count and sum of observed values (quantiles are computed in the app).
MEOW_DECIBELS = Summary("cat_meow_loudness_decibels", "Loudness of each meow, in dB")

# 6. Enum: exactly one of a fixed list of states is 1 at a time.
CAT_STATE = Enum(
    "cat_state",
    "What the cat is doing right now",
    states=["sleeping", "walking", "running"],
)

# ---------------------------------------------------------------- simulation
SIM = {"enabled": True}


def simulate():
    """Moves the cat around so every metric changes without any button press."""
    speed, energy = 0.0, 100.0
    while True:
        if not SIM["enabled"]:
            SIMULATION_ON.set(0)
            time.sleep(1)
            continue
        SIMULATION_ON.set(1)
        dt = 2.0
        speed = min(120.0, max(0.0, speed + random.uniform(-15, 15)))
        CAT_SPEED.set(speed)
        CAT_DISTANCE.inc(speed / 3.6 * dt)  # km/h -> m/s, times seconds
        energy -= 0.05
        if energy < 0:
            energy = 100.0  # the cat has a nap and refills
        CAT_ENERGY.set(energy)
        if speed < 5:
            CAT_STATE.state("sleeping")
        elif speed < 30:
            CAT_STATE.state("walking")
        else:
            CAT_STATE.state("running")
        if random.random() < 0.2:
            MEOW_DECIBELS.observe(random.uniform(40, 90))
        if random.random() < 0.05:
            NAP_SECONDS.observe(random.uniform(1, 300))
        time.sleep(dt)


# ---------------------------------------------------------------- button actions
def write_log(action):
    """Writes the lines for one button press. Returns False for an unknown action."""
    if action in LEVELS:
        log.log(LEVELS[action], "test %s line from the log button", action.upper())
        LOG_LINES.labels(level=action).inc()
        return True
    if action == "exception":
        try:
            raise ValueError("test exception from the log button")
        except ValueError:
            log.exception("exception button pressed: stack trace follows")  # several lines
        LOG_LINES.labels(level="error").inc()
        return True
    if action == "burst":
        for i in range(1, 51):
            level = random.choice(["debug", "info", "warning", "error"])
            log.log(LEVELS[level], "burst line %d of 50 (%s)", i, level.upper())
            LOG_LINES.labels(level=level).inc()
        return True
    return False


PAGE = """<!doctype html>
<html><head><meta charset="utf-8"><title>metrics-app</title>
<style>
 body { font-family: system-ui, sans-serif; margin: 2rem; max-width: 40rem; }
 button { font-size: 1rem; margin: .25rem; padding: .5rem .9rem; }
 .fatal { background: #7a0000; color: white; }
 .error { background: #b00020; color: white; }
</style></head>
<body>
<h1>metrics-app</h1>
<p>Each button writes log lines to the pod's stdout and counts them in
<code>app_log_lines_total</code>.</p>
<h2>Generate logs</h2>
<form method="post" action="/log">
 <button name="action" value="debug">DEBUG</button>
 <button name="action" value="info">INFO</button>
 <button name="action" value="warning">WARNING</button>
 <button class="error" name="action" value="error">ERROR</button>
 <button class="fatal" name="action" value="fatal">FATAL</button>
 <button name="action" value="exception">Exception with stack trace</button>
 <button name="action" value="burst">Burst of 50 lines</button>
</form>
<h2>Simulation</h2>
<form method="post" action="/simulation">
 <button type="submit">Pause or resume the simulation</button>
</form>
<p>Metrics: <a href="/metrics">/metrics</a></p>
</body></html>
"""

ROUTE_NAMES = {"/": "page", "/metrics": "metrics", "/healthz": "healthz", "/log": "log", "/simulation": "simulation"}


class Handler(BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        """Silence the default per-request access log, so the logs stay about the buttons."""

    def _send(self, status, content_type, body, location=None):
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        if location:
            self.send_header("Location", location)
        self.end_headers()
        self.wfile.write(body)

    def _observe(self, start):
        endpoint = ROUTE_NAMES.get(self.path.split("?")[0], "other")
        REQUEST_SECONDS.labels(endpoint=endpoint).observe(time.perf_counter() - start)

    def do_GET(self):
        start = time.perf_counter()
        path = self.path.split("?")[0]
        if path == "/":
            self._send(200, "text/html; charset=utf-8", PAGE.encode())
        elif path == "/metrics":
            self._send(200, CONTENT_TYPE_LATEST, generate_latest())
        elif path == "/healthz":
            self._send(200, "text/plain; charset=utf-8", b"ok\n")
        else:
            self._send(404, "text/plain; charset=utf-8", b"not found\n")
        self._observe(start)

    def do_POST(self):
        start = time.perf_counter()
        length = int(self.headers.get("Content-Length", 0))
        form = parse_qs(self.rfile.read(length).decode())
        path = self.path.split("?")[0]
        if path == "/log":
            action = form.get("action", [""])[0]
            if write_log(action):
                BUTTON_CLICKS.labels(button=action).inc()
                self._send(303, "text/plain", b"", location="/")
            else:
                self._send(400, "text/plain; charset=utf-8", b"unknown action\n")
        elif path == "/simulation":
            SIM["enabled"] = not SIM["enabled"]
            BUTTON_CLICKS.labels(button="simulation").inc()
            self._send(303, "text/plain", b"", location="/")
        else:
            self._send(404, "text/plain; charset=utf-8", b"not found\n")
        self._observe(start)


def main():
    port = int(os.environ.get("PORT", "8080"))
    threading.Thread(target=simulate, daemon=True).start()
    log.info("metrics-app listening on port %d", port)
    ThreadingHTTPServer(("0.0.0.0", port), Handler).serve_forever()


if __name__ == "__main__":
    main()
