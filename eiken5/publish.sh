#!/bin/bash
# えいけん5級 モンスターアイランド を Roblox に自動で公開（更新）するスクリプト
# Roblox 公式の Open Cloud「Place Publishing API」を使います。
#
# 使い方:
#   export ROBLOX_API_KEY='（Creator Hub で作った APIキー）'
#   ./publish.sh <ユニバースID> <プレイスID>
#
# 事前準備（最初の1回だけ・手動）:
#   1. Roblox Studio で Eiken5MonsterIsland.rbxlx を開き「ファイル → Roblox に公開」で体験を作る
#   2. Creator Hub で、ユニバースID と プレイスID を確認する
#   3. Creator Hub → Open Cloud → API キー で、そのユニバースに
#      「universe-places」の「write」権限をつけたキーを作る
#
# APIキーはこのファイルに書かず、環境変数で渡してください。
set -euo pipefail
cd "$(dirname "$0")"

if [ $# -ne 2 ]; then
  echo "使い方: ROBLOX_API_KEY=... ./publish.sh <ユニバースID> <プレイスID>" >&2
  exit 1
fi
: "${ROBLOX_API_KEY:?環境変数 ROBLOX_API_KEY を設定してください}"

UNIVERSE_ID="$1"
PLACE_ID="$2"

python3 build_eiken5_rbxlx.py

echo "Roblox に公開中..."
curl --silent --show-error --fail-with-body \
  -X POST "https://apis.roblox.com/universes/v1/${UNIVERSE_ID}/places/${PLACE_ID}/versions?versionType=Published" \
  -H "x-api-key: ${ROBLOX_API_KEY}" \
  -H "Content-Type: application/xml" \
  --data-binary @Eiken5MonsterIsland.rbxlx
echo
echo "完了！ 上の versionNumber が新しいバージョン番号です。"
