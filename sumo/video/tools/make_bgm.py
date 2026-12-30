# 「ドン・ドン・パッ」だけのBGM（足踏み2回・手拍子1回、20秒の中で毎分およそ60拍から120拍まで加速し、頭のゆっくりに戻ってループ）
# 足踏み3万人・手拍子2万人ぶんの音を、客席の距離に応じた遅れと弱まりをつけて重ねる
# 仕上げ: ffmpeg -i out.wav -af "volume=3.4dB,aresample=176400,alimiter=limit=0.78:attack=2:release=80:level=0,aresample=44100" final.wav で音量を上げ、音割れを防ぐ
# 使い方: python make_bgm.py out.wav   ※音はすべて計算で合成。録音素材は使っていない
import sys, wave, numpy as np
sr = 44100; n = int(20 * sr); r = np.random.default_rng(23)
def band(x, lo, hi):
    F = np.fft.rfft(x, axis=0); f = np.fft.rfftfreq(len(x), 1 / sr) + 1e-6
    g = 1 / np.sqrt(1 + (lo / f) ** 6) / np.sqrt(1 + (f / hi) ** 6)
    return np.fft.irfft(F * (g if x.ndim == 1 else g[:, None]), len(x), axis=0)
def nz(x): return x / np.abs(x).max()
def conv(a, b):
    m = len(a) + len(b); return np.fft.irfft(np.fft.rfft(a, m) * np.fft.rfft(b, m), m)

# ---- 人の手の拍手 ----
class Hands:  # 1人分。手の形（くぼませる・平手・指で打つ）と、タイミングや強さの癖を持つ
    def __init__(s):
        kind = r.choice(3, p=[.35, .40, .25])
        s.f = [r.uniform(620, 950), r.uniform(1000, 1600), r.uniform(1600, 2700)][kind]  # 手の空洞の響き
        s.bw = s.f * r.uniform(.22, .45); s.f2 = s.f * r.uniform(2.1, 2.9)
        s.slap = r.uniform(.6, 1.3) * (1.3 if kind == 2 else 1)  # 皮ふが当たる高い音の量
        s.late = r.normal(0, 1); s.gain = np.exp(r.normal(0, .35)); s.pan = r.uniform(-1, 1)
        s.echo = [(r.uniform(.004, .028), r.uniform(.12, .35)) for _ in range(4)]  # 前の席や床の近い反射
    def clap(s):
        m = int(.075 * sr); t = np.arange(m) / sr; src = np.zeros(m)
        at = 0.
        for k in range(r.integers(2, 5)):  # 指、手のひらが数ミリ秒の中でばらばらに当たる
            i = int(at * sr); L = int(.004 * sr)
            src[i:i + L] += r.standard_normal(L) * np.exp(-np.arange(L) / sr / r.uniform(.0004, .0011)) * r.uniform(.5, 1)
            at += r.uniform(.0006, .0026)
        f = s.f * r.uniform(.95, 1.05)
        body = conv(src, np.exp(-np.pi * s.bw * t) * np.sin(2 * np.pi * f * t))[:m]
        ring = conv(src, np.exp(-np.pi * s.bw * 2.2 * t) * np.sin(2 * np.pi * s.f2 * t))[:m]
        y = nz(body) + .6 * nz(ring) + 1.7 * s.slap * nz(src)
        out = np.zeros(m + int(.03 * sr)); out[:m] = y
        for d, g in s.echo: i = int(d * sr); out[i:i + m] += y * g
        return nz(out) * s.gain * r.uniform(.75, 1.1)

# ---- 足踏み ----
q = np.arange(int(.55 * sr)) / sr
def stomp():
    f = r.uniform(38, 58); w = r.uniform(90, 180)
    y = np.sin(2 * np.pi * (f * q + f * .05 * (1 - np.exp(-q * 25)))) * np.exp(-q / r.uniform(.13, .21))
    y += 1.6 * np.sin(2 * np.pi * w * q + r.uniform(0, 6)) * np.exp(-q / r.uniform(.05, .09))
    return y + 1.3 * nz(band(r.standard_normal(len(q)), 90, 1400)) * np.exp(-q * r.uniform(28, 50))
def quake(c=1.):  # 地面が沈む「ズン」と、後から来るゴゴゴという揺れ
    m = int(1.15 * c * sr); t = np.arange(m) / sr / c; u = np.arange(m) / sr
    y = np.sin(2 * np.pi * (36 * u + 3.2 * (1 - np.exp(-u * 18)))) * np.exp(-t / .30)
    y += .9 * np.sin(2 * np.pi * (74 * u + 1.5 * (1 - np.exp(-u * 30)))) * np.exp(-t / .19) + .9 * np.sin(2 * np.pi * 118 * u) * np.exp(-t / .12)
    shake = nz(band(r.standard_normal(m), 26, 120)) * (1 - np.exp(-t / .03)) * np.exp(-t / .36) * (1 + .5 * np.sin(2 * np.pi * 11 * t))
    return (nz(np.tanh(y * 1.8)) + .75 * shake) * np.minimum(1, u / .003) * np.clip((1.15 - t) / .2, 0, 1)

def put(b, at, x, gain, pan):
    i = (int(at * sr) + np.arange(len(x))) % n; p = (pan + 1) / 2
    b[i, 0] += x * gain * np.sqrt(1 - p); b[i, 1] += x * gain * np.sqrt(p)
def hall(x, dec, pre, lo, hi):  # 石の闘技場の響き（輪にして計算するのでループがつながる）
    L = int(4 * dec * sr); w = r.standard_normal((L, 2)) * np.exp(-np.arange(L) / (dec * sr))[:, None]
    w = band(w, lo, hi); w[:int(pre * sr)] = 0
    return nz(np.fft.irfft(np.fft.rfft(x, n, axis=0) * np.fft.rfft(w, n, axis=0), n, axis=0))
def stadium(times, bank, people, spread, jit):
    # 音の種類ごとに「誰がいつ鳴らすか」を並べて一度に畳み込む。遠い席ほど遅れて小さく届く
    F = np.zeros((n // 2 + 1, 2), complex); per = people // len(bank)
    for x in bank:
        e = np.zeros((n, 2))
        for at in times:
            d = r.beta(1.5, 2.2, per); p = r.uniform(0, 1, per); g = r.uniform(.5, 1, per) / (.35 + d)
            i = ((at + .006 + d * spread + r.normal(0, jit, per)) * sr).astype(int) % n
            np.add.at(e[:, 0], i, g * np.sqrt(1 - p)); np.add.at(e[:, 1], i, g * np.sqrt(p))
        F += np.fft.rfft(e, axis=0) * np.fft.rfft(x, n)[:, None]
    return nz(np.fft.irfft(F, n, axis=0))
# 加速（アッチェレランド）: 20秒ちょうどで28拍（ドン・ドン・パッを14回）進むよう、速さを一定の割合で上げていく
B0, B1, BEATS = 57., 120., 28
k = np.log(B1 / B0) / 20
total = B0 / 60 * (np.exp(k * 20) - 1) / k
def when(b): return np.log(1 + b * (total / BEATS) * k / (B0 / 60)) / k  # b拍目が鳴る時刻
cell = np.arange(BEATS // 2) * 2.
bars = when(cell); claps = when(cell + 1); feet = np.sort(np.concatenate([bars, when(cell + .5)]))
def tight(at): return np.interp(at, [0, 20], [1, .6])  # 速くなるほど余韻を短くして、1打ずつ聞こえるようにする
print('拍の速さ', round(60 / (when(1) - when(0))), '→', round(60 / (when(BEATS) - when(BEATS - 1))))

near, mid = np.zeros((n, 2)), np.zeros((n, 2))
A = [Hands() for _ in range(14)]; B = [Hands() for _ in range(80)]
for at in claps:
    for h in A: put(near, at + .012 * h.late + r.normal(0, .004), h.clap(), 1, h.pan * .85)  # 一人ひとり聞き分けられる近さ
    for h in B: put(mid, at + .010 + .014 * h.late + r.normal(0, .006), h.clap(), 1, h.pan)
far = band(stadium(claps, [Hands().clap() for _ in range(80)], 20000, .075, .012), 250, 7500)
C = nz(near) + .70 * nz(mid) + .62 * far
C = band(nz(C) + 0.18 * hall(nz(mid) + far, .60, .020, 300, 8000), 330, 20000)

ST = [stomp() for _ in range(48)]
def steps(people, jit, late):
    b = np.zeros((n, 2))
    for at in feet:
        for _ in range(people): put(b, at + late + r.normal(0, jit), ST[r.integers(48)], r.uniform(.4, 1), r.uniform(-1, 1))
    return b
F = nz(steps(60, .007, 0)) + 1.15 * band(stadium(feet, ST, 30000, .085, .012), 26, 3200)
Q = np.zeros((n, 2))
for at in feet: put(Q, at, quake(tight(at)), 1, 0)
F = nz(F); F = F + .50 * hall(F, .75, .020, 40, 3000) + .95 * nz(Q)
F = np.tanh(nz(F) * 2.4)            # 足踏みだけ圧力をかけ、拍手の歯切れはつぶさない
mix = F * .80 + nz(C) * 2.4
mix = nz(np.tanh(mix * .95)) * .80  # 圧縮後に音割れしない余裕
print('rms', np.sqrt((mix ** 2).mean()).round(3), 'peak', np.abs(mix).max().round(3))
with wave.open(sys.argv[1], 'wb') as f:
    f.setnchannels(2); f.setsampwidth(2); f.setframerate(sr); f.writeframes((mix * 32767).astype('<i2').tobytes())
