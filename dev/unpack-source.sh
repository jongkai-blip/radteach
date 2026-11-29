#!/bin/bash
# 把最新的平台安裝包解開成可以修改的原始碼（放在 repo 裡的 .work/，不會被 git 追蹤）
# 用法：dev/unpack-source.sh        → 印出原始碼資料夾路徑（.work/radteach）
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$REPO/.work"
if [ -e "$WORK/radteach" ] && [ -z "${FORCE:-}" ]; then
  echo "❌ $WORK/radteach 已經存在（可能有還沒打包的修改）。確定要重來請用：FORCE=1 dev/unpack-source.sh" >&2
  exit 1
fi
rm -rf "$WORK/radteach"
mkdir -p "$WORK"
unzip -oq "$REPO/download/radteach-latest.zip" -d "$WORK"
echo "$WORK/radteach"
