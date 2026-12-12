"""Granja 3×3 en pixel art (014, US2, FR-006): `building/farm` (3 etapas de obra + sembrada) y los
estados de cultivo `building/farm_planted|growing|ready|depleted`. Modelada con `art/kit.py`
(decisión R10). La huella (3×3) se lee de `data/buildings.json`; los surcos de cultivo y el
estandarte de equipo (máscara) usan los mismos materiales que los edificios."""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import common  # noqa: E402
import kit  # noqa: E402

CATEGORY = "building"
FIT = 0.94
STATES = ("planted", "growing", "ready", "depleted")
CROP_HEIGHT = (0.1, 0.25, 0.4, 0.0)
FURROWS = 5


def footprint():
    with open(os.path.join(common.ROOT, "data", "buildings.json"), encoding="utf-8") as f:
        return tuple(json.load(f)["farm"]["size"])


def frame_geometry(sx, sy):
    n = sx + sy
    return (n * 32, n * 16 + 16), (n * 16, n * 8 + 16)


def _mats():
    return {
        "soil": kit.material("soil", (0.22, 0.13, 0.07), rough=1.0),
        "furrow": kit.material("furrow", (0.14, 0.08, 0.04), rough=1.0),
        "wood": kit.material("wood", (0.25, 0.15, 0.07), rough=0.8),
        "plank": kit.material("plank", (0.36, 0.22, 0.1), rough=0.8),
        "green": kit.material("green", (0.12, 0.3, 0.08), rough=0.9),
        "ripe": kit.material("ripe", (0.7, 0.55, 0.12), rough=0.9),
        "team": kit.team_material("team"),
    }


def _field(m, sx, sy, objs):
    objs.append(kit.cube(m["soil"], (sx * FIT, sy * FIT, 0.06), (0, 0, 0.03), bevel=0.0, smooth=False))
    step = sy * FIT * 0.8 / (FURROWS - 1)
    for r in range(FURROWS):  # surcos hundidos visualmente más oscuros
        y = -sy * FIT * 0.4 + r * step
        objs.append(kit.cube(m["furrow"], (sx * FIT * 0.86, 0.1, 0.02), (0, y, 0.07), bevel=0.0, smooth=False))
    # vallas bajas en las esquinas de la parcela y estandarte de equipo
    for cx in (-1, 1):
        for cy in (-1, 1):
            objs.append(kit.cube(m["wood"], (0.08, 0.08, 0.3), (cx * sx * FIT * 0.47, cy * sy * FIT * 0.47, 0.2)))
    objs.append(kit.cube(m["team"], (0.5, 0.04, 0.22), (-sx * FIT * 0.3, -sy * FIT * 0.47, 0.32), bevel=0.0))


def _crops(m, sx, sy, height, color, objs):
    step = sy * FIT * 0.8 / (FURROWS - 1)
    cols = 7
    for r in range(FURROWS):
        y = -sy * FIT * 0.4 + r * step
        for c in range(cols):
            x = -sx * FIT * 0.4 + c * sx * FIT * 0.8 / (cols - 1)
            objs.append(kit.cube(m[color], (0.1, 0.1, height), (x, y, 0.07 + height / 2), bevel=0.0, smooth=False))


def _construction(m, sx, sy, stage, objs):
    if stage == 0:  # estacas sobre el terreno marcado
        objs.append(kit.cube(m["soil"], (sx * FIT, sy * FIT, 0.03), (0, 0, 0.015), bevel=0.0, smooth=False))
        for cx in (-1, 1):
            for cy in (-1, 1):
                objs.append(kit.cube(m["wood"], (0.08, 0.08, 0.35), (cx * sx * FIT * 0.45, cy * sy * FIT * 0.45, 0.2)))
        return
    # etapa 1: parcela y vallado; etapa 2: además, los surcos
    objs.append(kit.cube(m["soil"], (sx * FIT, sy * FIT, 0.06), (0, 0, 0.03), bevel=0.0, smooth=False))
    for cx in (-1, 1):
        for cy in (-1, 1):
            objs.append(kit.cube(m["wood"], (0.08, 0.08, 0.35), (cx * sx * FIT * 0.45, cy * sy * FIT * 0.45, 0.2)))
    objs.append(kit.cube(m["plank"], (sx * FIT * 0.9, 0.05, 0.05), (0, -sy * FIT * 0.45, 0.32)))
    objs.append(kit.cube(m["plank"], (0.05, sy * FIT * 0.9, 0.05), (-sx * FIT * 0.45, 0, 0.32)))
    if stage == 2:
        for r in range(FURROWS):
            y = -sy * FIT * 0.4 + r * sy * FIT * 0.8 / (FURROWS - 1)
            objs.append(kit.cube(m["furrow"], (sx * FIT * 0.86, 0.1, 0.02), (0, y, 0.07), bevel=0.0, smooth=False))


def _frame_objects(sx, sy, mode):
    """`mode`: ("obra", etapa) o ("cultivo", estado)."""
    m = _mats()
    objs = []
    kind, value = mode
    if kind == "obra" and value < 3:
        _construction(m, sx, sy, value, objs)
        return objs
    _field(m, sx, sy, objs)
    if kind == "obra":  # etapa 3: sembrada
        _crops(m, sx, sy, CROP_HEIGHT[0], "green", objs)
        return objs
    height = CROP_HEIGHT[STATES.index(value)]
    if height > 0:
        _crops(m, sx, sy, height, "ripe" if value == "ready" else "green", objs)
    return objs


def build(ctx):
    sx, sy = footprint()
    frame, anchor = frame_geometry(sx, sy)
    common.render_grid(ctx, "farm", frame, 4, 1, lambda d, i: _frame_objects(sx, sy, ("obra", i)),
                       fps=1.0, loop=False, anchor=anchor, team_mask=True)
    for state in STATES:
        common.render_grid(ctx, "farm_" + state, frame, 1, 1,
                           lambda d, i, s=state: _frame_objects(sx, sy, ("cultivo", s)),
                           fps=1.0, loop=False, anchor=anchor, team_mask=True)
