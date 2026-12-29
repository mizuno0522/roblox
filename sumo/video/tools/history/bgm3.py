# 「ドン・ドン・パッ」だけのBGM（足踏み2回・手拍子1回、96BPM、20秒でつなぎ目なくループ）
# 近くの列・中ほど・遠くの客席の3層、1打あたり約500人分を重ねる
# 使い方: python make_bgm.py out.wav   ※音はすべて計算で合成。録音素材は使っていない
import sys, wave, numpy as np
sr = 44100; beat = 60 / 96; n = int(20 * sr); r = np.random.default_rng(11)
q = np.arange(int(.5 * sr)) / sr
def band(x, lo, hi):
    F = np.fft.rfft(x, axis=0); f = np.fft.rfftfreq(len(x), 1 / sr) + 1e-6
    g = 1 / np.sqrt(1 + (lo / f) ** 6) / np.sqrt(1 + (f / hi) ** 6)
    return np.fft.irfft(F * (g if x.ndim == 1 else g[:, None]), len(x), axis=0)
def nz(x): return x / np.abs(x).max()
def stomp():  # 体重の乗った低音 + 木の客席が鳴る中低音（小さいスピーカーでも聞こえる帯域）+ 靴音
    f = r.uniform(40, 60); w = r.uniform(80, 165)
    y = np.sin(2 * np.pi * (f * q + f * .05 * (1 - np.exp(-q * 25)))) * np.exp(-q / r.uniform(.13, .21))
    y += .9 * np.sin(2 * np.pi * w * q + r.uniform(0, 6)) * np.exp(-q / r.uniform(.05, .09))
    return y + .8 * nz(band(r.standard_normal(len(q)), 90, 1400)) * np.exp(-q * r.uniform(28, 50))
def quake():  # 闘技場全体が揺れる地響き（倍音を足して、小さいスピーカーでも重く聞こえるようにする）
    t = np.arange(int(.9 * sr)) / sr
    y = np.sin(2 * np.pi * (41 * t + 2.2 * (1 - np.exp(-t * 22)))) * np.exp(-t / .24)
    return nz(np.tanh(y * 3.2) * np.exp(-t / .5)) * np.minimum(1, t / .004) * np.clip((.9 - t) / .1, 0, 1)
def clap():  # 手の形ごとに音の高さが違う
    m = int(.16 * sr); t = np.arange(m) / sr; c = r.uniform(650, 2300)
    return nz(band(r.standard_normal(m), c * .6, c * 1.9) * np.exp(-t / r.uniform(.010, .024)))
ST = [stomp() for _ in range(48)]; CL = [clap() for _ in range(64)]
def crowd(times, bank, people, jitter, late, width):
    b = np.zeros((n, 2))
    for at in times:
        for _ in range(people):
            x = bank[r.integers(len(bank))] * r.uniform(.4, 1); p = .5 + r.uniform(-width, width) / 2
            i = (int((at + late + r.normal(0, jitter)) * sr) + np.arange(len(x))) % n
            b[i, 0] += x * np.sqrt(1 - p); b[i, 1] += x * np.sqrt(p)
    return b / np.sqrt(people)
def hall(x, dec, pre):  # 石の闘技場の響き（輪にして計算するのでループがつながる）
    L = int(4 * dec * sr); w = r.standard_normal((L, 2)) * np.exp(-np.arange(L) / (dec * sr))[:, None]
    w = band(w, 60, 4200); w[:int(pre * sr)] = 0
    return nz(np.fft.irfft(np.fft.rfft(x, n, axis=0) * np.fft.rfft(w, n, axis=0), n, axis=0))
def layers(times, bank):
    near = crowd(times, bank, 60, .007, 0, .8)
    mid = band(crowd(times, bank, 160, .013, .012, 1), 30, 5000)
    far = band(crowd(times, bank, 280, .022, .034, 1), 30, 2400)
    return near, mid, far
bars = np.arange(16) * 2 * beat
sn, sm, sf = layers(np.concatenate([bars, bars + beat / 2]), ST)
cn, cm, cf = layers(bars + beat, CL)
S = nz(nz(sn) + .9 * nz(sm) + .6 * nz(sf)); C = nz(nz(cn) + .9 * nz(cm) + .6 * nz(cf))
Q = np.zeros((n, 2)); QK = quake()
for at in np.concatenate([bars, bars + beat / 2]):
    Q[(int(at * sr) + np.arange(len(QK))) % n] += QK[:, None]
S = S + .60 * hall(S, .75, .020) + .75 * nz(Q); C = C + .60 * hall(C, .75, .024)
low = band(S, 30, 110)
mix = S * .82 + nz(low) * .40 + C * 1.25
mix = np.tanh(mix * 1.35)  # 客席全体が鳴る圧力感
mix = nz(mix + .12 * np.tanh(band(mix, 90, 260) * 2)) * .93
print('rms', np.sqrt((mix ** 2).mean()).round(3), 'peak', np.abs(mix).max().round(3))
with wave.open(sys.argv[1], 'wb') as f:
    f.setnchannels(2); f.setsampwidth(2); f.setframerate(sr); f.writeframes((mix * 32767).astype('<i2').tobytes())
