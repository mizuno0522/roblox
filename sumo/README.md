# Shiri Zumo（尻相撲）試作版

小さな丸い台の上で、押す・かわす・押し返すでバランスをくずし合う Roblox ゲーム。力比べではなく、相手がよろけた瞬間に押し返すタイミング勝負。ゲーム内の表示と音声は英語。

## 遊び方（Roblox Studio）
1. `ShiriZumo.rbxlx` を Roblox Studio で開く
2. 左上の再生ボタンを押す。8秒待つと CPU が相手になる
3. 2人対戦は、Studio の Test でプレイヤー数を2にして開始する

| 操作 | PC | スマホ | ゲームパッド |
|---|---|---|---|
| LEAN（かたむく。長いほど大きい） | 矢印 / WASD | 左のパッド（すべらせた距離で強さが変わる） | 十字キー / 左スティック |
| PUSH（押す） | SPACE | 右ボタン | R2 |
| CPU LEVEL（CPU戦の難しさ） | 1 / 2 / 3 | EASY / NORMAL / HARD のボタン | 十字キーの左右 |
| SHAKE / REMATCH | E | 中央ボタン | A |

## ファイル
- `src/BootyConfig.lua` … 名前、強さ、時間などの設定
- `src/BootyLogic.lua` … 試合のルール（Roblox なしでテストできる）
- `src/BootyServer.lua` … 対戦の組み合わせと判定
- `src/BootyStage.lua` … 闘技場と人形
- `src/BootyLava.lua` … 動画と同じひび割れの光る溶岩の絵
- `src/BootyPanel.lua` … お店の画面、`src/BootyGuide.lua` … 遊び方とメイキングの画面（英語の文章はここ）
- `src/BootyClient.lua` … 画面、音、動き、操作
- `build_sumo_rbxlx.py` … `python3 -I build_sumo_rbxlx.py` で `ShiriZumo.rbxlx` を作り直す
- `tests/logic_test.luau` … `luau tests/logic_test.luau`（ルールと駆け引き）、`luau tests/fair_test.luau`（左右の公平さ）、`luau tests/human_test.luau`（1秒に1回判断する人の勝率。速さは `BootyConfig.lua` の `PACE`、3段階の強さは `LEVELS`）
- `manual/` … 遊び方のページ、`making/` … メイキング記録のページ
- `hub/` … Roblox 掲載用のアイコン、サムネイル、英語の文章、公開前の確認リスト
- `video/arena_3dgs.mp4` … 紹介動画、`video/bgm_loop.mp3` … 動画の曲、`video/tools/make_bgm.py` … 曲を作るスクリプト

## BGM
ゲーム内では標準の効果音を重ねて「ドン・ドン・パッ」を演奏する。速さは握手の毎分60拍から合図の120拍まで上がり、試合中はそのまま保つ（`BootyConfig.lua` の `TEMPO`）。動画の曲は20秒でおよそ60拍から120拍まで上がる。使える音が限られるので、動画（足踏み3万人・手拍子2万人ぶんを計算で重ねた音）ほどの厚みはない。
動画と同じ音にしたいときは `bgm_loop.mp3` を Roblox にアップロードし、番号を `BootyConfig.lua` の `MUSIC_ID` に入れる。

## 公開する前に
- 人形は市販・配布されている可動フィギュアの形に似ているため、元のデザインの利用条件を確認する
- ゲーム名は Shiri Zumo（Siri と紛らわしくならないつづり）。一言は「Dodge, push, and keep your balance!」（「butts」は審査で止まる可能性があるため差し替え済み）。どちらも `BootyConfig.lua` で変えられる（スクリプト名の Booty は開発時の名前で、画面には出ない）
- 人形は R15 と同じ15部位の自作モデルで、プレイヤー自身のアバターは使わない
- 装甲は実行時に作る EditableMesh、溶岩の絵は EditableImage。公開後に使うには条件があるため、作れない環境では人形は箱型、溶岩は部品だけの簡単な見た目になる

## 公開
- 2026-12-29 に全体公開（今は16歳以上）: https://www.roblox.com/games/114638467675646/Shiri-Zumo
- universe 10796637874 / place 114638467675646
- 今の公開版はバージョン17（CPU戦の難しさを3段階にしたもの）。内容は `releases/v7_notes.md`、控えは `releases/v7/`。前の版も `releases/` にある
- 1部屋の上限は6人
- 記録は DataStore `ShiriZumo_v1` に保存
