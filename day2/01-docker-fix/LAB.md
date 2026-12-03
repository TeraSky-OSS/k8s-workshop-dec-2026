# Day 2 · Containers lab — fix the broken container (lab 10 min; warm-up 5 min is optional)

## Warm-up (5 min, optional — skip it if the Day 1 Docker labs went well)

```bash
docker run -d --name web -p 8080:8080 nginx/nginx-unprivileged:1.30-alpine
docker ps
docker logs web
docker rm -f web
```

Expected: `web` is listed as `Up`; the log shows nginx starting; `docker rm -f web` prints `web`.

## Lab — the container that stops (10 min)

**Goal:** read the exit code and the logs, find the fault, fix it, run again.

```bash
cd ~/k8s-lab/day2/01-docker-fix/broken-app
docker build -t broken-app:v1 .
docker run -d --name broken -p 8080:8080 broken-app:v1
```

**1. Is it running?**

```bash
docker ps
docker ps -a
```

Expected: not in `docker ps`; in `docker ps -a` with status `Exited (1) …`. Exit code 0 = finished. Not 0 = error.

**2. Read the exit code, then the logs**

```bash
docker inspect broken --format '{{.State.ExitCode}}'
docker logs broken
```

Expected: `1`, then an `[emerg]` line that names a file that does not exist.

**3. Find the cause** — read the `CMD` line in the `Dockerfile`. What is different from the hello-web Dockerfile of yesterday?

**4. Fix the Dockerfile** — delete the wrong part of the `CMD` so it reads:

```dockerfile
CMD ["nginx", "-g", "daemon off;"]
```

**5. Replace, don't fix inside** — remove the old container, build a new image tag, run it.

```bash
docker rm broken
docker build -t broken-app:v2 .
docker run -d --name broken -p 8080:8080 --restart on-failure:3 broken-app:v2
curl http://localhost:8080
```

Expected: `<h1>Hello from the broken app</h1>`

**6. Check health and limits**

```bash
docker ps
docker stats --no-stream broken
```

## Fast finishers

Run it with limits: `docker run -d --name limited --memory 256m --cpus 0.5 -p 9090:8080 broken-app:v2` and look at `docker stats --no-stream limited`.

## Cleanup

```bash
docker rm -f broken limited 2>/dev/null
docker image rm broken-app:v1 broken-app:v2
docker system df
```
