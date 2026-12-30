#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p data/logs
docker compose up -d --wait --wait-timeout 300
docker compose exec -T engine bash scripts/ingest.sh | tee data/logs/ingest.log
docker compose exec -T engine bash scripts/compute.sh 2>&1 | tee data/logs/spark.log
