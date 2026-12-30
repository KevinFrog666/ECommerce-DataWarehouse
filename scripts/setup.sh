#!/bin/bash
# 在项目目录安装依赖。若已经使用其他 Docker Engine，可以跳过独立虚拟机。
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ -x .local/bin/docker ]]; then source scripts/local-env.sh; fi
docker info >/dev/null
umask 077
if [[ ! -f .env ]]; then
 printf 'MYSQL_PASSWORD=%s\nMYSQL_ROOT_PASSWORD=%s\n' "$(openssl rand -hex 16)" "$(openssl rand -hex 16)" >.env
fi
mkdir -p .local/dist
download() {
 local path=.local/dist/${1##*/}
 if [[ ! -f $path ]]; then
   curl -fsSL --retry 3 "$1" -o "$path.part"
   mv "$path.part" "$path"
 fi
}
download https://archive.apache.org/dist/hadoop/common/hadoop-3.3.6/hadoop-3.3.6.tar.gz
download https://archive.apache.org/dist/spark/spark-3.5.5/spark-3.5.5-bin-hadoop3.tgz
download https://archive.apache.org/dist/flume/1.11.0/apache-flume-1.11.0-bin.tar.gz
download https://repo.maven.apache.org/maven2/com/mysql/mysql-connector-j/8.4.0/mysql-connector-j-8.4.0.jar
(cd .local/dist && shasum -a 256 -c ../../config/checksums.txt)
test -x .venv/bin/python || python3 -m venv .venv
.venv/bin/pip install -r backend/requirements.txt
npm ci --prefix frontend --no-audit
