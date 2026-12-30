#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -x .local/bin/docker ]]; then
 source scripts/local-env.sh
 docker info >/dev/null 2>&1 || bash scripts/start-vm.sh
fi
if [[ ! -e data/input/behavior.json ]]; then python3 data-generator/generate.py; fi
python3 tests/check_source.py
bash scripts/pipeline.sh
.venv/bin/python tests/reconcile.py | tee data/logs/reconcile.log
if curl -fsS http://127.0.0.1:18080/api/report >/dev/null 2>&1; then
 echo "报表服务在线 http://127.0.0.1:18080"
else
 exec bash scripts/web.sh
fi
