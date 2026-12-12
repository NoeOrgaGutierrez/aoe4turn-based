"""Aldeano (T024): 8 direcciones × reposo, caminar, talar, bayas, picar, construir, cultivar y
caminar con carga (madera, comida, oro, piedra). Claves `unit/villager_<animación>`.

Cada hoja tiene una fila por dirección (orden de `SpriteAnimator.DIRECTIONS`) y una columna por
fotograma; el fotograma mide 48×56 con el anclaje en los pies (24, 46). La túnica usa el material
`team` para generar la máscara de color de equipo (FR-019/020). Se renderiza fotograma a
fotograma girando el modelo (no la cámara) y se compone la hoja.
Sin Blender, `godot --headless --script art/gen_us3.gd` produce las mismas hojas y claves.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import common  # noqa: E402

CATEGORY = "unit"
FRAME = (48, 56)
ANCHOR = (24, 46)
# Ángulo de giro (grados) por fila: mismo orden que SpriteAnimator.DIRECTIONS.
DIRECTION_YAW = (-45.0, -90.0, -135.0, 180.0, 135.0, 90.0, 45.0, 0.0)
# animación: (fotogramas, fps, herramienta, carga)
STATES = {
    "idle": (2, 2.0, "", ""),
    "walk": (6, 10.0, "", ""),
    "chop": (4, 6.0, "axe", ""),
    "berries": (4, 5.0, "berries", ""),
    "mine": (4, 6.0, "pick", ""),
    "build": (4, 6.0, "hammer", ""),
    "farm": (4, 5.0, "hoe", ""),
    "walk_wood": (6, 10.0, "", "wood"),
    "walk_food": (6, 10.0, "", "food"),
    "walk_gold": (6, 10.0, "", "gold"),
    "walk_stone": (6, 10.0, "", "stone"),
}
CARRY_COLOR = {"wood": (0.5, 0.34, 0.18), "food": (0.77, 0.2, 0.31),
               "gold": (0.94, 0.78, 0.2), "stone": (0.59, 0.59, 0.62)}


def _part(ctx, loc, scale, color, name="part"):
    bpy = ctx.bpy
    bpy.ops.mesh.primitive_cube_add(location=loc)
    obj = bpy.context.active_object
    obj.scale = scale
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = tuple(color) + (1.0,)
    obj.data.materials.append(mat)
    return obj


def _figure(ctx, anim, phase, yaw):
    """Objetos del aldeano en la fase 0..1 de la animación `anim`, girado `yaw` grados."""
    _frames, _fps, tool, carry = STATES[anim]
    swing = math.sin(phase * math.tau)
    moving = anim.startswith("walk")
    bob = abs(swing) * 0.05 if moving else 0.0
    objs = []
    for side in (-1.0, 1.0):  # piernas
        objs.append(_part(ctx, (0.08 * side, swing * 0.12 * side if moving else 0.0, 0.2 + bob),
                          (0.05, 0.05, 0.2), (0.38, 0.31, 0.23), "legs"))
    objs.append(_part(ctx, (0, 0, 0.62 + bob), (0.14, 0.09, 0.22), (0.21, 0.35, 0.8), "team"))  # túnica
    objs.append(_part(ctx, (0, 0, 0.98 + bob), (0.1, 0.1, 0.1), (0.94, 0.8, 0.65), "head"))
    for side in (-1.0, 1.0):  # brazos
        objs.append(_part(ctx, (0.2 * side, 0.05 if moving else 0.0, 0.62 + bob),
                          (0.04, 0.04, 0.17), (0.94, 0.8, 0.65), "arms"))
    if tool:
        lift = 0.3 + 0.5 * (1.0 - phase * phase)  # sube y golpea
        objs.append(_part(ctx, (0.22, 0.15, 0.7 + lift * 0.3), (0.03, 0.03, 0.3), (0.43, 0.3, 0.16), "tool"))
        objs.append(_part(ctx, (0.22, 0.15, 0.95 + lift * 0.3), (0.09, 0.03, 0.06), (0.69, 0.7, 0.75), "tool"))
    if carry:
        objs.append(_part(ctx, (0, -0.16, 0.7 + bob), (0.12, 0.08, 0.12), CARRY_COLOR[carry], "carry"))
    for o in objs:
        o.rotation_euler = (0, 0, math.radians(yaw))
        o.location = _rotate(o.location, yaw)
    return objs


def _rotate(loc, yaw):
    a = math.radians(yaw)
    return (loc[0] * math.cos(a) - loc[1] * math.sin(a), loc[0] * math.sin(a) + loc[1] * math.cos(a), loc[2])


def build(ctx):
    w, h = FRAME
    for anim, (frames, fps, _tool, _carry) in STATES.items():
        # Una hoja por animación: se renderiza cada (dirección, fotograma) y se compone.
        common.render_grid(ctx, "villager_" + anim, FRAME, frames, 8,
                           lambda d, i, a=anim, n=frames: _figure(ctx, a, i / n, DIRECTION_YAW[d]),
                           fps=fps, loop=True, anchor=ANCHOR, team_mask=True)
