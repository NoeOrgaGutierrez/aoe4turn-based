"""Modelo mínimo de prueba: casilla de hierba (terreno)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import common  # noqa: E402

CATEGORY = "terrain"
# estado -> (fotogramas, direcciones)
STATES = {"grass_0": (1, 1)}


def build(ctx):
    bpy = ctx.bpy
    bpy.ops.mesh.primitive_plane_add(size=1.0)
    obj = bpy.context.active_object
    mat = bpy.data.materials.new("grass")
    mat.diffuse_color = tuple(ctx.palette["grass"]) + (1.0,)
    obj.data.materials.append(mat)
    for state, (frames, directions) in STATES.items():
        common.render_sheet(ctx, state, (common.TILE_W, common.TILE_H), frames, directions,
                            fps=1.0, loop=False,
                            anchor=(common.TILE_W // 2, common.TILE_H // 2))
