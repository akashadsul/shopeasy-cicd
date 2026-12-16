#!/usr/bin/env bash
set -euo pipefail

base_url="${1:-http://127.0.0.1:8001}"

echo "Checking ${base_url}/health"
health_status="$(curl -fsS --max-time 5 "${base_url}/health" |
    python3 -c 'import json, sys; print(json.load(sys.stdin).get("status"))')"

if [[ "$health_status" != "ok" ]]; then
    echo "FAIL: Expected health status 'ok', got '$health_status'." >&2
    exit 1
fi

echo "Checking ${base_url}/"
catalogue="$(curl -fsS --max-time 5 "${base_url}/")"

for product in "Wireless Mouse" "USB Keyboard"; do
    if [[ "$catalogue" != *"$product"* ]]; then
        echo "FAIL: Catalogue is missing '$product'." >&2
        exit 1
    fi
done

echo "PASS: Health and catalogue checks passed."
