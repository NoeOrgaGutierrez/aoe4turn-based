"""Edificios (T018): centro urbano 3×3, casa, aserradero, molino y campamento de minería 2×2.

Cada edificio: `building/<tipo>` = 3 etapas de obra + terminado (4 fotogramas, el orden de
`VisualState.build_stage`) y `building/<tipo>_anim` = 3 fotogramas de animación discreta
(humo, bandera, aspas). El fotograma mide (ancho, alto) = ((sx+sy)·32, (sx+sy)·16 + 96) y el
anclaje es el centro de la huella, de modo que cubre exactamente su casilla (FR-013).
Sin Blender, `godot --headless --script art/gen_us2.gd` produce las mismas hojas y claves.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import common  # noqa: E402

CATEGORY = "building"
# tipo: (huella en casillas, alto del muro)
KINDS = {
    "town_center": ((3, 3), 1.2),
    "house": ((2, 2), 0.8),
    "lumber_camp": ((2, 2), 0.5),
    "mill": ((2, 2), 1.3),
    "mining_camp": ((2, 2), 0.6),
}


def _box(ctx, loc, scale, color):
    bpy = ctx.bpy
    bpy.ops.mesh.primitive_cube_add(location=loc)
    obj = bpy.context.active_object
    obj.scale = scale
    mat = bpy.data.materials.new("b")
    mat.diffuse_color = tuple(color) + (1.0,)
    obj.data.materials.append(mat)
    return obj


def _frame(ctx, kind, stage, anim=0):
    """Objetos del fotograma: stage 0..2 obra, 3 terminado; `anim` desplaza el humo."""
    (sx, sy), wall = KINDS[kind]
    pal = ctx.palette
    objs = [_box(ctx, (0, 0, 0.02), (sx / 2.0, sy / 2.0, 0.02), pal["dirt"])]
    if stage == 0:
        return objs
    height = 0.3 if stage == 1 else wall
    if stage < 3:
        objs.append(_box(ctx, (0, 0, height / 2), (sx * 0.35, sy * 0.35, height / 2), pal["stone"]))
        for cx, cy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):  # andamio
            objs.append(_box(ctx, (cx * sx * 0.42, cy * sy * 0.42, (height + 0.3) / 2),
                             (0.03, 0.03, (height + 0.3) / 2), pal["wood"]))
        return objs
    objs.append(_box(ctx, (0, 0, wall / 2), (sx * 0.4, sy * 0.4, wall / 2), (0.8, 0.74, 0.6)))
    objs.append(_box(ctx, (0, 0, wall + 0.2), (sx * 0.45, sy * 0.45, 0.2), (0.6, 0.25, 0.2)))
    objs.append(_box(ctx, (0.3, 0.3, wall + 0.5 + 0.1 * anim), (0.05, 0.05, 0.15), (0.8, 0.8, 0.85)))
    return objs


def build(ctx):
    for kind, ((sx, sy), _wall) in KINDS.items():
        frame = ((sx + sy) * 32, (sx + sy) * 16 + 96)
        anchor = (frame[0] // 2, (sx + sy) * 8 + 96)
        common.render_strip(ctx, kind, frame, lambda i, k=kind: _frame(ctx, k, i), 4, anchor=anchor)
        common.render_strip(ctx, kind + "_anim", frame, lambda i, k=kind: _frame(ctx, k, 3, i), 3,
                            fps=2.0, anchor=anchor)
