# 録音した掛け声を、1声ずつに切り分けて、太さと響きを加える
# 使い方: uv run --offline --with numpy python finish.py 録音ファイル [出力フォルダ]
# 録音は声と声の間を2秒ほど空ける（1秒以上の静けさを区切りとみなす）
import sys, subprocess, pathlib, wave
import numpy as np
SR = 44100
src = pathlib.Path(sys.argv[1]); out = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else "rec/out"); out.mkdir(parents=True, exist_ok=True)

def ff(data, filt, inp=None):
    a = ["-i", str(inp)] if inp else ["-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-"]
    r = subprocess.run(["ffmpeg", "-v", "error", *a, "-af", filt, "-f", "f32le", "-ar", str(SR), "-ac", "1", "-"], input=data, capture_output=True, check=True)
    return np.frombuffer(r.stdout, "<f4").copy()

raw = ff(None, "highpass=f=70", src)
print(f"長さ {len(raw)/SR:.1f}秒  最大 {abs(raw).max():.2f}  音割れの疑い {(abs(raw) > .985).sum()}点")
n = int(.02 * SR); e = np.array([np.sqrt((raw[i:i + n] ** 2).mean()) for i in range(0, len(raw) - n, n)])
floor, peak = np.percentile(e, 10), np.percentile(e, 99)
print(f"声とまわりの音の差 {20 * np.log10(peak / max(floor, 1e-6)):.0f} dB（30以上なら良好）")
loud = np.flatnonzero(e > max(floor * 3, peak * .05)); calls = []
for i in loud:
    if calls and i - calls[-1][1] < 50: calls[-1][1] = i          # 1秒未満の間は同じ声（「っ」も切らない）
    else: calls.append([i, i])
calls = [c for c in calls if c[1] - c[0] >= 12]

rng = np.random.default_rng(5); m = int(SR * 1.1); ir = rng.standard_normal(m) * np.exp(-np.arange(m) / SR * 5.2)
ir = np.convolve(ir, np.hanning(9) / 4, "same"); ir[:int(.018 * SR)] = 0; ir /= np.sqrt((ir ** 2).sum())
# D: Cより響きと張りを弱くして、言葉をはっきり残す
# A: 少し太く / B: 体をひとまわり大きくしたような太さ / C: 高さはそのままで、張りと響きだけ（実際の行司の声は高く張っていることが多い）
LOOK = {"A": .94, "B": .87, "C": 1., "D": 1.}
for k, (a, b) in enumerate(calls, 1):
    cut = raw[max(0, a * n - int(.05 * SR)):b * n + int(.12 * SR)]; f = min(200, len(cut) // 4)
    cut[:f] *= np.linspace(0, 1, f); cut[-f:] *= np.linspace(1, 0, f); cut = cut / abs(cut).max() * .9
    for tag, low in LOOK.items():
        y = ff(cut.astype("<f4").tobytes(), f"asetrate={int(SR * low)},aresample={SR},atempo={1 / low:.5f},equalizer=f=170:t=q:w=0.9:g=4,equalizer=f=2700:t=q:w=1:g=3,acompressor=threshold=0.12:ratio=4:attack=4:release=90:makeup=2")
        y = np.tanh(y / abs(y).max() * (.8 if tag == 'D' else 1.7)); N = len(y) + m; L = 1 << N.bit_length()
        wet = np.fft.irfft(np.fft.rfft(y, L) * np.fft.rfft(ir, L), L)[:N]; y = np.pad(y, (0, m)) + (.028 if tag == 'D' else .06) * wet; y *= .92 / abs(y).max()
        with wave.open(str(out / f"{k:02d}_{tag}.wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype("<i2").tobytes())
    print(f"{k:02d}: {a * n / SR:.1f}秒から {(b - a) * n / SR:.2f}秒間")
print(len(calls), "声を", out, "に書き出し")
