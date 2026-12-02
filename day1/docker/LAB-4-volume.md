# Day 1 · Docker lab 4 — data that stays (7 min)

**Goal:** see that a file survives when the container that wrote it is gone.

## Steps

**1. Create a volume**

```bash
docker volume create notes
```

Expected: `notes`

**2. Container 1 writes a file into the volume, then disappears** (`--rm` removes it when it stops)

```bash
docker run --rm --mount source=notes,target=/data busybox:1.37 \
  sh -c 'echo hello > /data/note.txt'
docker ps -a        # container 1 is gone
```

**3. Container 2 (a new container) reads the file**

```bash
docker run --rm --mount source=notes,target=/data busybox:1.37 \
  cat /data/note.txt
```

Expected: `hello` — container 1 is gone, the file is not.

**4. Compare — a file written without a volume**

```bash
docker run --rm busybox:1.37 sh -c 'echo temp > /tmp/x.txt; cat /tmp/x.txt'
docker run --rm busybox:1.37 cat /tmp/x.txt
```

Expected: first prints `temp`, second fails: `No such file or directory`.

## Cleanup

```bash
docker volume rm notes
```
