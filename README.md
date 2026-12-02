# Kubernetes workshop — lab repository

Hands-on labs for the 4-day Kubernetes course. Clone this repository **once** on your lab VM and work in it all week.

```bash
git clone <course repo url> ~/k8s-lab        # URL: your handout
cd ~/k8s-lab
```

## 1. Setup (10 min, Day 1 end)

```bash
cp lab.env.example lab.env      # then edit lab.env with the values from your handout
nano lab.env
./scripts/init.sh               # fills your name/registry/domain into the lab files
git diff --stat                 # see what changed
./scripts/check-env.sh          # shows context, namespace, docker, helm, git
```

- `lab.env` is **not** committed (see `.gitignore`). **Never put passwords or tokens in it** or in any file in this repository.
- Kubernetes labs use the file your trainer gave you (`export KUBECONFIG=~/kubeconfig`). Do not commit it.
- Registry and Git passwords are typed when a command asks for them.

## 2. Before every Kubernetes lab

```bash
./scripts/check-env.sh
```

Right cluster? Your namespace? If not: `kubectl config set-context --current --namespace=<your-user>`.
The manifests have **no namespace** inside them on purpose — they go to the namespace you are in.

## 3. The labs

| Day | Lab | Folder | Time |
|---|---|---|---|
| 1 | Git — your first commit | `day1/git/LAB.md` | 10 min |
| 1 | Docker 1 — run, look, enter, stop | `day1/docker/LAB-1-run.md` | 12 min |
| 1 | Docker 2 — build `hello-web` v1 and v2 | `day1/docker/LAB-2-build.md` | 18 min |
| 1 | Docker 3 — push to the registry | `day1/docker/LAB-3-push.md` | 8 min |
| 1 | Docker 4 — volumes | `day1/docker/LAB-4-volume.md` | 7 min |
| 2 | Containers — fix the broken container | `day2/01-docker-fix/LAB.md` | 15 min |
| 2 | Kubernetes 1 — pod | `day2/02-pod/LAB.md` | 15 min |
| 2 | Kubernetes 2 — Deployment | `day2/03-deployment/LAB.md` | 12 min |
| 2 | Kubernetes 3 — rollout and rollback | `day2/04-rollout/LAB.md` | 8 min |
| 2 | Kubernetes 4 — Service | `day2/05-service/LAB.md` | 10 min |
| 2 | Kubernetes 5 — ConfigMap and Secret | `day2/06-config/LAB.md` | 10 min |
| 2 | Kubernetes 6 — four broken apps | `day2/07-troubleshooting/LAB.md` | 25 min |
| 3 | Init container, Job, CronJob | `day3/01-init-jobs/LAB.md` | 12 min |
| 3 | Sidecar — a helper next to the app | `day3/01b-sidecar/LAB.md` | 8 min |
| 3 | DaemonSet — one pod per node (read-only) | `day3/01c-daemonset/LAB.md` | 5 min |
| 3 | Ingress | `day3/02-ingress/LAB.md` | 10 min |
| 3 | Persistent storage | `day3/03-storage/LAB.md` | 12 min |
| 3 | RBAC — who may do what | `day3/04-rbac/LAB.md` | 10 min |
| 3 | Metrics in Grafana | `day3/05-metrics/LAB.md` | 10 min |
| 3 | Logs in Kibana | `day3/06-logs/LAB.md` | 10 min |
| 4 | Helm — install, values, upgrade, rollback | `day4/01-helm/LAB.md` | 12 + 15 min |
| 4 | GitOps — Argo CD | `day4/02-gitops/LAB.md` | 20 min |

(Day 3 labs 2–3 and 5–6 build on `hello-web` from Day 2. If you deleted it: `kubectl apply -f day3/00-prereq/hello-web.yaml`.)

## 4. Rules for every lab

- Say what you expect **before** you press Enter.
- Use `kubectl diff -f <file>` and `kubectl apply -f <file> --dry-run=server` before `kubectl apply`.
- Every lab ends with a **Cleanup** section. Read it before you run it: some commands delete data (Day 3 lab 3) or whole apps (Day 4 lab 2).
- Stuck? Run the four steps: `kubectl get` → `describe` → `logs` → `get events`. Then ask.

## 5. Layout

```
lab.env.example   settings template          scripts/   init.sh, check-env.sh
participants.md   Day 1 Git lab file         day1/ … day4/   one folder per lab, each with LAB.md + manifests
```

Images used: `nginx/nginx-unprivileged:1.30-alpine`, `busybox:1.37`, your own `hello-web:v1|v2`.
All workloads run as non-root, drop all capabilities, and set resource requests and limits and probes (web apps).
