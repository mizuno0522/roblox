# Roblox Tetris

Roblox Studio 用の本格テトリス。`/Users/mizuno/game`（世界遺産フライトシミュレーター）とは
完全に独立した新規プロジェクトです。

## 開き方

1. Roblox Studio で `Tetris.rbxlx` を開く（ファイル → 開く）。
2. 再生（Play）ボタンでテスト。

## 操作方法

### PC（キーボード）

| キー | 動作 |
|---|---|
| ← / → | 左右移動 |
| ↓ | ソフトドロップ（押している間、速く落下） |
| ↑ または X | 回転 |
| Space | ハードドロップ（即落下） |
| R | ゲームオーバー画面でリスタート |

### スマホ・タブレット（タッチ）

タッチ対応端末では画面下部に操作ボタンが表示されます（Robloxの標準スティック/ジャンプボタンは非表示）。

| ボタン | 動作 |
|---|---|
| 左下 ← / → | 左右移動（長押しで連続移動） |
| 左下 ↓ | ソフトドロップ（押している間） |
| 右下 ROTATE | 回転 |
| 右下 DROP | ハードドロップ |
| RESTART | ゲームオーバー画面でリスタート（PCでもクリック可） |

- 盤面は `UIScale` で画面サイズに合わせて自動縮小・拡大されます（横画面はボタンの間、縦画面はボタンの上）。

- 矢印キー/Space/X/R は `ContextActionService` で優先的にバインドし、Robloxの既定の
  キャラクター移動・ジャンプには影響しないようになっています（ジャンプ力も0に設定）。

## ルール

- 盤面は10列×20行。I/O/T/S/Z/J/L の7種のテトロミノが7-bag方式で出現します。
- ライン消去数に応じてスコア加算（1列:100, 2列:300, 3列:500, 4列:800、レベル倍率あり）。
- 10ライン消すごとにレベルが上がり、落下速度が速くなります。
- 新しいピースが出現できない（盤面上部がふさがっている）とゲームオーバー。

## 構成

- `src/TetrisServer.lua` — `ServerScriptService` に配置される `Script`。盤面状態・
  衝突判定・ライン消去・スコア・レベル・ゲームループをすべて権威的に管理する。
- `src/TetrisClient.lua` — `StarterPlayerScripts` に配置される `LocalScript`。
  2D UI（`ScreenGui`/`Frame`/`UICorner`）で盤面・ネクストピース・スコア表示を構築し、
  キー入力を `RemoteEvent` でサーバーに送って結果を描画するだけのクライアント。
- `ReplicatedStorage` の `RemoteEvent`:
  - `BlockDropInput`（クライアント→サーバー）: `"left" / "right" / "rotate" / "down" / "harddrop" / "restart"`
  - `BlockDropState`（サーバー→クライアント）: 盤面グリッド・ネクストピース・スコア・レベル・
    ライン数・ゲームオーバー・ライン消去エフェクトのフラグ

## ビルド

```bash
python3 build_tetris_rbxlx.py
```

`src/*.lua` を読み込んで `Tetris.rbxlx` を生成します。生成後は以下で検証済みです:

- `xml.etree.ElementTree` によるXMLパース、Workspace / ReplicatedStorage(RemoteEvent x2) /
  ServerScriptService(Script) / StarterPlayer/StarterPlayerScripts(LocalScript) の構造確認、
  referent の重複なし・Ref参照の未解決なしの確認
- UI座標（盤面セル・ネクストピース枠・サイドパネルの各要素）の重なり・画面外はみ出しが
  ないことをPythonで座標計算して確認
- `luac -p` による両Luaファイルの構文チェック
