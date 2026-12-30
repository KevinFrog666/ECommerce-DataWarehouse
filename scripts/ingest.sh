#!/bin/bash
set -euo pipefail
export PATH=$HADOOP_HOME/bin:$PATH
mkdir -p /warehouse/inbox
# 以输入文件摘要识别批次，重复执行不再次投递。同一实验只接收一个快照。
batch=$(sha256sum data/input/behavior.json | cut -d' ' -f1)
if [[ -f /warehouse/loaded ]]; then
  [[ $(cat /warehouse/loaded) == "$batch" ]] || { echo '输入快照变化，请使用新的 Compose 项目卷'; exit 1; }
  echo "批次已采集 $batch"; exit 0
fi
hdfs dfs -mkdir -p /raw/events /raw/users /raw/categories /raw/products
for t in users categories products; do hdfs dfs -put -f data/dimensions/$t.json /raw/$t/; done
if ! [[ -e /warehouse/inbox/$batch || -e /warehouse/inbox/$batch.COMPLETED ]]; then
 cp data/input/behavior.json /warehouse/newfile
 mv /warehouse/newfile /warehouse/inbox/$batch
fi
export FLUME_JAVA_OPTS="-Xmx512m"
/opt/flume/bin/flume-ng agent -n a -c /opt/flume/conf -f config/flume.conf -Dflume.root.logger=INFO,console >/tmp/flume.log 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
expected=$(wc -l <data/input/behavior.json)
for i in {1..90}; do
 sleep 4
 kill -0 "$pid" || { tail -40 /tmp/flume.log; exit 1; }
 [[ -e /warehouse/inbox/$batch.COMPLETED ]] || continue
 listing=$(hdfs dfs -ls /raw/events)
 [[ $listing != *".tmp"* && $listing == *"FlumeData"* ]] || continue
 actual=$(hdfs dfs -cat '/raw/events/*' | wc -l)
 echo "HDFS $actual / $expected"
 if [[ $actual == "$expected" ]]; then
   echo "$batch" >/warehouse/loaded
   echo "$listing"
   exit 0
 fi
done
tail -30 /tmp/flume.log
exit 1
