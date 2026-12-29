# 行司の声
- `game/` ゲーム用の4声。miatte=構え / hakkeyoi_nokotta=立ち合い / nokotta_nokotta=落ちそうなとき / hakkeyoi=動きが止まったとき
- `gyoji_4calls.mp3` 4声をつないだ試聴用
- 作り方: Irodori-TTS v4.1-Small（MIT）で、文章の説明だけから作った架空の声（`irodori/cast.py` の deep_11）。それを手本に `irodori/lines.py`、仕上げは `finish.py`。実在の行司の音声は使っていない
- 元の候補: miatte=calm/miotte_21(D) / hakkeyoi_nokotta=ref_gyoji(C) / nokotta_nokotta=lines/nokotta_23(C) / hakkeyoi=lines/hakkeyoi_23(D)
- Roblox に登録済み（番号は `upload/ids.txt`）、未公開の更新版に組み込み済み
