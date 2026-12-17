#!/usr/bin/env bash
set -euo pipefail

echo "===== SYSTEM INFORMATION ====="

echo
echo "Current User: $(id -un)"
echo "Effective UID: $(id -u)"
echo "Hostname: $(hostname)"
echo "Kernel Version: $(uname -r)"
echo "Date (ISO 8601): $(date --iso-8601=seconds)"

echo
echo "===== DISK USAGE ====="
df -h /

echo
echo "===== MEMORY USAGE ====="
free -h

echo
echo "===== DOCKER DAEMON STATUS ====="
if docker info >/dev/null 2>&1; then
    echo "Docker daemon: Running"
else
    echo "Docker daemon: Not running or inaccessible"
fi

echo
echo "===== END OF SYSTEM REPORT ====="
