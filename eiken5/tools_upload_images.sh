#!/bin/bash
# モンスターの絵を Roblox にアップロードして、EikenData.lua に画像IDを書きこむ
# 使い方: ROBLOX_API_KEY=... ./tools_upload_images.sh <ユーザーID>
# APIキーには「Assets API」の read と write の権限が必要
set -euo pipefail
cd "$(dirname "$0")"
: "${ROBLOX_API_KEY:?環境変数 ROBLOX_API_KEY を設定してください}"
USER_ID="$1"
python3 - "$USER_ID" <<'PY'
import json, os, subprocess, sys, time, re
uid = sys.argv[1]; key = os.environ["ROBLOX_API_KEY"]
def curl(args):
    return json.loads(subprocess.run(["curl", "-s", "-H", "x-api-key: " + key] + args, capture_output=True, text=True, check=True).stdout)
ids = {}
for mood in ("happy", "hit", "dizzy"):
    req = json.dumps({"assetType": "Image", "displayName": "eiken5 slime " + mood, "description": "ことばスライム",
                      "creationContext": {"creator": {"userId": uid}}})
    op = curl(["-X", "POST", "https://apis.roblox.com/assets/v1/assets", "--form-string", "request=" + req,
               "-F", "fileContent=@marketing/out/roblox/slime_%s.png;type=image/png" % mood])
    if "path" not in op:
        sys.exit("アップロード失敗: " + json.dumps(op, ensure_ascii=False))
    for _ in range(30):
        r = curl(["https://apis.roblox.com/assets/v1/" + op["path"]])
        if r.get("done"):
            break
        time.sleep(2)
    aid = r.get("response", {}).get("assetId")
    if not aid:
        sys.exit("ID がとれませんでした: " + json.dumps(r, ensure_ascii=False))
    ids[mood] = "rbxassetid://" + str(aid)
    print(mood, ids[mood])
p = "src/EikenData.lua"; s = open(p, encoding="utf-8").read()
s = re.sub(r'images = \{ happy = "[^"]*", hit = "[^"]*", dizzy = "[^"]*" \}',
           'images = { happy = "%s", hit = "%s", dizzy = "%s" }' % (ids["happy"], ids["hit"], ids["dizzy"]), s, count=1)
open(p, "w", encoding="utf-8").write(s)
print("EikenData.lua に書きこみました")
PY
