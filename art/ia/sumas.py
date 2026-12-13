"""Sumas de verificación de los edificios terminados (feature 016, R3).

    python3 art/ia/sumas.py            # escribe tests/data/building_checksums.json

Para cada edificio: celda 3 y su máscara, `_anim`, icono y retrato (SHA-256 de los bytes RGBA).
`mining_camp` (que se redibuja terminado) solo guarda la caja `[x0, y0, x1, y1]` de la huella (píxeles opacos de
la celda 3 desde el ancla hacia abajo) y el centro `[x, y]` del estandarte (mediana de la máscara de la celda 3).
"""
import hashlib
import json
import os

import numpy as np
from PIL import Image

import sheets

KINDS = ("house", "lumber_camp", "mill", "mining_camp", "town_center")


def load(key):
    return np.asarray(Image.open(os.path.join(sheets.ART, *key.split("/")) + ".png").convert("RGBA"))


def digest(a):
    return hashlib.sha256(np.ascontiguousarray(a, dtype=np.uint8).tobytes()).hexdigest()


def box(alpha, y0=0):
    ys, xs = np.nonzero(alpha[y0:])
    return [int(xs.min()), int(ys.min()) + y0, int(xs.max()), int(ys.max()) + y0]


def center(alpha):
    ys, xs = np.nonzero(alpha)
    return [int(np.sort(xs)[len(xs) // 2]), int(np.sort(ys)[len(ys) // 2])]


def cell3(key, fs):
    return load(key)[:, 3 * fs[0]:4 * fs[0]]


def compute():
    with open(sheets.CATALOG, encoding="utf-8") as f:
        cat = json.load(f)
    out = {}
    for kind in KINDS:
        e = cat["building/" + kind]
        fs, anchor = e["frame_size"], e["anchor"]
        sheet, mask = cell3("building/" + kind, fs), cell3("building/%s_mask" % kind, fs)
        if kind == "mining_camp":
            out[kind] = {"footprint": box(sheet[:, :, 3], anchor[1]), "banner": center(mask[:, :, 3])}
            continue
        out[kind] = {"cell3": digest(sheet), "mask3": digest(mask),
                     "anim": digest(load("building/%s_anim" % kind)),
                     "anim_mask": digest(load("building/%s_anim_mask" % kind)),
                     "icon": digest(load("ui/" + kind)), "portrait": digest(load("ui/portrait_" + kind))}
    return out


if __name__ == "__main__":
    path = os.path.join(sheets.ROOT, "tests", "data", "building_checksums.json")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(compute(), f, indent=2, sort_keys=True)
        f.write("\n")
    print("escrito", path)
