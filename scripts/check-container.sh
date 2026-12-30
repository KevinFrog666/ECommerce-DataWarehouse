#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
if [[ -x .local/bin/docker ]]; then source scripts/local-env.sh; fi
expected=$(python3 -c 'import json; print(json.load(open("data/manifest.json"))["total"])')
actual=$(docker run --rm -v "$PWD/data:/data:ro" alpine:3.22 sh -c 'wc -l < /data/input/behavior.json')
test "$actual" -eq "$expected"
echo "容器只读挂载校验通过，共 $actual 行"
