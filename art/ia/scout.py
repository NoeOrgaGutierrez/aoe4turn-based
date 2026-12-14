"""Explorador con IA (spec 007, US5b): quieto y andando, con la paleta y el tamaño del aldeano de 014.

    python art/ia/scout.py --poses CARPETA [--raw CARPETA] [animación...]

Usa las guías de pose del aldeano (`poses.py`: `idle` y `walk`) y el mismo recorte, ajuste y paleta de `villager.py`.
La túnica sigue siendo azul (zona de equipo); lo que lo distingue es la capucha, la mochila y el palo. Sin herramientas ni carga.
"""
import argparse
import os

import numpy as np
from PIL import Image

import comfy
import pixel
import sheets
import villager

ANIMS = {  # fotogramas, fps, qué hace (para la IA)
    "idle": (2, 2.0, "standing still, arms relaxed at his sides, looking around"),
    "walk": (6, 12.0, "running lightly with long strides"),
}
PROMPT = ("Redraw this single character sprite as finished 16-bit pixel art of a medieval scout. Keep exactly one "
          "figure, the same position, size, pose, limbs and facing direction. He is %s. Realistic adult proportions, "
          "a brown leather hood pulled over short brown hair, bright royal blue tunic with a brown leather belt, "
          "dark brown trousers, tan leather boots, warm tanned skin, a large brown leather backpack with a rolled blanket on top "
          "strapped on his back, and exactly ONE long straight wooden walking stick, a single plain pole with no spear tip, "
          "held in one hand, taller than his shoulder, with its lower end on or just above the ground. There is only one "
          "stick: no second pole, no stick behind his legs or back, no staff crossing his body. "
          "No weapon, no sword.Clean dark outlines, bright readable "
          "colors, simple bold shading, light from the upper left. Plain flat solid magenta background, no shadow, "
          "no ground, no text.")
# fotogramas con el palo roto o doble: otra semilla (el resto se reutiliza)
SEEDS = {("walk", 0, 1): 2, ("walk", 0, 5): 2, ("walk", 1, 0): 2, ("walk", 1, 1): 2, ("walk", 1, 5): 2,
         ("walk", 3, 3): 2}
BACK = (" He is seen from directly behind: the big backpack with the rolled blanket and the back of the hood are "
        "visible. No face, no eyes.")


def prompt(anim, d):
    return PROMPT % ANIMS[anim][2] + (BACK if d == 3 else "")


def strip(anim, d, poses, raw):
    path = os.path.join(raw, "scout_%s_%d.png" % (anim, d))
    if not os.path.exists(path):
        guide = Image.open(os.path.join(poses, "%s_%d.png" % (anim, d))).convert("RGB")
        n, size = ANIMS[anim][0], (villager.FRAME[0] * villager.SCALE, villager.FRAME[1] * villager.SCALE)
        w, out = guide.width // n, Image.new("RGB", (size[0] * n, size[1]))
        for i in range(n):
            g = guide.crop((i * w, 0, (i + 1) * w, guide.height)).resize(size, Image.LANCZOS)
            out.paste(comfy.generate(prompt(anim, d), [g], size, SEEDS.get((anim, d, i), 1)), (i * size[0], 0))
        out.save(path)
        print("generado", path, flush=True)
    return np.asarray(Image.open(path).convert("RGB")).astype(float)


def cells(anim, d, poses, raw):
    """[(color, opaco, equipo)] de cada fotograma, aún sin paleta (mismo proceso que el aldeano)."""
    img, w, n = strip(anim, d, poses, raw), villager.FRAME[0] * villager.SCALE, ANIMS[anim][0]
    guide = Image.open(os.path.join(poses, "%s_%d.png" % (anim, d))).convert("RGB")
    guide = np.asarray(guide.resize((w * n, villager.FRAME[1] * villager.SCALE), Image.LANCZOS)).astype(float)
    out = []
    for i in range(n):
        part = slice(i * w, (i + 1) * w)
        col, op = pixel.reduce(villager.fit(img[:, part], guide[:, part], True), villager.FRAME)
        op[0, :] = op[-1, :] = op[:, 0] = op[:, -1] = False
        col = pixel.sharpen(col, op, 0.35)
        out.append((col, op, pixel.team_mask(col, op)))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--poses", required=True)
    ap.add_argument("--raw", default="art_raw")
    ap.add_argument("anims", nargs="*")
    a = ap.parse_args()
    os.makedirs(a.raw, exist_ok=True)
    data = {n: [cells(n, d, a.poses, a.raw) for d in range(8)] for n in a.anims or ANIMS}
    pal = villager.palette([c for rows in data.values() for row in rows for c in row])
    for n, rows in data.items():
        done = [[villager.finish(*c, pal) for c in row] for row in rows]
        sheets.write_grid("unit/scout_" + n, done, villager.ANCHOR, ANIMS[n][1])


if __name__ == "__main__":
    main()
