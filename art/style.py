"""Estilo común del arte (014): cámara, casilla, luces, escala y paleta.

Solo datos y funciones sin dependencias de Blender (salvo `bpy` recibido por parámetro), para que
todos los modelos compartan el mismo aspecto que el caballero de `art/reference/`.
Ver specs/014-arte-estilo-caballero/data-model.md «Estilo común».
"""
import math

SEED = 4242

# Cámara ortográfica isométrica (la misma que el caballero de referencia: 60° de inclinación, 45° de giro).
TILT_DEG = 60.0
YAW_DEG = 45.0
CAM_DISTANCE = 20.0

# Casilla lógica en px. TILE_SCALE es el parámetro único de resolución (FR-014, R4 de research.md).
# TILE_SCALE = 1  # decidido por Noe: 64×32
TILE_SCALE = 1
TILE_W, TILE_H = 64 * TILE_SCALE, 32 * TILE_SCALE
SUPERSAMPLE = 2                      # heredado (arte 006); el pixel art usa RENDER_OVERSAMPLE
PX_PER_METER = TILE_W / math.sqrt(2.0)   # una casilla = 1 m de lado

# Pixel art (014, R2): se renderiza a RENDER_OVERSAMPLE× y `art/pixelize.py` reduce, binariza el
# alfa, cuantiza a PALETTE_COLORS (sin tramado) y dibuja un contorno de 1 px.
RENDER_OVERSAMPLE = 4
MAX_COLORS = 32                      # tope de colores distintos por personaje (SC-009)
# Paleta fija y común (24 colores RGB 0-255) extraída de art/reference/pixel-art-prueba.png
# con k-means (semilla 4242). Es fija para evitar parpadeo de color entre fotogramas.
PALETTE_COLORS = (
    (38, 26, 24), (39, 32, 28), (43, 35, 30), (56, 45, 38), (60, 48, 39), (67, 55, 46),
    (68, 60, 44), (75, 58, 47), (78, 62, 52), (83, 68, 56), (97, 75, 54), (104, 138, 78),
    (120, 91, 60), (131, 104, 72), (140, 100, 63), (147, 121, 88), (155, 151, 115),
    (179, 168, 128), (184, 200, 172), (185, 143, 101), (201, 182, 136), (225, 205, 154),
    (238, 173, 115), (245, 242, 225),
)
OUTLINE_COLOR = (38, 26, 24)         # contorno de 1 px (el color más oscuro de la paleta)

# Cycles en CPU con los ajustes de art/reference/knight.py (R1). Semilla fija.
# Sin denoise: a 64×32 el ruido desaparece al promediar desde 4× (R3) y la reproducibilidad
# se comprueba con tolerancia (R7).
SAMPLES = 32
MAX_BOUNCES = 6
DENOISE = False
OUTLINE = (0.05, 0.04, 0.03)         # contorno oscuro usado por la pasada de máscara

# Luces: sol (principal, con sombra), relleno frío suave y contorno (rim) sin sombra.
# (nombre, energía, rotación en grados, color, proyecta sombra)
LIGHTS = (
    ("key", 3.2, (38.0, 0.0, 20.0), (1.0, 0.94, 0.85), True),
    ("fill", 0.8, (60.0, 0.0, 130.0), (0.75, 0.82, 1.0), False),
    ("rim", 2.2, (65.0, 0.0, 200.0), (0.7, 0.8, 1.0), False),
)
SUN_ANGLE_DEG = 6.0
WORLD_STRENGTH = 0.55
WORLD_LOW = (0.12, 0.09, 0.06, 1.0)   # color del «suelo» del cielo
WORLD_HIGH = (0.75, 0.85, 1.0, 1.0)   # color del cielo

PALETTE = {
    "grass": (0.36, 0.55, 0.24), "grass_dark": (0.28, 0.45, 0.20),
    "dirt": (0.45, 0.33, 0.20), "water": (0.18, 0.40, 0.62),
    "wood": (0.40, 0.27, 0.14), "stone": (0.55, 0.55, 0.58),
    "gold": (0.85, 0.70, 0.20), "leaf": (0.20, 0.42, 0.18),
    "skin": (0.80, 0.58, 0.42), "cloth": (0.70, 0.62, 0.45),
    "leather": (0.22, 0.10, 0.04),
}


def camera_location(target=(0.0, 0.0, 0.0), distance=CAM_DISTANCE):
    """Posición de la cámara mirando a `target` con la inclinación y el giro del estilo."""
    t, y = math.radians(TILT_DEG), math.radians(YAW_DEG)
    return (
        target[0] + distance * math.sin(t) * math.sin(y),
        target[1] - distance * math.sin(t) * math.cos(y),
        target[2] + distance * math.cos(t),
    )


def setup_camera(bpy, scene):
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = TILE_W / PX_PER_METER   # `frame_camera` lo ajusta a cada fotograma
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    cam.rotation_euler = (math.radians(TILT_DEG), 0.0, math.radians(YAW_DEG))
    cam.location = camera_location()
    scene.camera = cam
    return cam


def frame_camera(scene, width, height, anchor):
    """Encuadra un fotograma de `width`×`height` px a la escala común, con el origen del mundo
    (los pies o el centro de la base) en el píxel `anchor`, contado desde arriba a la izquierda."""
    cam = scene.camera.data
    side = max(width, height)                      # Blender aplica `ortho_scale` al lado mayor
    cam.ortho_scale = side / PX_PER_METER
    cam.shift_x = (width / 2.0 - anchor[0]) / side
    cam.shift_y = (anchor[1] - height / 2.0) / side


def setup_lights(bpy, scene):
    """Sol, relleno y contorno (data-model: luces del estilo común)."""
    for name, energy, rot, color, shadow in LIGHTS:
        data = bpy.data.lights.new(name, "SUN")
        data.energy = energy
        data.color = color
        data.angle = math.radians(SUN_ANGLE_DEG)
        data.use_shadow = shadow
        obj = bpy.data.objects.new(name, data)
        scene.collection.objects.link(obj)
        obj.rotation_euler = [math.radians(a) for a in rot]


def setup_world(bpy, scene):
    """Cielo en degradado como el del caballero (suave, sin tocar el fondo transparente)."""
    world = bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes["Background"]
    coord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.45
    ramp.color_ramp.elements[0].color = WORLD_LOW
    ramp.color_ramp.elements[1].position = 0.6
    ramp.color_ramp.elements[1].color = WORLD_HIGH
    rng = nt.nodes.new("ShaderNodeMapRange")
    rng.inputs["From Min"].default_value = -1
    rng.inputs["From Max"].default_value = 1
    nt.links.new(coord.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], rng.inputs["Value"])
    nt.links.new(rng.outputs["Result"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = WORLD_STRENGTH


def setup_render(bpy, scene):
    """Cycles en CPU, fondo transparente, vista Standard y semilla fija."""
    r = scene.render
    r.engine = "CYCLES"
    r.film_transparent = True
    r.resolution_percentage = 100
    r.image_settings.file_format = "PNG"
    r.image_settings.color_mode = "RGBA"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.seed = SEED
    scene.cycles.use_animated_seed = False
    scene.cycles.max_bounces = MAX_BOUNCES
    scene.cycles.use_denoising = DENOISE
    if DENOISE:
        scene.cycles.denoiser = "OPENIMAGEDENOISE"
    scene.view_settings.view_transform = "Standard"
