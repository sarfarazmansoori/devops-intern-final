#!/usr/bin/env bash
set -euo pipefail

URL="${1:-http://localhost:8080}"

echo "Checking application: ${URL}"

if ! command -v curl >/dev/null 2>&1; then
    echo "ERROR: curl is not installed."
    exit 2
fi

HTTP_STATUS=$(curl -sS -o /dev/null -w "%{http_code}" \
    --connect-timeout 5 \
    --max-time 10 \
    "${URL}") || {
        echo "FAIL: Unable to connect to ${URL}"
        exit 1
    }

if [[ "${HTTP_STATUS}" == "200" ]]; then
    echo "PASS: Application is healthy (HTTP ${HTTP_STATUS})"
    exit 0
else
    echo "FAIL: Application returned HTTP ${HTTP_STATUS}"
    exit 1
fi
