"""Utilidades comunes del pipeline de arte (se ejecuta dentro de Blender).

Cámara ortográfica (inclinación 60°, giro 45°), escala común, luz y paleta.
Render determinista: semilla y versión de Blender fijadas. Ver specs/006-apartado-grafico.
"""
import importlib.util
import json
import math
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "art")
CATALOG = os.path.join(OUT, "catalog.json")

SEED = 4242
TILT_DEG = 60.0
YAW_DEG = 45.0
TILE_W, TILE_H = 64, 32          # casilla final en px
SUPERSAMPLE = 2                  # se renderiza a 2x y se reduce a TILE_W x TILE_H
PX_PER_METER = TILE_W / math.sqrt(2.0)  # una casilla = 1 m de lado
OUTLINE = (0.05, 0.04, 0.03)

PALETTE = {
    "grass": (0.36, 0.55, 0.24), "grass_dark": (0.28, 0.45, 0.20),
    "dirt": (0.45, 0.33, 0.20), "water": (0.18, 0.40, 0.62),
    "wood": (0.40, 0.27, 0.14), "stone": (0.55, 0.55, 0.58),
    "gold": (0.85, 0.70, 0.20), "leaf": (0.20, 0.42, 0.18),
}


class Ctx:
    """Contexto que reciben los modelos: `build(ctx)` y `STATES`."""

    def __init__(self, bpy, key, category):
        self.bpy, self.key, self.category = bpy, key, category
        self.palette = PALETTE
        self.seed = SEED


def setup_scene(bpy):
    """Escena limpia con cámara ortográfica, luz principal y contorno."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.film_transparent = True
    scene.render.resolution_percentage = 100
    scene.display.shading.show_object_outline = True
    scene.display.shading.object_outline_color = OUTLINE
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    # ancho visible = un fotograma de TILE_W px a PX_PER_METER px/m
    cam_data.ortho_scale = TILE_W / PX_PER_METER
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.rotation_euler = (math.radians(TILT_DEG), 0.0, math.radians(YAW_DEG))
    d = 20.0
    cam.location = (
        d * math.sin(math.radians(TILT_DEG)) * math.sin(math.radians(YAW_DEG)),
        -d * math.sin(math.radians(TILT_DEG)) * math.cos(math.radians(YAW_DEG)),
        d * math.cos(math.radians(TILT_DEG)),
    )
    scene.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    scene.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(50), 0, math.radians(-30))
    return scene


def render_sheet(ctx, name, frame_size, frames, directions=1, fps=8.0, loop=True,
                 anchor=None, team_mask=False):
    """Renderiza una hoja (filas = direcciones, columnas = fotogramas) y la registra.

    Se renderiza a 2x; la reducción a `frame_size` y la máscara de equipo
    (`<name>_mask.png`, si `team_mask`) se generan aquí. Devuelve la clave del catálogo.
    """
    bpy = ctx.bpy
    scene = bpy.context.scene
    w, h = frame_size
    folder = os.path.join(OUT, ctx.category)
    os.makedirs(folder, exist_ok=True)
    sheet = os.path.join(folder, name + ".png")
    scene.render.resolution_x = w * SUPERSAMPLE * frames
    scene.render.resolution_y = h * SUPERSAMPLE * directions
    scene.render.filepath = sheet
    scene.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)
    _downscale(bpy, sheet, w * frames, h * directions)
    rel = os.path.relpath(sheet, ROOT).replace(os.sep, "/")
    entry = {
        "sheet": "res://" + rel, "frame_size": [w, h], "frames": frames,
        "directions": directions, "fps": fps, "loop": loop,
        "anchor": list(anchor) if anchor else [w // 2, h - h // 4],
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
    folder = os.path.join(OUT, ctx.category)
    os.makedirs(folder, exist_ok=True)
    sheet = os.path.join(folder, name + ".png")
    scene.render.resolution_x, scene.render.resolution_y = w * SUPERSAMPLE, h * SUPERSAMPLE
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    out = bpy.data.images.new(name, width=w * frames, height=h, alpha=True)
    pixels = [0.0] * (w * frames * h * 4)
    for i in range(frames):
        temp = os.path.join(folder, "_frame.png")
        objs = build_frame(i)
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
        "fps": fps, "loop": False, "anchor": list(anchor) if anchor else [w // 2, h - h // 4],
    })
    return key


def _render_cell(bpy, w, h, temp):
    """Renderiza la escena actual y devuelve sus píxeles ya reducidos a (w, h)."""
    scene = bpy.context.scene
    scene.render.filepath = temp
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(temp)
    img.scale(w, h)
    px = list(img.pixels)
    bpy.data.images.remove(img)
    os.remove(temp)
    return px


def render_grid(ctx, name, frame_size, frames, directions, build_cell, fps=8.0, loop=True,
                anchor=None, team_mask=False):
    """Hoja de `directions` filas × `frames` columnas: `build_cell(d, i)` crea los objetos de la
    celda (dirección d, fotograma i) y devuelve la lista a borrar. Con `team_mask`, una segunda
    pasada renderiza solo los objetos cuyo primer material se llama «team…» en blanco: su alfa
    es la máscara de color de equipo (`<name>_mask.png`)."""
    bpy = ctx.bpy
    scene = bpy.context.scene
    w, h = frame_size
    folder = os.path.join(OUT, ctx.category)
    os.makedirs(folder, exist_ok=True)
    scene.render.resolution_x, scene.render.resolution_y = w * SUPERSAMPLE, h * SUPERSAMPLE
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
                    for o in objs:
                        mat = o.data.materials[0] if o.data.materials else None
                        if mat is not None and mat.name.startswith("team"):
                            mat.diffuse_color = (1.0, 1.0, 1.0, 1.0)
                        else:
                            o.hide_render = True
                row = _render_cell(bpy, w, h, temp)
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
        "fps": fps, "loop": loop, "anchor": list(anchor) if anchor else [w // 2, h - h // 4],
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
