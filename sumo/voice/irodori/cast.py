# 架空の行司の声を、文章の説明だけで作る（Irodori-TTS v4.1、実在の人の音声は使わない）
# 使い方: HF_HUB_OFFLINE=1 ~/jambe/Irodori-TTS/.venv/bin/python cast.py 出力フォルダ
import sys, gc, pathlib, os
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.expanduser("~/jambe/Irodori-TTS"))
import torch
from irodori_tts.inference_runtime import InferenceRuntime, RuntimeKey, SamplingRequest, download_hf_checkpoint, save_wav
OUT = pathlib.Path(sys.argv[1]).resolve(); OUT.mkdir(parents=True, exist_ok=True)
TEXT = "はっけよーい！のこったぁっ！"
WHO = {
    "high": "60代の日本人男性。大相撲の行司。喉を張った、高めでよく通る鋭い声。命がけの覚悟で、土俵の力士に向かって大声で叫んでいる。",
    "deep": "60代の日本人男性。大相撲の立行司。腹の底から響く、太く重い声。厳かで気迫に満ち、短く力強く言い切っている。",
    "rasp": "50代の日本人男性。伝統芸能で鍛えた、少ししわがれた渋い声。切腹も辞さない覚悟で、張り詰めた緊迫感とともに、節をつけて叫んでいる。",
}
rt = InferenceRuntime.from_key(RuntimeKey(checkpoint=download_hf_checkpoint("Aratako/Irodori-TTS-v4.1-Small"), model_device="mps", codec_device="cpu"))
for seed in (11, 12, 13, 14):
    for who, cap in WHO.items():
        f = OUT / f"{who}_{seed}.wav"
        if f.exists(): continue
        r = rt.synthesize(SamplingRequest(text=TEXT, caption=cap, no_ref=True, seed=seed, seconds=3.0 if seed % 2 else 2.6), log_fn=None)
        save_wav(f, r.audio.detach().cpu().float().reshape(1, -1), r.sample_rate); print(f.name, flush=True)
        gc.collect(); torch.mps.empty_cache()
print("done")
