#!/bin/bash
# 影像醫學部自學推播平台：一行指令安裝／更新（macOS）
#   curl -fsSL https://jongkai-blip.github.io/radteach/install.sh | bash
# 會下載最新版到 ~/radteach（保留既有的 data/ 個案與報告），再執行 ~/radteach/install.sh
set -e
URL="https://jongkai-blip.github.io/radteach/download/radteach-latest.zip"
TMP="$(mktemp -d)"
echo "⬇️  下載影像醫學部自學推播平台…"
curl -fsSL --retry 3 "$URL" -o "$TMP/radteach.zip"
echo "📦 安裝到 $HOME/radteach（您的資料 data/ 會保留）"
/usr/bin/unzip -oq "$TMP/radteach.zip" -d "$HOME"
rm -rf "$TMP"
bash "$HOME/radteach/install.sh"
