# 行司の掛け声「見合うて」「はっけよーい」「のこったぁっ！」を、録音も既製の音声も使わずに計算だけで作る
# 声帯の音（息と震え）を、口の形（共鳴）の移り変わりに通す。実在の行司の声はまねていない
# 使い方: uv run --offline --with numpy python gyoji.py
import numpy as np, wave
SR = 44100
V = {  # 口の形: 共鳴の高さ(Hz)。張り上げた声なので第1共鳴を高めにしてある
    "a": (820, 1280, 2550, 3350, 4100), "i": (330, 2200, 2900, 3500, 4300), "o": (520, 880, 2500, 3250, 4000),
    "e": (560, 1950, 2650, 3450, 4200), "u": (390, 1500, 2500, 3300, 4100),
    "m": (260, 1000, 2200, 3150, 4000), "n": (270, 1250, 2300, 3200, 4000), "k": (300, 1500, 2300, 3300, 4100), "t": (400, 1750, 2650, 3400, 4200)}
BW = np.array([85, 95, 130, 190, 260.])

# (長さ秒, 口の形の終点, 声の大きさ, 息の大きさ, 高さの終点Hz)
# 構え「見合うて」(みおーてっ): 立ち合いの前にかける声。低く静かに、最後を短く切る
MIOTE = [(.08, "m", .7, 0, 195), (.03, "i", .9, .02, 205), (.10, "i", 1., .03, 222), (.09, "o", 1.5, .03, 238), (.34, "o", 1.6, .04, 232), (.015, "t", .1, 0, 230), (.07, "t", 0, 0, 230),
         (.014, "t", 0, .8, 232), (.04, "e", 1.2, .05, 230), (.10, "e", 1.1, .06, 196), (.012, "e", 0, 0, 185), (.03, "e", 0, 0, 180)]
# 立合い「はっけよーい」: 「っ」で息を完全に止め、「よーい」で一気に開く
HAKKEYOI = [(.045, "a", 0, .55, 230), (.07, "a", 1.1, .04, 255), (.012, "k", 0, 0, 255), (.17, "k", 0, 0, 260),
            (.028, "e", 0, .75, 268), (.085, "e", 1., .04, 280), (.05, "i", .8, .03, 290), (.09, "o", 1.15, .03, 312), (.55, "o", 1.3, .05, 306), (.13, "u", .6, .03, 255), (.11, "u", 0, .03, 205)]
# 「のこったぁっ！」: 低く入り、「こっ」で詰まらせ、語尾は上げずに落として断ち切る
def nokotta(k=1.):                                # k: 長さの倍率（続けて言うときは詰める）
    return [(.08 * k, "n", 1.3, 0, 192), (.04, "o", 2.2, .02, 205), (.09 * k, "o", 2.4, .03, 224), (.018, "k", .1, 0, 225), (.05, "k", 0, 0, 240),
            (.024, "o", 0, 1.1, 262), (.09 * k, "o", 2.4, .03, 288), (.012, "t", 0, 0, 288), (.13 * k, "t", 0, 0, 290), (.014, "t", 0, 1.3, 290),
            (.04, "a", 1.4, .07, 292), (.16 * k, "a", 1.4, .07, 232), (.012, "a", 0, 0, 212), (.03, "a", 0, 0, 208)]

def smooth(x, ms):
    n = max(1, int(SR * ms / 1000)); w = np.hanning(n + 2)[1:-1]; w /= w.sum()
    return np.convolve(np.pad(x, (n, n), "edge"), w, "same")[n:-n]

def render(segs, first, pitch, growl, size, seed):
    rng = np.random.default_rng(seed)
    F, av, ah, f0 = [], [], [], []
    shape, p, a, h = np.array(V[first], float), segs[0][4], 0., 0.
    for d, v, voice, breath, hz in segs:
        n = int(SR * d); t = np.linspace(0, 1, n, endpoint=False); goal = np.array(V[v], float)
        glide = np.clip(t * d / min(d, .09), 0, 1); glide = glide * glide * (3 - 2 * glide)
        F.append(shape + (goal - shape) * glide[:, None]); f0.append(p + (hz - p) * t)
        if d > .1 and voice == 0 and a > 0: av.append(a * (1 - t) ** 1.5)      # 語尾の抜け
        else: av.append(np.full(n, voice, float))
        ah.append(np.full(n, breath, float)); shape, p, a = goal, hz, voice
    F = np.concatenate(F) * size; av = smooth(np.concatenate(av), 14); ah = smooth(np.concatenate(ah), 5); f0 = smooth(np.concatenate(f0), 45) * pitch
    n = len(f0); T = np.arange(n) / SR
    drift = smooth(rng.standard_normal(n), 30); drift /= abs(drift).max()
    f0 = f0 * (1 + .012 * drift + .013 * np.sin(2 * np.pi * 5.6 * T) * np.clip((T - .45) / .2, 0, 1))   # のばす所だけ、こぶしの震え
    ph = np.cumsum(f0) / SR; frac = ph % 1; idx = ph.astype(int)
    jit = rng.standard_normal(idx.max() + 2)
    # 張りつめた声帯: 開く時間が短く、急に閉じる
    op = .46; g = np.where(frac < op, np.sin(np.pi * frac / op * .5) ** 2 * (frac < op * .82) + np.where(frac >= op * .82, np.cos(np.clip((frac - op * .82) / (op * .18), 0, 1) * np.pi / 2) * np.sin(np.pi * .41) ** 2, 0), 0)
    src = np.diff(g, prepend=0) * 14
    src *= 1 + .06 * jit[idx] - growl * (idx % 2) * (.6 + .4 * drift)   # だみ声: 1つおきに弱く震える
    noise = rng.standard_normal(n)
    x = src * av + noise * (ah * .22 + av * .012 * (frac < op))
    # 共鳴器を直列に通す（10サンプルごとに口の形を更新）
    y = x
    for k in range(5):
        r = np.exp(-np.pi * BW[k] / SR); out = np.empty(n); y1 = y2 = 0.
        fr = F[::10, k]; c1s = 2 * r * np.cos(2 * np.pi * fr / SR); c2 = -r * r
        yl = y.tolist(); ol = [0.] * n; c1l = c1s.tolist()
        for i in range(n):
            c1 = c1l[i // 10]; v = (1 - c1 - c2) * yl[i] + c1 * y1 + c2 * y2; y2 = y1; y1 = v; ol[i] = v
        y = np.array(ol)
    y = np.diff(y, prepend=0) * 6 + y * .35       # 口から出るときの明るさ
    y = y / abs(y).max(); y = np.tanh(y * 2.1)    # 喉をしぼる張り
    return y

def hall(y, tail=1.1, wet=.055, seed=5):           # 国技館のような広い響き
    rng = np.random.default_rng(seed); n = int(SR * tail); ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * 5.2)
    ir = smooth(ir, .18); ir[:int(.018 * SR)] = 0; ir /= np.sqrt((ir ** 2).sum())
    N = len(y) + n; m = 1 << (N - 1).bit_length(); w = np.fft.irfft(np.fft.rfft(y, m) * np.fft.rfft(ir, m), m)[:N]
    return np.pad(y, (0, n)) + wet * w

def save(name, y):
    y = y / abs(y).max() * .92
    with wave.open(name, "wb") as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((y * 32767).astype("<i2").tobytes())
    print(name, round(len(y) / SR, 2), "s")

gap = lambda sec: np.zeros(int(SR * sec))
# 甲: 太いバリトン / 乙: さらに低く重い
for tag, pitch, growl, size, seed in (("A_baritone", .80, .18, .97, 1), ("B_heavy", .64, .28, .93, 2)):
    r = lambda segs, first, n, up=1: render(segs, first, pitch * up, growl, size, seed + n)
    miote, hakke, noko = r(MIOTE, "m", 0), r(HAKKEYOI, "a", 5), r(nokotta(), "n", 10)
    twice = np.concatenate([r(nokotta(.8), "n", 20, 1.04), gap(.05), r(nokotta(.8), "n", 30, 1.08)])
    save(f"{tag}_1_miote.wav", hall(miote * .8)); save(f"{tag}_2_hakkeyoi_nokotta.wav", hall(np.concatenate([hakke, gap(.06), noko])))
    save(f"{tag}_3_nokotta_nokotta.wav", hall(twice)); save(f"{tag}_4_hakkeyoi.wav", hall(hakke))
    save(f"{tag}_all.wav", hall(np.concatenate([miote * .75, gap(1.3), hakke, gap(.06), noko, gap(1.1), twice * .92, gap(1.2), hakke])))
