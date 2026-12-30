#!/bin/bash
# 只读检查，遇到缺失的组件时继续检查其余依赖。
set -u
status=0
uname -sm
if [[ $(uname) == Darwin ]]; then
  sw_vers -productVersion
  sysctl hw.memsize hw.ncpu kern.hv_support
fi
df -h .
for tool in python3 node npm git docker; do
  if command -v "$tool" >/dev/null; then
    "$tool" --version || status=1
  else
    echo "缺少 $tool"
    status=1
  fi
done
if command -v docker >/dev/null; then
  docker compose version || status=1
  docker info --format 'Docker {{.ServerVersion}} {{.Architecture}} CPU={{.NCPU}} memory={{.MemTotal}}' || status=1
fi
exit "$status"
