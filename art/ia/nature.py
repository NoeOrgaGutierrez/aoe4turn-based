"""Recursos, granja y terreno con IA local.

    python art/ia/nature.py [--raw CARPETA] [trees|berry_bush|gold_mine|stone_mine|farm|terrain...]

Etapas de un recurso (columnas): lleno, a medias, casi vacío y agotado (tocón en los árboles).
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
from buildings import BASE

LEAF, PINE, TRUNK = (72, 128, 52), (44, 98, 62), (112, 78, 48)
BERRY, SOIL, CROP = (206, 40, 66), (112, 76, 46), (106, 158, 58)
RIPE = (226, 182, 72)
GROUND = " Natural organic shapes instead of flat facets. It stands directly on the plain magenta background with no ground, no grass and no shadow."


def _blob(s, x, y, z, r, color, squash=0.85):
    """Esfera aproximada (copas, arbustos)."""
    n, m = 12, 6
    for i in range(m):
        a0, a1 = np.pi * i / m - np.pi / 2, np.pi * (i + 1) / m - np.pi / 2
        s.cylinder(x, y, r * np.cos(a0), z + r * squash * np.sin(a0), z + r * squash * np.sin(a1), color,
                   r1=max(r * np.cos(a1), 1e-3), sides=n)


def _leaves(s, x, y, z, r, color, seed=0, n=70):
    """Copa natural: muchas matas pequeñas de tonos distintos sobre una esfera."""
    rng = np.random.default_rng(seed)
    _blob(s, x, y, z, r * 0.8, [c * 0.7 for c in color])
    for _ in range(n):
        v = rng.normal(size=3)
        v /= np.linalg.norm(v)
        k = rng.uniform(0.75, 1.2)
        _blob(s, x + v[0] * r * 0.82, y + v[1] * r * 0.82, z + v[2] * r * 0.75, r * rng.uniform(0.16, 0.3),
              [min(c * k, 255) for c in color])


def tree(kind, stage):
    s = iso.Scene((64, 96), (32, 80), (1, 1))
    c = 0.5
    if stage == 3:
        s.cylinder(c, c, 0.17, 0, 0.2, TRUNK, top=(214, 176, 120), r1=0.14)
        s.log(0.2, 0.85, 0.75, 0.85, 0.06, 0.055, TRUNK)
        return s
    if kind == 1:                                  # abeto
        s.cylinder(c, c, 0.08, 0, 0.4, TRUNK)
        rng = np.random.default_rng(11)
        for i in range(8 - stage * 2):             # pisos de ramas caídas
            r, z = 0.40 - i * 0.045 - stage * 0.03, 0.34 + i * 0.17
            for a in np.linspace(0, 2 * np.pi, 13)[:-1] + rng.uniform(0, 0.5):
                q, t = r * rng.uniform(0.85, 1.12), rng.uniform(0.75, 1.2)
                s.poly([(c, c, z + 0.3), (c + q * np.cos(a - 0.2), c + q * np.sin(a - 0.2), z),
                        (c + q * 1.1 * np.cos(a), c + q * 1.1 * np.sin(a), z - 0.09),
                        (c + q * np.cos(a + 0.2), c + q * np.sin(a + 0.2), z)], [v * t for v in PINE])
        return s
    s.cylinder(c, c, 0.1, 0, 0.8, TRUNK, r1=0.07)
    full = ((0, 0, 1.15, 0.4), (0.18, -0.12, 1.0, 0.27), (-0.18, 0.14, 1.0, 0.28), (0.12, 0.16, 0.9, 0.26),
            (0, 0, 1.42, 0.27)) if kind == 0 else \
           ((0, 0, 0.95, 0.36), (0, 0, 1.25, 0.31), (0.05, -0.02, 1.52, 0.2), (0.1, 0.12, 0.8, 0.24))
    for x, y, z, r in full[:max(len(full) - stage * 2, 1 if kind else 2)]:
        _leaves(s, c + x, c + y, z, r * (1 - 0.12 * stage), LEAF if kind == 0 else (118, 160, 62), int(z * 100))
    return s


def bush(stage):
    s = iso.Scene((64, 64), (32, 48), (1, 1))
    r = (1.0, 1.0, 0.92, 0.6)[stage]
    for x, y, z, q in ((0.5, 0.5, 0.24, 0.3), (0.28, 0.6, 0.18, 0.21), (0.68, 0.36, 0.18, 0.22), (0.6, 0.68, 0.15, 0.2)):
        _leaves(s, x, y, z * r, q * r, LEAF if stage < 3 else (134, 112, 70), int(x * 100), 34)
    rng = np.random.default_rng(3)
    for _ in range((26, 11, 4, 0)[stage]):
        a, e = rng.uniform(-0.9, 2.4), rng.uniform(0.1, 1.2)
        _blob(s, 0.5 + 0.36 * np.cos(a) * np.cos(e), 0.5 + 0.36 * np.sin(a) * np.cos(e), 0.2 + 0.3 * np.sin(e),
              0.045, BERRY)
    return s


def mine(color, stage):
    s = iso.Scene((64, 64), (32, 48), (1, 1))
    rocks = ((0.42, 0.42, 0.27, 0.62), (0.7, 0.45, 0.2, 0.42), (0.4, 0.72, 0.2, 0.36), (0.68, 0.72, 0.17, 0.26))
    if stage == 3:
        for x, y in ((0.35, 0.45), (0.6, 0.4), (0.5, 0.65), (0.75, 0.7), (0.25, 0.75)):
            s.cylinder(x, y, 0.11, 0, 0.1, (168, 168, 172), r1=0.07, sides=6)
        return s
    for i, (x, y, r, h) in enumerate(rocks[:4 - stage] if stage < 2 else rocks[2:]):
        k = 1 - 0.16 * stage
        s.cylinder(x, y, r * k, 0, h * k * 0.6, (146, 142, 136) if i % 2 == 0 else color, r1=r * k * 0.85, sides=7)
        s.cylinder(x, y, r * k * 0.85, h * k * 0.6, h * k, color, r1=r * k * 0.35, sides=7)
    return s


def farm(stage):
    """0-2 = preparación del campo, 3 = sembrada, 4 = creciendo, 5 = lista, 6 = agotada."""
    s = iso.Scene((192, 112), (96, 64), (3, 3))
    s.plot(3, guides.EARTH)
    if stage == 0:
        for x, y in ((0.25, 0.25), (2.75, 0.25), (0.25, 2.75), (2.75, 2.75)):
            s.box(x - 0.04, y - 0.04, 0.04, x + 0.04, y + 0.04, 0.3, guides.TIMBER)
        return s
    rows = {1: 3, 2: 6}.get(stage, 8)
    for i in range(rows):
        y = 0.36 + i * 0.3
        s.box(0.3, y, 0.04, 2.7, y + 0.17, 0.12, SOIL if stage != 6 else (150, 126, 88))
        if stage == 3:
            for j in range(9):
                s.box(0.42 + j * 0.26, y + 0.05, 0.12, 0.5 + j * 0.26, y + 0.12, 0.18, CROP)
        elif stage == 4:
            s.box(0.34, y + 0.02, 0.12, 2.66, y + 0.15, 0.3, CROP)
        elif stage == 5:
            s.box(0.34, y + 0.01, 0.12, 2.66, y + 0.16, 0.44, RIPE)
    for k in range(6):                             # valla trasera
        t = 0.2 + k * 0.52
        s.box(t - 0.03, 0.15, 0.04, t + 0.03, 0.21, 0.36, guides.TIMBER)
        s.box(0.15, t - 0.03, 0.04, 0.21, t + 0.03, 0.36, guides.TIMBER)
    s.box(0.2, 0.16, 0.24, 2.8, 0.2, 0.3, guides.TIMBER)
    s.box(0.16, 0.2, 0.24, 0.2, 2.8, 0.3, guides.TIMBER)
    if stage >= 3:
        s.box(0.16, 2.76, 0.04, 0.24, 2.84, 1.0, guides.TIMBER)
        s.poly([(0.24, 2.8, 0.98), (0.24, 2.8, 0.58), (0.66, 2.8, 0.58), (0.66, 2.8, 0.98)], guides.TEAM, False)
    return s


TREES = ("broad oak tree with a dense rounded leafy green crown and a thick brown trunk",
         "tall dark green fir tree with layered drooping branches",
         "slender birch tree with white bark and a soft light green oval crown")
TREE_STAGE = ("A healthy %s.", "The same kind of tree, a %s, with part of its branches cut off and a thinner crown.",
              "A nearly harvested %s with very few leaves left and bare cut branches.",
              "A freshly cut tree stump with pale growth rings and one short log lying beside it.")
BUSH = ("A lush round green bush covered with many bright red berries.",
        "A round green bush with some bright red berries.",
        "A green bush with only a few red berries left.",
        "A small dry brown withered bush with bare twigs and no berries.")
MINE = ("A big rocky outcrop with large shiny %s covering most of it.", "A medium rocky outcrop with large shiny %s, partly mined.",
        "A few small grey rocks with a little %s left.", "Five small separate light grey stone pebbles lying apart from each other. Only grey stones.")
FARM = ("An empty cleared dirt field with four wooden stakes at the corners.",
        "A dirt field with the first ploughed furrows and the low wooden fence at the back.",
        "A fully ploughed dirt field with long furrows and a low wooden fence at the back.",
        "A farm field with ploughed brown furrows and rows of tiny green sprouts, low wooden fence at the back, "
        "one bright blue cloth flag on a pole at the left corner.",
        "A farm field with rows of lush half grown green wheat, low wooden fence at the back, one bright blue cloth "
        "flag on a pole at the left corner.",
        "A farm field with dense rows of tall ripe golden wheat, low wooden fence at the back, one bright blue cloth "
        "flag on a pole at the left corner.",
        "An exhausted farm field with dry cracked pale soil and a few cut straw stubs, low wooden fence at the back, "
        "one bright blue cloth flag on a pole at the left corner.")


def draw(name, scene, text, folder, seed=1, standing=True):
    path = os.path.join(folder, name + ".png")
    if not os.path.exists(path):
        g = Image.fromarray(scene.rgb)
        prompt = BASE % (text + (GROUND if standing else ""))
        if standing:
            prompt = prompt.replace(" no ground outside the dirt plot,", "").replace("and footprint", "")
        comfy.generate(prompt, [g], g.size, seed).save(path)
        print("generado", path, flush=True)
    img = Image.open(path).convert("RGB")
    size = (scene.w // iso.SCALE, scene.h // iso.SCALE)
    return pixel.sprite(img, size, colors=28 if standing else 40, team=not standing,
                        plot=None if standing else scene)


def resource(key, scenes, texts, folder):
    cells = [draw("%s_%d" % (key, i), s, t, folder) for i, (s, t) in enumerate(zip(scenes, texts))]
    sheets.write("resource/" + key, cells, scenes[0].anchor, team=False)


def build_farm(folder):
    c = [draw("farm_%d" % i, farm(i), FARM[i], folder, standing=False) for i in range(7)]
    anchor = farm(0).anchor
    sheets.write("building/farm", [c[0], c[1], c[2], c[3]], anchor)
    for i, name in ((3, "planted"), (4, "growing"), (5, "ready"), (6, "depleted")):
        sheets.write("building/farm_" + name, [c[i]], anchor)


# ---- terreno ----

TEXTURE = {
    "grass": "Top-down pixel art game texture of a lush green meadow lawn: short grass blades, subtle darker and "
             "lighter tufts, very even and uniform, no flowers, no objects, no paths, fills the whole image.",
    "dirt": "Top-down pixel art game texture of brown trampled earth with tiny pebbles, very even and uniform, no "
            "objects, fills the whole image.",
    "water": "Top-down pixel art game texture of calm deep blue river water with small soft ripples and light "
             "glints, very even and uniform, fills the whole image.",
}
TONE = {"grass": (101, 141, 62), "dirt": (139, 103, 66), "water": (52, 112, 158)}


def texture(name, folder, contrast):
    """Textura de 128×128 px de juego, sin luces grandes (para que no se note la repetición)."""
    path = os.path.join(folder, "tex_%s.png" % name)
    if not os.path.exists(path):
        comfy.generate(TEXTURE[name], [], (1024, 1024), 1).save(path)
        print("generado", path, flush=True)
    a = np.asarray(Image.open(path).convert("RGB").resize((128, 128), Image.BOX)).astype(float)
    low = np.asarray(Image.fromarray(a.astype(np.uint8)).resize((8, 8), Image.BOX).resize((128, 128), Image.BICUBIC))
    d = a - low
    d = np.clip(d / max(d.std(), 1e-6), -1.1, 1.8) * contrast    # sin manchas oscuras: se verían repetidas
    return np.clip(np.array(TONE[name], float) + d, 0, 255)


def diamond():
    """Píxeles de la casilla: filas de 2, 6, 10… px, que encajan con las vecinas sin huecos."""
    yy, xx = np.mgrid[0:32, 0:64]
    return np.abs(xx - 31.5) / 2 + np.abs(yy - 15.5) <= 16.0


def tile(rgb, op):
    col = pixel.quantize(rgb.copy(), op, 12)
    out = np.zeros((32, 64, 4), np.uint8)
    out[..., :3] = np.where(op[..., None], np.round(col), 0)
    out[..., 3] = op * 255
    return out


def build_terrain(folder):
    op = diamond()
    grass, dirt, water = texture("grass", folder, 5), texture("dirt", folder, 10), texture("water", folder, 8)
    blank = np.zeros((32, 64, 4), np.uint8)
    rng = np.random.default_rng(5)
    for i, (y, x) in enumerate(((0, 0), (40, 30), (84, 60))):
        g = grass[y:y + 32, x:x + 64].copy()
        for _ in range((0, 1, 2)[i]):              # pocas matas y suaves: se repiten por todo el mapa
            px, py = rng.integers(16, 48), rng.integers(9, 23)
            for dx, dy in ((0, 0), (0, -1), (-1, 0), (1, 0)):
                g[py + dy, px + dx] = (90, 129, 55) if dy == 0 else (122, 160, 76)
        sheets.write("terrain/grass_%d" % i, [(tile(g, op), blank)], (32, 16), team=False)
    sheets.write("terrain/dirt", [(tile(dirt[10:42, 20:84], op), blank)], (32, 16), team=False)

    yy, xx = np.mgrid[0:32, 0:64] + 0.5
    u, v = (xx - 32) / 64 + (yy - 16) / 32, (yy - 16) / 32 - (xx - 32) / 64   # -0,5..0,5 por la casilla
    noise = rng.random((32, 64))
    noise = sum(np.roll(noise, k, (0, 1)) for k in ((0, 0), (0, 1), (1, 0), (0, 2))) / 4 - 0.5
    cells = []
    for mask in range(16):                         # bits: +x, +y, -x, -y (ArtVariation.SHORE_*)
        edges = [e for bit, e in enumerate((0.5 - u, 0.5 - v, u + 0.5, v + 0.5)) if mask >> bit & 1]
        w = water[20:52, 30:94].copy()
        if edges:
            d = np.min(edges, axis=0) * 22 + noise * 3.0
            w[d < 8.5] = w[d < 8.5] * 0.6 + np.array([104, 168, 176]) * 0.4
            w[d < 6.2] = (206, 226, 214)
            w[d < 5.2] = np.array([196, 172, 118]) + noise[d < 5.2, None] * 34
            w[d < 2.6] = grass[0:32, 0:64][d < 2.6]
        cells.append((tile(w, op), blank))
    sheets.write("terrain/water", cells, (32, 16), team=False)


def main():
    args, folder = sys.argv[1:], "art_raw"
    if args[:1] == ["--raw"]:
        folder, args = args[1], args[2:]
    os.makedirs(folder, exist_ok=True)
    for what in args or ["trees", "berry_bush", "gold_mine", "stone_mine", "farm", "terrain"]:
        if what == "trees":
            for k in range(3):
                resource("tree_%d" % k, [tree(k, i) for i in range(4)],
                         [t % TREES[k] if "%s" in t else t for t in TREE_STAGE], folder)
        elif what == "berry_bush":
            resource(what, [bush(i) for i in range(4)], BUSH, folder)
        elif what in ("gold_mine", "stone_mine"):
            gold = what == "gold_mine"
            ore = "bright yellow gold ore chunks" if gold else "pale light grey angular stones, no gold"
            resource(what, [mine(guides.GOLD if gold else (196, 198, 204), i) for i in range(4)],
                     [t % ore if "%s" in t else t for t in MINE], folder)
        elif what == "farm":
            build_farm(folder)
        elif what == "terrain":
            build_terrain(folder)
        print("listo", what, flush=True)


if __name__ == "__main__":
    main()
