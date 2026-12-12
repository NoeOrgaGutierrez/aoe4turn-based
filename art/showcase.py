"""Hoja de muestra del aldeano (014, FR-004, FR-014, R4): `blender --background --python art/showcase.py`.

Pone los fotogramas de `assets/art/unit/villager_*.png` sobre casillas de hierba de 64×32 (la
resolución decidida) y guarda en `specs/014-arte-estilo-caballero/showcase/`:

- `aldeano_direcciones.png`: una fila por animación y una columna por dirección (fotograma 1).
- `aldeano_animaciones.png`: una fila por animación y una columna por fotograma (de frente).
- `aldeano_equipo_x4.png`: las direcciones con la máscara de equipo teñida de azul.

Cada una a tamaño real (`.png`) y ampliada ×4 (`_x4.png`) para revisarla. Solo numpy y `bpy`.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common  # noqa: E402
import style  # noqa: E402

OUT = os.path.join(common.ROOT, "specs", "014-arte-estilo-caballero", "showcase")
ANIMS = ("idle", "walk", "chop", "berries", "mine", "build", "farm",
         "walk_wood", "walk_food", "walk_gold", "walk_stone")
FRONT = 7          # fila de la dirección (1, 1): mira hacia la cámara
TEAM = (0.20, 0.38, 0.85)
CELL_W, CELL_H = style.TILE_W, 72          # casilla de 64×32 con sitio para el personaje encima
CENTER = (CELL_W // 2, 52)                 # centro de la casilla (donde pisa el aldeano)
GRASS = [tuple(c / 255.0 for c in style.PALETTE_COLORS[i]) for i in (11, 11, 10)]
BG = (0.12, 0.10, 0.09, 1.0)


def _tile(variant):
    """Una casilla de hierba en rombo de TILE_W×TILE_H dentro de una celda."""
    cell = np.zeros((CELL_H, CELL_W, 4), dtype=np.float32)
    cell[:] = BG
    hw, hh = style.TILE_W / 2.0, style.TILE_H / 2.0
    ys, xs = np.mgrid[0:CELL_H, 0:CELL_W]
    inside = (np.abs(xs + 0.5 - CENTER[0]) / hw + np.abs(ys + 0.5 - CENTER[1]) / hh) <= 1.0
    col = np.array(GRASS[variant % 3] + (1.0,), dtype=np.float32)
    cell[inside] = col
    return cell


def _blit(dst, src, x0, y0, tint=None):
    """Pega `src` (RGBA, alfa 0/1) sobre `dst` en (x0, y0), recortando lo que se salga."""
    h, w = src.shape[:2]
    ys, xs = max(0, -y0), max(0, -x0)
    ye, xe = min(h, dst.shape[0] - y0), min(w, dst.shape[1] - x0)
    if ye <= ys or xe <= xs:
        return
    s = src[ys:ye, xs:xe]
    d = dst[y0 + ys:y0 + ye, x0 + xs:x0 + xe]
    m = s[:, :, 3:4] > 0.5
    d[:] = np.where(m, s, d)


def _load(entry_key, catalog):
    e = catalog[entry_key]
    path = os.path.join(common.ROOT, e["sheet"].replace("res://", ""))
    sheet = common._read_rgba(__import__("bpy"), path)
    mask = None
    if "mask" in e:
        mask = common._read_rgba(__import__("bpy"), os.path.join(common.ROOT, e["mask"].replace("res://", "")))
    return e, sheet, mask


def _frame(e, sheet, mask, d, i, team=False):
    w, h = (int(v) for v in e["frame_size"])
    cell = sheet[d * h:(d + 1) * h, i * w:(i + 1) * w].copy()
    if team and mask is not None:
        m = mask[d * h:(d + 1) * h, i * w:(i + 1) * w, 3] > 0.5
        cell[m, :3] = cell[m, :3] * 0.5 + np.array(TEAM, dtype=np.float32) * 0.5
        cell[m, :3] = np.array(TEAM, dtype=np.float32) * (0.55 + 0.45 * cell[m, :3].mean(axis=1, keepdims=True))
    return cell, e["anchor"]


def _compose(catalog, cols, pick, team=False):
    """Compone una hoja de filas = animaciones y `cols` columnas; `pick(e, c)` da (dirección, fotograma)."""
    sheet = np.zeros((CELL_H * len(ANIMS), CELL_W * cols, 4), dtype=np.float32)
    for r, anim in enumerate(ANIMS):
        e, s, m = _load("unit/villager_" + anim, catalog)
        for c in range(cols):
            x0, y0 = c * CELL_W, r * CELL_H
            sheet[y0:y0 + CELL_H, x0:x0 + CELL_W] = _tile(r + c)
            d, i = pick(e, c)
            if i is None:
                continue
            cell, anchor = _frame(e, s, m, d, i, team)
            _blit(sheet, cell, x0 + CENTER[0] - int(anchor[0]), y0 + CENTER[1] - int(anchor[1]))
    return sheet


def _save(bpy, name, arr):
    os.makedirs(OUT, exist_ok=True)
    common._write_png(bpy, name, arr, os.path.join(OUT, name + ".png"))
    big = np.repeat(np.repeat(arr, 4, axis=0), 4, axis=1)
    common._write_png(bpy, name + "_x4", big, os.path.join(OUT, name + "_x4.png"))


def main():
    import bpy
    with open(common.CATALOG, encoding="utf-8") as f:
        catalog = json.load(f)
    _save(bpy, "aldeano_direcciones", _compose(
        catalog, 8, lambda e, c: (c, min(1, int(e["frames"]) - 1))))
    _save(bpy, "aldeano_animaciones", _compose(
        catalog, 6, lambda e, c: (FRONT, c if c < int(e["frames"]) else None)))
    team = _compose(catalog, 8, lambda e, c: (c, min(1, int(e["frames"]) - 1)), team=True)
    big = np.repeat(np.repeat(team, 4, axis=0), 4, axis=1)
    common._write_png(bpy, "aldeano_equipo_x4", big, os.path.join(OUT, "aldeano_equipo_x4.png"))
    print("Hojas de muestra en", OUT)


if __name__ == "__main__":
    main()
