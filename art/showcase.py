"""Hoja de muestra del aldeano junto al caballero de referencia (014, T010; FR-004, FR-014).

Uso: blender --background --python art/showcase.py

Genera en `specs/014-arte-estilo-caballero/showcase/`:
  - `villager_64x32.png`  : aldeano a la resolución actual (casilla 64×32).
  - `villager_128x64.png` : aldeano renderizado al doble (casilla 128×64) para comparar.
  - `showcase_64x32.png`, `showcase_128x64.png`: la misma hoja con el caballero de
    `art/reference/caballero.jpg` a la izquierda, a la altura de la hoja.
Columnas = animaciones (reposo, caminar, talar, caminar con madera); filas = 8 direcciones.
No toca `assets/art/` ni `catalog.json` (redirige la salida a la carpeta de muestra).
"""
import importlib.util
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import common  # noqa: E402
import style  # noqa: E402

ROOT = common.ROOT
OUT = os.path.join(ROOT, "specs", "014-arte-estilo-caballero", "showcase")
SHOW = (("idle", 0.0), ("walk", 0.25), ("chop", 0.5), ("walk_wood", 0.25))


def _load_villager():
    path = os.path.join(ROOT, "art", "models", "villager.py")
    spec = importlib.util.spec_from_file_location("villager", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def _render(vill, k, out_name):
    """Renderiza la hoja de muestra a escala `k` (1 = 64×32, 2 = 128×64)."""
    style.PX_PER_METER = (64 * k) / (2 ** 0.5)
    common.setup_scene(bpy)
    common.OUT, common.CATALOG = OUT, os.path.join(tempfile.mkdtemp(), "catalog.json")
    ctx = common.Ctx(bpy, "villager", "")
    w, h = vill.FRAME
    anchor = (vill.ANCHOR[0] * k, vill.ANCHOR[1] * k)

    def cell(d, i):
        anim, phase = SHOW[i]
        return vill._figure(ctx, anim, phase, vill.DIRECTION_YAW[d])

    common.render_grid(ctx, out_name, (w * k, h * k), len(SHOW), 8, cell, anchor=anchor)
    return os.path.join(OUT, out_name + ".png")


def _compose(sheet, knight_jpg, dest):
    """Pega el caballero (a la altura de la hoja, sobre fondo gris) a la izquierda de la hoja."""
    s = bpy.data.images.load(sheet)
    kn = bpy.data.images.load(knight_jpg)
    sw, sh = s.size
    kw = max(1, round(kn.size[0] * sh / kn.size[1]))
    kn.scale(kw, sh)
    out = bpy.data.images.new("showcase", width=kw + sw, height=sh, alpha=True)
    bg = [0.45, 0.5, 0.45, 1.0]
    px = bg * ((kw + sw) * sh)
    kp, sp = list(kn.pixels), list(s.pixels)
    for y in range(sh):
        px[y * (kw + sw) * 4:y * (kw + sw) * 4 + kw * 4] = kp[y * kw * 4:(y + 1) * kw * 4]
        for x in range(sw):  # composición alfa de la hoja sobre el fondo
            a = sp[(y * sw + x) * 4 + 3]
            o = (y * (kw + sw) + kw + x) * 4
            for c in range(3):
                px[o + c] = sp[(y * sw + x) * 4 + c] * a + bg[c] * (1 - a)
    out.pixels = px
    out.filepath_raw = dest
    out.file_format = "PNG"
    out.save()


def main():
    os.makedirs(OUT, exist_ok=True)
    vill = _load_villager()
    knight = os.path.join(ROOT, "art", "reference", "caballero.jpg")
    for k, label in ((1, "64x32"), (2, "128x64")):
        sheet = _render(vill, k, "villager_" + label)
        _compose(sheet, knight, os.path.join(OUT, "showcase_%s.png" % label))
        print("Hoja de muestra", label, "->", sheet)


main()
