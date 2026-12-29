# Shiri Zumo 更新版の内容（2026-12-29 公開、Roblox のバージョン7）

## メダル（ギャンブル性なし）
- 人に勝つと2枚、CPUに勝つと1枚。いつも同じ枚数で、負けても減らない
- 賭け・抽選・課金はない。アイテムは中身と枚数が交換の前に分かり、見た目だけが変わる
- HEADBAND 2 / SHADES 4 / CHAMPION BELT 6 / TOPKNOT 8 / GOLD HANDS 12 / CROWN 20

## 必殺技（勝ち負けに関係なく、最後まで戦った数で覚える。1本に1回）
- STEADY（3戦）: 倒れかけた体を起こす
- PHANTOM（8戦）: 押すふりをして、すばやく押し返す
- SWEEP（15戦）: 広い押し。横によける相手に当たり、後ろに引く相手には当たらない
- 同じ腕前の相手への勝率: 技なし46% / STEADY 48% / PHANTOM 59% / SWEEP 47%（各500試合の計算）

## 操作
- お店: 左下の SHOP、Q、ゲームパッドY（試合中は開かない）
- 必殺技: 紫のボタン、F、ゲームパッドX

## 作り方とテスト
- `python3 build_sumo_rbxlx.py`
- `cd tests` のあと `luau shop_test.luau`、`luau logic_test.luau`、`luau fair_test.luau`、`python3 client_test.py`

## 公開前に確かめること
- [x] Studioで見た目（お店・交換・STEADY・試合後の表示・アイテムの位置・YOUの文字）。PHANTOM と SWEEP は計算のテストだけ
- [x] 記録の保存と読み込み（本番で、出て入り直しても BATTLES と STEADY が残った。メダルとアイテムは未確認）
- [ ] 2人対戦、スマホの実機
- [ ] 年齢レーティングの回答に変更がいらないか
- [x] 本人の了解をもらって上書き・公開
