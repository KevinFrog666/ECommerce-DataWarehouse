#!/bin/bash
set -eu
source "$(dirname "$0")/local-env.sh"
cd "$DW_ROOT"
expected=$(python3 -c 'import json; print(json.load(open("data/manifest.json"))["total"])')
actual=$(docker run --rm -v "$DW_ROOT/data:/data:ro" alpine:3.22 sh -c 'wc -l < /data/input/behavior.json')
test "$actual" -eq "$expected"
echo "容器只读挂载校验通过，共 $actual 行"
