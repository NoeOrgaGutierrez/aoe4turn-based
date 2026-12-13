"""Monta las hojas PNG, actualiza el catálogo y anima detalles sueltos (humo, estandartes, aspas)."""
import json
import os

import numpy as np
from PIL import Image, ImageDraw

import iso

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ART = os.path.join(ROOT, "assets", "art")
CATALOG = os.path.join(ART, "catalog.json")


def write(key, cells, anchor, fps=1.0, loop=False, team=True):
    """`cells`: lista de (rgba, máscara) del mismo tamaño, en una fila."""
    write_grid(key, [cells], anchor, fps, loop, team)


def write_grid(key, rows, anchor, fps, loop=True, team=True):
    """`rows`: una lista de (rgba, máscara) por dirección."""
    cells = rows[0]
    path = os.path.join(ART, *key.split("/"))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    h, w = cells[0][0].shape[:2]
    Image.fromarray(_join(rows, 0)).save(path + ".png", optimize=True)
    e = {"sheet": "res://assets/art/%s.png" % key, "frame_size": [w, h], "frames": len(cells), "directions": len(rows),
         "fps": fps, "loop": loop, "anchor": list(anchor)}
    if team:
        Image.fromarray(_join(rows, 1)).save(path + "_mask.png", optimize=True)
        e["mask"] = "res://assets/art/%s_mask.png" % key
    with open(CATALOG, encoding="utf-8") as f:
        data = json.load(f)
    data[key] = e
    with open(CATALOG, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, indent=2, sort_keys=True)
        f.write("\n")


def _join(rows, k):
    return np.concatenate([np.concatenate([c[k] for c in r], 1) for r in rows], 0)


def _to_px(scene, p):
    x, y, _ = scene.project(p)
    return x / iso.SCALE, y / iso.SCALE


def smoke(rgba, mask, scene, where, i):
    """Bocanadas de humo que suben; `i` = fotograma (0-2)."""
    x, y = _to_px(scene, where)
    img = Image.fromarray(rgba)
    d = ImageDraw.Draw(img)
    for k in range(3):
        t = k + i / 3.0
        cx, cy, r = x + (t * 2.2) + (1 if k % 2 else 0), y - 2 - t * 6, 1.5 + t * 0.9
        if cy - r < 2:
            continue
        c = int(222 - t * 14)
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(c - 30, c - 30, c - 24, 255))
        d.ellipse((cx - r, cy - r, cx + r - 1, cy + r - 1), fill=(c, c, c + 4, 255))
    rgba[:] = np.asarray(img)
    mask[rgba[..., 3] == 0] = 0


def flutter(rgba, mask, i):
    """Ondea la tela del color de equipo aclarando y oscureciendo franjas que avanzan."""
    sel = mask[..., 3] > 0
    ys, xs = np.nonzero(sel)
    if len(xs):
        wave = np.where(((xs + ys // 2 + i * 2) % 6) < 2, 1.16, np.where(((xs + ys // 2 + i * 2) % 6) < 4, 1.0, 0.86))
        rgba[ys, xs, :3] = np.clip(rgba[ys, xs, :3] * wave[:, None], 60, 250)
    return rgba, mask


def sails(rgba, mask, scene, degrees):
    """Aspas del molino en el plano de la fachada izquierda (x, z), giradas `degrees`."""
    k = 6
    h, w = rgba.shape[:2]
    big = Image.new("RGBA", (w * k, h * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    cx, cy, cz = 0.98, 1.62, 1.42

    def pt(u, v, a):
        ca, sa = np.cos(a), np.sin(a)
        x, y = _to_px(scene, (cx + u * ca - v * sa, cy, cz + u * sa + v * ca))
        return x * k, y * k

    for q in range(4):
        a = np.radians(degrees + 15 + q * 90)
        d.polygon([pt(u, v, a) for u, v in ((0.16, 0.0), (0.80, 0.0), (0.80, 0.21), (0.16, 0.17))],
                  fill=(236, 224, 196, 255))
        for u in (0.16, 0.32, 0.48, 0.64, 0.80):
            d.line([pt(u, -0.02, a), pt(u, 0.2, a)], fill=(142, 106, 70, 255), width=k)
        d.line([pt(0.16, 0.19, a), pt(0.80, 0.21, a)], fill=(142, 106, 70, 255), width=k)
        d.line([pt(0, 0, a), pt(0.84, 0, a)], fill=(92, 60, 38, 255), width=int(k * 1.8))
    x, y = pt(0, 0, 0)
    d.ellipse((x - 3 * k, y - 3 * k, x + 3 * k, y + 3 * k), fill=(74, 48, 32, 255))
    d.ellipse((x - 1.5 * k, y - 2 * k, x + 1 * k, y + 0.5 * k), fill=(150, 108, 70, 255))
    a = np.asarray(big).astype(float).reshape(h, k, w, k, 4)
    cov = a[..., 3].mean((1, 3)) / 255
    col = (a[..., :3] * a[..., 3:]).sum((1, 3)) / np.maximum(a[..., 3].sum((1, 3)), 1)[..., None]
    op = cov >= 0.45
    p = np.pad(op, 1)
    ring = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~op
    ring[[0, -1]] = ring[:, [0, -1]] = False
    rgba[ring] = (48, 34, 28, 255)
    rgba[op, :3], rgba[op, 3] = np.round(col[op] / 10) * 10, 255
    mask[op | ring] = 0
