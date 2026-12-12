"""Terreno (T012): 3 hierbas, tierra y agua con 16 máscaras de orilla por vecinos.

Sin Blender, `godot --headless --script art/gen_us1.gd` produce las mismas hojas (mismo catálogo).
Fotogramas del agua: máscara de 4 bits (+x=1, +y=2, -x=4, -y=8), igual que `ArtVariation.shore_mask`.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import common  # noqa: E402

CATEGORY = "terrain"
# estado -> (fotogramas, direcciones)
STATES = {"grass_0": (1, 1), "grass_1": (1, 1), "grass_2": (1, 1), "dirt": (1, 1), "water": (16, 1)}
TILE = (common.TILE_W, common.TILE_H)
ANCHOR = (common.TILE_W // 2, common.TILE_H // 2)


def _material(bpy, name, color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = tuple(color) + (1.0,)
    return mat


def _tile(ctx, name, color, shore_bits=0):
    """Casilla de 1 m (plano) y, por cada bit de orilla, una franja de arena junto a ese borde."""
    bpy = ctx.bpy
    objs = []
    bpy.ops.mesh.primitive_plane_add(size=1.0)
    base = bpy.context.active_object
    base.data.materials.append(_material(bpy, name, color))
    objs.append(base)
    # borde (dx, dy) de cada bit en el plano del mundo: +x, +y, -x, -y
    edges = {1: (0.5, 0.0), 2: (0.0, 0.5), 4: (-0.5, 0.0), 8: (0.0, -0.5)}
    for bit, (ex, ey) in edges.items():
        if shore_bits & bit:
            bpy.ops.mesh.primitive_plane_add(size=1.0, location=(ex * 0.8, ey * 0.8, 0.01))
            strip = bpy.context.active_object
            strip.scale = (0.2 if ex else 1.0, 0.2 if ey else 1.0, 1.0)
            strip.data.materials.append(_material(bpy, "sand", (0.84, 0.77, 0.56)))
            objs.append(strip)
    return objs


def build(ctx):
    pal = ctx.palette
    shades = [pal["grass"], tuple(c * 0.9 for c in pal["grass"]), pal["grass_dark"]]
    for i, col in enumerate(shades):
        common.render_strip(ctx, "grass_%d" % i, TILE, lambda _f, c=col: _tile(ctx, "grass", c), 1,
                            anchor=ANCHOR)
    common.render_strip(ctx, "dirt", TILE, lambda _f: _tile(ctx, "dirt", pal["dirt"]), 1, anchor=ANCHOR)
    common.render_strip(ctx, "water", TILE, lambda m: _tile(ctx, "water", pal["water"], m), 16,
                        anchor=ANCHOR)
