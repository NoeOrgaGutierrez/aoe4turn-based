"""Recursos (T013): árbol (3 variantes + tocón), arbusto de bayas y minas de oro y piedra.

Cada hoja tiene 4 fotogramas, en el orden de `ArtVariation.STAGE_FRAME`:
lleno, medio, bajo y agotado (tocón en los árboles).
Sin Blender, `godot --headless --script art/gen_us1.gd` produce las mismas hojas (mismo catálogo).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import common  # noqa: E402

CATEGORY = "resource"
STATES = {
    "tree_0": (4, 1), "tree_1": (4, 1), "tree_2": (4, 1),
    "berry_bush": (4, 1), "gold_mine": (4, 1), "stone_mine": (4, 1),
}
FRAME = (64, 64)
ANCHOR = (32, 48)  # centro de la casilla dentro del fotograma
SCALES = (1.0, 0.75, 0.5, 0.25)


def _mat(bpy, name, color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = tuple(color) + (1.0,)
    return mat


def _add(ctx, kind, loc, scale, color):
    bpy = ctx.bpy
    if kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(location=loc)
    else:
        bpy.ops.mesh.primitive_cylinder_add(location=loc)
    obj = bpy.context.active_object
    obj.scale = scale
    obj.data.materials.append(_mat(bpy, kind, color))
    return obj


def _tree(ctx, variant):
    pal = ctx.palette
    radius = (0.40 + 0.05 * variant)

    def frame(stage):
        objs = []
        if stage == 3:  # tocón
            objs.append(_add(ctx, "cyl", (0, 0, 0.1), (0.12, 0.12, 0.1), pal["wood"]))
            return objs
        objs.append(_add(ctx, "cyl", (0, 0, 0.35), (0.08, 0.08, 0.35), pal["wood"]))
        s = SCALES[stage]
        objs.append(_add(ctx, "sphere", (0, 0, 0.9 + 0.1 * variant), (radius * s,) * 3, pal["leaf"]))
        return objs
    return frame


def _bush(ctx):
    pal = ctx.palette

    def frame(stage):
        objs = [_add(ctx, "sphere", (0, 0, 0.2), (0.35, 0.35, 0.22), pal["leaf"])]
        for i in range((5, 3, 1, 0)[stage]):
            a = i * 2.4
            objs.append(_add(ctx, "sphere", (0.2 * math.cos(a), 0.2 * math.sin(a), 0.3),
                             (0.05, 0.05, 0.05), (0.78, 0.16, 0.27)))
        return objs
    return frame


def _mine(ctx, gold):
    pal = ctx.palette

    def frame(stage):
        s = SCALES[stage]
        objs = [_add(ctx, "sphere", (0, 0, 0.2 * s), (0.45 * s + 0.05, 0.4 * s + 0.05, 0.3 * s + 0.03),
                     pal["stone"])]
        if gold:
            for i in range((6, 3, 1, 0)[stage]):
                a = i * 1.1
                objs.append(_add(ctx, "sphere", (0.25 * math.cos(a), 0.25 * math.sin(a), 0.25),
                                 (0.07, 0.07, 0.07), pal["gold"]))
        return objs
    return frame


def build(ctx):
    for v in range(3):
        common.render_strip(ctx, "tree_%d" % v, FRAME, _tree(ctx, v), 4, anchor=ANCHOR)
    common.render_strip(ctx, "berry_bush", FRAME, _bush(ctx), 4, anchor=ANCHOR)
    common.render_strip(ctx, "gold_mine", FRAME, _mine(ctx, True), 4, anchor=ANCHOR)
    common.render_strip(ctx, "stone_mine", FRAME, _mine(ctx, False), 4, anchor=ANCHOR)
