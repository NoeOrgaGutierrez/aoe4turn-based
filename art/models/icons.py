"""Iconos de interfaz (T023): icono de aldeano para el indicador de producción.
T036: el resto de iconos, retratos y paneles de la interfaz viven en `assets/art/ui/`; sin Blender los
genera `art/gen_us5.gd`. Sin Blender, `art/gen_us2.gd` genera `icon/villager`."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import common  # noqa: E402

CATEGORY = "icon"
FRAME = (24, 24)
ANCHOR = (12, 12)


def _villager(ctx):
    bpy = ctx.bpy
    bpy.ops.mesh.primitive_uv_sphere_add(location=(0, 0, 0.7))
    head = bpy.context.active_object
    head.scale = (0.18, 0.18, 0.18)
    bpy.ops.mesh.primitive_cube_add(location=(0, 0, 0.3))
    body = bpy.context.active_object
    body.scale = (0.2, 0.12, 0.3)
    return [head, body]


def build(ctx):
    common.render_strip(ctx, "villager", FRAME, lambda _i: _villager(ctx), 1, anchor=ANCHOR)
