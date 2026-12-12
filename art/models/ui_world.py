"""Modelos de interfaz sobre el mundo (T031, FR-024/026): elipse de selección con máscara de
equipo, resaltado, marcador de casilla, marcadores de orden (mover, recolectar, construir) y
bandera del punto de reunión. Cada hoja es una tira de fotogramas animada.
El juego dibuja una versión procedural equivalente si la hoja aún no se ha generado."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import common  # noqa: E402

CATEGORY = "icon"
FRAME = (64, 48)
ANCHOR = (32, 40)
FRAMES = 6

# clave -> (fotogramas, fps, bucle)
STATES = {
    "select_ellipse": (1, 1, True),
    "highlight": (1, 1, True),
    "tile_mark": (1, 1, True),
    "marker_move": (FRAMES, 6, False),
    "marker_gather": (FRAMES, 6, False),
    "marker_build": (FRAMES, 6, False),
    "marker_rally": (FRAMES, 6, True),
}


def _ring(ctx, radius, height=0.02, scale_y=1.0):
    bpy = ctx.bpy
    bpy.ops.mesh.primitive_torus_add(major_radius=radius, minor_radius=0.03, location=(0, 0, height))
    obj = bpy.context.active_object
    obj.scale = (1.0, scale_y, 1.0)
    return [obj]


def _marker(ctx, name, i):
    bpy = ctx.bpy
    k = i / max(FRAMES - 1, 1)
    if name == "marker_move":
        return _ring(ctx, 0.5 * (1.0 - 0.6 * k))
    if name == "marker_gather":
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.25, depth=0.4,
                                        location=(0, 0, 0.3 + 0.1 * math.sin(k * math.pi)))
        return [bpy.context.active_object]
    if name == "marker_build":
        bpy.ops.mesh.primitive_cube_add(location=(0, 0, 0.5 + 0.2 * abs(math.sin(k * math.pi * 2))))
        head = bpy.context.active_object
        head.scale = (0.25, 0.1, 0.1)
        return [head]
    bpy.ops.mesh.primitive_cylinder_add(radius=0.02, depth=0.9, location=(0, 0, 0.45))
    pole = bpy.context.active_object
    bpy.ops.mesh.primitive_plane_add(size=0.3, location=(0.15, 0.03 * math.sin(k * math.tau), 0.75))
    return [pole, bpy.context.active_object]


def build(ctx):
    for name, (frames, _fps, _loop) in STATES.items():
        if frames == 1:
            common.render_strip(ctx, name, FRAME, lambda _i: _ring(ctx, 0.5), 1, anchor=ANCHOR)
        else:
            common.render_strip(ctx, name, FRAME, lambda i, n=name: _marker(ctx, n, i), frames, anchor=ANCHOR)
