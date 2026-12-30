# 电商用户行为离线数据仓库

通过 Flume 将模拟电商日志写入 HDFS，在 Spark SQL 的 Hive 目录中管理 26 张表，使用 JDBC 发布 9 张 MySQL 报表。Vue 3 和 ECharts 页面由 FastAPI 提供数据。使用固定种子 42，样本覆盖 2025 年 5 月 1 日至 30 日。

## 课堂演示

提交包根目录的「电商经营分析.html」双击即可查看固定结果，不需要启动服务。访问 http://127.0.0.1:18080/ 则从 MySQL 实时读取最近一次完成的批次。页面日期选择影响总览、用户和交易页，品类和质量页面保留整期口径。

本机已有独立环境时，先进入本项目根目录。如果服务已运行，直接访问以上地址即可。若服务已停止，执行以下命令，仅恢复数据库和页面，无需重新计算。

```bash
bash scripts/start-vm.sh
bash -c 'source scripts/local-env.sh; docker compose up -d --wait mysql'
bash scripts/web.sh
```

## 从零部署

在 Apple Silicon Mac 测试。需要 Python 3.10 以上、Node.js 20 以上、npm、curl、openssl、shasum 和带 Compose 的 Docker。建议预留 12 GiB 磁盘，给虚拟机分配 8 GiB 内存。仓库不包含二进制依赖、原始大文件与口令。

1. 已经有 Docker Engine 的电脑可直接跳到第 2 步。在未安装 Docker 的 Apple Silicon Mac 上，可选择安装本项目隔离工具。只在同一固定路径使用 dwcourse 实例，首次启动会挂载当前工程目录。

```bash
bash scripts/install-mac.sh
bash scripts/start-vm.sh
```

2. 下面两条命令安装依赖、生成数据库口令、拉取镜像、生成数据、采集、建表、发布、独立验算和启动页面。第一次需要联网下载约 1.2 GiB 的大数据组件，另需镜像及程序依赖。若使用随包数据，可先将原始样本压缩包解压到项目根目录，得到 data/input 等目录。没有样本时脚本自动生成。

```bash
bash scripts/setup.sh
bash scripts/run_all.sh
```

3. 浏览 http://127.0.0.1:18080/ 和 http://127.0.0.1:9870/ 。数据库仅绑定本机 13306 端口，实验库 ecommerce。停止前台服务用 Ctrl+C，再执行以下命令。停止不会删除卷。

```bash
bash scripts/stop.sh
# 仅用于隔离的 Mac 环境
bash -c 'source scripts/local-env.sh; colima stop dwcourse'
```

## 处理顺序

| 路径 | 职责 |
|---|---|
| data-generator/generate.py | 生成 JSON、快照和可核对的清单 |
| config 与 scripts/ingest.sh | 原子投递到 SpoolDir，文件通道写入 HDFS |
| sql/01_ods.sql | 原始行外部表、JSON 快照、解析与去重编号 |
| sql/02_dwd.sql | 校验、隔离、按日期重分区、维度及订单支付事实 |
| sql/03_dws.sql | 会话、用户日、品类用户日、首次活跃 |
| sql/04_ads.sql | 用户、留存、品类及交易质量报表 |
| spark-jobs/Warehouse.scala | 启用 Hive，执行 SQL，输出结构和物理计划，JDBC 暂存与发布 |
| backend/app.py 与 frontend/index.html | 报表接口与五个分析页面 |

## 操作边界

这是单机单批次实验。Hive 使用内嵌 Derby，Spark 为 local[2]。Hive 元数据位于 /warehouse/metastore，HDFS 数据位于 /raw 和 /hive/shop.db。不要并发运行两个批任务。不要删除 .env 后复用原数据库卷。不同目录的实验默认共享 Compose 项目 dwcourse，应避免同时部署多份。数据库仅面向本机实验。

重新执行 run_all.sh 会复用相同的原始快照并重建 shop 库中本项目的派生表，替换同名 MySQL 报表。不要手动修改 data/dimensions。换数据请另建隔离项目，用独立端口、虚拟机或独立 Compose 项目与数据卷。发生采集中断时先检查 /warehouse/inbox、通道和 HDFS 文件，切勿盲目重复投递。

## 验证与性能复现

```bash
python3 tests/check_source.py
.venv/bin/python tests/reconcile.py
python3 scripts/offline.py
# 两次输出分别保存后核对
python3 tests/compare.py 第一次/report.json 第二次/report.json
```

默认应有 500,000 条输入、490,000 条有效事件、18,668 名活跃用户、19,892 笔支付、37,209,883.09 元模拟交易额。data/benchmark.csv 记录同一缓存输入下的五轮计时。data/base.plan 与 data/salt.plan 为普通聚合和加盐聚合的执行计划。要复测本次文件数量优化，可在单独工作副本中移除 02_dwd.sql 的两处 REPARTITION(dt) 提示作为初始对照，再恢复提示重跑。用下列命令分别记录文件数和字节数。

```bash
bash -c 'if test -x .local/bin/docker; then source scripts/local-env.sh; fi; docker compose exec -T engine /opt/hadoop/bin/hdfs dfs -count /hive/shop.db/dwd_event /hive/shop.db/dwd_wide'
```

如果容器没有通过健康检查，在启用同一 Docker 环境后运行 docker compose logs engine，查看 /tmp/nn.log 与 /tmp/dn.log。Flume 日志在容器 /tmp/flume.log。Spark 错误写入 data/logs/spark.log。原始文件核对须确保 Hadoop 警告进入标准错误。官方组件压缩包的本次校验值位于 config/checksums.txt。

## 代码托管

随包的 Git bundle 保留 main 分支和本地提交历史。若使用解压后的源码目录，需要先从 bundle 克隆获得 Git 仓库。登录有仓库权限的账户，新建空私有仓库后，执行 bash scripts/publish.sh 加该仓库 HTTPS 地址。脚本会拒绝非空远程，推送后比较本地与远程提交号。
