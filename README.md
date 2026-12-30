# 电商用户行为离线数仓

当前可运行范围为独立 Docker 环境、模拟数据及源数据校验。Hive、Spark、Flume、MySQL 和前端仍处于设计阶段。

## 在 Apple Silicon Mac 上复现

从本项目根目录运行。首次安装会从各项目发布地址下载命令行工具至 .local，已安装时可跳过第一行。

```bash
bash scripts/install-mac.sh
bash scripts/start-vm.sh
python3 data-generator/generate.py
python3 tests/check_source.py
bash scripts/check-container.sh
```

默认种子为 42，生成器会重写 data 下相应的输入及清单文件。可通过 --out data/experiment --rows 1000000 指定独立实验目录和数据量，校验时传入相同目录。data 不加入 Git。

只在项目的 Bash 会话中启用独立工具。停止虚拟机会暂停本项目的所有容器。

```bash
bash -c 'source scripts/local-env.sh; docker ps'
bash -c 'source scripts/local-env.sh; colima stop dwcourse'
```

[环境检查](docs/01-环境与部署.md) · [系统设计](docs/02-系统架构.md) · [阶段验收](docs/03-阶段验收.md)
