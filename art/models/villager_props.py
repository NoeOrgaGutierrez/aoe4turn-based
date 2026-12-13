"""Herramientas y cargas del aldeano (014, FR-003, R1 «Huecos»).

Las animaciones de Quaternius llevan las manos vacías: aquí se modelan con `art/kit.py` las
herramientas (hacha, pico, martillo, azada, cesta de bayas) y las cargas (madera, comida, oro,
piedra) y se sujetan a un hueso del esqueleto, así que siguen la animación. Medidas en metros, a
tamaño real (el aldeano mide 1,8 m; `character.SCALE` lo reduce todo junto).

Este módulo no es un modelo por sí mismo (no tiene `build`): lo usa `art/models/villager.py`.
Cada pieza se modela con el mango a lo largo de +Z y el punto de agarre en el origen; `ORIENT`
la gira para que quede bien en la mano.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import character  # noqa: E402
import kit  # noqa: E402

WOOD = (0.40, 0.27, 0.14)
IRON = (0.62, 0.64, 0.68)
LEATHER = (0.35, 0.20, 0.10)
BERRY = (0.77, 0.12, 0.25)
GOLD = (0.94, 0.75, 0.15)
STONE = (0.58, 0.58, 0.62)
WICKER = (0.72, 0.55, 0.30)

# Giro de la herramienta respecto al hueso de la mano (radianes, XYZ) y desplazamiento local.
ORIENT = {
    "axe": ((math.radians(-90), 0.0, 0.0), (0.0, 0.0, 0.0)),
    "pick": ((math.radians(-90), 0.0, 0.0), (0.0, 0.0, 0.0)),
    "hammer": ((math.radians(-90), 0.0, 0.0), (0.0, 0.0, 0.0)),
    "hoe": ((math.radians(-90), 0.0, 0.0), (0.0, 0.0, 0.0)),
    "berries": ((math.radians(90), 0.0, 0.0), (0.0, 0.16, 0.0)),
}
# Cargas: se cuelgan de la espalda/pecho (hueso, posición y giro local).
PROP_SCALE = 1.35
TOOL_SCALE = {"hoe": 1.0}   # la azada es larga: a 1,6× se sale del fotograma
CARRY_BONE ="spine_03"
CARRY_LOC = (0.0, -0.16, 0.27)   # delante del pecho, entre los brazos
CARRY_ROT = {"wood": (0.0, 0.0, math.radians(90))}   # los troncos van cruzados delante del pecho


def _obj(o, objs):
    objs.append(o)
    return o


def _axe(objs):
    m_wood, m_iron = kit.material("mango", WOOD, rough=0.8), kit.material("hierro", IRON, metal=0.8, rough=0.35)
    _obj(kit.cyl(m_wood, 0.018, 0.65, loc=(0, 0, 0.18), v=10), objs)
    _obj(kit.cube(m_iron, (0.04, 0.17, 0.14), loc=(0, 0.06, 0.46)), objs)


def _pick(objs):
    m_wood, m_iron = kit.material("mango", WOOD, rough=0.8), kit.material("hierro", IRON, metal=0.8, rough=0.35)
    _obj(kit.cyl(m_wood, 0.018, 0.65, loc=(0, 0, 0.18), v=10), objs)
    _obj(kit.cube(m_iron, (0.04, 0.46, 0.05), loc=(0, 0, 0.5)), objs)
    _obj(kit.cube(m_iron, (0.04, 0.06, 0.10), loc=(0, 0, 0.5)), objs)


def _hammer(objs):
    m_wood, m_iron = kit.material("mango", WOOD, rough=0.8), kit.material("hierro", IRON, metal=0.8, rough=0.35)
    _obj(kit.cyl(m_wood, 0.02, 0.42, loc=(0, 0, 0.08), v=10), objs)
    _obj(kit.cube(m_iron, (0.10, 0.18, 0.10), loc=(0, 0, 0.32)), objs)


def _hoe(objs):
    m_wood, m_iron = kit.material("mango", WOOD, rough=0.8), kit.material("hierro", IRON, metal=0.8, rough=0.35)
    _obj(kit.cyl(m_wood, 0.018, 0.85, loc=(0, 0, 0.25), v=10), objs)
    _obj(kit.cube(m_iron, (0.03, 0.16, 0.09), loc=(0, 0.07, 0.67), rot=(math.radians(-35), 0, 0)), objs)


def _berries(objs):
    """Cesta de mimbre con bayas, agarrada por el asa."""
    m_w, m_b = kit.material("mimbre", WICKER, rough=0.9), kit.material("baya", BERRY, rough=0.35)
    _obj(kit.cyl(m_w, 0.13, 0.12, loc=(0, 0.0, 0.0), r2=0.16, v=16), objs)
    for k in range(7):
        a = k * 2.4
        r = 0.08 * ((k % 3) / 2.0)
        _obj(kit.sphere(m_b, 0.035, loc=(r * math.cos(a), r * math.sin(a), 0.07 + 0.01 * (k % 2))), objs)


TOOLS = {"axe": _axe, "pick": _pick, "hammer": _hammer, "hoe": _hoe, "berries": _berries}


def _wood(objs):
    """Haz de troncos atados."""
    m_w = kit.material("tronco", WOOD, rough=0.9)
    m_r = kit.material("cuerda", LEATHER, rough=0.9)
    for i, (x, z) in enumerate(((-0.07, 0.0), (0.07, 0.0), (0.0, 0.12))):
        _obj(kit.cyl(m_w, 0.065, 0.55, loc=(x, 0, z), rot=(math.radians(90), 0, 0), v=12), objs)
    _obj(kit.cyl(m_r, 0.115, 0.04, loc=(0, 0, 0.05), rot=(math.radians(90), 0, 0), v=12), objs)


def _food(objs):
    """Saco de grano atado."""
    m_s = kit.material("saco", (0.78, 0.66, 0.42), rough=0.95)
    m_r = kit.material("cuerda", LEATHER, rough=0.9)
    _obj(kit.sphere(m_s, 0.16, scale=(1.0, 0.8, 1.15)), objs)
    _obj(kit.cyl(m_r, 0.06, 0.04, loc=(0, 0, 0.17), v=10), objs)


def _gold(objs):
    """Bolsa con lingotes de oro."""
    m_g = kit.material("oro", GOLD, metal=1.0, rough=0.25)
    for i, x in enumerate((-0.1, 0.0, 0.1)):
        _obj(kit.cube(m_g, (0.08, 0.2, 0.06), loc=(x, 0, 0.05 * (i % 2))), objs)
    _obj(kit.cube(m_g, (0.1, 0.2, 0.06), loc=(0, 0, 0.1), rot=(0, 0, 0)), objs)


def _stone(objs):
    """Bloques de piedra."""
    m_s = kit.material("piedra", STONE, rough=0.9)
    _obj(kit.cube(m_s, (0.2, 0.2, 0.16), loc=(-0.07, 0, 0.0), rot=(0, 0, 0.3)), objs)
    _obj(kit.cube(m_s, (0.17, 0.17, 0.14), loc=(0.09, 0.02, 0.0), rot=(0, 0, -0.4)), objs)
    _obj(kit.cube(m_s, (0.16, 0.16, 0.12), loc=(0.0, 0.0, 0.14), rot=(0, 0, 0.8)), objs)


LOADS = {"wood": _wood, "food": _food, "gold": _gold, "stone": _stone}


def make_tool(kind, arms):
    """Crea la herramienta `kind` y la sujeta a la mano derecha. Devuelve sus objetos."""
    objs = []
    TOOLS[kind](objs)
    _group(objs, arms, character.HAND_BONE, *ORIENT[kind])
    objs[-1].scale = (TOOL_SCALE.get(kind, PROP_SCALE),) * 3
    return objs


def make_load(kind, arms):
    """Crea la carga `kind` y la cuelga del pecho, delante del cuerpo. Devuelve sus objetos."""
    objs = []
    LOADS[kind](objs)
    _group(objs, arms, CARRY_BONE, CARRY_ROT.get(kind, (0.0, 0.0, 0.0)), CARRY_LOC)
    return objs


def _group(objs, arms, bone, rot, loc):
    """Une las piezas bajo un Empty sujeto al hueso (así se orienta de una vez)."""
    import bpy
    pivot = bpy.data.objects.new("agarre", None)
    bpy.context.scene.collection.objects.link(pivot)
    character.attach_to_hand(pivot, arms, bone=bone, loc=loc, rot=rot)
    pivot.scale = (PROP_SCALE,) * 3   # a 64×32 las piezas finas desaparecen: se agrandan un poco
    for o in objs:
        o.parent = pivot
    objs.append(pivot)
