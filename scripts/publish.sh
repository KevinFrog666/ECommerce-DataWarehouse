#!/bin/bash
# 仅向传入的空仓库推送，不保存密码，不覆盖已有远程历史。
set -eu
cd "$(dirname "$0")/.."
url=${1:?请提供已创建的空 GitHub 或 Gitee 仓库 HTTPS 地址}
[[ "$url" =~ ^https://(github.com|gitee.com)/[a-zA-Z0-9_.-]+/[a-zA-Z0-9_.-]+$ ]] || exit 2
remote=$(git ls-remote "$url")
[[ -z "$remote" ]] || { echo '目标已有内容，请选择空仓库'; exit 1; }
git push "$url" main:main
test "$(git rev-parse main)" = "$(git ls-remote "$url" refs/heads/main|cut -f1)"
echo "已核验 main 提交一致"
