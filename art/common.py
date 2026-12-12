"""Utilidades comunes del pipeline de arte (se ejecuta dentro de Blender).

El estilo (cámara, casilla, luces, paleta, ajustes de Cycles) vive en `art/style.py` y los helpers
de modelado en `art/kit.py`. Render en Cycles (CPU) con semilla fija; máscara de equipo en una
segunda pasada plana. Ver specs/014-arte-estilo-caballero.
"""
import importlib.util
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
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


def render_sheet(ctx, name, frame_size, frames, directions=1, fps=8.0, loop=True,
                 anchor=None, team_mask=False):
    """Renderiza una hoja (filas = direcciones, columnas = fotogramas) y la registra.

    Se renderiza a 2x; la reducción a `frame_size` y la máscara de equipo
    (`<name>_mask.png`, si `team_mask`) se generan aquí. Devuelve la clave del catálogo.
    """
    bpy = ctx.bpy
    scene = bpy.context.scene
    w, h = frame_size
    anchor = list(anchor) if anchor else [w // 2, h - h // 4]
    folder = os.path.join(OUT, ctx.category)
    os.makedirs(folder, exist_ok=True)
    sheet = os.path.join(folder, name + ".png")
    scene.render.resolution_x = w * SUPERSAMPLE * frames
    scene.render.resolution_y = h * SUPERSAMPLE * directions
    style.frame_camera(scene, w * frames, h * directions, anchor)
    scene.render.filepath = sheet
    scene.render.image_settings.file_format = "PNG"
    _ensure_nodes(bpy)
    bpy.ops.render.render(write_still=True)
    _downscale(bpy, sheet, w * frames, h * directions)
    rel = os.path.relpath(sheet, ROOT).replace(os.sep, "/")
    entry = {
        "sheet": "res://" + rel, "frame_size": [w, h], "frames": frames,
        "directions": directions, "fps": fps, "loop": loop,
        "anchor": anchor,
    }
    if team_mask:
        entry["mask"] = "res://" + rel.replace(".png", "_mask.png")
    key = "%s/%s" % (ctx.category, name)
    write_entry(key, entry)
    return key


def render_strip(ctx, name, frame_size, build_frame, frames, fps=1.0, anchor=None):
    """Hoja de una fila con `frames` fotogramas distintos (etapas): `build_frame(i)` crea la
    malla del fotograma `i` y devuelve la lista de objetos a borrar tras renderizarlo."""
    bpy = ctx.bpy
    scene = bpy.context.scene
    w, h = frame_size
    anchor = list(anchor) if anchor else [w // 2, h - h // 4]
    folder = os.path.join(OUT, ctx.category)
    os.makedirs(folder, exist_ok=True)
    sheet = os.path.join(folder, name + ".png")
    scene.render.resolution_x, scene.render.resolution_y = w * SUPERSAMPLE, h * SUPERSAMPLE
    style.frame_camera(scene, w, h, anchor)
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    out = bpy.data.images.new(name, width=w * frames, height=h, alpha=True)
    pixels = [0.0] * (w * frames * h * 4)
    for i in range(frames):
        temp = os.path.join(folder, "_frame.png")
        objs = build_frame(i)
        _ensure_nodes(bpy)
        scene.render.filepath = temp
        bpy.ops.render.render(write_still=True)
        for o in objs:
            bpy.data.objects.remove(o, do_unlink=True)
        img = bpy.data.images.load(temp)
        img.scale(w, h)
        row = list(img.pixels)
        for y in range(h):  # copia fila a fila al hueco i de la hoja
            a = (y * w * frames + i * w) * 4
            pixels[a:a + w * 4] = row[y * w * 4:(y + 1) * w * 4]
        bpy.data.images.remove(img)
        os.remove(temp)
    out.pixels = pixels
    out.filepath_raw = sheet
    out.file_format = "PNG"
    out.save()
    rel = os.path.relpath(sheet, ROOT).replace(os.sep, "/")
    key = "%s/%s" % (ctx.category, name)
    write_entry(key, {
        "sheet": "res://" + rel, "frame_size": [w, h], "frames": frames, "directions": 1,
        "fps": fps, "loop": False, "anchor": anchor,
    })
    return key


def _render_cell(bpy, w, h, temp):
    """Renderiza la escena actual y devuelve sus píxeles ya reducidos a (w, h)."""
    scene = bpy.context.scene
    _ensure_nodes(bpy)
    scene.render.filepath = temp
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(temp)
    px = _box_downscale(list(img.pixels), img.size[0], img.size[1], SUPERSAMPLE)
    bpy.data.images.remove(img)
    os.remove(temp)
    return px


def _box_downscale(px, width, height, s):
    """Reduce `s` veces promediando bloques s×s (en Python: `Image.scale` de Blender no da
    resultados idénticos entre ejecuciones y rompería `check_repro.sh`)."""
    w, h, n = width // s, height // s, float(s * s)
    out = [0.0] * (w * h * 4)
    for y in range(h):
        acc = [[0.0] * w for _ in range(4)]
        for dy in range(s):
            base = (y * s + dy) * width * 4
            row = px[base:base + width * 4]
            for dx in range(s):
                for c in range(4):
                    acc[c] = [a + b for a, b in zip(acc[c], row[dx * 4 + c::4 * s])]
        for c in range(4):
            out[y * w * 4 + c:(y + 1) * w * 4:4] = [a / n for a in acc[c]]
    return out


def render_grid(ctx, name, frame_size, frames, directions, build_cell, fps=8.0, loop=True,
                anchor=None, team_mask=False):
    """Hoja de `directions` filas × `frames` columnas: `build_cell(d, i)` crea los objetos de la
    celda (dirección d, fotograma i) y devuelve la lista a borrar. Con `team_mask`, una segunda
    pasada renderiza solo los objetos cuyo primer material se llama «team…» en blanco: su alfa
    es la máscara de color de equipo (`<name>_mask.png`)."""
    bpy = ctx.bpy
    scene = bpy.context.scene
    w, h = frame_size
    anchor = list(anchor) if anchor else [w // 2, h - h // 4]
    folder = os.path.join(OUT, ctx.category)
    os.makedirs(folder, exist_ok=True)
    scene.render.resolution_x, scene.render.resolution_y = w * SUPERSAMPLE, h * SUPERSAMPLE
    style.frame_camera(scene, w, h, anchor)
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    temp = os.path.join(folder, "_frame.png")
    passes = [("", False)] + ([("_mask", True)] if team_mask else [])
    for suffix, mask in passes:
        out = bpy.data.images.new(name + suffix, width=w * frames, height=h * directions, alpha=True)
        pixels = [0.0] * (w * frames * h * directions * 4)
        for d in range(directions):
            for i in range(frames):
                objs = build_cell(d, i)
                if mask:
                    saved_engine = _begin_mask(bpy)
                    for o in objs:
                        mat = o.data.materials[0] if o.data.materials else None
                        if mat is not None and mat.name.startswith("team"):
                            mat.diffuse_color = (1.0, 1.0, 1.0, 1.0)
                        else:
                            o.hide_render = True
                row = _render_cell(bpy, w, h, temp)
                if mask:
                    _end_mask(bpy, saved_engine)
                for o in objs:
                    bpy.data.objects.remove(o, do_unlink=True)
                top = (directions - 1 - d) * h  # Blender numera las filas desde abajo
                for y in range(h):
                    a = ((top + y) * w * frames + i * w) * 4
                    pixels[a:a + w * 4] = row[y * w * 4:(y + 1) * w * 4]
        out.pixels = pixels
        out.filepath_raw = os.path.join(folder, name + suffix + ".png")
        out.file_format = "PNG"
        out.save()
    rel = os.path.relpath(os.path.join(folder, name + ".png"), ROOT).replace(os.sep, "/")
    entry = {
        "sheet": "res://" + rel, "frame_size": [w, h], "frames": frames, "directions": directions,
        "fps": fps, "loop": loop, "anchor": anchor,
    }
    if team_mask:
        entry["mask"] = "res://" + rel.replace(".png", "_mask.png")
    key = "%s/%s" % (ctx.category, name)
    write_entry(key, entry)
    return key


def _downscale(bpy, path, width, height):
    img = bpy.data.images.load(path)
    img.scale(width, height)
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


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
    setup_scene(bpy)
    ctx = Ctx(bpy, name, getattr(mod, "CATEGORY", "terrain"))
    mod.build(ctx)


if __name__ == "__main__":
    main()
