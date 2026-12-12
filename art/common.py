"""Utilidades comunes del pipeline de arte (se ejecuta dentro de Blender).

El estilo (cámara, casilla, luces, paleta, ajustes de Cycles) vive en `art/style.py` y los helpers
de modelado en `art/kit.py`. Render en Cycles (CPU) con semilla fija a RENDER_OVERSAMPLE×,
convertido a pixel art con `art/pixelize.py`; máscara de equipo en una segunda pasada plana. Ver specs/014-arte-estilo-caballero.
"""
import importlib.util
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixelize  # noqa: E402
import style  # noqa: E402
from style import (  # noqa: E402,F401  (los modelos las leen de `common`)
    OUTLINE, PALETTE, PX_PER_METER, SEED, SUPERSAMPLE, TILE_H, TILE_W, TILE_SCALE, TILT_DEG, YAW_DEG,
)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "art")
CATALOG = os.path.join(OUT, "catalog.json")


class Ctx:
    """Contexto que reciben los modelos: `build(ctx)` y `STATES`."""

    def __init__(self, bpy, key, category):
        self.bpy, self.key, self.category = bpy, key, category
        self.palette = PALETTE
        self.seed = SEED


def setup_scene(bpy):
    """Escena limpia con cámara ortográfica, luces del estilo común y Cycles en CPU."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    style.setup_render(bpy, scene)
    style.setup_world(bpy, scene)
    style.setup_camera(bpy, scene)
    style.setup_lights(bpy, scene)
    return scene


def _ensure_nodes(bpy):
    """Los modelos antiguos solo fijan `diffuse_color` (Workbench): Cycles necesita nodos."""
    for m in bpy.data.materials:
        if not m.use_nodes:
            m.use_nodes = True
            bsdf = m.node_tree.nodes.get("Principled BSDF")
            if bsdf is not None:
                bsdf.inputs["Base Color"].default_value = tuple(m.diffuse_color)


def _begin_mask(bpy):
    """Pasada de máscara: Workbench plano y sin contorno (el alfa blanco de `team*` es la máscara)."""
    scene = bpy.context.scene
    saved = scene.render.engine
    scene.render.engine = "BLENDER_WORKBENCH"
    sh = scene.display.shading
    sh.light, sh.color_type, sh.show_object_outline = "FLAT", "MATERIAL", False
    return saved


def _end_mask(bpy, saved):
    bpy.context.scene.render.engine = saved


def _read_rgba(bpy, path):
    """PNG -> array float (alto, ancho, 4) con la fila 0 arriba (Blender numera desde abajo)."""
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    bpy.data.images.remove(img)
    return np.ascontiguousarray(px.reshape(h, w, 4)[::-1])


def _render_raw(bpy, temp):
    """Renderiza la escena actual (a RENDER_OVERSAMPLE×) y devuelve sus píxeles."""
    scene = bpy.context.scene
    _ensure_nodes(bpy)
    scene.render.filepath = temp
    bpy.ops.render.render(write_still=True)
    arr = _read_rgba(bpy, temp)
    os.remove(temp)
    return arr


def _write_png(bpy, name, arr, path):
    """Guarda un array (alto, ancho, 4) con la fila 0 arriba como PNG RGBA."""
    h, w = arr.shape[:2]
    out = bpy.data.images.new(name, width=w, height=h, alpha=True)
    out.pixels.foreach_set(np.ascontiguousarray(arr[::-1], dtype=np.float32).ravel())
    out.filepath_raw = path
    out.file_format = "PNG"
    out.save()
    bpy.data.images.remove(out)


def _pixel_cell(rgba, mask, category):
    """Pixel art de un fotograma. El terreno no lleva contorno: las casillas contiguas deben
    encajar sin bordes oscuros entre ellas (FR-007)."""
    return pixelize.pixelize(rgba, mask, style.PALETTE_COLORS,
                             outline=False if category == "terrain" else None)


def _put(sheet, d, i, w, h, cell):
    sheet[d * h:(d + 1) * h, i * w:(i + 1) * w] = cell


def _mask_rgba(m):
    """Máscara 0/1 (alto, ancho) -> RGBA blanco cuyo alfa es la máscara (formato del catálogo)."""
    out = np.ones(m.shape + (4,), dtype=np.float32)
    out[:, :, 3] = m
    return out


def _sheet_entry(ctx, name, frame_size, frames, directions, fps, loop, anchor, team_mask):
    rel = os.path.relpath(os.path.join(OUT, ctx.category, name + ".png"), ROOT).replace(os.sep, "/")
    entry = {
        "sheet": "res://" + rel, "frame_size": list(frame_size), "frames": frames,
        "directions": directions, "fps": fps, "loop": loop, "anchor": anchor,
    }
    if team_mask:
        entry["mask"] = "res://" + rel.replace(".png", "_mask.png")
    key = "%s/%s" % (ctx.category, name)
    write_entry(key, entry)
    return key


def _setup_frame(bpy, w, h, frames, directions, anchor):
    """Resolución a RENDER_OVERSAMPLE× y cámara encuadrada para la hoja completa."""
    scene = bpy.context.scene
    f = style.RENDER_OVERSAMPLE
    scene.render.resolution_x, scene.render.resolution_y = w * f * frames, h * f * directions
    style.frame_camera(scene, w * frames, h * directions, anchor)
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"


def render_sheet(ctx, name, frame_size, frames, directions=1, fps=8.0, loop=True,
                 anchor=None, team_mask=False):
    """Renderiza la escena ya montada como hoja (filas = direcciones, columnas = fotogramas),
    la convierte a pixel art celda a celda y la registra. Devuelve la clave del catálogo.
    (La máscara de equipo solo la generan `render_grid` y `render_strip`.)"""
    bpy = ctx.bpy
    w, h = frame_size
    anchor = list(anchor) if anchor else [w // 2, h - h // 4]
    folder = os.path.join(OUT, ctx.category)
    os.makedirs(folder, exist_ok=True)
    _setup_frame(bpy, w, h, frames, directions, anchor)
    raw = _render_raw(bpy, os.path.join(folder, "_frame.png"))
    f = style.RENDER_OVERSAMPLE
    sheet = np.zeros((h * directions, w * frames, 4), dtype=np.float32)
    for d in range(directions):
        for i in range(frames):
            cell = raw[d * h * f:(d + 1) * h * f, i * w * f:(i + 1) * w * f]
            _put(sheet, d, i, w, h, _pixel_cell(cell, None, ctx.category)[0])
    _write_png(bpy, name, sheet, os.path.join(folder, name + ".png"))
    return _sheet_entry(ctx, name, frame_size, frames, directions, fps, loop, anchor, team_mask)


def render_strip(ctx, name, frame_size, build_frame, frames, fps=1.0, anchor=None):
    """Hoja de una fila con `frames` fotogramas distintos (etapas): `build_frame(i)` crea la
    malla del fotograma `i` y devuelve la lista de objetos a borrar tras renderizarlo."""
    bpy = ctx.bpy
    w, h = frame_size
    anchor = list(anchor) if anchor else [w // 2, h - h // 4]
    folder = os.path.join(OUT, ctx.category)
    os.makedirs(folder, exist_ok=True)
    _setup_frame(bpy, w, h, 1, 1, anchor)
    temp = os.path.join(folder, "_frame.png")
    sheet = np.zeros((h, w * frames, 4), dtype=np.float32)
    for i in range(frames):
        objs = build_frame(i)
        raw = _render_raw(bpy, temp)
        for o in objs:
            bpy.data.objects.remove(o, do_unlink=True)
        _put(sheet, 0, i, w, h, _pixel_cell(raw, None, ctx.category)[0])
    _write_png(bpy, name, sheet, os.path.join(folder, name + ".png"))
    return _sheet_entry(ctx, name, frame_size, frames, 1, fps, False, anchor, False)


def render_grid(ctx, name, frame_size, frames, directions, build_cell, fps=8.0, loop=True,
                anchor=None, team_mask=False, persistent=False):
    """Hoja de `directions` filas × `frames` columnas: `build_cell(d, i)` crea los objetos de la
    celda (dirección d, fotograma i) y devuelve la lista a borrar. Cada celda se renderiza a
    RENDER_OVERSAMPLE× y se convierte a pixel art. Con `team_mask`, una segunda pasada renderiza
    solo los objetos cuyo primer material se llama «team…» en blanco: su alfa, binarizado igual
    que el sprite y limitado a él, es la máscara de color de equipo (`<name>_mask.png`).
    Con `persistent`, los objetos devueltos (mallas de un personaje con esqueleto) se reutilizan y
    no se borran tras cada celda."""
    bpy = ctx.bpy
    w, h = frame_size
    anchor = list(anchor) if anchor else [w // 2, h - h // 4]
    folder = os.path.join(OUT, ctx.category)
    os.makedirs(folder, exist_ok=True)
    _setup_frame(bpy, w, h, 1, 1, anchor)
    temp = os.path.join(folder, "_frame.png")
    sheet = np.zeros((h * directions, w * frames, 4), dtype=np.float32)
    msheet = np.zeros_like(sheet)
    for d in range(directions):
        for i in range(frames):
            objs = build_cell(d, i)
            raw = _render_raw(bpy, temp)
            raw_mask = None
            if team_mask:
                saved_engine = _begin_mask(bpy)
                saved_hide = [(o, o.hide_render) for o in objs]
                for o in objs:
                    mat = o.data.materials[0] if o.data.materials else None
                    if mat is not None and mat.name.startswith("team"):
                        mat.diffuse_color = (1.0, 1.0, 1.0, 1.0)
                    else:
                        o.hide_render = True
                raw_mask = _render_raw(bpy, temp)[:, :, 3]
                _end_mask(bpy, saved_engine)
                for o, hidden in saved_hide:   # los objetos persistentes (personajes) se reutilizan
                    o.hide_render = hidden
            if not persistent:
                for o in objs:
                    bpy.data.objects.remove(o, do_unlink=True)
            cell, cell_mask = _pixel_cell(raw, raw_mask, ctx.category)
            _put(sheet, d, i, w, h, cell)
            if cell_mask is not None:
                _put(msheet, d, i, w, h, _mask_rgba(cell_mask))
    _write_png(bpy, name, sheet, os.path.join(folder, name + ".png"))
    if team_mask:
        _write_png(bpy, name + "_mask", msheet, os.path.join(folder, name + "_mask.png"))
    return _sheet_entry(ctx, name, frame_size, frames, directions, fps, loop, anchor, team_mask)


def write_entry(key, entry):
    """Añade/actualiza una entrada en catalog.json (claves ordenadas: salida estable)."""
    data = {}
    if os.path.exists(CATALOG):
        with open(CATALOG, encoding="utf-8") as f:
            data = json.load(f)
    data[key] = entry
    os.makedirs(OUT, exist_ok=True)
    with open(CATALOG, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, sort_keys=True)
        f.write("\n")


def main():
    import bpy  # solo disponible dentro de Blender
    name = sys.argv[sys.argv.index("--") + 1]
    path = os.path.join(ROOT, "art", "models", name + ".py")
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    if not hasattr(mod, "build"):    # módulo auxiliar (p. ej. villager_props): no genera hojas
        print("%s no tiene build(): se omite" % name)
        return
    setup_scene(bpy)
    ctx = Ctx(bpy, name, getattr(mod, "CATEGORY", "terrain"))
    mod.build(ctx)


if __name__ == "__main__":
    main()
