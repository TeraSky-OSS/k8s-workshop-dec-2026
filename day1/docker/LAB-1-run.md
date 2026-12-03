# Day 1 · Docker lab 1 — a container from start to end (12 min)

**Goal:** run a container, look at it, go inside, stop it, remove it.

## Check your lab first

```bash
docker version
docker run --rm hello-world:linux
```

Expected: `Hello from Docker!`

## Steps

**1. Run nginx on port 8080**

```bash
docker run -d --name web -p 8080:8080 nginx/nginx-unprivileged:1.30-alpine
```

Expected: a long container ID.

**2. Call it**

```bash
curl http://localhost:8080
```

Expected: HTML of the nginx welcome page.

**3. Look at it**

```bash
docker ps
```

Expected: container `web`, status `Up …`.  *Before you press Enter: what do you expect to see?*

**4. Read its logs**

```bash
docker logs web
```

Expected: a line for your `curl` request (`GET / HTTP/1.1" 200`).

**5. Go inside**

```bash
docker exec -it web sh
whoami          # inside the container
exit
```

Expected: `nginx` — the app does **not** run as root.

**6. Stop and remove**

```bash
docker stop web
docker rm web
```

Expected: the name `web` printed each time.

**7. Check it is gone**

```bash
docker ps -a
```

Expected: no container named `web`.

## Common problems

- `port is already allocated` → another container holds 8080. `docker ps`, then `docker stop <name>`.
- `No such container` → typo in the name; `docker ps -a` shows the names.

## Fast finishers

Run a second container `web2` on port 9090 and see both in `docker ps`:

```bash
docker run -d --name web2 -p 9090:8080 nginx/nginx-unprivileged:1.30-alpine
docker ps
docker rm -f web2        # cleanup
```

## Cleanup

```bash
docker rm -f web web2 2>/dev/null; docker ps -a
```
