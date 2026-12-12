"""Edificios en pixel art (014, US2, FR-006): centro urbano 3×3, casa, aserradero, molino y
campamento de minería 2×2, modelados con `art/kit.py` (decisión R10: modelado propio).

Cada edificio: `building/<tipo>` = 3 etapas de obra + terminado (4 fotogramas, el orden de
`VisualState.build_stage`) y `building/<tipo>_anim` = 3 fotogramas de animación discreta
(humo, bandera, aspas). El fotograma mide (ancho, alto) = ((sx+sy)·32, (sx+sy)·16 + 96) y el
anclaje es el centro de la huella. La base del edificio mide `FIT` de su huella, de modo que
ni el contorno de 1 px invade las casillas vecinas (SC-005). Las huellas se leen de
`data/buildings.json`. Los elementos de color de equipo (estandartes, toldos) usan un material
`team*`: `render_grid(team_mask=True)` genera su máscara.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import common  # noqa: E402
import kit  # noqa: E402

CATEGORY = "building"
FIT = 0.94           # la base ocupa este tanto por uno de la huella (margen para el contorno)
# tipo: alto del muro (m)
KINDS = ("town_center", "house", "lumber_camp", "mill", "mining_camp")


def footprints():
    path = os.path.join(common.ROOT, "data", "buildings.json")
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    return {k: tuple(data[k]["size"]) for k in KINDS}


def frame_geometry(sx, sy):
    """(tamaño del fotograma, anclaje) de un edificio de sx×sy casillas."""
    n = sx + sy
    return (n * 32, n * 16 + 96), (n * 16, n * 8 + 96)


def mats():
    """Materiales mate del edificio (colores cercanos a la paleta común)."""
    p = common.PALETTE
    return {
        "dirt": kit.material("dirt", (0.3, 0.2, 0.11), rough=1.0),
        "stone": kit.material("stone", (0.32, 0.29, 0.26), rough=0.9),
        "wood": kit.material("wood", (0.25, 0.15, 0.07), rough=0.8),
        "plank": kit.material("plank", (0.36, 0.22, 0.1), rough=0.8),
        "plaster": kit.material("plaster", (0.55, 0.45, 0.32), rough=0.9),
        "roof": kit.material("roof", (0.4, 0.17, 0.1), rough=0.8),
        "thatch": kit.material("thatch", (0.45, 0.33, 0.14), rough=1.0),
        "gold": kit.material("gold", p["gold"], metal=0.4, rough=0.5),
        "smoke": kit.material("smoke", (0.6, 0.6, 0.62), rough=1.0),
        "team": kit.team_material("team"),
    }


def _base(m, sx, sy, objs):
    """Losa de tierra que marca la huella exacta (un poco más pequeña que ella)."""
    objs.append(kit.cube(m["dirt"], (sx * FIT, sy * FIT, 0.06), (0, 0, 0.03), bevel=0.0, smooth=False))


def _posts(m, sx, sy, h, objs, inset=0.8):
    for cx in (-1, 1):
        for cy in (-1, 1):
            objs.append(kit.cube(m["wood"], (0.1, 0.1, h), (cx * sx * FIT / 2 * inset, cy * sy * FIT / 2 * inset, h / 2)))


def _flag(m, loc, objs, wave=0.0):
    """Mástil con estandarte de equipo; `wave` desplaza la punta (animación)."""
    x, y, z = loc
    objs.append(kit.cube(m["wood"], (0.05, 0.05, 0.9), (x, y, z + 0.45)))
    objs.append(kit.cube(m["team"], (0.5 + 0.08 * wave, 0.04, 0.3), (x + 0.28, y, z + 0.72), bevel=0.0))


def _scaffold(m, sx, sy, h, objs):
    _posts(m, sx, sy, h + 0.3, objs, 0.9)
    for z in (h * 0.5, h):
        objs.append(kit.cube(m["plank"], (sx * FIT * 0.9, 0.06, 0.06), (0, -sy * FIT * 0.45, z + 0.2)))
        objs.append(kit.cube(m["plank"], (0.06, sy * FIT * 0.9, 0.06), (-sx * FIT * 0.45, 0, z + 0.2)))


def _construction(m, kind, sx, sy, stage, objs):
    """Etapas 0-2: cimientos, estructura y muros a medias (común a todos los edificios)."""
    if stage == 0:
        for i, (cx, cy) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
            objs.append(kit.cube(m["wood"], (0.08, 0.08, 0.35),
                                 (cx * sx * FIT * 0.4, cy * sy * FIT * 0.4, 0.2)))
        objs.append(kit.cube(m["stone"], (sx * 0.3, sy * 0.3, 0.12), (0, 0, 0.12)))
        return
    h = 0.3 if stage == 1 else 0.7
    objs.append(kit.cube(m["stone"], (sx * FIT * 0.7, sy * FIT * 0.7, 0.3), (0, 0, 0.21)))
    if stage == 2:
        objs.append(kit.cube(m["plaster"], (sx * FIT * 0.62, sy * FIT * 0.62, 0.4), (0, 0, 0.56)))
    _scaffold(m, sx, sy, h, objs)


def _pyramid_roof(m_roof, sx, sy, z, rise, objs, over=1.05):
    r = max(sx, sy) * FIT * over / 2 * math.sqrt(2)
    o = kit.cyl(m_roof, r, rise, (0, 0, z + rise / 2), scale=(sx / max(sx, sy), sy / max(sx, sy), 1),
                rot=(0, 0, math.pi / 4), v=4, r2=0.0, bevel=0.0)
    objs.append(o)


def _finished(m, kind, sx, sy, anim, objs):
    if kind == "town_center":
        objs.append(kit.cube(m["stone"], (sx * FIT * 0.8, sy * FIT * 0.8, 0.5), (0, 0, 0.31)))
        objs.append(kit.cube(m["plaster"], (sx * FIT * 0.72, sy * FIT * 0.72, 0.8), (0, 0, 0.96)))
        _pyramid_roof(m["roof"], sx * 0.8, sy * 0.8, 1.36, 0.9, objs)
        objs.append(kit.cube(m["team"], (sx * FIT * 0.74, 0.06, 0.18), (0, -sy * FIT * 0.37, 1.2), bevel=0.0))
        objs.append(kit.cube(m["wood"], (0.5, 0.06, 0.7), (0, -sy * FIT * 0.37 - 0.02, 0.7)))  # puerta
        objs.append(kit.cube(m["stone"], (0.5, 0.5, 1.1), (sx * FIT * 0.36, sy * FIT * 0.36, 1.1)))
        _flag(m, (0, 0, 2.25), objs, anim - 1)
        _smoke(m, (-0.5, 0.4, 2.0), anim, objs)
    elif kind == "house":
        objs.append(kit.cube(m["plaster"], (sx * FIT * 0.7, sy * FIT * 0.7, 0.7), (0, 0, 0.41)))
        _pyramid_roof(m["roof"], sx, sy, 0.76, 0.75, objs, 1.0)
        objs.append(kit.cube(m["wood"], (0.3, 0.05, 0.45), (0.2, -sy * FIT * 0.35 - 0.01, 0.3)))
        objs.append(kit.cube(m["team"], (0.34, 0.05, 0.26), (-0.35, -sy * FIT * 0.35 - 0.01, 0.45), bevel=0.0))
        objs.append(kit.cube(m["stone"], (0.2, 0.2, 0.55), (0.35, 0.25, 1.15)))
        _smoke(m, (0.35, 0.25, 1.55), anim, objs)
    elif kind == "lumber_camp":
        _posts(m, sx, sy, 0.9, objs, 0.85)
        objs.append(kit.cube(m["plank"], (sx * FIT * 0.86, sy * FIT * 0.86, 0.1), (0, 0, 0.95)))
        objs.append(kit.cube(m["team"], (sx * FIT * 0.86, 0.06, 0.2), (0, -sy * FIT * 0.43, 0.85), bevel=0.0))
        for i in range(4):  # pila de troncos
            objs.append(kit.cyl(m["wood"], 0.11, 0.8, (0.3 + 0.24 * (i % 2), 0.05, 0.12 + 0.2 * (i // 2)),
                                rot=(0, math.pi / 2, 0), v=12))
        objs.append(kit.cube(m["wood"], (0.25, 0.25, 0.3), (-0.4, 0.3, 0.2)))  # tocón de trabajo
        objs.append(kit.cube(m["stone"], (0.05, 0.05, 0.4), (-0.4, 0.3, 0.5), rot=(0, 0.5, 0)))
        _flag(m, (-0.1, 0.3, 1.0), objs, anim - 1)
    elif kind == "mill":
        objs.append(kit.cyl(m["stone"], 0.55, 1.1, (0, 0, 0.61), r2=0.4, v=16))
        objs.append(kit.cyl(m["roof"], 0.55, 0.55, (0, 0, 1.4), r2=0.0, v=16, bevel=0.0))
        objs.append(kit.cube(m["wood"], (0.3, 0.05, 0.5), (0, -0.45, 0.35)))
        objs.append(kit.cube(m["team"], (0.36, 0.05, 0.2), (0, -0.46, 0.8), bevel=0.0))
        hub = (0, -0.5, 1.15)
        for k in range(4):  # aspas: giran 22,5° por fotograma
            a = k * math.pi / 2 + anim * math.pi / 8
            objs.append(kit.cube(m["plank"], (0.1, 0.04, 0.8),
                                 (hub[0] + math.sin(a) * 0.4, hub[1] - 0.04, hub[2] + math.cos(a) * 0.4),
                                 rot=(0, a, 0)))
            objs.append(kit.cube(m["thatch"], (0.28, 0.03, 0.3),
                                 (hub[0] + math.sin(a) * 0.5 + math.cos(a) * 0.15, hub[1] - 0.07,
                                  hub[2] + math.cos(a) * 0.5 - math.sin(a) * 0.15), rot=(0, a, 0), bevel=0.0))
        objs.append(kit.cube(m["wood"], (0.4, 0.4, 0.3), (0.65, 0.55, 0.2)))  # sacos de grano
        objs.append(kit.cube(m["thatch"], (0.3, 0.3, 0.25), (0.6, 0.0 + 0.9, 0.15)))
    elif kind == "mining_camp":
        _posts(m, sx, sy, 0.8, objs, 0.85)
        objs.append(kit.cube(m["plank"], (sx * FIT * 0.86, sy * FIT * 0.86, 0.08), (0, 0, 0.85), rot=(0, 0, 0)))
        objs.append(kit.cube(m["team"], (sx * FIT * 0.86, 0.06, 0.2), (0, -sy * FIT * 0.43, 0.75), bevel=0.0))
        objs.append(kit.cube(m["stone"], (0.45, 0.4, 0.3), (0.3, 0.25, 0.2), rot=(0, 0, 0.5)))
        objs.append(kit.cube(m["stone"], (0.3, 0.3, 0.25), (0.55, -0.05, 0.17), rot=(0, 0, 1.0)))
        objs.append(kit.cube(m["gold"], (0.2, 0.2, 0.18), (-0.3, 0.3, 0.15), rot=(0, 0, 0.8)))
        objs.append(kit.cube(m["wood"], (0.05, 0.05, 0.7), (-0.4, -0.2, 0.4), rot=(0, 0.4, 0)))
        objs.append(kit.cube(m["stone"], (0.3, 0.05, 0.06), (-0.5, -0.2, 0.72), rot=(0, 0.2, 0)))
        _flag(m, (-0.1, 0.3, 0.9), objs, anim - 1)


def _smoke(m, loc, anim, objs):
    """Humo discreto: tres fotogramas con la voluta a distinta altura."""
    x, y, z = loc
    objs.append(kit.cube(m["smoke"], (0.14, 0.14, 0.14), (x, y, z + 0.1 + 0.18 * anim), bevel=0.0, smooth=False))


def build_frame(kind, sx, sy, stage, anim=1):
    """Crea los objetos del fotograma; `stage` 0-2 obra, 3 terminado; `anim` 0-2 (1 = neutro)."""
    m = mats()
    objs = []
    _base(m, sx, sy, objs)
    if stage < 3:
        _construction(m, kind, sx, sy, stage, objs)
    else:
        _finished(m, kind, sx, sy, anim, objs)
    return objs


def build(ctx):
    sizes = footprints()
    for kind in KINDS:
        sx, sy = sizes[kind]
        frame, anchor = frame_geometry(sx, sy)
        common.render_grid(ctx, kind, frame, 4, 1, lambda d, i, k=kind, a=sx, b=sy: build_frame(k, a, b, i),
                           fps=1.0, loop=False, anchor=anchor, team_mask=True)
        common.render_grid(ctx, kind + "_anim", frame, 3, 1,
                           lambda d, i, k=kind, a=sx, b=sy: build_frame(k, a, b, 3, i),
                           fps=2.0, loop=True, anchor=anchor, team_mask=True)
