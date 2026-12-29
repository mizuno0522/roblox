"""えいけん5級 モンスターアイランド — Roblox 公開用のロゴ・アイコン・サムネイル・プロモ動画を生成する。

    /opt/homebrew/bin/python3.14 marketing/make_assets.py            # 画像 + 動画
    /opt/homebrew/bin/python3.14 marketing/make_assets.py --no-video

出力先: marketing/out/
モンスターやペットは絵文字の画像を使わず、すべてこのスクリプトで描いている（ライセンス上安全なオリジナル絵）。
"""

import math
import os
import random
import subprocess
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
W, H = 1920, 1080
FPS = 30

FONT_DIR = "/System/Library/Fonts"
FONT_FILES = {
    "title": "ヒラギノ角ゴシック W9.ttc",
    "bold": "ヒラギノ角ゴシック W8.ttc",
    "med": "ヒラギノ角ゴシック W6.ttc",
    "round": "ヒラギノ丸ゴ ProN W4.ttc",
    "latin": "Avenir Next.ttc",
}

INK = (45, 35, 75)
WHITE = (255, 255, 255)
PAL = [(255, 95, 95), (255, 160, 60), (255, 205, 45), (90, 200, 110), (70, 165, 255), (165, 110, 255), (255, 115, 185)]
GREEN = (80, 200, 110)
RED = (240, 90, 90)
BLUE = (70, 150, 255)
YELLOW = (255, 205, 60)
UI_BG = (255, 250, 238)
UI_INK = (50, 50, 70)
UI_SUB = (120, 120, 140)
UI_GRAY = (215, 215, 225)
CHOICE = (235, 243, 255)

_font_cache = {}


def font(kind, size):
    key = (kind, size)
    if key not in _font_cache:
        idx = 8 if kind == "latin" else 0
        _font_cache[key] = ImageFont.truetype(os.path.join(FONT_DIR, FONT_FILES[kind]), size, index=idx)
    return _font_cache[key]


def lerp(a, b, t):
    return a + (b - a) * t


def mix(c1, c2, t):
    return tuple(int(lerp(a, b, t)) for a, b in zip(c1, c2))


def clamp01(t):
    return max(0.0, min(1.0, t))


def ease_out_back(t):
    t = clamp01(t)
    c1 = 1.70158
    c3 = c1 + 1
    return 1 + c3 * (t - 1) ** 3 + c1 * (t - 1) ** 2


def ease_out_cubic(t):
    return 1 - (1 - clamp01(t)) ** 3


def ease_in_out(t):
    t = clamp01(t)
    return t * t * (3 - 2 * t)


def vgradient(w, h, top, bottom):
    g = Image.linear_gradient("L").resize((w, h))
    chans = [g.point(lambda v, a=top[i], b=bottom[i]: int(a + (b - a) * v / 255)) for i in range(3)]
    return Image.merge("RGB", chans)


def paste_center(dst, src, cx, cy):
    dst.alpha_composite(src, (int(cx - src.width / 2), int(cy - src.height / 2))) if dst.mode == "RGBA" else \
        dst.paste(src, (int(cx - src.width / 2), int(cy - src.height / 2)), src)


def scaled(img, s):
    if abs(s - 1) < 1e-3:
        return img
    w, h = max(1, int(img.width * s)), max(1, int(img.height * s))
    return img.resize((w, h), Image.LANCZOS)


def drop_shadow(img, radius=14, offset=(0, 10), alpha=110):
    a = img.getchannel("A").point(lambda v: v * alpha // 255)
    pad = radius * 3
    sh = Image.new("RGBA", (img.width + pad * 2, img.height + pad * 2), (0, 0, 0, 0))
    layer = Image.new("RGBA", img.size, (20, 20, 50, 255))
    layer.putalpha(a)
    sh.alpha_composite(layer, (pad + offset[0], pad + offset[1]))
    sh = sh.filter(ImageFilter.GaussianBlur(radius))
    sh.alpha_composite(img, (pad, pad))
    return sh


# ---------------------------------------------------------------------------
# ロゴ（1文字ずつ、ぷっくりグラデーション + 太いふちどり）
# ---------------------------------------------------------------------------
def letter_sprite(ch, size, color, tilt):
    f = font("title", size)
    so = max(4, int(size * 0.12))
    S = int(size * 1.9)
    c = S / 2
    outer = Image.new("L", (S, S), 0)
    ImageDraw.Draw(outer).text((c, c), ch, font=f, anchor="mm", fill=255, stroke_width=so, stroke_fill=255)
    inner = Image.new("L", (S, S), 0)
    ImageDraw.Draw(inner).text((c, c), ch, font=f, anchor="mm", fill=255)

    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ink = Image.new("RGBA", (S, S), INK + (255,))
    img.paste(ink, (0, int(so * 0.8)), outer)  # 下の厚み
    img.paste(ink, (0, 0), outer)
    top = mix(color, WHITE, 0.55)
    bottom = mix(color, (0, 0, 0), 0.15)
    bb = inner.getbbox() or (0, 0, S, S)
    grad = Image.new("RGB", (S, S), bottom)
    gh = max(1, bb[3] - bb[1])
    grad.paste(vgradient(S, gh, top, bottom), (0, bb[1]))
    img.paste(grad, (0, 0), inner)
    # つや
    gloss = Image.new("L", (S, S), 0)
    ImageDraw.Draw(gloss).rectangle((0, 0, S, bb[1] + gh * 0.42), fill=110)
    gloss = ImageChops.multiply(gloss, inner.filter(ImageFilter.MinFilter(max(3, (so // 2) | 1))))
    img.paste(Image.new("RGBA", (S, S), WHITE + (255,)), (0, 0), gloss)
    img = img.rotate(tilt, resample=Image.BICUBIC, expand=True)
    return img.crop(img.getbbox())


def logo_line(text, size, color_offset, tilts):
    sprites = [letter_sprite(ch, size, PAL[(i + color_offset) % len(PAL)], tilts[i % len(tilts)])
               for i, ch in enumerate(text)]
    gap = -int(size * 0.10)
    w = sum(s.width for s in sprites) + gap * (len(sprites) - 1)
    h = max(s.height for s in sprites)
    line = Image.new("RGBA", (w, h + 10), (0, 0, 0, 0))
    x = 0
    for i, s in enumerate(sprites):
        y = (h - s.height) // 2 + (6 if i % 2 else 0)
        line.alpha_composite(s, (x, max(0, y)))
        x += s.width + gap
    return line


def make_logo():
    l1 = logo_line("えいけん5級", 150, 0, [-5, 4, -3, 5, -4, 3])
    l2 = logo_line("モンスターアイランド", 165, 3, [4, -4, 3, -5, 4, -3, 5, -4, 3, -4])
    # 「5級」のうしろの星マーク
    w = max(l1.width, l2.width) + 40
    h = l1.height + l2.height - 20
    logo = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    logo.alpha_composite(l1, ((w - l1.width) // 2, 0))
    logo.alpha_composite(l2, ((w - l2.width) // 2, l1.height - 20))
    return logo


# ---------------------------------------------------------------------------
# オリジナルのモンスター・ペット
# ---------------------------------------------------------------------------
def bezier(p0, p1, p2, n=24):
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0],
             (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1]) for t in (i / n for i in range(n + 1))]


class Painter:
    """単位座標(0..1)で描いて、ふちどり・かげ・つやを自動でつける"""

    def __init__(self, size):
        self.S = size
        self.img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        self.ow = max(3, int(size * 0.028))

    def P(self, pts):
        return [(x * self.S, y * self.S) for x, y in pts]

    def B(self, box):
        return [v * self.S for v in box]

    def shape(self, draw_fn, color, shade=True, gloss=True, alpha=255):
        S = self.S
        mask = Image.new("L", (S, S), 0)
        draw_fn(ImageDraw.Draw(mask))
        outline = mask.filter(ImageFilter.MaxFilter(self.ow * 2 + 1))
        self.img.paste(Image.new("RGBA", (S, S), INK + (255,)), (0, 0), outline)
        bb = mask.getbbox()
        if not bb:
            return mask
        fill = Image.new("RGBA", (S, S), color + (alpha,))
        if shade:
            gh = bb[3] - bb[1]
            g = Image.new("RGB", (S, S), mix(color, (0, 0, 0), 0.22))
            g.paste(vgradient(S, gh, mix(color, WHITE, 0.15), mix(color, (0, 0, 0), 0.22)), (0, bb[1]))
            fill = g.convert("RGBA")
            fill.putalpha(alpha)
        self.img.paste(fill, (0, 0), mask)
        if gloss:
            gl = Image.new("L", (S, S), 0)
            bw, bh = bb[2] - bb[0], bb[3] - bb[1]
            ImageDraw.Draw(gl).ellipse((bb[0] + bw * 0.16, bb[1] + bh * 0.08, bb[0] + bw * 0.46, bb[1] + bh * 0.30), fill=120)
            gl = ImageChops.multiply(gl.filter(ImageFilter.GaussianBlur(S * 0.01)), mask)
            self.img.paste(Image.new("RGBA", (S, S), WHITE + (255,)), (0, 0), gl)
        return mask

    def draw(self):
        return ImageDraw.Draw(self.img)

    def face(self, cx, cy, spread=0.14, eye=0.085, mood="happy", fang=False):
        d = self.draw()
        S = self.S
        lw = max(2, int(S * 0.018))
        for sx in (-1, 1):
            ex = cx + sx * spread
            if mood == "dizzy":
                r = eye * 0.8
                for k in range(3):
                    rr = r * (1 - k * 0.3)
                    d.arc(self.B((ex - rr, cy - rr, ex + rr, cy + rr)), 30 + k * 120, 330 + k * 120, fill=INK, width=lw)
            elif mood == "hit":
                d.line(self.P([(ex - eye * 0.7, cy - eye * 0.6), (ex + eye * 0.5 * sx, cy), (ex - eye * 0.7, cy + eye * 0.6)])
                       if sx < 0 else
                       self.P([(ex + eye * 0.7, cy - eye * 0.6), (ex - eye * 0.5, cy), (ex + eye * 0.7, cy + eye * 0.6)]),
                       fill=INK, width=lw, joint="curve")
            else:
                d.ellipse(self.B((ex - eye, cy - eye * 1.15, ex + eye, cy + eye * 1.15)), fill=WHITE, outline=INK, width=lw)
                pr = eye * 0.62
                px, py = ex + eye * 0.12, cy + eye * 0.18
                d.ellipse(self.B((px - pr, py - pr, px + pr, py + pr)), fill=INK)
                gr = eye * 0.26
                d.ellipse(self.B((px - pr * 0.45 - gr, py - pr * 0.5 - gr, px - pr * 0.45 + gr, py - pr * 0.5 + gr)), fill=WHITE)
        # ほっぺ
        blush = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        bd = ImageDraw.Draw(blush)
        for sx in (-1, 1):
            bx = cx + sx * (spread + eye * 1.1)
            bd.ellipse(self.B((bx - eye * 0.7, cy + eye * 1.1, bx + eye * 0.7, cy + eye * 1.6)), fill=(255, 120, 150, 120))
        self.img.alpha_composite(blush)
        # くち
        my = cy + eye * 1.55
        mw = spread * 0.55
        if mood == "dizzy":
            d.ellipse(self.B((cx - mw * 0.5, my - mw * 0.3, cx + mw * 0.5, my + mw * 0.6)), fill=INK)
        elif mood == "hit":
            d.line(self.P([(cx - mw * 0.7, my + 0.01), (cx - mw * 0.25, my - 0.01), (cx + mw * 0.25, my + 0.01), (cx + mw * 0.7, my - 0.01)]),
                   fill=INK, width=lw)
        else:
            d.chord(self.B((cx - mw, my - mw * 0.9, cx + mw, my + mw * 0.9)), 0, 180, fill=(140, 40, 60), outline=INK, width=lw)
            if fang:
                d.polygon(self.P([(cx - mw * 0.55, my), (cx - mw * 0.25, my), (cx - mw * 0.4, my + mw * 0.45)]), fill=WHITE)


def draw_monster(kind, size, mood="happy"):
    p = Painter(size * 2)
    if kind == "slime":
        def body(d):
            pts = bezier((0.10, 0.78), (0.11, 0.22), (0.50, 0.15)) + bezier((0.50, 0.15), (0.89, 0.22), (0.90, 0.78))
            pts = pts[:24] + [(0.47, 0.13), (0.52, 0.06), (0.56, 0.14)] + pts[26:]
            d.polygon(p.P(pts), fill=255)
            d.ellipse(p.B((0.10, 0.50, 0.90, 0.94)), fill=255)
        p.shape(body, (110, 215, 110))
        p.face(0.5, 0.63, mood=mood)
    elif kind == "golem":
        def arms(d):
            d.rounded_rectangle(p.B((0.04, 0.50, 0.24, 0.80)), radius=p.S * 0.06, fill=255)
            d.rounded_rectangle(p.B((0.76, 0.50, 0.96, 0.80)), radius=p.S * 0.06, fill=255)
        p.shape(arms, (130, 125, 120), gloss=False)

        def body(d):
            d.rounded_rectangle(p.B((0.16, 0.20, 0.84, 0.92)), radius=p.S * 0.13, fill=255)
        p.shape(body, (160, 155, 150))

        def moss(d):
            d.rounded_rectangle(p.B((0.22, 0.17, 0.78, 0.30)), radius=p.S * 0.06, fill=255)
        p.shape(moss, (110, 190, 90), gloss=False)
        d = p.draw()
        lw = max(2, int(p.S * 0.012))
        d.line(p.P([(0.25, 0.80), (0.31, 0.74), (0.29, 0.68)]), fill=INK, width=lw)
        d.line(p.P([(0.74, 0.42), (0.69, 0.47), (0.72, 0.52)]), fill=INK, width=lw)
        p.face(0.5, 0.52, mood=mood)
    elif kind == "dragon":
        def wings(d):
            d.polygon(p.P([(0.24, 0.50), (0.02, 0.26), (0.08, 0.62)]), fill=255)
            d.polygon(p.P([(0.76, 0.50), (0.98, 0.26), (0.92, 0.62)]), fill=255)
        p.shape(wings, (170, 110, 230), gloss=False)

        def horns(d):
            d.polygon(p.P([(0.30, 0.36), (0.25, 0.12), (0.42, 0.31)]), fill=255)
            d.polygon(p.P([(0.70, 0.36), (0.75, 0.12), (0.58, 0.31)]), fill=255)
        p.shape(horns, (255, 215, 90), gloss=False)

        def body(d):
            d.ellipse(p.B((0.17, 0.28, 0.83, 0.94)), fill=255)
        p.shape(body, (245, 110, 90))

        def belly(d):
            d.ellipse(p.B((0.33, 0.66, 0.67, 0.92)), fill=255)
        p.shape(belly, (255, 205, 160), gloss=False, shade=False)
        p.face(0.5, 0.54, mood=mood, fang=True)
    elif kind == "robot":
        def ant(d):
            d.rectangle(p.B((0.48, 0.10, 0.52, 0.28)), fill=255)
            d.rounded_rectangle(p.B((0.08, 0.46, 0.18, 0.66)), radius=p.S * 0.03, fill=255)
            d.rounded_rectangle(p.B((0.82, 0.46, 0.92, 0.66)), radius=p.S * 0.03, fill=255)
        p.shape(ant, (150, 150, 170), gloss=False)

        def ball(d):
            d.ellipse(p.B((0.43, 0.04, 0.57, 0.18)), fill=255)
        p.shape(ball, (255, 90, 90))

        def head(d):
            d.rounded_rectangle(p.B((0.16, 0.26, 0.84, 0.90)), radius=p.S * 0.14, fill=255)
        p.shape(head, (120, 175, 235))

        def grill(d):
            d.rounded_rectangle(p.B((0.36, 0.72, 0.64, 0.82)), radius=p.S * 0.03, fill=255)
        p.face(0.5, 0.52, mood=mood)
    elif kind == "king":
        def cape(d):
            d.polygon(p.P([(0.30, 0.40), (0.70, 0.40), (0.95, 0.95), (0.05, 0.95)]), fill=255)
        p.shape(cape, (220, 60, 80), gloss=False)

        def body(d):
            d.ellipse(p.B((0.16, 0.30, 0.84, 0.94)), fill=255)
        p.shape(body, (160, 110, 235))

        def crown(d):
            d.polygon(p.P([(0.28, 0.36), (0.26, 0.10), (0.38, 0.22), (0.50, 0.04), (0.62, 0.22), (0.74, 0.10), (0.72, 0.36)]), fill=255)
        p.shape(crown, (255, 200, 50))
        d = p.draw()
        for gx, col in ((0.38, (90, 200, 255)), (0.50, (255, 90, 120)), (0.62, (110, 220, 120))):
            d.ellipse(p.B((gx - 0.03, 0.26, gx + 0.03, 0.32)), fill=col, outline=INK, width=max(2, int(p.S * 0.008)))
        p.face(0.5, 0.58, mood=mood)
    elif kind == "ghost":
        def body(d):
            pts = [(0.18, 0.60)]
            for i in range(0, 181, 10):
                a = math.radians(180 + i)
                pts.append((0.5 + 0.32 * math.cos(a), 0.46 + 0.34 * math.sin(a)))
            pts.append((0.82, 0.88))
            for k in range(4):
                x0 = 0.82 - k * 0.16
                pts += bezier((x0, 0.88), (x0 - 0.04, 0.98), (x0 - 0.08, 0.88), 6)[1:]
                pts += bezier((x0 - 0.08, 0.88), (x0 - 0.12, 0.80), (x0 - 0.16, 0.88), 6)[1:]
            d.polygon(p.P(pts), fill=255)
            d.ellipse(p.B((0.06, 0.52, 0.24, 0.66)), fill=255)
            d.ellipse(p.B((0.76, 0.52, 0.94, 0.66)), fill=255)
        p.shape(body, (230, 222, 255))
        p.face(0.5, 0.50, mood=mood)
    elif kind == "chick":
        def body(d):
            d.ellipse(p.B((0.16, 0.22, 0.84, 0.92)), fill=255)
        p.shape(body, (255, 215, 70))

        def tuft(d):
            d.ellipse(p.B((0.44, 0.12, 0.56, 0.28)), fill=255)
        p.shape(tuft, (255, 200, 60), gloss=False)
        p.face(0.5, 0.52, spread=0.13, eye=0.07, mood=mood)

        def beak(d):
            d.polygon(p.P([(0.44, 0.60), (0.56, 0.60), (0.50, 0.70)]), fill=255)
        p.shape(beak, (255, 140, 50), gloss=False, shade=False)
    elif kind == "dog":
        def ears(d):
            d.ellipse(p.B((0.08, 0.22, 0.32, 0.62)), fill=255)
            d.ellipse(p.B((0.68, 0.22, 0.92, 0.62)), fill=255)
        p.shape(ears, (140, 90, 60), gloss=False)

        def body(d):
            d.ellipse(p.B((0.18, 0.22, 0.82, 0.90)), fill=255)
        p.shape(body, (215, 160, 105))

        def muzzle(d):
            d.ellipse(p.B((0.36, 0.58, 0.64, 0.80)), fill=255)
        p.shape(muzzle, (250, 230, 200), gloss=False, shade=False)
        p.face(0.5, 0.48, spread=0.14, eye=0.07, mood=mood)
        d = p.draw()
        d.ellipse(p.B((0.46, 0.58, 0.54, 0.64)), fill=INK)
    elif kind == "cat":
        def ears(d):
            d.polygon(p.P([(0.20, 0.40), (0.22, 0.10), (0.44, 0.28)]), fill=255)
            d.polygon(p.P([(0.80, 0.40), (0.78, 0.10), (0.56, 0.28)]), fill=255)
        p.shape(ears, (245, 170, 90), gloss=False)

        def body(d):
            d.ellipse(p.B((0.16, 0.22, 0.84, 0.90)), fill=255)
        p.shape(body, (250, 185, 105))
        p.face(0.5, 0.52, spread=0.15, eye=0.07, mood=mood)
        d = p.draw()
        lw = max(2, int(p.S * 0.01))
        for sx in (-1, 1):
            for dy in (-0.02, 0.03):
                d.line(p.P([(0.5 + sx * 0.18, 0.66 + dy), (0.5 + sx * 0.36, 0.64 + dy * 1.6)]), fill=INK, width=lw)
    img = p.img.resize((size, size), Image.LANCZOS)
    return img


_mcache = {}


def monster(kind, size, mood="happy"):
    key = (kind, size, mood)
    if key not in _mcache:
        _mcache[key] = draw_monster(kind, size, mood)
    return _mcache[key]


MONSTERS = [  # (kind, 名前, モード)
    ("slime", "ことばスライム", "たんご"),
    ("golem", "ぶんぽうゴーレム", "ぶんぽう"),
    ("dragon", "おしゃべりドラゴン", "かいわ"),
    ("robot", "パズルロボ", "ならべかえ"),
    ("ghost", "にがてゴースト", "にがて ふくしゅう"),
    ("king", "えいけんキング", "もぎテスト"),
]


# ---------------------------------------------------------------------------
# 背景（南の島）
# ---------------------------------------------------------------------------
def make_background(w=W, h=H, seed=5, horizon=0.66):
    rnd = random.Random(seed)
    img = vgradient(w, h, (80, 180, 255), (200, 240, 255)).convert("RGBA")
    # 太陽の光線
    cx, cy = w * 0.5, h * 0.40
    rays = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rays)
    n = 28
    R = max(w, h) * 1.2
    for i in range(n):
        if i % 2:
            continue
        a0 = 2 * math.pi * i / n
        a1 = 2 * math.pi * (i + 1) / n
        rd.polygon([(cx, cy), (cx + R * math.cos(a0), cy + R * math.sin(a0)), (cx + R * math.cos(a1), cy + R * math.sin(a1))],
                   fill=(255, 255, 255, 38))
    img.alpha_composite(rays)
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for r, a in ((h * 0.42, 40), (h * 0.28, 60), (h * 0.16, 90)):
        gd.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 250, 200, a))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(h * 0.05)))
    # くも
    clouds = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cd = ImageDraw.Draw(clouds)
    for _ in range(7):
        x = rnd.uniform(0, w)
        y = rnd.uniform(h * 0.05, h * 0.40)
        s = rnd.uniform(0.6, 1.3) * h * 0.06
        for k in range(5):
            ox = (k - 2) * s * 0.9
            r = s * (1.3 if k == 2 else 0.95 if k in (1, 3) else 0.7)
            cd.ellipse((x + ox - r, y - r * 0.7, x + ox + r, y + r * 0.7), fill=(255, 255, 255, 230))
    img.alpha_composite(clouds.filter(ImageFilter.GaussianBlur(2)))
    # 海
    sea_y = int(h * horizon)
    sea = vgradient(w, h - sea_y, (60, 190, 235), (25, 120, 205)).convert("RGBA")
    sd = ImageDraw.Draw(sea)
    for _ in range(60):
        x = rnd.uniform(0, w)
        y = rnd.uniform(5, h - sea_y)
        l = rnd.uniform(20, 70) * (0.5 + y / (h - sea_y))
        sd.line((x, y, x + l, y), fill=(255, 255, 255, 110), width=max(2, int(h * 0.003)))
    img.alpha_composite(sea, (0, sea_y))
    # 島
    island = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    idr = ImageDraw.Draw(island)
    iw, ih = w * 0.78, h * 0.26
    icx, icy = w * 0.5, h * 0.86
    idr.ellipse((icx - iw / 2, icy - ih / 2, icx + iw / 2, icy + ih / 2), fill=(235, 205, 140, 255))
    idr.ellipse((icx - iw / 2 + 10, icy - ih / 2, icx + iw / 2 - 10, icy + ih / 2 - 14), fill=(250, 228, 165, 255))
    gw, gh = iw * 0.86, ih * 0.62
    idr.ellipse((icx - gw / 2, icy - ih / 2 - 4, icx + gw / 2, icy - ih / 2 + gh), fill=(100, 195, 90, 255))
    idr.ellipse((icx - gw / 2 + 12, icy - ih / 2, icx + gw / 2 - 12, icy - ih / 2 + gh - 18), fill=(125, 215, 100, 255))
    # ヤシの木
    for px, flip in ((icx - iw * 0.40, 1), (icx + iw * 0.40, -1)):
        base_y = icy - ih * 0.18
        top = (px + flip * w * 0.03, base_y - h * 0.30)
        trunk = bezier((px, base_y), (px - flip * w * 0.02, base_y - h * 0.15), top, 16)
        for i in range(len(trunk) - 1):
            wdt = int(lerp(h * 0.028, h * 0.016, i / len(trunk)))
            idr.line([trunk[i], trunk[i + 1]], fill=(150, 100, 60, 255), width=wdt)
        for k in range(6):
            a = math.radians(-160 + k * 28)
            L = h * 0.13
            tip = (top[0] + math.cos(a) * L, top[1] + math.sin(a) * L * 0.7 + L * 0.25)
            mid = (top[0] + math.cos(a) * L * 0.5, top[1] + math.sin(a) * L * 0.5 - L * 0.08)
            leaf = bezier(top, mid, tip, 10)
            idr.line(leaf, fill=(60, 160, 70, 255), width=int(h * 0.03), joint="curve")
            idr.line(leaf, fill=(90, 195, 90, 255), width=int(h * 0.014), joint="curve")
    img.alpha_composite(island)
    return img.convert("RGB")


# ---------------------------------------------------------------------------
# UI 部品
# ---------------------------------------------------------------------------
def text(d, xy, s, size, fill=UI_INK, kind="bold", anchor="la", stroke=0, stroke_fill=WHITE, spacing=6):
    d.text(xy, s, font=font(kind, size), fill=fill, anchor=anchor, stroke_width=stroke, stroke_fill=stroke_fill, spacing=spacing)


def fit_size(s, kind, size, max_w):
    while size > 10 and font(kind, size).getbbox(s)[2] > max_w:
        size -= 2
    return size


def rounded_shadow(img, box, radius, blur=18, alpha=90, offset=10):
    x0, y0, x1, y1 = [int(v) for v in box]
    pad = blur * 3
    sh = Image.new("RGBA", (x1 - x0 + pad * 2, y1 - y0 + pad * 2), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((pad, pad, pad + x1 - x0, pad + y1 - y0), radius=radius, fill=(20, 20, 60, alpha))
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    img.alpha_composite(sh, (x0 - pad, y0 - pad + offset))


def coin_icon(d, cx, cy, r):
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 200, 40), outline=(200, 140, 0), width=max(2, int(r * 0.18)))
    d.ellipse((cx - r * 0.55, cy - r * 0.55, cx + r * 0.55, cy + r * 0.55), outline=(255, 240, 160), width=max(2, int(r * 0.14)))


def pill(img, cx, cy, s, size, bg, fg=WHITE, padx=36, pady=18, kind="bold", shadow=True):
    f = font(kind, size)
    bb = f.getbbox(s)
    w = bb[2] - bb[0] + padx * 2
    h = size + pady * 2
    box = (cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2)
    if shadow:
        rounded_shadow(img, box, h / 2, blur=10, alpha=80, offset=6)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle(box, radius=h / 2, fill=bg, outline=WHITE, width=4)
    d.text((cx, cy), s, font=f, fill=fg, anchor="mm")
    return box


def confetti(img, t, seed, n=90, area=None):
    rnd = random.Random(seed)
    x0, y0, x1, y1 = area or (0, 0, img.width, img.height)
    d = ImageDraw.Draw(img)
    for _ in range(n):
        x = rnd.uniform(x0, x1)
        speed = rnd.uniform(250, 520)
        delay = rnd.uniform(0, 0.6)
        tt = max(0.0, t - delay)
        if tt <= 0:
            continue
        y = y0 - 30 + speed * tt
        if y > y1 + 30:
            continue
        x += math.sin(tt * rnd.uniform(2, 5) + rnd.uniform(0, 6)) * 30
        sw, sh_ = rnd.uniform(10, 20), rnd.uniform(6, 12)
        a = tt * rnd.uniform(3, 8) + rnd.uniform(0, 6)
        col = PAL[rnd.randrange(len(PAL))]
        pts = [(x + math.cos(a + k * math.pi / 2 + (0.5 if k % 2 else 0)) * (sw if k % 2 == 0 else sh_),
                y + math.sin(a + k * math.pi / 2 + (0.5 if k % 2 else 0)) * (sw if k % 2 == 0 else sh_)) for k in range(4)]
        d.polygon(pts, fill=col)


# ---------------------------------------------------------------------------
# バトル画面のモック（ゲーム内UIと同じ配色・レイアウト）
# ---------------------------------------------------------------------------
QUESTIONS = [
    dict(sub="(     ) に入るものを えらぼう", prompt="My sister (     ) tennis every Sunday.",
         choices=["play", "plays", "playing", "to play"], ans=1,
         hint="My sister は1人。毎週のことなので plays。"),
    dict(sub="この英語の いみは どれかな？", prompt="dog",
         choices=["ねこ", "いぬ", "鳥", "馬"], ans=1, hint="dog  ＝  いぬ"),
    dict(sub="会話の (     ) に入るものを えらぼう", prompt="A: How are you?\nB: (          )",
         choices=["It's sunny.", "I'm fine, thank you.", "Yes, I am.", "I'm ten years old."], ans=1,
         hint="How are you?（元気？）には I'm fine. と答える。"),
]


def draw_battle(img, x, y, s, st):
    """st: dict(q, picked, feedback, hp, maxhp, mood, shake, combo, coins, appear, victory_t, damage_t)"""
    pw, ph = 960 * s, 640 * s
    rounded_shadow(img, (x, y, x + pw, y + ph), 24 * s, blur=int(24 * s), alpha=110, offset=int(14 * s))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((x, y, x + pw, y + ph), radius=24 * s, fill=UI_BG, outline=(255, 200, 120), width=int(4 * s))

    def X(v):
        return x + v * s

    def Y(v):
        return y + v * s

    q = QUESTIONS[st["q"]]
    text(d, (X(28), Y(16)), f"もんだい {st['q'] + 1} / 20", int(24 * s), UI_SUB)
    d.rounded_rectangle((X(790), Y(12), X(940), Y(58)), radius=14 * s, fill=UI_SUB)
    text(d, (X(865), Y(35)), "にげる", int(22 * s), WHITE, anchor="mm")

    # モンスター
    mood = st.get("mood", "happy")
    ms = st.get("mscale", 1.0)
    msize = int(140 * s)
    m = monster("king", msize, mood)
    if ms != 1.0:
        m = scaled(m, ms)
    sx = st.get("shake", 0) * s
    img.alpha_composite(m, (int(X(105) - m.width / 2 + sx), int(Y(118) - m.height / 2)))
    d = ImageDraw.Draw(img)
    text(d, (X(190), Y(64)), "えいけんキング が あらわれた！", int(28 * s), UI_INK, kind="title")
    # HP
    d.rounded_rectangle((X(190), Y(106), X(650), Y(136)), radius=12 * s, fill=UI_GRAY)
    ratio = clamp01(st["hp"] / st["maxhp"])
    if ratio > 0.01:
        col = GREEN if ratio > 0.5 else (YELLOW if ratio > 0.2 else RED)
        d.rounded_rectangle((X(190), Y(106), X(190 + 460 * ratio), Y(136)), radius=12 * s, fill=col)
    text(d, (X(420), Y(121)), f"HP {max(0, round(st['hp']))} / {st['maxhp']}", int(20 * s), WHITE, anchor="mm", stroke=int(2 * s), stroke_fill=(90, 90, 110))
    if st.get("combo", 0) >= 2:
        text(d, (X(810), Y(108)), f"{st['combo']} コンボ！", int(40 * s), (255, 120, 30), kind="title", anchor="mm", stroke=int(3 * s))
    coin_icon(d, X(720), Y(161), 11 * s)
    text(d, (X(738), Y(161)), f"+{st.get('coins', 0)}", int(24 * s), (210, 150, 0), anchor="lm")

    # 問題
    text(d, (X(40), Y(198)), q["sub"], int(24 * s), UI_SUB)
    d.rounded_rectangle((X(28), Y(230), X(932), Y(346)), radius=18 * s, fill=WHITE, outline=UI_GRAY, width=int(2 * s))
    psize = fit_size(q["prompt"].split("\n")[0], "title", int(44 * s), 780 * s)
    text(d, (X(46), Y(288)), q["prompt"], psize, UI_INK, kind="title", anchor="lm" if "\n" not in q["prompt"] else "lm",
         spacing=int(8 * s))
    d.rounded_rectangle((X(826), Y(256), X(890), Y(320)), radius=14 * s, fill=(110, 190, 160))
    # スピーカー
    cx, cy = X(858), Y(288)
    d.polygon([(cx - 14 * s, cy - 7 * s), (cx - 6 * s, cy - 7 * s), (cx + 4 * s, cy - 15 * s), (cx + 4 * s, cy + 15 * s),
               (cx - 6 * s, cy + 7 * s), (cx - 14 * s, cy + 7 * s)], fill=WHITE)
    d.arc((cx - 2 * s, cy - 12 * s, cx + 16 * s, cy + 12 * s), -60, 60, fill=WHITE, width=int(3 * s))

    # 選択肢
    picked = st.get("picked")
    for i, c in enumerate(q["choices"]):
        col, row = i % 2, i // 2
        bx, by = X(28 + col * 460), Y(362 + row * 116)
        bw, bh = 444 * s, 104 * s
        fill, fg, outline = CHOICE, UI_INK, (170, 200, 250)
        hl = st.get("hover") == i and picked is None
        if picked is not None and i == q["ans"]:
            fill, fg, outline = GREEN, WHITE, (40, 150, 70)
        if hl:
            outline = (255, 160, 40)
        d.rounded_rectangle((bx, by, bx + bw, by + bh), radius=14 * s, fill=fill, outline=outline, width=int((6 if hl else 3) * s))
        cs = fit_size(c, "title", int(38 * s), bw - 40 * s)
        text(d, (bx + bw / 2, by + bh / 2), c, cs, fg, kind="title", anchor="mm")

    # 正解のフィードバック
    if st.get("feedback"):
        fx0, fy0, fx1, fy1 = X(28), Y(356), X(932), Y(626)
        d.rounded_rectangle((fx0, fy0, fx1, fy1), radius=20 * s, fill=WHITE, outline=GREEN, width=int(5 * s))
        r = 24 * s
        mx, my = X(58), Y(42 + 356)
        d.ellipse((mx - r, my - r, mx + r, my + r), outline=RED, width=int(7 * s))
        text(d, (X(96), Y(42 + 356)), "せいかい！", int(48 * s), GREEN, kind="title", anchor="lm")
        text(d, (X(24 + 28), Y(100 + 356)), "こたえ： " + q["choices"][q["ans"]], int(34 * s), UI_INK, anchor="lm")
        text(d, (X(24 + 28), Y(150 + 356)), "ヒント： " + q["hint"], int(26 * s), UI_SUB, anchor="lm")
        d.rounded_rectangle((X(628), Y(556), X(908), Y(614)), radius=14 * s, fill=BLUE)
        text(d, (X(768), Y(585)), "つぎへ ▶", int(28 * s), WHITE, anchor="mm")

    # ダメージ表示
    dt = st.get("damage_t")
    if dt is not None and 0 <= dt < 0.9:
        a = int(255 * (1 - clamp01((dt - 0.4) / 0.5)))
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        label = "クリティカル! -10" if st.get("combo", 0) >= 3 else "-10"
        ld.text((X(190), Y(170) - dt * 50 * s), label, font=font("title", int(40 * s)), anchor="lm",
                fill=(255, 90, 40, a), stroke_width=int(4 * s), stroke_fill=(255, 255, 255, a))
        img.alpha_composite(layer)

    vt = st.get("victory_t")
    if vt is not None and vt >= 0:
        k = ease_out_back(vt / 0.5)
        banner = Image.new("RGBA", (int(700 * s), int(150 * s)), (0, 0, 0, 0))
        bd = ImageDraw.Draw(banner)
        bd.rounded_rectangle((0, 0, banner.width - 1, banner.height - 1), radius=40 * s, fill=(255, 245, 200), outline=YELLOW, width=int(8 * s))
        bd.text((banner.width / 2, banner.height / 2), "しょうり！", font=font("title", int(84 * s)), anchor="mm",
                fill=GREEN, stroke_width=int(5 * s), stroke_fill=WHITE)
        banner = scaled(banner, max(0.05, k))
        img.alpha_composite(banner, (int(X(480) - banner.width / 2), int(Y(300) - banner.height / 2)))
        confetti(img, vt, seed=7, n=110, area=(int(x), int(y), int(x + pw), int(y + ph)))


def battle_state(t):
    """バトルデモのタイムライン（t=0..8 秒）"""
    picks = [2.0, 4.3, 6.4]
    appears = [0.0, 3.2, 5.4]
    qi = 0
    for i, a in enumerate(appears):
        if t >= a:
            qi = i
    st = dict(q=qi, hp=30, maxhp=30, combo=0, coins=0, mood="happy")
    hits = sum(1 for p in picks if t >= p)
    hp = 30
    for p in picks:
        if t >= p:
            hp -= 10 * ease_out_cubic((t - p) / 0.4)
    st["hp"] = hp
    st["combo"] = hits
    st["coins"] = hits * 10
    pk = picks[qi]
    if t >= pk:
        st["picked"] = QUESTIONS[qi]["ans"]
        st["damage_t"] = t - pk
        if t - pk < 0.35:
            st["shake"] = math.sin((t - pk) * 70) * 10
            st["mood"] = "hit"
        if t >= pk + 0.45:
            st["feedback"] = qi < 2
    elif t >= pk - 0.7:
        st["hover"] = QUESTIONS[qi]["ans"]
    st["mscale"] = ease_out_back(t / 0.6) if t < 0.6 else 1.0 + 0.03 * math.sin(t * 4)
    if t >= 6.4 + 0.35:
        st["mood"] = "dizzy"
    if t >= 6.8:
        st["victory_t"] = t - 6.8
    return st


# ---------------------------------------------------------------------------
# 画面（シーン）
# ---------------------------------------------------------------------------
class Assets:
    def __init__(self):
        print("building base assets...")
        self.bg = make_background()
        self.bg_rgba = self.bg.convert("RGBA")
        self.bg_soft = self.bg.filter(ImageFilter.GaussianBlur(10)).convert("RGBA")
        veil = Image.new("RGBA", (W, H), (255, 255, 255, 60))
        self.bg_soft.alpha_composite(veil)
        self.logo = make_logo()
        self.logo_shadow = drop_shadow(self.logo, radius=16, offset=(0, 14), alpha=120)


def monsters_row(img, t, cy, size, spacing, start=0.0, hop=True):
    n = len(MONSTERS)
    for i, (kind, _, _) in enumerate(MONSTERS):
        cx = W / 2 + (i - (n - 1) / 2) * spacing
        local = t - start - i * 0.12
        if local < 0:
            continue
        k = ease_out_back(local / 0.55)
        bob = math.sin(t * 3.2 + i) * size * 0.04 if hop else 0
        m = monster(kind, size)
        m = scaled(m, max(0.05, k))
        # かげ
        sh = Image.new("RGBA", (int(size * 0.8), int(size * 0.18)), (0, 0, 0, 0))
        ImageDraw.Draw(sh).ellipse((0, 0, sh.width - 1, sh.height - 1), fill=(30, 60, 30, 70))
        img.alpha_composite(sh, (int(cx - sh.width / 2), int(cy + size * 0.40)))
        img.alpha_composite(m, (int(cx - m.width / 2), int(cy - m.height / 2 + bob - (1 - min(1, k)) * 80)))


def scene_intro(A, t):
    img = A.bg_rgba.copy()
    monsters_row(img, t, H * 0.80, 190, 250, start=0.1)
    if t >= 0.5:
        k = ease_out_back((t - 0.5) / 0.7)
        lg = scaled(A.logo_shadow, 0.82 * max(0.05, k))
        img.alpha_composite(lg, (int(W / 2 - lg.width / 2), int(H * 0.33 - lg.height / 2)))
    if t >= 1.4:
        a = clamp01((t - 1.4) / 0.4)
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        pill(layer, W / 2, H * 0.60, "英語の問題に せいかいして モンスターを たおそう！", 46, (255, 140, 60))
        layer.putalpha(layer.getchannel("A").point(lambda v: int(v * a)))
        img.alpha_composite(layer)
    return img


def scene_battle(A, t):
    img = A.bg_soft.copy()
    d = ImageDraw.Draw(img)
    # 左のキャッチコピー
    cap_a = clamp01(t / 0.5)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    lines = [("せいかいで", 92, INK), ("こうげき！", 108, (255, 110, 40))]
    yy = 330
    for s_, size, col in lines:
        ld.text((330, yy), s_, font=font("title", size), anchor="mm", fill=col + (255,), stroke_width=10, stroke_fill=WHITE + (255,))
        yy += size + 40
    ld.text((330, yy + 30), "7わり せいかいで\nモンスターを たおせる", font=font("bold", 44), anchor="ma", align="center",
            fill=UI_INK + (255,), stroke_width=6, stroke_fill=WHITE + (255,), spacing=14)
    layer.putalpha(layer.getchannel("A").point(lambda v: int(v * cap_a)))
    img.alpha_composite(layer)
    draw_battle(img, 650, 150, 1.25, battle_state(t))
    return img


PETS = [("chick", "ひよこ", 100), ("dog", "いぬ", 300), ("cat", "ねこ", 300)]
BADGES = [("👣", "はじめの いっぽ", PAL[3]), ("5", "5れんぞく", PAL[1]), ("10", "10れんぞく", PAL[0]),
          ("100", "パーフェクト", PAL[4]), ("★", "キングを たおせ", PAL[2]), ("50", "50問 せいかい", PAL[5])]


def medal(size, label, color):
    S = size * 2
    img = Image.new("RGBA", (S, int(S * 1.25)), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # リボン
    d.polygon([(S * 0.30, 0), (S * 0.46, 0), (S * 0.56, S * 0.40), (S * 0.40, S * 0.40)], fill=(70, 150, 255), outline=INK)
    d.polygon([(S * 0.54, 0), (S * 0.70, 0), (S * 0.60, S * 0.40), (S * 0.44, S * 0.40)], fill=(255, 90, 110), outline=INK)
    cy = S * 0.72
    r = S * 0.44
    d.ellipse((S / 2 - r - 6, cy - r - 6, S / 2 + r + 6, cy + r + 6), fill=INK)
    d.ellipse((S / 2 - r, cy - r, S / 2 + r, cy + r), fill=(255, 205, 60))
    r2 = r * 0.78
    d.ellipse((S / 2 - r2, cy - r2, S / 2 + r2, cy + r2), fill=color)
    lab = "★" if label == "👣" else label
    size_txt = int(r2 * (1.1 if len(lab) == 1 else 0.85 if len(lab) == 2 else 0.62))
    d.text((S / 2, cy), lab, font=font("title", size_txt), anchor="mm", fill=WHITE, stroke_width=6, stroke_fill=INK)
    return img.resize((size, int(size * 1.25)), Image.LANCZOS)


_medals = {}


def scene_features(A, t):
    img = A.bg_soft.copy()
    d = ImageDraw.Draw(img)
    text(d, (W / 2, 120), "あつめて そだてて やる気アップ！", 84, INK, kind="title", anchor="mm", stroke=10)
    # 左：ペット
    cards = [(110, 230, 930, 960), (990, 230, 1810, 960)]
    for (x0, y0, x1, y1), title in zip(cards, ["コインで ペットを ゲット", "バッジ 13しゅるい ＆ ランク"]):
        rounded_shadow(img, (x0, y0, x1, y1), 36, blur=20, alpha=90)
        d = ImageDraw.Draw(img)
        d.rounded_rectangle((x0, y0, x1, y1), radius=36, fill=(255, 252, 244), outline=(255, 200, 120), width=6)
        text(d, ((x0 + x1) / 2, y0 + 70), title, 54, UI_INK, kind="title", anchor="mm")
    for i, (kind, name, price) in enumerate(PETS):
        local = t - 0.3 - i * 0.25
        if local < 0:
            continue
        k = ease_out_back(local / 0.5)
        cx = 250 + i * 270
        m = scaled(monster(kind, 230), max(0.05, k))
        img.alpha_composite(m, (int(cx - m.width / 2), int(560 - m.height / 2 + math.sin(t * 3 + i) * 8)))
        d = ImageDraw.Draw(img)
        if k > 0.6:
            text(d, (cx, 720), name, 46, UI_INK, anchor="mm")
            coin_icon(d, cx - 52, 790, 20)
            text(d, (cx - 24, 790), str(price), 42, (200, 140, 0), anchor="lm")
    d = ImageDraw.Draw(img)
    if t > 1.2:
        text(d, (520, 880), "ほかにも パンダ・ユニコーン・ドラゴン…", 36, UI_SUB, anchor="mm")
    # 右：バッジ
    for i, (lab, name, col) in enumerate(BADGES):
        local = t - 0.8 - i * 0.15
        if local < 0:
            continue
        k = ease_out_back(local / 0.45)
        key = (lab, col)
        if key not in _medals:
            _medals[key] = medal(150, lab, col)
        md = scaled(_medals[key], max(0.05, k))
        cx = 1170 + (i % 3) * 230
        cy = 450 + (i // 3) * 250
        img.alpha_composite(md, (int(cx - md.width / 2), int(cy - md.height / 2)))
        d = ImageDraw.Draw(img)
        if k > 0.6:
            text(d, (cx, cy + 110), name, 28, UI_INK, anchor="mm")
    # ランクアップのお知らせ
    if t > 2.7:
        confetti(img, t - 2.7, seed=11, n=60, area=(990, 230, 1810, 960))
    if t > 2.6:
        k = ease_out_back((t - 2.6) / 0.5)
        toast = Image.new("RGBA", (720, 130), (0, 0, 0, 0))
        td = ImageDraw.Draw(toast)
        td.rounded_rectangle((0, 0, 719, 129), radius=26, fill=(220, 240, 255), outline=YELLOW, width=6)
        md = medal(80, "★", PAL[4])
        toast.alpha_composite(md, (24, 15))
        td.text((130, 38), "ランクアップ！", font=font("title", 44), fill=UI_INK, anchor="lm")
        td.text((130, 92), "「チャレンジャー」に なった！", font=font("bold", 32), fill=UI_SUB, anchor="lm")
        toast = scaled(toast, max(0.05, k))
        img.alpha_composite(toast, (int(1400 - toast.width / 2), int(860 - toast.height / 2)))
    return img


def scene_outro(A, t):
    img = A.bg_rgba.copy()
    monsters_row(img, t + 2, H * 0.82, 170, 240, start=0, hop=True)
    k = ease_out_back(t / 0.7)
    lg = scaled(A.logo_shadow, 0.78 * max(0.05, k))
    img.alpha_composite(lg, (int(W / 2 - lg.width / 2), int(H * 0.30 - lg.height / 2)))
    if t > 0.6:
        a = clamp01((t - 0.6) / 0.4)
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        ld.text((W / 2, H * 0.56), "英検5級の べんきょうが ゲームになる！", font=font("title", 62), anchor="mm",
                fill=INK + (255,), stroke_width=10, stroke_fill=WHITE + (255,))
        layer.putalpha(layer.getchannel("A").point(lambda v: int(v * a)))
        img.alpha_composite(layer)
    if t > 1.1:
        pulse = 1 + 0.04 * math.sin((t - 1.1) * 6)
        layer = Image.new("RGBA", (900, 200), (0, 0, 0, 0))
        pill(layer, 450, 100, "Roblox で あそぼう！", 58, (80, 200, 110), padx=60, pady=26)
        layer = scaled(layer, pulse * ease_out_back((t - 1.1) / 0.5))
        img.alpha_composite(layer, (int(W / 2 - layer.width / 2), int(H * 0.67 - layer.height / 2)))
    return img


# ---------------------------------------------------------------------------
# 出力
# ---------------------------------------------------------------------------
def make_icon(A):
    S = 512
    bg = make_background(S * 2, S * 2, seed=9, horizon=0.72).convert("RGBA")
    m = monster("slime", 620)
    bg.alpha_composite(m, (S - 310, 300))
    d = ImageDraw.Draw(bg)
    # 「5級」バッジ
    cx, cy, r = 790, 230, 170
    d.ellipse((cx - r - 10, cy - r - 10, cx + r + 10, cy + r + 10), fill=INK)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 120, 60))
    d.ellipse((cx - r * 0.84, cy - r * 0.84, cx + r * 0.84, cy + r * 0.84), outline=(255, 220, 120), width=10)
    d.text((cx, cy - 12), "5級", font=font("title", 150), anchor="mm", fill=WHITE, stroke_width=10, stroke_fill=INK)
    d.text((cx, cy + 105), "英検", font=font("title", 56), anchor="mm", fill=WHITE, stroke_width=6, stroke_fill=INK)
    return bg.resize((S, S), Image.LANCZOS).convert("RGB")


def thumb_keyart(A):
    img = A.bg_rgba.copy()
    monsters_row(img, 10, H * 0.80, 200, 255, start=0, hop=False)
    lg = scaled(A.logo_shadow, 0.86)
    img.alpha_composite(lg, (int(W / 2 - lg.width / 2), int(H * 0.30 - lg.height / 2)))
    pill(img, W / 2, H * 0.585, "英語の問題に せいかいして モンスターを たおそう！", 48, (255, 140, 60))
    # 左上ステッカー
    d = ImageDraw.Draw(img)
    cx, cy, r = 190, 170, 130
    d.ellipse((cx - r - 8, cy - r - 8, cx + r + 8, cy + r + 8), fill=INK)
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 90, 110))
    d.text((cx, cy - 30), "英検5級", font=font("title", 52), anchor="mm", fill=WHITE)
    d.text((cx, cy + 36), "たいさく", font=font("title", 52), anchor="mm", fill=(255, 240, 140))
    return img.convert("RGB")


def thumb_battle(A):
    img = scene_battle(A, 7.35)
    return img.convert("RGB")


def thumb_features(A):
    return scene_features(A, 5.0).convert("RGB")


def video_frames(A):
    scenes = [(scene_intro, 3.2), (scene_battle, 8.4), (scene_features, 5.2), (scene_outro, 4.0)]
    xfade = 0.4
    starts = []
    acc = 0.0
    for _, dur in scenes:
        starts.append(acc)
        acc += dur - xfade
    total = acc + xfade
    nframes = int(total * FPS)
    print(f"video: {nframes} frames ({total:.1f}s)")
    for f in range(nframes):
        t = f / FPS
        active = [(fn, t - st, dur) for (fn, dur), st in zip(scenes, starts) if st <= t < st + dur]
        if len(active) == 1:
            fn, lt, _ = active[0]
            frame = fn(A, lt)
        else:
            (f1, t1, d1), (f2, t2, _) = active[0], active[-1]
            a = ease_in_out((t1 - (d1 - xfade)) / xfade)
            frame = Image.blend(f1(A, t1).convert("RGB"), f2(A, t2).convert("RGB"), a)
        if f % 60 == 0:
            print(f"  frame {f}/{nframes}")
        yield frame.convert("RGB")


def make_video(A, path):
    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
           "-i", "-", "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p", "-movflags", "+faststart", path]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    for frame in video_frames(A):
        proc.stdin.write(frame.tobytes())
    proc.stdin.close()
    if proc.wait() != 0:
        sys.exit("ffmpeg failed")


def main():
    os.makedirs(OUT, exist_ok=True)
    A = Assets()
    A.logo.save(os.path.join(OUT, "logo_transparent.png"))
    make_icon(A).save(os.path.join(OUT, "icon_512.png"))
    thumb_keyart(A).save(os.path.join(OUT, "thumbnail_1_keyart.png"))
    thumb_battle(A).save(os.path.join(OUT, "thumbnail_2_battle.png"))
    thumb_features(A).save(os.path.join(OUT, "thumbnail_3_features.png"))
    # モンスター一覧（説明ページ用）
    sheet = Image.new("RGBA", (6 * 260, 300), (0, 0, 0, 0))
    for i, (kind, _, _) in enumerate(MONSTERS):
        sheet.alpha_composite(monster(kind, 240), (i * 260 + 10, 30))
    sheet.save(os.path.join(OUT, "monsters.png"))
    print("images done")
    if "--no-video" not in sys.argv:
        make_video(A, os.path.join(OUT, "promo_1080p.mp4"))
        print("video done")


if __name__ == "__main__":
    main()
