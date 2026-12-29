# 候補を書き起こして、言葉が合っているか・声の高さ・音割れ・余計な間を調べる
# 使い方: HF_HUB_OFFLINE=1 uvx --offline --from mlx-whisper python judge.py *.wav
import sys, subprocess, numpy as np, mlx_whisper
for p in sys.argv[1:]:
    a = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-f", "f32le", "-ar", "16000", "-ac", "1", "-"], capture_output=True, check=True).stdout, "<f4").copy()
    txt = mlx_whisper.transcribe(a, path_or_hf_repo="mlx-community/whisper-large-v3-turbo", language="ja", condition_on_previous_text=False)["text"].strip()
    f0 = []
    for i in range(0, len(a) - 1024, 320):
        x = a[i:i + 1024]
        if np.sqrt((x ** 2).mean()) < .25 * np.sqrt((a ** 2).mean()): continue
        c = [float((x[:640] * x[L:L + 640]).sum() / (np.linalg.norm(x[:640]) * np.linalg.norm(x[L:L + 640]) + 1e-9)) for L in range(28, 200)]
        m = max(c); k = next(j for j, v in enumerate(c) if v > .93 * m and (j == 0 or c[j - 1] <= v) and (j == len(c) - 1 or c[j + 1] <= v)) if m > .6 else None
        if k is not None: f0.append(16000 / (k + 28))
    n = 160; db = 20 * np.log10(np.sqrt((a[:len(a) // n * n].reshape(-1, n) ** 2).mean(1)) + 1e-6); on = np.flatnonzero(db > db.max() - 28)
    q = np.percentile(f0, [10, 50, 90]).astype(int) if f0 else None
    print(p.split("/")[-1], "高さ", q, "声", round((on[-1] - on[0]) / 100, 2), "秒 最長の間", round(np.diff(on).max() / 100, 2), "割れ", int((abs(a) > .99).sum()), "|", txt, flush=True)
