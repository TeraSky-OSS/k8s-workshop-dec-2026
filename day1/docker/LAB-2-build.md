# Day 1 · Docker lab 2 — build hello-web v1 and v2 (18 min)

**Goal:** build your own image, then a second version. Nothing is edited inside a running container.

Starter files are in `hello-web/` (a `Dockerfile` of five lines and an `index.html`).

```bash
cd ~/k8s-lab/day1/docker/hello-web
cat Dockerfile index.html
```

Read the Dockerfile line by line: `FROM` start from · `COPY` add the page · `USER 101` run as a normal user · `EXPOSE` document the port · `CMD` what starts.

## Steps

**1. Build v1** (mind the dot at the end — it means "this folder")

```bash
docker build -t hello-web:v1 .
docker images hello-web
```

Expected: `hello-web   v1`.

**2. Run it and call it**

```bash
docker run -d --name web-v1 -p 8080:8080 hello-web:v1
curl http://localhost:8080
```

Expected: `<h1>Hello from hello-web v1</h1>`

**3. Change the page** — change `v1` to `v2` in `index.html` (one word).

```bash
sed -i 's/v1/v2/' index.html
cat index.html
```

**4. Build v2** and watch the build output.

```bash
docker build -t hello-web:v2 .
```

Expected: most steps say `CACHED` — unchanged layers are reused.

**5. Run v2 next to v1**

```bash
docker run -d --name web-v2 -p 8081:8080 hello-web:v2
curl http://localhost:8080
curl http://localhost:8081
```

Expected: v1 on 8080, v2 on 8081. Two versions, two images, both running.

**6. Optional — look at the layers**

```bash
docker image history hello-web:v1
```

## Common problems

| Problem | Fix |
|---|---|
| `failed to read dockerfile` | the file must be named `Dockerfile`, and you must be in its folder (or use `-f <file>`) |
| `"docker build" requires exactly 1 argument` | you forgot the `.` at the end |
| `port is already allocated` | the old container holds the port: `docker rm -f web-v1` |

## Cleanup

Keep both images and both containers until **Lab 3** is done. After Lab 3:

```bash
docker rm -f web-v1 web-v2
```
