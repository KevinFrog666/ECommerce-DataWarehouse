#!/bin/bash
set -eu
# 软件卷与数据卷分开。只有全新 NameNode 目录允许初始化。
rm -f /tmp/ready
unpack() {
  if [[ ! -e /opt/dw/$1/.installed ]]; then
    mkdir -p /opt/dw/$1
    tar xzf "/dist/$2" -C /opt/dw/$1 --strip-components=1
    touch /opt/dw/$1/.installed
  fi
  ln -sfn /opt/dw/$1 /opt/$1
}
unpack hadoop hadoop-3.3.6.tar.gz
unpack spark spark-3.5.5-bin-hadoop3.tgz
unpack flume apache-flume-1.11.0-bin.tar.gz
export PATH="$HADOOP_HOME/bin:$PATH"
if [[ ! -d /warehouse/name ]]; then hdfs namenode -format -nonInteractive; fi
hdfs namenode > /tmp/nn.log 2>&1 &
hdfs datanode > /tmp/dn.log 2>&1 &
sleep 5
hdfs dfsadmin -safemode wait
touch /tmp/ready
wait -n
