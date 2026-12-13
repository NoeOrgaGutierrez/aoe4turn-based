"""Amplía sobre hierba las hojas cambiadas respecto al último commit, para revisarlas a simple vista.

    python3 art/ia/revision.py CARPETA
"""
import os
import subprocess
import sys

import numpy as np
from PIL import Image

import pixel
import sheets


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
        img = Image.fromarray(a)
        bg = Image.new("RGBA", img.size, (118, 158, 72, 255))
        bg.alpha_composite(img)
        k = max(1, min(8, 1600 // max(img.size)))
        name = path.removeprefix("assets/art/").replace("/", "_") + ".png"
        bg.convert("RGB").resize((img.width * k, img.height * k), Image.NEAREST).save(os.path.join(out, name))
        print(name)


if __name__ == "__main__":
    main()