#!/bin/bash
set -eu
mkdir -p /tmp/classes
java -cp '/opt/spark/jars/*' scala.tools.nsc.Main -usejavacp -d /tmp/classes jobs/Warehouse.scala
jar cf /tmp/course.jar -C /tmp/classes .
/opt/spark/bin/spark-submit --master 'local[2]' --driver-memory 2304m --conf spark.ui.enabled=false --jars /dist/mysql-connector-j-8.4.0.jar --class Warehouse /tmp/course.jar
