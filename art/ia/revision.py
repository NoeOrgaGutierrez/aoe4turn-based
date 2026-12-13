"""Amplía sobre hierba las hojas cambiadas respecto al último commit, para revisarlas a simple vista.

    python3 art/ia/revision.py CARPETA [GRANDES]

Con GRANDES (las imágenes de la IA) añade `comparar_*.png`: el dibujo, cómo queda en el juego y, en rojo, lo que se
ha perdido al recortar el fondo.
"""
import os
import subprocess
import sys

import numpy as np
from PIL import Image

import pixel
import sheets


GRASS = (118, 158, 72)
LOST = 0.04                  # parte del dibujo que puede perderse sin avisar (el borde deshilachado de la tierra)


def lost(big, cell):
    """Píxeles de juego que la IA dibujó y la celda ha perdido, sin contar el contorno."""
    h, w = cell.shape[:2]
    a = np.asarray(big.convert("RGB").resize((w, h), Image.BOX)).astype(float)
    drawn = np.abs(a - np.median(a[:2].reshape(-1, 3), 0)).sum(-1) > 110
    inner = pixel._eroded(pixel._eroded(drawn))
    return inner & (cell[..., 3] == 0), drawn


def compare(folder, name, sheet, out):
    """Una imagen por dibujo grande `name_N.png` que sea la celda N de la hoja."""
    for i in range(16):
        path = os.path.join(folder, "%s_%d.png" % (name, i))
        if not os.path.exists(path):
            continue
        big = Image.open(path).convert("RGB")
        h = sheet.shape[0]
        w = round(h * big.width / big.height)
        if sheet.shape[1] % w or (i + 1) * w > sheet.shape[1]:
            continue                                 # esa imagen no es una celda de esta hoja
        cell = sheet[:, i * w:(i + 1) * w]
        gone, drawn = lost(big, cell)
        k = max(1, 640 // h)
        size = (w * k, h * k)
        game = Image.new("RGBA", (w, h), GRASS + (255,))
        game.alpha_composite(Image.fromarray(cell))
        marked = np.asarray(game.convert("RGB")).copy()
        marked[gone] = (255, 0, 0)
        strip = Image.new("RGB", (size[0] * 3 + 20, size[1]), "white")
        strip.paste(big.resize(size, Image.LANCZOS), (0, 0))
        strip.paste(game.convert("RGB").resize(size, Image.NEAREST), (size[0] + 10, 0))
        strip.paste(Image.fromarray(marked).resize(size, Image.NEAREST), (size[0] * 2 + 20, 0))
        strip.save(os.path.join(out, "comparar_%s_%d.png" % (name, i)))
        part = gone.sum() / max(1, drawn.sum())
        print("comparar_%s_%d.png: se pierde el %.1f %% del dibujo%s"
              % (name, i, part * 100, "  <-- MIRAR: el recorte se come parte" if part > LOST else ""))


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    listed = subprocess.run(["git", "status", "--porcelain", "-uall", "--", "assets/art"], cwd=sheets.ROOT, check=True,
                            capture_output=True, text=True).stdout.splitlines()
    changed = {line[3:].removesuffix(".png").removesuffix("_mask") for line in listed if line.endswith(".png")}
    for path in sorted(changed):
        base = os.path.join(sheets.ROOT, path)
        a = np.asarray(Image.open(base + ".png").convert("RGBA"))
        if os.path.exists(base + "_mask.png"):
            a = pixel.tint(a, np.asarray(Image.open(base + "_mask.png").convert("RGBA")))
        if len(sys.argv) > 2:
            compare(sys.argv[2], os.path.basename(path), a, out)
        img = Image.fromarray(a)
        bg = Image.new("RGBA", img.size, GRASS + (255,))
        bg.alpha_composite(img)
        k = max(1, min(8, 1600 // max(img.size)))
        name = path.removeprefix("assets/art/").replace("/", "_") + ".png"
        bg.convert("RGB").resize((img.width * k, img.height * k), Image.NEAREST).save(os.path.join(out, name))
        print(name)


if __name__ == "__main__":
    main()