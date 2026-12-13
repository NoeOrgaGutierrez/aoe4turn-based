"""Poses del aldeano (014, US1): 8 direcciones × 11 animaciones. Claves `unit/villager_<animación>`.

Este módulo no escribe hojas: `art/ia/poses.py` lo usa para renderizar las guías que redibuja la IA
(`art/ia/villager.py`).

Modelo: campesino de Quaternius (CC0) montado por `art/character.py`, con las animaciones de UAL1/UAL2
sin retargeting y herramientas/cargas de `villager_props.py` sujetas a la mano o al pecho.
Cada hoja tiene una fila por dirección (orden de `SpriteAnimator.DIRECTIONS`) y una columna por
fotograma; el fotograma mide 64×72 con el anclaje en los pies (32, 56). La túnica usa el material
`team_tunica`, que `poses.py` pinta de azul para reconocer la zona de equipo. Se gira el modelo, no la cámara.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import character  # noqa: E402

FRAME = (64, 72)
ANCHOR = (32, 56)
# Giro (grados) por fila: mismo orden que SpriteAnimator.DIRECTIONS. El modelo de Quaternius mira
# a -Y (hacia la cámara con +45°), 45° más que el aldeano geométrico de la 006.
YAW_OFFSET = 45.0
DIRECTION_YAW = tuple(a + YAW_OFFSET for a in (-45.0, -90.0, -135.0, 180.0, 135.0, 90.0, 45.0, 0.0))
# animación: (fotogramas, fps, herramienta, carga, acciones de UAL1/UAL2 en orden). Mismos fotogramas,
# fps y bucles que el catálogo anterior (SC-004).
STATES = {
    "idle": (2, 2.0, "", "", ("Idle_Loop",)),
    "walk": (6, 10.0, "", "", ("Walk_Loop",)),
    "chop": (4, 6.0, "axe", "", ("TreeChopping_Loop",)),
    "berries": (4, 5.0, "berries", "", ("Farm_Harvest",)),
    "mine": (4, 6.0, "pick", "", ("TreeChopping_Loop",)),
    "build": (4, 6.0, "hammer", "", ("Fixing_Kneeling",)),
    "farm": (4, 5.0, "hoe", "", ("Farm_PlantSeed", "Farm_Harvest")),
    "walk_wood": (6, 10.0, "", "wood", ("Walk_Carry_Loop",)),
    "walk_food": (6, 10.0, "", "food", ("Walk_Carry_Loop",)),
    "walk_gold": (6, 10.0, "", "gold", ("Walk_Carry_Loop",)),
    "walk_stone": (6, 10.0, "", "stone", ("Walk_Carry_Loop",)),
}


LIFT_AXIS = "X"
HAMMER_LIFT = (-110.0, -60.0, 0.0, -45.0)      # grados del brazo en cada fotograma de construir


def raise_arm(arms, degrees):
    """Gira el brazo derecho alrededor del hombro en el eje lateral del personaje."""
    for arm in arms:
        bone = arm.pose.bones.get("upperarm_r")
        if bone is None:
            continue
        m = bone.matrix.copy()
        arm.animation_data.action = None     # si no, el render volvería a la pose original
        pivot = Matrix.Translation(m.translation)
        bone.matrix = pivot @ Matrix.Rotation(math.radians(degrees), 4, LIFT_AXIS) @ pivot.inverted() @ m
    bpy.context.view_layer.update()


def pose_for(person, actions, anim, i, frames):
    """Pone la pose del fotograma `i` de `anim`. Con varias acciones (cultivar) se reparten por igual."""
    _root, arms, _meshes = person
    names = STATES[anim][4]
    k = len(names)
    per = max(1, frames // k)
    which = min(i // per, k - 1)
    local = (i - which * per) / float(per)
    if anim == "build":     # la animación CC0 arrodillado no levanta el martillo: se sube el brazo
        character.set_pose(arms, actions[names[0]], 0.5)
        raise_arm(arms, HAMMER_LIFT[i])
        return
    character.set_pose(arms, actions[names[which]], local)
