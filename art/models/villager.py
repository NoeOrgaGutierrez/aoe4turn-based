"""Aldeano con el estilo del caballero (014, T009): 8 direcciones × reposo, caminar, talar, bayas,
picar, construir, cultivar y caminar con carga (madera, comida, oro, piedra). Claves
`unit/villager_<animación>`.

Cada hoja tiene una fila por dirección (orden de `SpriteAnimator.DIRECTIONS`) y una columna por
fotograma; el fotograma mide 48×56 con el anclaje en los pies (24, 46). La túnica usa el material
`team` (blanco) para generar la máscara de color de equipo. Se renderiza fotograma a fotograma
girando el modelo (no la cámara). Modelado con los helpers de `art/kit.py` (biseles, materiales
Principled); las piezas se posicionan a mano porque la pasada de máscara solo admite mallas.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import common  # noqa: E402
import kit  # noqa: E402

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
SKIN = (0.86, 0.62, 0.45)
HAIR = (0.25, 0.14, 0.07)
PANTS = (0.30, 0.24, 0.18)
BOOT = (0.18, 0.10, 0.05)
BELT = (0.22, 0.12, 0.05)
WOOD = (0.43, 0.30, 0.16)
STEEL = (0.72, 0.74, 0.78)
TUNIC = (0.25, 0.4, 0.78)  # azul base; la máscara `team` lo sustituye por el color de equipo
SLEEVE = (0.62, 0.52, 0.36)
BERRY = (0.77, 0.2, 0.31)
SCALE = 0.72  # el modelo mide ~1,5 m: se reduce para que quepa en el fotograma de 48×56


def _rot_x(y, z, a):
    """Gira el punto (y, z) un ángulo `a` alrededor del eje X."""
    return y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)


def _limb(m, top, length, width, ang, side_x):
    """Miembro (caja) que cuelga de la articulación a altura `top` y se balancea `ang` rad en X."""
    cy, cz = _rot_x(0.0, -length / 2.0, ang)
    return kit.cube(m, (width, width, length), loc=(side_x, cy, top + cz), rot=(ang, 0, 0))


def _figure(ctx, anim, phase, yaw):
    """Objetos (solo mallas) del aldeano en la fase 0..1 de `anim`, girado `yaw` grados."""
    _frames, _fps, tool, carry = STATES[anim]
    swing = math.sin(phase * math.tau)
    moving = anim.startswith("walk")
    bob = abs(swing) * 0.04 if moving else (swing * 0.012 if anim == "idle" else 0.0)
    legs = 0.45 * swing if moving else 0.0
    arm_s = -0.5 * swing if moving else 0.0
    skin = kit.material("skin", SKIN, rough=0.6, sheen=0.2)
    hair = kit.material("hair", HAIR, rough=0.8)
    pants = kit.material("pants", PANTS, rough=0.85)
    boot = kit.material("boot", BOOT, rough=0.7)
    belt = kit.material("belt", BELT, rough=0.6)
    wood = kit.material("wood", WOOD, rough=0.8, bump=30)
    cloth = kit.material("sleeve", SLEEVE, rough=0.9, sheen=0.5)
    objs = []
    for s in (-1.0, 1.0):  # piernas y botas
        a = legs * s
        objs.append(_limb(pants, 0.40 + bob, 0.34, 0.11, a, 0.08 * s))
        by, bz = _rot_x(0.02, -0.36, a)
        objs.append(kit.cube(boot, (0.12, 0.2, 0.1), loc=(0.08 * s, by, 0.40 + bob + bz), rot=(a, 0, 0)))
    z0 = 0.40 + bob
    objs.append(kit.cube(kit.material("team", TUNIC, rough=0.85, sheen=0.5), (0.34, 0.2, 0.44), loc=(0, 0, z0 + 0.22)))  # túnica
    objs.append(kit.cube(belt, (0.36, 0.22, 0.05), loc=(0, 0, z0 + 0.06)))
    objs.append(kit.cube(skin, (0.1, 0.1, 0.07), loc=(0, 0, z0 + 0.47)))  # cuello
    objs.append(kit.sphere(skin, 0.13, loc=(0, 0, z0 + 0.64)))
    objs.append(kit.sphere(hair, 0.138, loc=(0, -0.03, z0 + 0.68), scale=(1, 1, 0.8)))
    objs.append(kit.cube(skin, (0.05, 0.05, 0.05), loc=(0, 0.12, z0 + 0.62)))  # nariz
    # Brazos: balanceo al andar; con herramienta el derecho golpea; con carga, ambos al frente.
    swing_arm = -2.0 + 1.6 * math.sin(phase * math.pi)
    for s in (-1.0, 1.0):
        a = arm_s * s
        if tool and s > 0:
            a = swing_arm
        elif tool:
            a = -1.0
        elif carry:
            a = -1.1
        objs.append(_limb(cloth, z0 + 0.42, 0.26, 0.09, a, 0.22 * s))
        hy, hz = _rot_x(0.0, -0.29, a)
        objs.append(kit.sphere(skin, 0.055, loc=(0.22 * s, hy, z0 + 0.42 + hz)))
    if tool:
        a = swing_arm
        hy, hz = _rot_x(0.0, -0.29, a)
        base = (0.22, hy, z0 + 0.42 + hz)
        ty, tz = _rot_x(0.0, 0.25, a)  # el mango sale de la mano hacia delante del brazo
        objs.append(kit.cube(wood, (0.04, 0.04, 0.5), loc=(base[0], base[1] + ty, base[2] + tz),
                             rot=(a, 0, 0)))
        hdy, hdz = _rot_x(0.0, 0.5, a)
        scales = {"axe": (0.05, 0.16, 0.1), "pick": (0.05, 0.28, 0.05), "hammer": (0.1, 0.1, 0.1),
                  "hoe": (0.05, 0.14, 0.04), "berries": (0.12, 0.12, 0.06)}
        berries = tool == "berries"
        mat = kit.material("head", BERRY if berries else STEEL, metal=0.0 if berries else 0.9, rough=0.3)
        objs.append(kit.cube(mat, scales[tool], loc=(base[0], base[1] + hdy, base[2] + hdz)))
    if carry:
        mat = kit.material("carry", CARRY_COLOR[carry], rough=0.5, metal=0.8 if carry == "gold" else 0.0)
        objs.append(kit.cube(mat, (0.26, 0.2, 0.18), loc=(0, 0.2, z0 + 0.3)))
    for o in objs:
        o.rotation_euler = (o.rotation_euler[0], o.rotation_euler[1], math.radians(yaw))
        o.location = _rotate(o.location, yaw)
        o.location = (o.location[0] * SCALE, o.location[1] * SCALE, o.location[2] * SCALE)
        o.scale = (SCALE, SCALE, SCALE)
    return objs


def _rotate(loc, yaw):
    a = math.radians(yaw)
    return (loc[0] * math.cos(a) - loc[1] * math.sin(a), loc[0] * math.sin(a) + loc[1] * math.cos(a), loc[2])


def build(ctx):
    for anim, (frames, fps, _tool, _carry) in STATES.items():
        common.render_grid(ctx, "villager_" + anim, FRAME, frames, 8,
                           lambda d, i, a=anim, n=frames: _figure(ctx, a, i / n, DIRECTION_YAW[d]),
                           fps=fps, loop=True, anchor=ANCHOR, team_mask=True)
