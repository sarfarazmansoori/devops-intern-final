# DevOps Intern Final Assessment

[![DevOps CI/CD Pipeline](https://github.com/sarfarazmansoori/devops-intern-final/actions/workflows/ci.yml/badge.svg)](https://github.com/sarfarazmansoori/devops-intern-final/actions/workflows/ci.yml)

A containerized NGINX application deployed through a CI/CD pipeline, orchestrated with HashiCorp Nomad, and monitored using Grafana Loki and Promtail.

## Architecture

```text
Developer
    |
    v
GitHub Repository
    |
    v
GitHub Actions
    |
    +--> ShellCheck and Hadolint
    |
    +--> Docker Build and Health Tests
    |
    v
GitHub Container Registry (GHCR)
    |
    v
HashiCorp Nomad
    |
    v
NGINX Container
    |
    v
Docker Logs
    |
    v
Promtail
    |
    v
Loki
    |
    v
Grafana Explore
```

## Project Structure

```text
devops-intern-final/
├── .github/
│   └── workflows/
│       └── ci.yml
├── app/
│   ├── Dockerfile
│   ├── index.html
│   └── nginx.conf
├── docs/
│   └── screenshots/
├── monitoring/
│   ├── docker-compose.yaml
│   ├── loki-config.yaml
│   ├── promtail-config.yaml
│   └── loki_setup.md
├── nomad/
│   └── nginx-app.nomad.hcl
├── scripts/
│   ├── healthcheck.sh
│   └── sysinfo.sh
├── .gitignore
└── README.md
```

## Prerequisites

The project was developed and tested using:

| Tool | Version |
|---|---|
| Ubuntu | 24.04.4 LTS (WSL2) |
| Docker Engine | 29.9.2 |
| Docker Compose | 5.6.1 |
| Nomad | 1.11.3 |
| Consul | 1.22.7 |
| ShellCheck | 0.9.0 |
| NGINX | 1.28.3-alpine-slim |
| Loki | 3.5.0 |
| Promtail | 3.5.0 |
| Grafana | 12.0.0 |

Git and curl are also required.

## Quick Start: Run the Application

Clone the repository:

```bash
git clone https://github.com/sarfarazmansoori/devops-intern-final.git
cd devops-intern-final
```

Build the Docker image:

```bash
docker build --build-arg BUILD_SHA=local-dev -t devops-intern-final:local -f app/Dockerfile app
```

Run the container:

```bash
docker run -d --name devops-intern-app -p 8080:8080 devops-intern-final:local
```

Check application health:

```bash
./scripts/healthcheck.sh
```

Expected output:

```text
Checking application: http://localhost:8080
PASS: Application is healthy (HTTP 200)
```

Open the application:

http://localhost:8080

Check the health endpoint:

```bash
curl http://localhost:8080/healthz
```

Expected response:

```text
healthy
```

Stop and remove the container:

```bash
docker rm -f devops-intern-app
```

## 1. Linux Shell Scripts

Both scripts use Bash strict mode:

```bash
set -euo pipefail
```

### System information

Run:

```bash
./scripts/sysinfo.sh
```

The script reports:

- Current user and effective UID
- Hostname and kernel version
- Date in ISO 8601 format
- Disk usage
- Memory usage
- Docker daemon status

### Application health check

Run the default check:

```bash
./scripts/healthcheck.sh
```

Or provide a custom URL:

```bash
./scripts/healthcheck.sh http://localhost:8080/healthz
```

The script checks for HTTP 200 and returns a non-zero exit code when the application is unreachable or unhealthy.

**Compatibility note:** The scripts use Bash rather than strictly POSIX `sh` because the assessment explicitly requires `set -o pipefail`, which is a Bash feature.

## 2. Docker Configuration

The application uses a multi-stage Docker build.

- Pinned NGINX base image: `nginx:1.28.3-alpine-slim`
- Custom NGINX configuration listens on port `8080`.
- `/healthz` returns HTTP 200.
- NGINX runs as non-root user UID 101.
- Docker HEALTHCHECK checks the application endpoint.
- `BUILD_SHA` is injected into the application during the build.
- The final image is approximately **20.5 MB**, below the 60 MB requirement.

Build:

```bash
docker build --build-arg BUILD_SHA=local-dev -t devops-intern-final:1.0.0 -f app/Dockerfile app
```

Run:

```bash
docker run -d --name devops-intern-app -p 8080:8080 devops-intern-final:1.0.0
```

Inspect image size:

```bash
docker image ls devops-intern-final
```

Verify the container runs as a non-root user:

```bash
docker exec devops-intern-app id
```

## 3. CI/CD Pipeline

GitHub Actions runs the pipeline on pushes and pull requests targeting `main`.

The workflow is located at:

`.github/workflows/ci.yml`

### Pipeline jobs

| Job | Purpose |
|---|---|
| Lint | ShellCheck and Hadolint |
| Build | Build the Docker image |
| Test | Start the container and check HTTP health |
| Publish | Publish the image to GHCR |

The publish job runs only on pushes to `main` after the required jobs succeed.

Images are published with:

- Commit SHA tag
- `latest` tag

GitHub Actions uses `GITHUB_TOKEN` with package write permission for publishing. No long-lived registry credentials are required.

### Container registry

Public image:

`ghcr.io/sarfarazmansoori/devops-intern-final`

Registry page:

https://github.com/users/sarfarazmansoori/packages/container/package/devops-intern-final

Use an immutable commit SHA tag for deployments rather than relying on `latest`.

## 4. Nomad Deployment

The Nomad job is defined in:

`nomad/nginx-app.nomad.hcl`

The job includes:

- Service-type deployment
- Docker task driver
- One NGINX allocation
- Dynamic host port mapped to container port 8080
- Consul service registration
- HTTP health check on `/healthz`
- Rolling update configuration
- Restart and reschedule policies

The resource allocation is 100 MHz CPU and 64 MB memory.

### Start Consul and Nomad

Start a Consul development agent and a Nomad development agent in separate terminals.

Verify Consul:

```bash
consul members
```

Verify Nomad:

```bash
nomad node status
```

### Validate the job

```bash
nomad job validate -var="image_tag=latest" nomad/nginx-app.nomad.hcl
```

### Plan the deployment

```bash
nomad job plan -var="image_tag=9a2ebb36c30dbf02c62fe514cc4ef7aeadbe9a9d" nomad/nginx-app.nomad.hcl
```

### Deploy the application

The following immutable image tag was successfully tested during this assessment:

```bash
nomad job run -var="image_tag=9a2ebb36c30dbf02c62fe514cc4ef7aeadbe9a9d" nomad/nginx-app.nomad.hcl
```

### Verify deployment

```bash
nomad job status nginx-app
```

Check the allocation:

```bash
nomad job status nginx-app
```

Then inspect its allocation ID:

```bash
nomad alloc status <ALLOCATION_ID>
```

Find the dynamically assigned HTTP port in the allocation output and test it:

```bash
curl http://127.0.0.1:<NOMAD_PORT>/
curl http://127.0.0.1:<NOMAD_PORT>/healthz
```

## 5. Monitoring with Loki, Promtail and Grafana

The monitoring stack uses Docker Compose.

Start all services:

```bash
docker compose -f monitoring/docker-compose.yaml up -d
```

Check their status:

```bash
docker compose -f monitoring/docker-compose.yaml ps
```

Services:

| Service | Port |
|---|---:|
| Loki | 3100 |
| Promtail | 9080 |
| Grafana | 3000 |

Verify Loki:

```bash
curl http://localhost:3100/ready
```

Expected output:

```text
ready
```

### Grafana setup

1. Open http://localhost:3000.
2. Add Loki under Connections → Data sources.
3. Set the data source URL to `http://loki:3100`.
4. Save and test the connection.
5. Open Explore and select Loki.

### LogQL queries

Retrieve NGINX logs:

```logql
{job="docker", container=~".*nginx.*"}
```

Filter HTTP 404 responses:

```logql
{job="docker", container=~".*nginx.*"} |= " 404 "
```

Generate test requests against the dynamic Nomad port:

```bash
curl http://127.0.0.1:<NOMAD_PORT>/
curl http://127.0.0.1:<NOMAD_PORT>/missing-path
```

The missing path generates a 404 response that can be searched in Grafana.

### Monitoring documentation

See [`monitoring/loki_setup.md`](monitoring/loki_setup.md) for configuration, queries and troubleshooting.

Screenshots are stored in [`docs/screenshots/`](docs/screenshots/).

## 6. Troubleshooting

### Docker build fails

Check that the Docker daemon is running:

```bash
docker info
```

### Application health check fails

Inspect the container:

```bash
docker ps -a
docker logs devops-intern-app
```

Verify the application endpoint:

```bash
curl -i http://localhost:8080/healthz
```

### GHCR image pull is denied

Check that the package is public and use an existing published commit SHA tag.

```bash
docker pull ghcr.io/sarfarazmansoori/devops-intern-final:<IMAGE_TAG>
```

### Nomad allocation fails

Inspect the job and allocation:

```bash
nomad job status nginx-app
nomad alloc status <ALLOCATION_ID>
```

Check Docker image availability and the allocation logs.

### Loki fails to start

If Loki reports that `compactor.delete-request-store` must be configured, set:

```yaml
compactor:
  working_directory: /loki/compactor
  retention_enabled: true
  delete_request_store: filesystem
```

### Promtail cannot resolve Loki

Ensure Promtail and Loki are connected to the same Docker Compose network.

```bash
docker inspect promtail
docker inspect loki
```

If necessary, restart Promtail:

```bash
docker compose -f monitoring/docker-compose.yaml restart promtail
```

### Loki is not ready immediately

Loki may need a short initialization period. Retry:

```bash
curl http://localhost:3100/ready
```

## 7. Known Limitations

- This project is designed for local assessment and demonstration.
- Nomad and Consul use development agents rather than production cluster configurations.
- Loki uses local filesystem storage.
- Loki authentication is disabled for this local setup.
- Monitoring is not configured for high availability.
- Promtail uses Docker service discovery and Docker socket access.
- The application is a static NGINX page rather than a production business application.

## Repository

GitHub: https://github.com/sarfarazmansoori/devops-intern-final

Container Registry: https://github.com/users/sarfarazmansoori/packages/container/package/devops-intern-final
