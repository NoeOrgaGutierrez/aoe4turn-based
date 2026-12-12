"""Monta hojas de sprites, recolor de equipo, escena isométrica y GIFs."""
import sys, os, glob, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SRC = sys.argv[1]   # out/blue
DST = sys.argv[2]
os.makedirs(DST, exist_ok=True)
DIRS = ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
ANIMS = {"idle": 8, "walk": 12, "attack": 12}
FW = 256
FOOT = (128, 208)
PPM = 256 / 2.9  # píxeles por metro

def load(anim, d, f):
    return Image.open(f"{SRC}/{anim}/{d}_{f:02d}.png").convert("RGBA")

def recolor(im, hue_shift):
    """Cambia el color de equipo (azules saturados) rotando el tono: lo que en Godot haría un shader."""
    hsv = np.array(im.convert("RGB").convert("HSV")).astype(np.int16)
    a = np.array(im)[..., 3]
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    mask = (h > 140) & (h < 185) & (s > 90)
    h[mask] = (h[mask] + hue_shift) % 256
    s[mask] = np.minimum(255, s[mask] * 1.15).astype(np.int16)
    v[mask] = (v[mask] * 0.9).astype(np.int16)
    out = Image.fromarray(np.stack([h, s, v], -1).astype(np.uint8), "HSV").convert("RGBA")
    out.putalpha(Image.fromarray(a))
    return out

# ---------------- hojas de sprites (filas = direcciones, columnas = frames)
for anim, n in ANIMS.items():
    sheet = Image.new("RGBA", (FW * n, FW * 8))
    for di, d in enumerate(DIRS):
        for f in range(n):
            sheet.alpha_composite(load(anim, d, f), (f * FW, di * FW))
    sheet.save(f"{DST}/caballero_{anim}_sheet.png")

# ---------------- suelo isométrico procedural
TW, TH = 128, 64
def grass_tile(seed, base=(78, 120, 52)):
    rng = np.random.default_rng(seed)
    noise = rng.normal(0, 1, (TH, TW))
    img = np.zeros((TH, TW, 4), np.uint8)
    blur = Image.fromarray(((noise + 3) * 40).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))
    nb = (np.array(blur).astype(float) / 120.0 - 1.0)
    for c in range(3):
        img[..., c] = np.clip(base[c] * (1 + 0.18 * nb) + rng.normal(0, 6, (TH, TW)), 0, 255)
    img[..., 3] = 255
    t = Image.fromarray(img)
    m = Image.new("L", (TW, TH), 0)
    ImageDraw.Draw(m).polygon([(TW / 2, 0), (TW - 1, TH / 2), (TW / 2, TH - 1), (0, TH / 2)], fill=255)
    t.putalpha(m)
    d = ImageDraw.Draw(t)
    rr = random.Random(seed)
    for _ in range(14):
        x, y = rr.randint(20, TW - 20), rr.randint(12, TH - 12)
        if abs(x - TW / 2) / (TW / 2) + abs(y - TH / 2) / (TH / 2) < 0.85:
            col = (110 + rr.randint(0, 40), 160 + rr.randint(0, 40), 70)
            d.line([(x, y), (x + rr.randint(-2, 2), y - rr.randint(3, 6))], fill=col, width=1)
    if rr.random() < 0.25:
        x, y = rr.randint(40, 88), rr.randint(22, 42)
        d.ellipse([x, y, x + 4, y + 4], fill=(240, 220, 90))
    # borde sutil de la casilla
    d.line([(TW / 2, 0), (TW - 1, TH / 2), (TW / 2, TH - 1), (0, TH / 2), (TW / 2, 0)], fill=(60, 95, 40, 120))
    return t

def ground(cols, rows, W, H, ox, oy):
    g = Image.new("RGBA", (W, H), (34, 48, 28, 255))
    for r in range(rows):
        for c in range(cols):
            x = ox + (c - r) * TW // 2
            y = oy + (c + r) * TH // 2
            g.alpha_composite(grass_tile(r * 100 + c, (70 + (r * 7 + c * 3) % 15, 115 + (c * 5) % 12, 50)), (x - TW // 2, y))
    return g

def tile_center(c, r, ox, oy):
    return ox + (c - r) * TW // 2, oy + (c + r) * TH // 2 + TH // 2

# ---------------- escena de batalla animada
W, H = 900, 720
OX, OY = W // 2, 160
bg = ground(7, 7, W, H, OX, OY)
RED = 90  # desplazamiento de tono azul -> rojo
units = [
    (2, 3, "attack", "SE", 0, 0),
    (3, 3, "attack", "NW", RED, 6),
    (4, 1, "attack", "SE", 0, 3),
    (5, 1, "attack", "NW", RED, 9),
    (0, 2, "idle", "SE", 0, 3),
    (1, 5, "idle", "E", 0, 1),
    (6, 4, "walk", "NW", RED, 0),
    (5, 6, "walk", "N", RED, 5),
    (0, 0, "walk", "SE", 0, 4),
]
cache = {}
def frame(anim, d, f, team):
    k = (anim, d, f, team)
    if k not in cache:
        im = load(anim, d, f)
        cache[k] = recolor(im, team) if team else im
    return cache[k]

frames = []
NF = 24
for t in range(NF):
    img = bg.copy()
    order = sorted(units, key=lambda u: (u[0] + u[1]))
    for c, r, anim, d, team, off in order:
        n = ANIMS[anim]
        cx, cy = tile_center(c, r, OX, OY)
        # los que andan avanzan por la casilla
        if anim == "walk":
            prog = (t / NF)
            vec = {"W": (-1, 0), "NW": (-1, -0.5), "E": (1, 0), "N": (0, -1), "SE": (1, 0.5)}.get(d, (0, 0))
            cx += vec[0] * TW * 0.5 * prog
            cy += vec[1] * TH * 0.5 * prog * 2
        im = frame(anim, d, (t + off) % n, team)
        img.alpha_composite(im, (int(cx - FOOT[0]), int(cy - FOOT[1])))
    frames.append(img.convert("RGB"))

frames[0].save(f"{DST}/escena_batalla.gif", save_all=True, append_images=frames[1:], duration=90, loop=0)
frames[5].save(f"{DST}/escena_batalla.png")

# ---------------- GIF: 8 direcciones por animación
def dir_gif(anim, team=0):
    n = ANIMS[anim]
    cw = 220
    out = []
    tile = grass_tile(7)
    for f in range(n):
        img = Image.new("RGBA", (cw * 4, cw * 2), (34, 48, 28, 255))
        for di, d in enumerate(DIRS):
            x, y = (di % 4) * cw, (di // 4) * cw
            img.alpha_composite(tile, (x + cw // 2 - TW // 2, y + 175 - TH // 2))
            im = frame(anim, d, f, team).crop((18, 30, 238, 250))
            img.alpha_composite(im, (x, y))
            ImageDraw.Draw(img).text((x + 8, y + 6), d, fill=(255, 255, 255))
        out.append(img.convert("RGB"))
    out[0].save(f"{DST}/caballero_{anim}_8dir.gif", save_all=True, append_images=out[1:],
                 duration=110 if anim != "attack" else 80, loop=0)

for a in ANIMS:
    dir_gif(a)
print("ok")
