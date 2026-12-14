"""Hoja de la niebla de guerra (spec 007, US5a): 2 niveles × 16 máscaras de 64×32 px.

    python art/ia/fog.py [--raw CARPETA]

La IA dibuja una textura de bruma oscura (sin guía: es una textura plana, como las del terreno) y el código la
recorta en rombos. Columnas de la hoja `terrain/fog`: 0-15 = nunca vista (opaca), 16-31 = explorada (oscurecida).
La máscara es la de `ArtVariation.shore_mask` (bits +x, +y, -x, -y): hacia cada vecino menos cubierto la niebla se
adelgaza en tres escalones de opacidad, para que la frontera no parezca rombos aislados.
"""
import os
import sys

import numpy as np
from PIL import Image

import comfy
import nature
import sheets

TEXT = ("Top-down pixel art game texture of thick dark night mist: soft charcoal grey and almost black swirls of "
        "fog, very even and uniform, low contrast, no stars, no objects, no light spots, fills the whole image.")
TONE = np.array([16, 18, 26], float)       # casi negro con un punto azulado
ALPHA = (255, 118)                         # nunca vista / explorada
BANDS = ((3.0, 0.3), (6.0, 0.62))          # distancia al borde (px) -> fracción de la opacidad


def texture(folder):
    """Variación de tono 128×128 sin luces grandes, en torno a cero."""
    path = os.path.join(folder, "tex_fog.png")
    if not os.path.exists(path):
        comfy.generate(TEXT, [], (1024, 1024), 1).save(path)
        print("generado", path, flush=True)
    a = np.asarray(Image.open(path).convert("L").resize((128, 128), Image.BOX)).astype(float)
    low = np.asarray(Image.fromarray(a.astype(np.uint8)).resize((8, 8), Image.BOX).resize((128, 128), Image.BICUBIC))
    d = a - low
    return np.clip(d / max(d.std(), 1e-6), -1.2, 1.2)


def tile(var, level, mask, op, u, v, noise):
    rgb = np.clip(TONE + var[..., None] * 5.0, 0, 255)
    rgb = np.round(rgb / 4) * 4                      # pocos tonos: pixel art
    alpha = np.full((32, 64), float(ALPHA[level]))
    edges = [e for bit, e in enumerate((0.5 - u, 0.5 - v, u + 0.5, v + 0.5)) if mask >> bit & 1]
    if edges:
        d = np.min(edges, axis=0) * 22 + noise * 3.0
        for limit, frac in reversed(BANDS):
            alpha[d < limit] = ALPHA[level] * frac
    out = np.zeros((32, 64, 4), np.uint8)
    out[..., :3] = np.where(op[..., None], rgb, 0)
    out[..., 3] = np.where(op, np.round(alpha), 0)
    return out


def build(folder):
    tex, op = texture(folder), nature.diamond()
    yy, xx = np.mgrid[0:32, 0:64] + 0.5
    u, v = (xx - 32) / 64 + (yy - 16) / 32, (yy - 16) / 32 - (xx - 32) / 64
    rng = np.random.default_rng(7)
    noise = rng.random((32, 64))
    noise = sum(np.roll(noise, k, (0, 1)) for k in ((0, 0), (0, 1), (1, 0), (0, 2))) / 4 - 0.5
    blank = np.zeros((32, 64, 4), np.uint8)
    cells = []
    for level in (0, 1):
        for mask in range(16):
            y, x = (level * 40 + mask * 2) % 96, (mask * 7) % 64   # cada máscara toma un trozo distinto de la textura
            cells.append((tile(tex[y:y + 32, x:x + 64], level, mask, op, u, v, noise), blank))
    sheets.write("terrain/fog", cells, (32, 16), team=False)


def main():
    args, folder = sys.argv[1:], "art_raw"
    if args[:1] == ["--raw"]:
        folder = args[1]
    os.makedirs(folder, exist_ok=True)
    build(folder)
    print("listo fog", flush=True)


if __name__ == "__main__":
    main()
