"""Edificios con IA local: guía de volumen -> FLUX.2 klein -> pixel art -> hojas y catálogo.

    python art/ia/buildings.py [--raw CARPETA] [--obra [--terminado]] [nombre...]

`--obra` rehace solo las celdas 1 y 2 (fases de obra) y conserva la 0, la 3 y `_anim` de la hoja actual (016, R2).
`--terminado` (solo `mining_camp`) rehace además la celda 3 y monta `_anim` desde ella.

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
# Fases de obra propias de cada edificio (016); los que no figuran usan STAGE.
PHASES = {
    "house": {
        1: "Cottage under construction, half built: low fieldstone foundation and half-height half-timbered walls of "
           "cream plaster between dark oak posts and beams, open to the sky, a wooden plank and a few tools on the "
           "dirt. No roof, no chimney, no stone hut.",
        2: "Cottage with the walls finished and the roof not yet covered: full-height half-timbered cream plaster "
           "walls with dark oak posts and beams on a fieldstone foundation, the bare wooden rafters of a two-slope "
           "roof frame with ridge beam, open frame without thatch or tiles. No chimney.",
    },
    "lumber_camp": {
        1: "Lumber camp under construction, half built: thick bare oak posts at half height standing on the dirt plot "
           "where an open shed will be, no walls, no roof, a neat pile of cut logs, an axe stuck in a stump and wood "
           "chips on the ground. No stone walls, no stone hut.",
        2: "Lumber camp with the shed frame complete and the roof not yet covered: tall thick oak posts joined by "
           "beams, the bare wooden rafters and ridge beam of a two-slope shed roof, open on all sides, a low log "
           "wall at the back, a neat pile of cut logs in front and wood chips on the dirt. No shingles, no stone walls.",
    },
    "mill": {
        1: "Windmill under construction, half built: a round fieldstone base ring low to the ground around a dirt floor "
           "with bare upright oak posts in a circle on top and a few grey stone blocks on the dirt. No walls above the "
           "stone, no roof, no square hut, no sails.",
        2: "Windmill tower half built: round cream plaster tower on a round fieldstone base, wooden plank door, and on "
           "top only the bare oak rafters of a conical roof frame meeting at a point, open frame without thatch, a few "
           "stone blocks on the ground. No sails, no banner.",
    },
    "town_center": {
        1: "Town hall under construction, early: wide square plan of low grey stone walls knee high with a gap for the "
           "entrance around a dirt floor, a short square stone stump where the bell tower will rise, bare oak posts "
           "and a few logs on the dirt. No roof, no banners.",
        2: "Town hall half built: wide square plan of cream plaster walls at half height almost closed except the "
           "entrance gap, oak posts and beams on top, on a cool grey stone plinth over plain brown dirt. In the middle "
           "a short stocky square block of cool grey stone masonry, the same grey as the plinth, only as tall as in the "
           "model, with a flat unfinished top. Neutral white daylight. No windows in the stone block, no yellow stone, "
           "no roof tiles, no banners.",
    },
    "mining_camp": {
        1: "Stone foundation at an early building stage: only four low fieldstone walls, knee high, in a square around "
           "a completely empty flat dirt floor, open to the sky, heaps of rough grey stone blocks and boulders beside "
           "the walls, a pickaxe and a wooden plank on the dirt. No hut, no shed, no door, no roof, no gold.",
        2: "Mining camp with the hut walls built and the roof not yet covered: fieldstone walls at full height and "
           "the complete bare oak roof trusses and ridge beam, open frame without shingles, grey stone heaps and "
           "boulders and an empty wooden mine cart beside it. No gold.",
        3: "Medieval mining camp: small fieldstone hut with a brown wood shingle roof and timber gable, on one side "
           "a heap of shiny gold ore nuggets and a wooden mine cart full of gold ore, on the other side an equally "
           "big heap of grey stone boulders and a wooden mine cart full of grey stone, both heaps and both carts "
           "of the same size and weight, a pickaxe leaning, one bright blue cloth banner on a pole. Both heaps lie low on the "
           "ground in front of the hut. The roof is clean, only shingles, with empty background behind it.",
    },
}
SEEDS = {"town_center": 2, "house": 1}
SMOKE = {"house": (0.73, 0.73, 1.95)}       # boca de la chimenea, en casillas


def seed_of(name, stage):
    return SEEDS.get(name, 1) if stage == 3 else 1


def raw(name, stage, folder):
    path = os.path.join(folder, "%s_%d.png" % (name, stage))
    scene = guides.GUIDES[name](stage)
    if not os.path.exists(path):
        g = Image.fromarray(scene.rgb)
        comfy.generate(BASE % (PHASES.get(name, {}).get(stage, FINAL[name] if stage == 3 else STAGE[stage])), [g], g.size,
                       seed_of(name, stage)).save(path)
        print("generado", path, flush=True)
    return Image.open(path).convert("RGB"), scene


def cell(name, stage, folder):
    img, scene = raw(name, stage, folder)
    size = (scene.w // iso.SCALE, scene.h // iso.SCALE)
    if stage in PHASES.get(name, {}):
        img = pixel.open_gaps(pixel.mend_ground(img, scene))
    # Solo el terminado lleva estandartes: en obra, una sombra azulada no debe tomar el color del jugador.
    return pixel.sprite(img, size, plot=scene, team=stage == 3)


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


def current(key, count=4):
    """Celdas (rgba, máscara) de la hoja actual de `assets/art/<key>.png` y su `_mask`."""
    path = os.path.join(sheets.ART, *key.split("/"))
    sheet = np.asarray(Image.open(path + ".png").convert("RGBA")).copy()
    mask = np.asarray(Image.open(path + "_mask.png").convert("RGBA")).copy()
    w = sheet.shape[1] // count
    return [(sheet[:, i * w:(i + 1) * w].copy(), mask[:, i * w:(i + 1) * w].copy()) for i in range(count)]


def build_obra(name, folder, finished=False):
    """Sustituye solo las celdas de obra (1 y 2); con `finished`, también la 3 y `_anim` (solo mining_camp)."""
    if finished and name != "mining_camp":
        raise SystemExit("--terminado solo vale para mining_camp")
    cells = current("building/" + name)
    anchor = list(guides.GUIDES[name](3).anchor)
    for s in (1, 2):
        cells[s] = cell(name, s, folder)
    if finished:
        scene = guides.GUIDES[name](3)
        anim = anim_frames(name, *cell(name, 3, folder), scene, folder)
        cells[3] = anim[0]
        sheets.write("building/%s_anim" % name, anim, anchor, fps=2.0, loop=True)
    sheets.write("building/" + name, cells, anchor)


if __name__ == "__main__":
    args = sys.argv[1:]
    folder = "art_raw"
    if args[:1] == ["--raw"]:
        folder, args = args[1], args[2:]
    obra = "--obra" in args
    finished = "--terminado" in args
    args = [a for a in args if a not in ("--obra", "--terminado")]
    if finished and not obra:
        raise SystemExit("--terminado necesita --obra")
    os.makedirs(folder, exist_ok=True)
    for n in args or list(FINAL):
        if obra:
            build_obra(n, folder, finished)
        else:
            build(n, folder)
        print("listo", n, flush=True)
