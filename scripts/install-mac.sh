#!/bin/bash
set -eu
source "$(dirname "$0")/local-env.sh"
mkdir -p "$DW_ROOT/.local"/{bin,docker/cli-plugins}
cd "$DW_ROOT/.local"
getfile() { curl -fLsS --retry 2 --max-time 150 "$1" -o "$2"; }
getfile https://github.com/abiosoft/colima/releases/download/v0.10.3/colima-Darwin-arm64 bin/colima &
a=$!
getfile https://github.com/lima-vm/lima/releases/download/v2.3.2/lima-2.3.2-Darwin-arm64.tar.gz lima.tgz &
b=$!
getfile https://github.com/docker/compose/releases/download/v5.8.1/docker-compose-darwin-aarch64 docker/cli-plugins/docker-compose &
c=$!
getfile https://download.docker.com/mac/static/stable/aarch64/docker-29.10.2.tgz docker.tgz &
d=$!
wait $a; wait $b; wait $c; wait $d
tar xzf lima.tgz
tar xzf docker.tgz --strip-components=1 -C bin docker/docker
chmod +x bin/colima docker/cli-plugins/docker-compose
colima version
docker compose version
