# Grafana: dashboards and data sources

Everything Grafana needs for the workshop, in one place. Commands run from the `observability/` folder.

| Folder | What it is |
|---|---|
| `dashboards/` | Dashboard JSON files. Load them with the Grafana UI (Import) or as ConfigMaps. The steps are in `metrics_app/README.md`, step 6 |
| `datasources/` | Connectors to Prometheus and Loki, as ConfigMap YAML. The Grafana sidecar loads them |

## Data sources

The data sources have fixed UIDs, `prometheus` and `loki`. The dashboards refer to these UIDs, so don't change them.

Apply them after the Grafana release has the sidecar enabled (`observability_stack/values/grafana.yaml`):

```bash
kubectl apply -f grafana/datasources/
```

If you created a Prometheus or Loki data source by hand in the Grafana UI, delete it first. Otherwise the two can conflict.
