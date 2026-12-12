"""Efectos breves (T041, FR-029): polvo, astillas y chispas, una tira de fotogramas cada uno.
El juego dibuja una versión procedural equivalente (`src/ui/art/world_effects.gd`) si la hoja
aún no se ha generado."""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import common  # noqa: E402

CATEGORY = "effect"
FRAME = (64, 48)
ANCHOR = (32, 40)
FRAMES = 6

# clave -> (fotogramas, fps, bucle)
STATES = {"dust": (FRAMES, 8, False), "chips": (FRAMES, 8, False), "sparks": (FRAMES, 8, False)}
PARTICLES = {"dust": 6, "chips": 7, "sparks": 6}


def _burst(ctx, name, i):
    bpy = ctx.bpy
    k = i / max(FRAMES - 1, 1)
    rng = random.Random(common.SEED + i)  # determinista
    objs = []
    for n in range(PARTICLES[name]):
        ang = n * math.tau / PARTICLES[name] + 0.4
        if name == "chips":
            x, y, z = math.cos(ang) * 0.4 * k, math.sin(ang) * 0.4 * k, 0.3 + 0.4 * math.sin(k * math.pi)
            size = 0.05
        elif name == "sparks":
            x, y, z = math.cos(ang) * 0.6 * math.sqrt(k), math.sin(ang) * 0.6 * math.sqrt(k), 0.35
            size = 0.04 * (1.0 - 0.5 * k)
        else:
            x, y, z = math.cos(ang) * 0.35 * (0.4 + k), math.sin(ang) * 0.35 * (0.4 + k), 0.1 + 0.15 * k
            size = 0.07 + 0.08 * k
        bpy.ops.mesh.primitive_ico_sphere_add(radius=size * (0.9 + 0.2 * rng.random()), location=(x, y, z))
        objs.append(bpy.context.active_object)
    return objs


def build(ctx):
    for name, (frames, fps, _loop) in STATES.items():
        common.render_strip(ctx, name, FRAME, lambda i, n=name: _burst(ctx, n, i), frames,
                            fps=fps, anchor=ANCHOR)
