# Loki Log Monitoring Setup

## 1. Overview

This project uses Grafana Loki for log aggregation, Promtail for log collection, and Grafana for log visualization.

The monitoring pipeline is:

Docker containers → Promtail → Loki → Grafana

Promtail discovers Docker containers and collects their logs. Loki stores the logs, and Grafana provides an interface to search and filter them.

## 2. Start the Monitoring Stack

From the project root, run:

```bash
docker compose -f monitoring/docker-compose.yaml up -d
```

Check container status:

```bash
docker compose -f monitoring/docker-compose.yaml ps
```

The following services should be running:

- Loki: port 3100
- Promtail: port 9080
- Grafana: port 3000

Verify Loki readiness:

```bash
curl http://localhost:3100/ready
```

Expected output:

```text
ready
```

## 3. Log Labels

Promtail discovers Docker containers and attaches labels to collected logs.

The configured labels include:

| Label | Description |
|---|---|
| job | Log collection job (`docker`) |
| container | Docker container name |
| service | Container service identifier |

Check available labels:

```bash
curl http://localhost:3100/loki/api/v1/labels
```

## 4. Query NGINX Logs

Use the following LogQL query to retrieve NGINX logs:

```logql
{job="docker", container=~".*nginx.*"}
```

To filter HTTP 404 responses:

```logql
{job="docker", container=~".*nginx.*"} |= " 404 "
```

To generate test requests:

```bash
curl http://127.0.0.1:<NOMAD_PORT>/
curl http://127.0.0.1:<NOMAD_PORT>/missing-path
```

Replace `<NOMAD_PORT>` with the dynamic port assigned to the Nomad allocation.

The missing path should generate an HTTP 404 response.

## 5. Grafana Configuration

1. Open Grafana at http://localhost:3000.
2. Navigate to Connections → Data sources.
3. Add Loki as a data source.
4. Set the URL to `http://loki:3100`.
5. Save and test the connection.
6. Open Explore and select Loki.
7. Run the NGINX LogQL queries above.

Screenshots of the Grafana Explore results are available in `docs/screenshots/`.

## 6. Troubleshooting

### Loki container exits during startup

Error:

`compactor.delete-request-store should be configured when retention is enabled`

Fix: Configure the filesystem delete request store in `loki-config.yaml`:

```yaml
compactor:
  working_directory: /loki/compactor
  retention_enabled: true
  delete_request_store: filesystem
```

### Promtail cannot resolve Loki

Error:

`lookup loki on 127.0.0.11:53: no such host`

This occurred while Loki was still starting.

Fix: Ensure Loki and Promtail are running on the same Docker network. Check their network membership and restart Promtail if the error continues:

```bash
docker compose -f monitoring/docker-compose.yaml restart promtail
```

### Loki readiness check initially fails

During startup, Loki may report:

`Ingester not ready: waiting for 15s after being ready`

Wait briefly and retry:

```bash
curl http://localhost:3100/ready
```

Expected output after initialization:

`ready`

## 7. Known Limitations

- Promtail collects Docker container logs through Docker service discovery.
- The monitoring setup is intended for local assessment and demonstration.
- Loki uses local filesystem storage rather than production-grade external object storage.
- Authentication is disabled for the local Loki instance.
- Monitoring data is not configured for high availability.
