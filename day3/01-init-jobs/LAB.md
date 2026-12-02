# Day 3 · Lab 1 — init container, Job, CronJob (15 min)

**Goal:** see an init container run first, run a Job to completion, create a CronJob and start it by hand.

Check where you are: `~/k8s-lab/scripts/check-env.sh`.

## Part 1 — init container

```bash
cd ~/k8s-lab/day3/01-init-jobs
cat hello-web-init.yaml          # find: initContainers, the shared emptyDir "page"
kubectl apply -f hello-web-init.yaml
kubectl get pods -l app=hello-web-init -w      # Ctrl+C when Running
```

Expected status line: `Init:0/1` → `PodInitializing` → `Running 1/1`.

```bash
POD=$(kubectl get pod -l app=hello-web-init -o jsonpath='{.items[0].metadata.name}')
kubectl logs "$POD" -c make-page               # init container log (empty is fine)
kubectl exec "$POD" -c web -- cat /usr/share/nginx/html/index.html
```

Expected: `<h1>Prepared by an init container</h1>`

**Break it on purpose:** in `hello-web-init.yaml` change the init command to `["sh", "-c", "exit 1"]`, apply, and watch `kubectl get pods -l app=hello-web-init`. The app container never starts (`Init:Error` / `Init:CrashLoopBackOff`). Put the command back and apply again.

## Part 2 — Job

```bash
kubectl apply -f job.yaml
kubectl get jobs
kubectl get pods -l job-name=hello-job
kubectl logs job/hello-job
```

Expected: `COMPLETIONS 1/1`; pod status `Completed`; log `Job done at …`.

## Part 3 — CronJob

```bash
kubectl apply -f cronjob.yaml
kubectl get cronjob hello-cron
kubectl create job --from=cronjob/hello-cron manual-1     # start it by hand, now
kubectl get jobs
kubectl logs job/manual-1
```

Expected: `Cron run at …`. Read the schedule `*/5 * * * *`: minute · hour · day of month · month · day of week.

## Fast finishers

Add `completions: 3` and `parallelism: 2` under the Job `spec`, delete the old Job (`kubectl delete job hello-job`), apply, and watch `kubectl get pods -w`.

## Common problems

- `Init:ImagePullBackOff` → `kubectl describe pod <pod>`.
- `exceeded quota` when creating a Job → delete the finished Jobs from earlier steps; tell your trainer if it stays.
- Job pods left behind → they are removed automatically after 10 minutes (`ttlSecondsAfterFinished`).

## Cleanup

```bash
kubectl delete -f hello-web-init.yaml -f job.yaml -f cronjob.yaml --ignore-not-found
kubectl delete job manual-1 --ignore-not-found
```
