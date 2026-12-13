"""Aldeano con IA local: tiras de poses (`poses.py`) -> FLUX.2 klein -> pixel art -> hojas.

    python art/ia/villager.py --poses CARPETA [--raw CARPETA] [animación...]

Cada fotograma se redibuja por separado con la misma semilla (en tiras la IA a veces añadía figuras). La paleta
es común a todas las hojas: sin parpadeos de color y con menos de 32 colores.
"""
import argparse
import os

import numpy as np
from PIL import Image

import comfy
import pixel
import sheets

FRAME, ANCHOR, SCALE = (64, 72), (32, 56), 8
ANIMS = {  # fotogramas, fps, qué hace (para la IA)
    "idle": (2, 2.0, "standing still"),
    "walk": (6, 10.0, "walking"),
    "chop": (4, 6.0, "swinging a steel axe with a wooden handle"),
    "berries": (4, 5.0, "bending to pick berries, holding a wicker basket full of red berries"),
    "mine": (4, 6.0, "swinging an iron pickaxe with a wooden handle"),
    "build": (4, 6.0, "kneeling and hammering with a big iron hammer"),
    "farm": (4, 5.0, "working the soil with a wooden hoe"),
    "walk_wood": (6, 10.0, "walking and carrying a bundle of brown cut logs in the arms"),
    "walk_food": (6, 10.0, "walking and carrying a full cream coloured grain sack in the arms"),
    "walk_gold": (6, 10.0, "walking and carrying a pile of shiny yellow gold nuggets in the arms"),
    "walk_stone": (6, 10.0, "walking and carrying a pile of light grey stone blocks in the arms"),
}
PROMPT = ("Redraw this single character sprite as finished 16-bit pixel art of a medieval peasant. Keep exactly one "
          "figure, the same position, size, pose, limbs, facing direction and held objects. "
          "He is %s. Realistic adult proportions, short brown hair and beard, bright royal blue tunic with a brown "
          "leather belt, dark brown trousers, tan leather boots, warm tanned skin. Clean dark outlines, bright readable "
          "colors, simple bold shading, light from the upper left. Plain flat solid magenta background, no shadow, "
          "no ground, no text.")
MAX_COLORS = 28
SEED = {("berries", 3): 2, ("build", 6): 3, ("build", 7): 3, ("farm", 2): 2}    # (animación, dirección) que con la semilla 1 salía mal


BACK = (" He is seen from directly behind, walking away from the viewer: only the back of his head covered with short "
        "brown hair is visible, and the plain back of the tunic. No face, no eyes, no beard, no belt buckle.")


PEEK = {"walk_wood": "brown cut logs", "walk_food": "cream coloured sack", "walk_gold": "yellow gold nuggets",
        "walk_stone": "light grey stone blocks"}


def prompt(anim, d):
    if d != 3:
        return PROMPT % ANIMS[anim][2]
    # De espaldas: sin esto la IA le pinta la cara en la nuca o le pone la carga en las manos.
    doing = ANIMS[anim][2]
    if anim in PEEK:
        doing = ("walking with both arms bent forward and nothing in his hands; behind his head and shoulders peeks out "
                 "the top of the %s he hugs against his chest" % PEEK[anim])
    return (PROMPT % doing).replace("short brown hair and beard", "short brown hair") + BACK


def strip(anim, d, poses, raw):
    path = os.path.join(raw, "villager_%s_%d.png" % (anim, d))
    if not os.path.exists(path):
        guide = Image.open(os.path.join(poses, "%s_%d.png" % (anim, d))).convert("RGB")
        n, size = ANIMS[anim][0], (FRAME[0] * SCALE, FRAME[1] * SCALE)
        w, out = guide.width // n, Image.new("RGB", (size[0] * n, size[1]))
        for i in range(n):
            g = guide.crop((i * w, 0, (i + 1) * w, guide.height)).resize(size, Image.LANCZOS)
            out.paste(comfy.generate(prompt(anim, d), [g], size, SEED.get((anim, d), 1)), (i * size[0], 0))
        out.save(path)
        print("generado", path, flush=True)
    return np.asarray(Image.open(path).convert("RGB")).astype(float)


def box(a):
    """(x0, y0, x1, y1) de lo que no es fondo magenta."""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    ys, xs = np.nonzero(~((r > 150) & (b > 130) & (g < 130) & (np.abs(r - b) < 90)))
    return np.percentile(xs, 0.2), np.percentile(ys, 0.2), np.percentile(xs, 99.8), np.percentile(ys, 99.8)


def tunic(a):
    """Superficie de la túnica azul: mide el tamaño de la figura sin contar herramientas ni cargas."""
    return ((a[..., 2] - a[..., 0] > 45) & (a[..., 2] - a[..., 1] > 22)).sum()


def fit(img, guide, by_height):
    """Devuelve la figura al tamaño de la pose, con los pies en su sitio: la IA a veces la agranda."""
    a, g = box(img), box(guide)
    if by_height:                     # al caminar nada sobresale de la cabeza, y la carga tapa la túnica
        k = (g[3] - g[1]) / (a[3] - a[1])
    else:
        k = np.sqrt(tunic(guide) / max(tunic(img), 1)) / 1.055    # la IA dibuja la túnica algo más ceñida
    if k > 0.94:
        return img
    k = max(k, 0.78)
    h, w = img.shape[:2]
    cx, gx = (a[0] + a[2]) / 2, (g[0] + g[2]) / 2
    # transform va de destino a origen
    m = (1 / k, 0, cx - gx / k, 0, 1 / k, a[3] - g[3] / k)
    back = tuple(int(v) for v in np.median(img[:8], axis=(0, 1)))
    return np.asarray(Image.fromarray(img.astype(np.uint8)).transform(
        (w, h), Image.Transform.AFFINE, m, Image.Resampling.BICUBIC, fillcolor=back)).astype(float)


def cells(anim, d, poses, raw):
    """[(color, opaco, equipo)] de cada fotograma, aún sin paleta."""
    img, w, n = strip(anim, d, poses, raw), FRAME[0] * SCALE, ANIMS[anim][0]
    guide = Image.open(os.path.join(poses, "%s_%d.png" % (anim, d))).convert("RGB")
    guide = np.asarray(guide.resize((w * n, FRAME[1] * SCALE), Image.LANCZOS)).astype(float)
    out = []
    for i in range(n):
        part = slice(i * w, (i + 1) * w)
        col, op = pixel.reduce(fit(img[:, part], guide[:, part], anim.startswith("walk")), FRAME)
        op[0, :] = op[-1, :] = op[:, 0] = op[:, -1] = False
        col = pixel.sharpen(col, op, 0.35)
        out.append((col, op, pixel.team_mask(col, op)))
    return out


def palette(all_cells):
    px = np.concatenate([c[o & ~t] for c, o, t in all_cells]).astype(np.uint8)
    q = Image.fromarray(px[None]).quantize(MAX_COLORS - 7, method=Image.Quantize.MEDIANCUT, kmeans=4)
    return np.array(q.getpalette()[:(MAX_COLORS - 7) * 3], float).reshape(-1, 3)


def finish(col, op, team, pal):
    flat = col[op]
    near = pal[((flat[:, None] - pal[None]) ** 2).sum(2).argmin(1)]
    out = np.zeros(op.shape + (4,), np.uint8)
    out[op, :3] = near
    p = np.pad(op, 1)
    edge = op & ~(p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:])
    lum = col @ np.array([0.3, 0.5, 0.2])
    dark = edge & (lum < 120) & ~team
    out[dark, :3] = pixel.OUTLINE
    if team.any():                    # seis grises fijos: la túnica toma el color del jugador
        v = np.clip(165 + (lum[team] - 105) * 1.15, 80, 235)
        out[team, :3] = (80 + np.round((v - 80) / 31) * 31)[:, None].astype(np.uint8)
    out[op, 3] = 255
    m = np.zeros_like(out)
    m[team] = 255
    return out, m


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--poses", required=True)
    ap.add_argument("--raw", default="art_raw")
    ap.add_argument("anims", nargs="*")
    a = ap.parse_args()
    data = {n: [cells(n, d, a.poses, a.raw) for d in range(8)] for n in a.anims or ANIMS}
    pal = palette([c for rows in data.values() for row in rows for c in row])
    for n, rows in data.items():
        done = [[finish(*c, pal) for c in row] for row in rows]
        sheets.write_grid("unit/villager_" + n, done, ANCHOR, ANIMS[n][1])


if __name__ == "__main__":
    main()
