#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
if [[ -x .local/bin/docker ]]; then source scripts/local-env.sh; fi
docker compose stop
