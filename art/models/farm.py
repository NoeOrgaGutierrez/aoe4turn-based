"""Granja 3×3 (T019): `building/farm` (3 etapas de obra + sembrada) y los estados de cultivo
`building/farm_planted|growing|ready|depleted` (FR-018). Sin Blender, `art/gen_us2.gd` produce
las mismas claves."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import common  # noqa: E402

CATEGORY = "building"
FRAME = (192, 112)  # (3+3)·32 de ancho; el rombo del suelo mide 96 de alto
ANCHOR = (96, 64)
STATES = ("planted", "growing", "ready", "depleted")
CROP_HEIGHT = (0.1, 0.25, 0.4, 0.0)


def _plot(ctx, rows, crop):
    bpy = ctx.bpy
    bpy.ops.mesh.primitive_plane_add(size=3.0)
    soil = bpy.context.active_object
    mat = bpy.data.materials.new("soil")
    mat.diffuse_color = tuple(ctx.palette["dirt"]) + (1.0,)
    soil.data.materials.append(mat)
    objs = [soil]
    if crop <= 0:
        return objs
    for r in range(rows):
        for c in range(6):
            bpy.ops.mesh.primitive_cylinder_add(
                location=(-1.2 + c * 0.48, -1.2 + r * 2.4 / max(rows - 1, 1), crop / 2))
            plant = bpy.context.active_object
            plant.scale = (0.05, 0.05, crop / 2)
            objs.append(plant)
    return objs


def build(ctx):
    common.render_strip(ctx, "farm", FRAME,
                        lambda i: _plot(ctx, 2 + 2 * i, CROP_HEIGHT[0] if i == 3 else 0), 4, anchor=ANCHOR)
    for state, height in zip(STATES, CROP_HEIGHT):
        common.render_strip(ctx, "farm_" + state, FRAME, lambda _i, h=height: _plot(ctx, 8, h), 1,
                            anchor=ANCHOR)
