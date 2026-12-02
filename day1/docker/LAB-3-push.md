# Day 1 · Docker lab 3 — push to the registry (8 min)

**Goal:** put `v1` and `v2` in the course registry. We use them tomorrow in Kubernetes.

Values (registry name, your project) are in your handout and in `lab.env`.
**Never type a password in a file or on a shared screen** — `docker login` asks for it.

```bash
source ~/k8s-lab/lab.env
echo "$REGISTRY / $REGISTRY_PROJECT"
```

## Steps

**1. Log in**

```bash
docker login "$REGISTRY"
```

Expected: `Login Succeeded`. (Username and password from the handout.)

**2. Tag — give each image its full name** (`registry/project/name:tag`)

```bash
docker tag hello-web:v1 "$REGISTRY/$REGISTRY_PROJECT/hello-web:v1"
docker tag hello-web:v2 "$REGISTRY/$REGISTRY_PROJECT/hello-web:v2"
docker images | grep hello-web
```

**3. Push**

```bash
docker push "$REGISTRY/$REGISTRY_PROJECT/hello-web:v1"
docker push "$REGISTRY/$REGISTRY_PROJECT/hello-web:v2"
```

Expected: layers pushed, then `digest: sha256:… size: …`.

**4. Check in the registry web page** — open the registry URL from the handout, your project, repository `hello-web`: tags `v1` and `v2` are listed.

## Common problems

- `denied` / `unauthorized` → wrong project name in the image name, or not logged in.
- `no basic auth credentials` → run `docker login` again.

Day 2 does **not** depend on this lab: both tags are also pre-pushed to the course registry.

## Cleanup

```bash
docker rm -f web-v1 web-v2 2>/dev/null
docker logout "$REGISTRY"     # optional
```
