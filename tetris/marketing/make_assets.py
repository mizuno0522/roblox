"""Roblox 公開用のロゴ・アイコン・サムネイル・プロモ動画を生成する。

    python3 marketing/make_assets.py          # 画像 + 動画
    python3 marketing/make_assets.py --no-video

出力先: marketing/out/
タイトル文字は TITLE_LINES を書き換えれば差し替え可能（ピクセルフォントにある文字のみ）。
"""

import math
import os
import random
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

TITLE_LINES = ["BLOCK", "DROP"]
TAGLINE = "STACK.  CLEAR.  LEVEL UP!"

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
FONT_PATH = "/System/Library/Fonts/Avenir Next.ttc"
SYMBOL_FONT_PATH = "/Library/Fonts/Arial Unicode.ttf"  # Avenir に矢印グリフが無いため
FONT_HEAVY = 8
FONT_BOLD = 0

# TetrisClient.lua と同じ配色
COLORS = {
    0: (30, 30, 40),
    1: (45, 206, 214),  # I
    2: (241, 211, 46),  # O
    3: (170, 86, 219),  # T
    4: (97, 206, 112),  # S
    5: (224, 86, 86),  # Z
    6: (76, 120, 219),  # J
    7: (230, 150, 60),  # L
}
LOGO_CYCLE = [5, 7, 2, 4, 1, 6, 3]

# (row, col) offsets
PIECES = {
    "I": (1, [(0, 0), (0, 1), (0, 2), (0, 3)]),
    "Iv": (1, [(0, 0), (1, 0), (2, 0), (3, 0)]),
    "O": (2, [(0, 0), (0, 1), (1, 0), (1, 1)]),
    "T": (3, [(0, 1), (1, 0), (1, 1), (1, 2)]),
    "S": (4, [(0, 1), (0, 2), (1, 0), (1, 1)]),
    "Z": (5, [(0, 0), (0, 1), (1, 1), (1, 2)]),
    "J": (6, [(0, 0), (1, 0), (1, 1), (1, 2)]),
    "L": (7, [(0, 2), (1, 0), (1, 1), (1, 2)]),
}

ROWS, COLS = 20, 10


def font(size, face=FONT_HEAVY):
    return ImageFont.truetype(FONT_PATH, size, index=face)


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


def ease_in_cubic(t):
    return clamp01(t) ** 3


# ---------------------------------------------------------------- sprites

_cell_cache = {}


def cell_sprite(color, size, alpha=255):
    """ベベル付きブロック1マス（RGBA）。"""
    key = (color, size, alpha)
    if key in _cell_cache:
        return _cell_cache[key]
    ss = 4
    s = size * ss
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = int(s * 0.16)
    light = mix(color, (255, 255, 255), 0.5)
    dark = mix(color, (0, 0, 0), 0.45)
    inset = int(s * 0.04)
    d.rounded_rectangle((inset, inset, s - 1 - inset, s - 1 - inset), r, fill=dark)
    d.rounded_rectangle((inset, inset, s - 1 - inset - s * 0.07, s - 1 - inset - s * 0.07), r, fill=light)
    b = int(s * 0.14)
    d.rounded_rectangle((b, b, s - 1 - b, s - 1 - b), int(r * 0.6), fill=color)
    gloss = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gloss)
    gd.rounded_rectangle((b + s * 0.05, b + s * 0.05, s - 1 - b - s * 0.05, b + s * 0.28), int(r * 0.5),
                         fill=(255, 255, 255, 70))
    im.alpha_composite(gloss)
    im = im.resize((size, size), Image.LANCZOS)
    if alpha < 255:
        a = im.getchannel("A").point(lambda v: v * alpha // 255)
        im.putalpha(a)
    _cell_cache[key] = im
    return im


def paste_cell(img, color, x, y, size, alpha=255):
    img.alpha_composite(cell_sprite(color, size, alpha), (int(x), int(y)))


def shadow_layer(size, boxes, radius, blur, alpha=150, offset=(0, 0)):
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for x0, y0, x1, y1 in boxes:
        d.rounded_rectangle((x0 + offset[0], y0 + offset[1], x1 + offset[0], y1 + offset[1]), radius,
                            fill=(0, 0, 0, alpha))
    return layer.filter(ImageFilter.GaussianBlur(blur))


def glow_text(img, xy, text, fnt, fill, glow=(0, 0, 0), glow_alpha=200, blur=10, anchor="mm", stroke=0):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.text(xy, text, font=fnt, fill=glow + (glow_alpha,), anchor=anchor, stroke_width=stroke + 6,
           stroke_fill=glow + (glow_alpha,))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(blur)))
    d = ImageDraw.Draw(img)
    d.text(xy, text, font=fnt, fill=fill, anchor=anchor, stroke_width=stroke, stroke_fill=(15, 12, 30))


# ---------------------------------------------------------------- background

def make_background(w, h, seed=3):
    top = (34, 22, 70)
    bottom = (8, 8, 20)
    bg = Image.new("RGBA", (w, h))
    px = bg.load()
    cx, cy = w * 0.5, h * 0.42
    maxd = math.hypot(w, h) * 0.6
    for y in range(h):
        base = mix(top, bottom, y / h)
        for x in range(0, w):
            dd = math.hypot(x - cx, y - cy) / maxd
            v = clamp01(1 - dd)
            px[x, y] = mix(base, (70, 40, 130), v * 0.45) + (255,)
    # 薄いグリッド
    grid = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grid)
    step = max(24, w // 40)
    for x in range(0, w, step):
        gd.line((x, 0, x, h), fill=(255, 255, 255, 10))
    for y in range(0, h, step):
        gd.line((0, y, w, y), fill=(255, 255, 255, 10))
    bg.alpha_composite(grid)
    return bg


class Floaters:
    """背景をゆっくり落ちる半透明ブロック。"""

    def __init__(self, w, h, n, seed=7, cell=(26, 46)):
        rnd = random.Random(seed)
        self.w, self.h = w, h
        self.items = []
        names = [k for k in PIECES if k != "Iv"]
        for _ in range(n):
            name = rnd.choice(names)
            size = rnd.randint(*cell)
            self.items.append({
                "piece": name,
                "x": rnd.uniform(-50, w),
                "y": rnd.uniform(-h, h),
                "size": size,
                "speed": size * rnd.uniform(0.03, 0.07),
                "alpha": rnd.randint(28, 60),
            })

    def draw(self, img, frame):
        for it in self.items:
            color_id, cells = PIECES[it["piece"]]
            span = self.h + it["size"] * 6
            y = (it["y"] + frame * it["speed"]) % span - it["size"] * 3
            for r, c in cells:
                paste_cell(img, COLORS[color_id], it["x"] + c * it["size"], y + r * it["size"], it["size"],
                           it["alpha"])


# ---------------------------------------------------------------- logo

_letter_cache = {}


def letter_sprite(ch, size, color, tilt):
    """ベベル風グラデ + 太い縁取りの1文字（RGBA）。"""
    key = (ch, size, color, tilt)
    if key in _letter_cache:
        return _letter_cache[key]
    fnt = font(size)
    stroke = max(2, int(size * 0.085))
    pad = stroke * 3
    l, t, r, b = fnt.getbbox(ch, anchor="ls")
    w, h = r - l + pad * 2, b - t + pad * 2
    origin = (pad - l, pad - t)
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).text(origin, ch, font=fnt, fill=255, anchor="ls")
    outline = Image.new("L", (w, h), 0)
    ImageDraw.Draw(outline).text(origin, ch, font=fnt, fill=255, anchor="ls", stroke_width=stroke)
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    im.paste((22, 14, 44, 255), (0, 0), outline)
    # 縦グラデーション（上が明るく下が暗い）
    grad = Image.new("RGBA", (w, h))
    gd = ImageDraw.Draw(grad)
    light = mix(color, (255, 255, 255), 0.55)
    dark = mix(color, (0, 0, 0), 0.25)
    for y in range(h):
        k = (y - pad) / max(1, h - 2 * pad)
        c = mix(light, color, clamp01(k / 0.45)) if k < 0.45 else mix(color, dark, clamp01((k - 0.45) / 0.55))
        gd.line((0, y, w, y), fill=c + (255,))
    im.paste(grad, (0, 0), mask)
    # 上部のツヤ
    gloss = Image.new("L", (w, h), 0)
    ImageDraw.Draw(gloss).rectangle((0, 0, w, pad + (h - 2 * pad) * 0.32), fill=60)
    gloss = Image.composite(gloss, Image.new("L", (w, h), 0), mask.filter(ImageFilter.MinFilter(5)))
    im.paste((255, 255, 255, 255), (0, 0), gloss)
    if tilt:
        im = im.rotate(tilt, resample=Image.BICUBIC, expand=True)
    _letter_cache[key] = im
    return im


def logo_layout(size, lines=TITLE_LINES):
    """[(ch, x, y_baseline, color, index)] とバウンディングサイズ（中央原点）を返す。"""
    fnt = font(size)
    track = size * 0.03
    line_h = size * 0.92
    out = []
    li = 0
    widths = []
    for line in lines:
        widths.append(sum(fnt.getlength(ch) + track for ch in line) - track)
    total_h = line_h * len(lines)
    for row_i, line in enumerate(lines):
        x = -widths[row_i] / 2
        y = -total_h / 2 + line_h * (row_i + 1) - size * 0.12
        for ch in line:
            if ch != " ":
                color = COLORS[LOGO_CYCLE[li % len(LOGO_CYCLE)]]
                tilt = (-4, 3, -2, 4, -3, 2, -4)[li % 7]
                out.append((ch, x + fnt.getlength(ch) / 2, y, color, li, tilt))
                li += 1
            x += fnt.getlength(ch) + track
    return out, max(widths), total_h


def draw_logo(img, cx, cy, size, lines=TITLE_LINES, t=None, shadow=True):
    """size はフォントサイズ。t(秒)を渡すと1文字ずつ上から落ちてくるイントロ演出。"""
    letters, lw, lh = logo_layout(size, lines)
    placed = []
    for ch, x, y, color, li, tilt in letters:
        dy = 0
        if t is not None:
            p = (t - li * 0.11) / 0.5
            if p <= 0:
                continue
            dy = -(1 - ease_out_back(p)) * size * 4
        spr = letter_sprite(ch, size, color, tilt)
        # 文字の中心をグリフ中心に合わせる
        px = cx + x - spr.width / 2
        py = cy + y + dy - size * 0.36 - spr.height / 2
        placed.append((spr, int(px), int(py)))
    if shadow and placed:
        sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
        off = int(size * 0.08)
        for spr, px, py in placed:
            a = spr.getchannel("A")
            sh.paste((0, 0, 0, 200), (px + off // 2, py + off), a)
        img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(size * 0.07)))
    for spr, px, py in placed:
        img.alpha_composite(spr, (px, py))
    return (cx - lw / 2, cy - lh / 2, cx + lw / 2, cy + lh / 2)


# ---------------------------------------------------------------- board

def draw_board(img, x0, y0, cs, grid, active=None, ghost=None, flash_rows=(), flash_on=False, glow=True):
    w, h = COLS * cs, ROWS * cs
    pad = int(cs * 0.35)
    frame_box = (x0 - pad, y0 - pad, x0 + w + pad, y0 + h + pad)
    img.alpha_composite(shadow_layer(img.size, [frame_box], pad, cs * 0.8, 200, (0, cs * 0.3)))
    if glow:
        g = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ImageDraw.Draw(g).rounded_rectangle(frame_box, pad, outline=(150, 110, 255, 160), width=int(cs * 0.18))
        img.alpha_composite(g.filter(ImageFilter.GaussianBlur(cs * 0.35)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle(frame_box, pad, fill=(10, 10, 14, 255), outline=(120, 100, 200, 255), width=max(2, cs // 12))
    for r in range(ROWS):
        for c in range(COLS):
            x, y = x0 + c * cs, y0 + r * cs
            d.rounded_rectangle((x + cs * 0.06, y + cs * 0.06, x + cs * 0.94, y + cs * 0.94), cs * 0.12,
                                fill=COLORS[0])
    if ghost:
        color, cells = ghost
        for r, c in cells:
            if r >= 0:
                x, y = x0 + c * cs, y0 + r * cs
                d.rounded_rectangle((x + cs * 0.1, y + cs * 0.1, x + cs * 0.9, y + cs * 0.9), cs * 0.14,
                                    outline=color, width=max(2, cs // 14))
    for r in range(ROWS):
        for c in range(COLS):
            v = grid[r][c]
            if v:
                color = COLORS[v]
                if r in flash_rows:
                    color = (255, 255, 255) if flash_on else mix(color, (255, 255, 255), 0.6)
                paste_cell(img, color, x0 + c * cs, y0 + r * cs, cs)
    if active:
        color, cells = active
        for r, c in cells:
            if r >= 0:
                paste_cell(img, color, x0 + c * cs, y0 + r * cs, cs)


def draw_panel(img, x, y, w, h, title, value=None, cs=None, next_piece=None):
    d = ImageDraw.Draw(img)
    img.alpha_composite(shadow_layer(img.size, [(x, y, x + w, y + h)], 18, 14, 160, (0, 8)))
    d.rounded_rectangle((x, y, x + w, y + h), 18, fill=(16, 14, 30, 235), outline=(90, 75, 160, 255), width=3)
    d.text((x + w / 2, y + 30), title, font=font(26, FONT_BOLD), fill=(160, 150, 200), anchor="mm")
    if value is not None:
        d.text((x + w / 2, y + h / 2 + 18), value, font=font(52), fill=(255, 255, 255), anchor="mm")
    if next_piece:
        color_id, cells = PIECES[next_piece]
        mr = max(r for r, _ in cells) + 1
        mc = max(c for _, c in cells) + 1
        px = x + w / 2 - mc * cs / 2
        py = y + 30 + (h - 30) / 2 - mr * cs / 2
        for r, c in cells:
            paste_cell(img, COLORS[color_id], px + c * cs, py + r * cs, cs)


def empty_grid():
    return [[0] * COLS for _ in range(ROWS)]


def prefilled_grid(seed=11, gap_col=9, full_rows=4, extra=None):
    rnd = random.Random(seed)
    g = empty_grid()
    for r in range(ROWS - full_rows, ROWS):
        for c in range(COLS):
            if c != gap_col:
                g[r][c] = rnd.randint(1, 7)
    for r, c, v in extra or []:
        g[r][c] = v
    return g


# ---------------------------------------------------------------- gameplay simulation

def fits(grid, cells, dr, dc):
    for r, c in cells:
        rr, cc = r + dr, c + dc
        if cc < 0 or cc >= COLS or rr >= ROWS:
            return False
        if rr >= 0 and grid[rr][cc]:
            return False
    return True


def landing_row(grid, cells, dr, dc):
    while fits(grid, cells, dr + 1, dc):
        dr += 1
    return dr


LINE_SCORE = {1: 100, 2: 300, 3: 500, 4: 800}


def simulate(script, grid, score, lines):
    """台本どおりにピースを落とし、フレームごとの状態リストを返す。"""
    frames = []
    level = lines // 10 + 1
    events = []  # (frame_index, kind, payload)

    def snap(active=None, ghost=None, flash_rows=(), flash_on=False, nxt=None, shake=0):
        frames.append({
            "grid": [row[:] for row in grid],
            "active": active,
            "ghost": ghost,
            "flash_rows": flash_rows,
            "flash_on": flash_on,
            "score": score,
            "lines": lines,
            "level": level,
            "next": nxt,
            "shake": shake,
        })

    for i, (name, target, mode) in enumerate(script):
        nxt = script[i + 1][0] if i + 1 < len(script) else "T"
        if nxt == "Iv":
            nxt = "I"
        color_id, cells = PIECES[name]
        color = COLORS[color_id]
        row, col = -2, 3
        k = 0
        # 落下しながら目標列へ横移動
        while True:
            if k % 3 == 0 and col != target:
                step = 1 if target > col else -1
                if fits(grid, cells, row, col + step):
                    col += step
            fall_every = 3 if mode == "fall" else 99
            if mode == "hard" and col == target and k > 10:
                break
            if k % fall_every == fall_every - 1:
                if fits(grid, cells, row + 1, col):
                    row += 1
                elif col == target:
                    break
            land = landing_row(grid, cells, row, col)
            snap(active=(color, [(r + row, c + col) for r, c in cells]),
                 ghost=(color, [(r + land, c + col) for r, c in cells]), nxt=nxt)
            k += 1
        land = landing_row(grid, cells, row, col)
        if mode == "hard":
            events.append((len(frames), "harddrop", (col, row, land, color, cells)))
        for r, c in cells:
            grid[r + land][c + col] = color_id
        score += 2 * (land - row) if mode == "hard" else 10
        for s in range(6):
            snap(nxt=nxt, shake=(6 - s) * 2 if mode == "hard" else 0)
        full = [r for r in range(ROWS) if all(grid[r])]
        if full:
            events.append((len(frames), "clear", (full, [[grid[r][c] for c in range(COLS)] for r in full])))
            for f in range(16):
                snap(flash_rows=full, flash_on=(f // 2) % 2 == 0, nxt=nxt)
            for r in full:
                del grid[r]
                grid.insert(0, [0] * COLS)
            score += LINE_SCORE[len(full)] * level
            old_level = level
            lines += len(full)
            level = lines // 10 + 1
            if level > old_level:
                events.append((len(frames), "levelup", level))
            snap(nxt=nxt)
        for _ in range(4):
            snap(nxt=nxt)
    return frames, events


# ---------------------------------------------------------------- static assets

def make_icon():
    s = 512
    img = make_background(s, s)
    Floaters(s, s, 10, seed=4, cell=(18, 28)).draw(img, 0)
    # 下部のスタックと落ちてくる I ピース
    cs = 40
    bx = (s - COLS * cs) // 2 + 6
    rnd = random.Random(5)
    stack_top = s - cs * 3 - 22
    for r in range(3):
        for c in range(COLS):
            if c == 8 or (r == 0 and c in (0, 1, 5)):
                continue
            paste_cell(img, COLORS[rnd.randint(1, 7)], bx + c * cs - 6, stack_top + r * cs, cs)
    for r in range(4):
        paste_cell(img, COLORS[1], bx + 8 * cs - 6, stack_top - cs * 4.6 + r * cs + 60, cs, 255 if r else 200)
    draw_logo(img, s / 2, 165, 128)
    d = ImageDraw.Draw(img)
    v = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(v).rectangle((0, 0, s - 1, s - 1), outline=(150, 110, 255, 120), width=8)
    img.alpha_composite(v.filter(ImageFilter.GaussianBlur(4)))
    del d
    return img.convert("RGB")


def thumb_keyart(bg):
    img = bg.copy()
    Floaters(1920, 1080, 26, seed=9).draw(img, 120)
    grid = prefilled_grid(extra=[(15, 0, 6), (15, 1, 6), (15, 2, 2), (15, 3, 2), (14, 2, 2), (14, 3, 2),
                                 (15, 5, 4), (15, 6, 4), (14, 6, 4), (14, 7, 4), (15, 7, 3), (15, 8, 3)])
    cs = 46
    bx, by = 260, 80
    color = COLORS[1]
    active = [(r, 9) for r in range(7, 11)]
    ghost = [(r, 9) for r in range(16, 20)]
    # ハードドロップの残像
    trail = Image.new("RGBA", img.size, (0, 0, 0, 0))
    td = ImageDraw.Draw(trail)
    for i in range(12):
        a = int(110 * (1 - i / 12))
        td.rectangle((bx + 9 * cs + 6, by + (11 + i * 0.5) * cs, bx + 10 * cs - 6, by + (11.5 + i * 0.5) * cs),
                     fill=color + (a,))
    draw_board(img, bx, by, cs, grid, active=(color, active), ghost=(color, ghost))
    img.alpha_composite(trail.filter(ImageFilter.GaussianBlur(6)))
    draw_logo(img, 1270, 400, 230)
    glow_text(img, (1270, 690), TAGLINE, font(56), (255, 255, 255), glow=(120, 60, 255), glow_alpha=180, blur=14)
    glow_text(img, (1270, 800), "PLAY NOW", font(44, FONT_BOLD), (241, 211, 46), glow=(0, 0, 0), blur=8)
    return img.convert("RGB")


def particles(img, cx_list, cy, cs, seed, t, n=60):
    rnd = random.Random(seed)
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for _ in range(n):
        x = rnd.choice(cx_list)
        y = cy + rnd.uniform(-cs * 2, cs * 2)
        ang = rnd.uniform(0, math.tau)
        sp = rnd.uniform(4, 22) * cs / 46
        px = x + math.cos(ang) * sp * t * 30
        py = y + math.sin(ang) * sp * t * 30 + 300 * t * t
        size = rnd.uniform(6, 16) * (1 - t * 0.7) * cs / 46
        color = COLORS[rnd.randint(1, 7)]
        a = int(255 * clamp01(1 - t))
        d.rectangle((px - size / 2, py - size / 2, px + size / 2, py + size / 2), fill=mix(color, (255, 255, 255), 0.3) + (a,))
    img.alpha_composite(layer)


def thumb_combo(bg):
    img = bg.copy()
    Floaters(1920, 1080, 26, seed=21).draw(img, 300)
    grid = prefilled_grid(seed=13, gap_col=99, extra=[(15, 0, 6), (15, 1, 6), (14, 0, 6), (15, 2, 3),
                                                      (15, 3, 3), (15, 4, 3), (14, 3, 3), (15, 8, 7), (15, 9, 7)])
    cs = 46
    bx, by = 735, 80
    flash = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(flash).rectangle((bx - 200, by + 16 * cs - 10, bx + 10 * cs + 200, by + 20 * cs + 10),
                                    fill=(255, 255, 255, 140))
    draw_board(img, bx, by, cs, grid, flash_rows=(16, 17, 18, 19), flash_on=True)
    img.alpha_composite(flash.filter(ImageFilter.GaussianBlur(40)))
    particles(img, [bx + c * cs for c in range(11)], by + 18 * cs, cs, 3, 0.35, 140)
    glow_text(img, (960, 470), "4 LINES!", font(190), (255, 255, 255), glow=(255, 120, 40), glow_alpha=230, blur=22,
              stroke=6)
    glow_text(img, (960, 640), "+3200", font(90), (241, 211, 46), glow=(0, 0, 0), blur=10, stroke=4)
    draw_logo(img, 250, 150, 100)
    return img.convert("RGB")


def thumb_features(bg):
    img = bg.copy()
    Floaters(1920, 1080, 26, seed=33).draw(img, 500)
    draw_logo(img, 960, 220, 165)
    feats = [
        (1, "7 PIECES", "7-bag randomizer"),
        (5, "SPEED UP", "Level up every 10 lines"),
        (2, "COMBO SCORE", "Clear 4 lines for 800 x Level"),
    ]
    w, h, gap = 500, 470, 60
    x0 = (1920 - (3 * w + 2 * gap)) / 2
    y0 = 450
    icons = ["T", "Iv", "O"]
    for i, (cid, title, sub) in enumerate(feats):
        x = x0 + i * (w + gap)
        img.alpha_composite(shadow_layer(img.size, [(x, y0, x + w, y0 + h)], 30, 20, 170, (0, 12)))
        d = ImageDraw.Draw(img)
        d.rounded_rectangle((x, y0, x + w, y0 + h), 30, fill=(16, 14, 30, 235), outline=COLORS[cid], width=5)
        color_id, cells = PIECES[icons[i]]
        cs = 54
        mr = max(r for r, _ in cells) + 1
        mc = max(c for _, c in cells) + 1
        if icons[i] == "Iv":
            cells = [(c, r) for r, c in cells]
            mr, mc = mc, mr
        for r, c in cells:
            paste_cell(img, COLORS[color_id], x + w / 2 - mc * cs / 2 + c * cs, y0 + 150 - mr * cs / 2 + r * cs, cs)
        d.text((x + w / 2, y0 + 310), title, font=font(54), fill=(255, 255, 255), anchor="mm")
        d.text((x + w / 2, y0 + 385), sub, font=font(30, FONT_BOLD), fill=(170, 160, 210), anchor="mm")
    return img.convert("RGB")


# ---------------------------------------------------------------- video

FPS = 30
W, H = 1920, 1080


def video_frames():
    bg = make_background(W, H)
    floaters = Floaters(W, H, 28, seed=9)

    grid = prefilled_grid(full_rows=4)
    script = [
        ("O", 0, "fall"),
        ("T", 5, "fall"),
        ("L", 2, "fall"),
        ("S", 6, "fall"),
        ("Iv", 9, "hard"),
        ("J", 0, "fall"),
        ("Z", 4, "fall"),
    ]
    sim, events = simulate(script, grid, score=18420, lines=27)

    intro_len = int(3.0 * FPS)
    xfade = int(0.6 * FPS)
    game_len = len(sim)
    outro_len = int(4.0 * FPS)
    total = intro_len + game_len + outro_len
    print(f"video: {total} frames ({total / FPS:.1f}s)")

    cs = 46
    bx, by = (W - COLS * cs) // 2 - 40, 80
    panel_x = bx + COLS * cs + 70
    shown_score = sim[0]["score"]

    def intro(f):
        img = bg.copy()
        floaters.draw(img, f)
        t = f / FPS
        draw_logo(img, W / 2, H / 2 - 80, 260, t=t)
        a = clamp01((t - 1.5) / 0.5)
        if a > 0:
            layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
            glow_text(layer, (W / 2, H / 2 + 230), TAGLINE, font(60), (255, 255, 255), glow=(120, 60, 255),
                      glow_alpha=180, blur=14)
            layer.putalpha(layer.getchannel("A").point(lambda v: int(v * a)))
            img.alpha_composite(layer)
        return img

    def game(gi):
        nonlocal shown_score
        st = sim[min(gi, game_len - 1)]
        img = bg.copy()
        floaters.draw(img, intro_len + gi)
        shown_score += (st["score"] - shown_score) * 0.2
        sx = int(math.sin(gi * 2.3) * st["shake"])
        sy = int(math.cos(gi * 1.7) * st["shake"])
        draw_board(img, bx + sx, by + sy, cs, st["grid"], st["active"], st["ghost"], st["flash_rows"],
                   st["flash_on"])
        draw_panel(img, panel_x, 80, 300, 220, "NEXT", cs=36, next_piece=st["next"])
        draw_panel(img, panel_x, 330, 300, 150, "SCORE", f"{int(round(shown_score)):,}")
        draw_panel(img, panel_x, 510, 300, 150, "LEVEL", str(st["level"]))
        draw_panel(img, panel_x, 690, 300, 150, "LINES", str(st["lines"]))
        draw_logo(img, bx / 2 + 10, 170, 95)
        d = ImageDraw.Draw(img)
        hints = [("← →", "MOVE"), ("↑ / X", "ROTATE"), ("↓", "SOFT DROP"), ("SPACE", "HARD DROP")]
        for i, (k, label) in enumerate(hints):
            y = 380 + i * 90
            d.rounded_rectangle((90, y, 250, y + 60), 12, fill=(16, 14, 30, 230), outline=(90, 75, 160), width=2)
            d.text((170, y + 30), k, font=ImageFont.truetype(SYMBOL_FONT_PATH, 30), fill=(255, 255, 255), anchor="mm")
            d.text((280, y + 30), label, font=font(28, FONT_BOLD), fill=(170, 160, 210), anchor="lm")
        for ef, kind, payload in events:
            dt = gi - ef
            if kind == "harddrop" and 0 <= dt < 10:
                col, row0, land, color, cells = payload
                trail = Image.new("RGBA", img.size, (0, 0, 0, 0))
                td = ImageDraw.Draw(trail)
                a = int(200 * (1 - dt / 10))
                cols = sorted({c for _, c in cells})
                top = by + max(0, row0) * cs
                bottom = by + land * cs
                for c in cols:
                    td.rectangle((bx + (c + col) * cs + 4, top, bx + (c + col + 1) * cs - 4, bottom),
                                 fill=color + (a,))
                img.alpha_composite(trail.filter(ImageFilter.GaussianBlur(8)))
            if kind == "clear" and 0 <= dt < 60:
                full, _ = payload
                if dt < 40:
                    particles(img, [bx + c * cs for c in range(11)], by + (sum(full) / len(full) + 0.5) * cs, cs,
                              ef, dt / 40, 120)
                p = ease_out_back(dt / 12)
                a = clamp01((60 - dt) / 15)
                text = {1: "SINGLE", 2: "DOUBLE", 3: "TRIPLE", 4: "4 LINES!"}[len(full)]
                size = max(10, int(100 * p))
                layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
                glow_text(layer, (bx + COLS * cs / 2, by + 8 * cs - dt * 1.5), text, font(size), (255, 255, 255),
                          glow=(255, 120, 40), glow_alpha=230, blur=18, stroke=5)
                layer.putalpha(layer.getchannel("A").point(lambda v: int(v * a)))
                img.alpha_composite(layer)
            if kind == "levelup" and 16 <= dt < 75:
                dt2 = dt - 16
                p = ease_out_back(dt2 / 12)
                a = clamp01((59 - dt2) / 15)
                layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
                glow_text(layer, (panel_x + 150, 900 + (1 - p) * 30), "LEVEL UP!", font(48), (241, 211, 46),
                          glow=(0, 0, 0), blur=8, stroke=3)
                layer.putalpha(layer.getchannel("A").point(lambda v: int(v * a)))
                img.alpha_composite(layer)
        return img

    def outro(oi):
        img = bg.copy()
        floaters.draw(img, intro_len + game_len + oi)
        t = oi / FPS
        p = ease_out_back(t / 0.6)
        size = max(8, int(270 * p))
        draw_logo(img, W / 2, H / 2 - 120, size)
        if t > 0.5:
            pulse = 1 + 0.05 * math.sin((t - 0.5) * 6)
            glow_text(img, (W / 2, H / 2 + 200), "PLAY NOW!", font(int(110 * pulse)), (241, 211, 46),
                      glow=(255, 120, 40), glow_alpha=160, blur=20, stroke=5)
        if t > 0.9:
            a = clamp01((t - 0.9) / 0.4)
            layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
            ImageDraw.Draw(layer).text((W / 2, H / 2 + 330), "ONLY ON ROBLOX", font=font(40, FONT_BOLD),
                                       fill=(200, 190, 240), anchor="mm")
            layer.putalpha(layer.getchannel("A").point(lambda v: int(v * a)))
            img.alpha_composite(layer)
        return img

    for f in range(total):
        if f < intro_len - xfade:
            img = intro(f)
        elif f < intro_len:
            k = (f - (intro_len - xfade)) / xfade
            img = Image.blend(intro(f), game(0), ease_in_cubic(k) if k < 1 else 1)
        elif f < intro_len + game_len - xfade:
            img = game(f - intro_len)
        elif f < intro_len + game_len:
            gi = f - intro_len
            k = (gi - (game_len - xfade)) / xfade
            img = Image.blend(game(gi), outro(0), ease_out_cubic(k))
        else:
            img = outro(f - intro_len - game_len)
        # フェードイン / フェードアウト
        fade = min(clamp01(f / 10), clamp01((total - 1 - f) / 12))
        if fade < 1:
            img = Image.blend(Image.new("RGBA", img.size, (0, 0, 0, 255)), img, fade)
        yield img.convert("RGB")


def make_video(path):
    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r",
           str(FPS), "-i", "-", "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p",
           "-movflags", "+faststart", path]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    for i, frame in enumerate(video_frames()):
        proc.stdin.write(frame.tobytes())
        if i in (45, 150, 290, 330):
            frame.save(os.path.join(OUT, f"_preview_{i:03d}.png"))
    proc.stdin.close()
    proc.wait()
    if proc.returncode:
        sys.exit("ffmpeg failed")


def main():
    os.makedirs(OUT, exist_ok=True)
    make_icon().save(os.path.join(OUT, "icon_512.png"))
    bg = make_background(1920, 1080)
    thumb_keyart(bg).save(os.path.join(OUT, "thumbnail_1_keyart.png"))
    thumb_combo(bg).save(os.path.join(OUT, "thumbnail_2_lineclear.png"))
    thumb_features(bg).save(os.path.join(OUT, "thumbnail_3_features.png"))
    logo = Image.new("RGBA", (1600, 960), (0, 0, 0, 0))
    draw_logo(logo, 800, 480, 380)
    logo.save(os.path.join(OUT, "logo_transparent.png"))
    print("images done")
    if "--no-video" not in sys.argv:
        make_video(os.path.join(OUT, "promo_1080p.mp4"))
        print("video done")


if __name__ == "__main__":
    main()
