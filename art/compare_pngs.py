"""Compara dos carpetas de PNG píxel a píxel (014, T012, FR-016, R7). Lo usa `art/check_repro.sh`.

    blender --background --python art/compare_pngs.py -- <carpeta_a> <carpeta_b> [umbral]

Para cada PNG de `a` (rutas relativas) cuenta los píxeles distintos respecto al de `b`. Imprime el
porcentaje global y sale con 0 si es menor que `umbral` (por defecto 0,01 = 1 %), o con 1 si no
(también si falta algún archivo o cambia el tamaño).
"""
import os
import sys

import bpy
import numpy as np


def _pngs(root):
    found = []
    for base, _dirs, files in os.walk(root):
        for f in files:
            if f.endswith(".png"):
                found.append(os.path.relpath(os.path.join(base, f), root))
    return sorted(found)


def _load(path):
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    bpy.data.images.remove(img)
    return px.reshape(h, w, 4)


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    a, b = args[0], args[1]
    limit = float(args[2]) if len(args) > 2 else 0.01
    fa, fb = _pngs(a), _pngs(b)
    if fa != fb:
        print("ERROR: distintos archivos: %s" % sorted(set(fa) ^ set(fb)))
        sys.exit(1)
    total = diff = 0
    for rel in fa:
        x, y = _load(os.path.join(a, rel)), _load(os.path.join(b, rel))
        if x.shape != y.shape:
            print("ERROR: %s cambia de tamaño" % rel)
            sys.exit(1)
        n = int((np.abs(x - y).max(axis=2) > 1.0 / 255.0).sum())
        if n:
            print("  %s: %d de %d píxeles distintos" % (rel, n, x.shape[0] * x.shape[1]))
        total += x.shape[0] * x.shape[1]
        diff += n
    ratio = diff / total if total else 0.0
    print("DIFF %.4f%% (%d de %d píxeles, %d archivos)" % (ratio * 100, diff, total, len(fa)))
    sys.exit(0 if ratio < limit else 1)


main()
