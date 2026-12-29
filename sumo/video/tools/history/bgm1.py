# 「ドン・ドン・パッ」だけのBGM（足踏み2回・手拍子1回、96BPM、20秒でつなぎ目なくループ）
# 使い方: python make_bgm.py out.wav   ※音はすべて計算で合成。録音素材は使っていない
import sys, wave, numpy as np
sr = 44100; beat = 60 / 96; T = 20.0; n = int(T * sr); r = np.random.default_rng(7)
q = np.arange(int(.45 * sr)) / sr
def stomp():  # 床を踏む低い音 + 靴のあたる音
    f = r.uniform(50, 72)
    body = np.sin(2 * np.pi * (f * q + f * .10 * (1 - np.exp(-q * 30)))) * np.exp(-q / r.uniform(.08, .13))
    return body + .6 * np.convolve(r.standard_normal(len(q)), np.ones(30) / 5.5, 'same') * np.exp(-q * 34)
def clap():
    m = int(.14 * sr); x = r.standard_normal(m); x = x - np.convolve(x, np.ones(16) / 16, 'same')
    return x * np.exp(-np.arange(m) / sr / r.uniform(.012, .026))
ST = [stomp() for _ in range(24)]; CL = [clap() for _ in range(32)]
def crowd(times, bank, people, jitter):  # 大勢が少しずつずれて鳴らす
    b = np.zeros((n, 2))
    for at in times:
        for _ in range(people):
            x = bank[r.integers(len(bank))] * r.uniform(.5, 1); p = r.uniform(.08, .92)
            i = (int((at + abs(r.normal(0, jitter))) * sr) + np.arange(len(x))) % n
            b[i] += x[:, None] * np.array([1 - p, p]) * 2
    return b
def room(x, dec, wet):  # 闘技場の響き（輪にして計算するのでループがつながる）
    L = int(2 * sr); w = np.stack([r.standard_normal(L) * np.exp(-np.arange(L) / (dec * sr)) for _ in (0, 1)], 1); w[:int(.012 * sr)] = 0
    y = np.fft.irfft(np.fft.rfft(x, n, axis=0) * np.fft.rfft(w, n, axis=0), n, axis=0)
    return x / np.abs(x).max() + y / np.abs(y).max() * wet
bars = np.arange(16) * 2 * beat  # 2拍で「ドン・ドン・パッ」1回
S = room(crowd(np.concatenate([bars, bars + beat / 2]), ST, 40, .010), .32, .4)
C = room(crowd(bars + beat, CL, 70, .011), .40, .5)
mix = np.tanh((S * .75 + C * .62) * 1.5); mix *= .89 / np.abs(mix).max()
print('rms', np.sqrt((mix ** 2).mean()).round(3), 'peak', np.abs(mix).max().round(3))
with wave.open(sys.argv[1], 'wb') as f:
    f.setnchannels(2); f.setsampwidth(2); f.setframerate(sr); f.writeframes((mix * 32767).astype('<i2').tobytes())
