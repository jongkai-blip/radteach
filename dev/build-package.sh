#!/bin/bash
# 把平台原始碼資料夾打包成安裝包（download/radteach-vX.Y.Z.zip 與 radteach-latest.zip），並同步學員解碼頁 index.html
# 用法：dev/build-package.sh [原始碼資料夾]      預設 .work/radteach（由 dev/unpack-source.sh 產生）
#       SKIP_TESTS=1 可略過內建測試（只在剛跑過測試時使用）
# 安全：絕不從正在使用的平台 ~/radteach 打包（裡面的 data/ 有病人資料，而這個 repo 是公開的）
set -euo pipefail
REPO="${RADTEACH_REPO:-$(cd "$(dirname "$0")/.." && pwd)}"
SRC="$(cd "${1:-$REPO/.work/radteach}" && pwd -P)"
die() { echo "❌ $*" >&2; exit 1; }
[ "$(basename "$SRC")" = radteach ] || die "原始碼資料夾的名稱必須是 radteach（壓縮檔最上層就是這個名字）"
if [ -d "$HOME/radteach" ] && [ "$SRC" = "$(cd "$HOME/radteach" && pwd -P)" ]; then die "不可以從 ~/radteach 打包：那是正在使用的平台，data/ 裡有病人資料"; fi
[ ! -e "$SRC/data" ] || die "$SRC 裡有 data/，拒絕打包（原始碼資料夾不應該有資料）"
[ -d "$SRC/node_modules/@anthropic-ai/sdk" ] || die "缺少內附的 node_modules/@anthropic-ai/sdk"
VER="$(cd "$SRC" && node -p "require('./package.json').version")"
grep -q "const VERSION = '$VER';" "$SRC/server.js" || die "server.js 的 VERSION 與 package.json 的版本（$VER）不一致"
cmp -s "$SRC/public/student/index.html" "$SRC/github-pages/index.html" || die "public/student/index.html 與 github-pages/index.html 必須相同"
if [ -z "${SKIP_TESTS:-}" ]; then
  echo "▶ 執行內建測試（約 1–2 分鐘）…"
  (cd "$SRC" && node tests/run-tests.js) || die "測試沒有全部通過，不打包"
fi
OUT="$REPO/download/radteach-v$VER.zip"
rm -f "$OUT"
(cd "$(dirname "$SRC")" && zip -qr -X "$OUT" radteach -x 'radteach/data/*' 'radteach/bin/*' '*.DS_Store' '*.log')
if unzip -Z1 "$OUT" | grep -Eq '^radteach/(data|bin)/'; then rm -f "$OUT"; die "壓縮檔裡出現 data/ 或 bin/，已刪除"; fi
cp "$OUT" "$REPO/download/radteach-latest.zip"
cp "$SRC/public/student/index.html" "$REPO/index.html"
echo "✅ 已產生 download/radteach-v$VER.zip（$(unzip -Z1 "$OUT" | wc -l | tr -d ' ') 個項目）、radteach-latest.zip，並更新 index.html"
echo "   本機安裝（保留 data/）：unzip -oq \"$OUT\" -d ~ && bash ~/radteach/install.sh"
