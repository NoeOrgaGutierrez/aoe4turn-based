"""Edificios con IA local: guía de volumen -> FLUX.2 klein -> pixel art -> hojas y catálogo.

    python art/ia/buildings.py [--raw CARPETA] [nombre...]

Guarda las imágenes grandes en `--raw` (fuera del repo) y las reutiliza: borra una para repetirla.
"""
import os
import sys

import numpy as np
from PIL import Image

import comfy
import guides
import iso
import pixel
import sheets

BASE = ("Turn this simple 3D block model into a finished isometric pixel art sprite for a medieval real-time "
        "strategy game. Keep exactly the same camera, position, size, silhouette and footprint. %s "
        "Crisp 16-bit pixel art, rich detail, warm daylight from the left, strong readable shapes, soft shadows, "
        "natural colors. Plain flat solid magenta background, no ground outside the dirt plot, no text.")

FINAL = {
    "house": "Medieval peasant cottage: thick golden thatched roof with visible straw layers, half-timbered plaster "
             "walls with dark oak beams, fieldstone foundation, stone chimney, wooden plank door, bright blue window "
             "shutters, a small vegetable patch and a barrel on the dirt plot.",
    "lumber_camp": "Medieval lumber camp: open timber shed on thick wooden posts with a brown wood shingle roof, big "
                   "pile of cut logs with pale ring ends, a chopping stump with an axe stuck in it, wood chips on the "
                   "dirt, one bright blue cloth banner on a pole.",
    "mill": "Medieval grain windmill tower: round cream plaster tower on a fieldstone base, conical golden thatched "
            "roof, wooden plank door, small windows, a round wooden axle hub on the front, flour sacks and a wheat "
            "basket beside it, one bright blue cloth banner on a pole. The windmill has no sails.",
    "mining_camp": "Medieval mining camp: small fieldstone hut with a brown wood shingle roof and timber gable, heaps "
                   "of shiny gold ore nuggets, grey stone boulders, a wooden mine cart full of gold ore, a pickaxe "
                   "leaning, one bright blue cloth banner on a pole.",
    "town_center": "Medieval town hall: red clay tile roofs with rows of tiles, cream plaster walls with dark oak "
                   "half-timbering, grey stone block entrance hall and square stone bell tower with arched openings, "
                   "big arched wooden door, hanging bright blue banners on the walls, stone plinth.",
}
STAGE = (
    "Building site at the very start: cleared dirt plot with four wooden corner stakes joined by rope, a stack of "
    "logs and a pile of grey stone blocks.",
    "Building under construction: low fieldstone foundation wall around a dirt floor and bare upright oak posts, some "
    "planks and tools on the floor. No walls, no roof.",
    "Building half finished: fieldstone foundation, cream plaster walls at half height, oak timber frame with beams "
    "on top, open to the sky, wooden ladder. No roof.",
)
SEEDS = {"town_center": 2, "house": 1}
SMOKE = {"house": (0.73, 0.73, 1.95)}       # boca de la chimenea, en casillas


def seed_of(name, stage):
    return SEEDS.get(name, 1) if stage == 3 else 1


def raw(name, stage, folder):
    path = os.path.join(folder, "%s_%d.png" % (name, stage))
    scene = guides.GUIDES[name](stage)
    if not os.path.exists(path):
        g = Image.fromarray(scene.rgb)
        comfy.generate(BASE % (FINAL[name] if stage == 3 else STAGE[stage]), [g], g.size,
                       seed_of(name, stage)).save(path)
        print("generado", path, flush=True)
    return Image.open(path).convert("RGB"), scene


def cell(name, stage, folder):
    img, scene = raw(name, stage, folder)
    size = (scene.w // iso.SCALE, scene.h // iso.SCALE)
    return pixel.sprite(img, size, plot=scene)


def anim_frames(name, rgba, mask, scene, folder):
    """Tres fotogramas: estandartes que ondean, humo de la chimenea o aspas que giran."""
    frames = []
    for i in range(3):
        a, m = rgba.copy(), mask.copy()
        if name == "mill":
            sheets.sails(a, m, scene, i * 30.0)
        if name in SMOKE:
            sheets.smoke(a, m, scene, SMOKE[name], i)
        frames.append(sheets.flutter(a, m, i))
    return frames


def build(name, folder):
    cells = [cell(name, s, folder) for s in range(4)]
    scene = guides.GUIDES[name](3)
    anim = anim_frames(name, cells[3][0], cells[3][1], scene, folder)
    cells[3] = anim[0]
    anchor = list(scene.anchor)
    sheets.write("building/" + name, cells, anchor)
    sheets.write("building/%s_anim" % name, anim, anchor, fps=2.0, loop=True)


if __name__ == "__main__":
    args = sys.argv[1:]
    folder = "art_raw"
    if args[:1] == ["--raw"]:
        folder, args = args[1], args[2:]
    os.makedirs(folder, exist_ok=True)
    for n in args or list(FINAL):
        build(n, folder)
        print("listo", n, flush=True)
