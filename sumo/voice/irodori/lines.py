# 選んだ行司の声（ref_gyoji.wav。架空の声）を手本に、残りの掛け声を作る
# 使い方: HF_HUB_OFFLINE=1 ~/jambe/Irodori-TTS/.venv/bin/python lines.py 出力フォルダ
import sys, gc, pathlib, os
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.expanduser("~/jambe/Irodori-TTS"))
import torch
from irodori_tts.inference_runtime import InferenceRuntime, RuntimeKey, SamplingRequest, download_hf_checkpoint, save_wav
HERE = pathlib.Path(__file__).resolve().parent; OUT = pathlib.Path(sys.argv[1]).resolve(); OUT.mkdir(parents=True, exist_ok=True)
WHO = "60代の日本人男性。大相撲の立行司。腹の底から響く、太く重い声。"
LINES = {  # 名前: (台詞, 秒, 言い方)
    "miote": ("みおうて。", 1.5, "立ち合いの前。叫ばずに、低い声で厳かに、静かな気迫を込めて言い切っている。"),
    "miotte": ("見合って、見合って。", 2.4, "立ち合いの前。叫ばずに、低い声で厳かに、静かな気迫を込めて言っている。"),
    "nokotta": ("のこった！のこった！", 2.3, "気迫に満ち、たたみかけるように短く鋭く叫んでいる。"),
    "hakkeyoi": ("はっけよーい！", 2.1, "気迫に満ち、動かない力士に大声で気合いを入れている。"),
}
rt = InferenceRuntime.from_key(RuntimeKey(checkpoint=download_hf_checkpoint("Aratako/Irodori-TTS-v4.1-Small"), model_device="mps", codec_device="cpu"))
for seed in (21, 22, 23, 24):
    for name, (text, sec, how) in LINES.items():
        if len(sys.argv) > 2 and name not in sys.argv[2:]: continue
        f = OUT / f"{name}_{seed}.wav"
        if f.exists(): continue
        r = rt.synthesize(SamplingRequest(text=text, caption=WHO + how, ref_wav=str(HERE / "ref_gyoji.wav"), no_ref=False, seed=seed, seconds=sec), log_fn=None)
        save_wav(f, r.audio.detach().cpu().float().reshape(1, -1), r.sample_rate); print(f.name, flush=True)
        gc.collect(); torch.mps.empty_cache()
print("done")
