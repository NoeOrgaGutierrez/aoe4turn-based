"""Aldeano en pixel art (014, US1): 8 direcciones × 11 animaciones. Claves `unit/villager_<animación>`.

Modelo: campesino de Quaternius (CC0) montado por `art/character.py`, con las animaciones de UAL1/UAL2
sin retargeting y herramientas/cargas de `villager_props.py` sujetas a la mano o al pecho.
Cada hoja tiene una fila por dirección (orden de `SpriteAnimator.DIRECTIONS`) y una columna por
fotograma; el fotograma mide 48×56 con el anclaje en los pies (24, 46). La túnica usa el material
`team_tunica` para generar la máscara de color de equipo. Se gira el modelo (no la cámara) y se
convierte cada celda a pixel art con `art/pixelize.py` (lo hace `common.render_grid`).
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import character  # noqa: E402
import common  # noqa: E402
import villager_props as props  # noqa: E402

CATEGORY = "unit"
FRAME = (48, 56)
ANCHOR = (24, 46)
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


def pose_for(person, actions, anim, i, frames):
    """Pone la pose del fotograma `i` de `anim`. Con varias acciones (cultivar) se reparten por igual."""
    _root, arms, _meshes = person
    names = STATES[anim][4]
    k = len(names)
    per = max(1, frames // k)
    which = min(i // per, k - 1)
    local = (i - which * per) / float(per)
    character.set_pose(arms, actions[names[which]], local)


def build(ctx):
    actions = character.load_actions()
    person = character.build_person()
    root, arms, meshes = person
    for anim, (frames, fps, tool, carry, _acts) in STATES.items():
        extra = []
        if tool:
            extra += props.make_tool(tool, arms)
        if carry:
            extra += props.make_load(carry, arms)
        shown = meshes + [o for o in extra if o.type == "MESH"]

        def cell(d, i, a=anim, n=frames, shown=shown):
            character.set_yaw(root, DIRECTION_YAW[d])
            pose_for(person, actions, a, i, n)
            return shown

        common.render_grid(ctx, "villager_" + anim, FRAME, frames, 8, cell, fps=fps, loop=True,
                           anchor=ANCHOR, team_mask=True, persistent=True)
        for o in extra:
            ctx.bpy.data.objects.remove(o, do_unlink=True)
