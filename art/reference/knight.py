"""Caballero procedural: modelado, animado y renderizado 100% por código (Blender bpy).
Uso: python knight.py <outdir> [modo] [color]
  modo: preview | hero | sprites
"""
import bpy, bmesh, math, sys, os
from mathutils import Matrix, Vector

OUT = sys.argv[1] if len(sys.argv) > 1 else "out"
MODE = sys.argv[2] if len(sys.argv) > 2 else "preview"
TEAM = sys.argv[3] if len(sys.argv) > 3 else "blue"
os.makedirs(OUT, exist_ok=True)

TEAMS = {
    "blue": ((0.03, 0.12, 0.55, 1), (0.02, 0.05, 0.25, 1)),
    "red": ((0.55, 0.04, 0.04, 1), (0.25, 0.02, 0.02, 1)),
    "green": ((0.05, 0.38, 0.10, 1), (0.02, 0.15, 0.04, 1)),
}

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ---------------------------------------------------------------- materiales
def mat(name, color, metal=0.0, rough=0.5, sheen=0.0, bump=None, emit=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = color
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if sheen:
        b.inputs["Sheen Weight"].default_value = sheen
    if bump:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        vor = nt.nodes.new("ShaderNodeTexVoronoi")
        vor.inputs["Scale"].default_value = bump
        bp = nt.nodes.new("ShaderNodeBump")
        bp.inputs["Strength"].default_value = 0.6
        nt.links.new(tc.outputs["Object"], vor.inputs["Vector"])
        nt.links.new(vor.outputs["Distance"], bp.inputs["Height"])
        nt.links.new(bp.outputs["Normal"], b.inputs["Normal"])
    if emit:
        b.inputs["Emission Color"].default_value = emit
        b.inputs["Emission Strength"].default_value = 1.0
    return m

team_main, team_dark = TEAMS[TEAM]
M = {
    "steel": mat("steel", (0.78, 0.80, 0.84, 1), 1.0, 0.22),
    "dsteel": mat("dsteel", (0.35, 0.37, 0.42, 1), 1.0, 0.35),
    "mail": mat("mail", (0.45, 0.46, 0.50, 1), 0.9, 0.5, bump=180),
    "gold": mat("gold", (1.0, 0.70, 0.22, 1), 1.0, 0.2),
    "cloth": mat("cloth", team_main, 0.0, 0.75, sheen=0.6),
    "cloth2": mat("cloth2", team_dark, 0.0, 0.8, sheen=0.6),
    "leather": mat("leather", (0.22, 0.10, 0.04, 1), 0.0, 0.55),
    "plume": mat("plume", (0.75, 0.08, 0.05, 1) if TEAM != "red" else (0.9, 0.85, 0.75, 1), 0.0, 0.85, sheen=1.0),
    "black": mat("black", (0.01, 0.01, 0.01, 1), 0.0, 0.9),
    "blade": mat("blade", (0.88, 0.9, 0.95, 1), 1.0, 0.12),
    "wood": mat("wood", (0.35, 0.2, 0.08, 1), 0.0, 0.6),
}

# ---------------------------------------------------------------- helpers
def empty(name, parent=None, loc=(0, 0, 0)):
    o = bpy.data.objects.new(name, None)
    scene.collection.objects.link(o)
    o.parent = parent
    o.location = loc
    return o

def finish(o, m, scale, rot, loc, parent, bevel, smooth):
    S = Matrix.Diagonal(Vector(scale)).to_4x4()
    R = Matrix.Rotation(rot[0], 4, "X") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[2], 4, "Z")
    o.data.transform(R @ S)
    o.location = loc
    o.parent = parent
    o.data.materials.append(m)
    if smooth:
        o.data.shade_smooth()
        o.data.set_sharp_from_angle(angle=math.radians(40))
    if bevel:
        bv = o.modifiers.new("bev", "BEVEL")
        bv.width = bevel
        bv.segments = 2
        bv.limit_method = "ANGLE"
    return o

def cube(m, scale, loc=(0, 0, 0), parent=None, rot=(0, 0, 0), bevel=0.012, smooth=True):
    bpy.ops.mesh.primitive_cube_add(size=1)
    return finish(bpy.context.active_object, m, scale, rot, loc, parent, bevel, smooth)

def cyl(m, r, depth, loc=(0, 0, 0), parent=None, rot=(0, 0, 0), scale=(1, 1, 1), v=20, r2=None, bevel=0.008):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=v, radius=r, depth=depth)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=v, radius1=r, radius2=r2, depth=depth)
    return finish(bpy.context.active_object, m, scale, rot, loc, parent, bevel, True)

def sphere(m, r, loc=(0, 0, 0), parent=None, scale=(1, 1, 1), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, radius=r)
    return finish(bpy.context.active_object, m, scale, rot, loc, parent, 0, True)

def poly_obj(name, pts2d, thick, m, parent, loc, curve=0.0, rot=(0, 0, 0), scale=1.0):
    """Polígono 2D (x,z) extruido en Y, con curvatura opcional."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    vs = [bm.verts.new((x * scale, -curve * (x * scale) ** 2, z * scale)) for x, z in pts2d]
    bm.faces.new(vs)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(me)
    o = bpy.data.objects.new(name, me)
    scene.collection.objects.link(o)
    sol = o.modifiers.new("sol", "SOLIDIFY")
    sol.thickness = thick
    sol.offset = 0
    bv = o.modifiers.new("bev", "BEVEL")
    bv.width = 0.006
    bv.segments = 2
    bv.limit_method = "ANGLE"
    R = Matrix.Rotation(rot[0], 4, "X") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[2], 4, "Z")
    me.transform(R)
    o.location = loc
    o.parent = parent
    me.materials.append(m)
    return o

# ---------------------------------------------------------------- personaje
root = empty("root")
hips = empty("hips", root, (0, 0, 0.91))

# faldón del tabardo + cota de malla
cyl(M["mail"], 0.25, 0.36, (0, 0, -0.14), hips, r2=0.2, scale=(1, 0.78, 1))
cyl(M["cloth"], 0.27, 0.40, (0, 0, -0.17), hips, r2=0.215, scale=(1, 0.8, 1), v=10)
# ribete dorado del faldón
cyl(M["gold"], 0.275, 0.03, (0, 0, -0.36), hips, scale=(1, 0.8, 1), v=10)

legs = {}
for side, sx in (("L", 1), ("R", -1)):
    th = empty("thigh" + side, hips, (0.11 * sx, 0, -0.08))
    cyl(M["mail"], 0.085, 0.40, (0, 0, -0.2), th, r2=0.07)
    kn = empty("knee" + side, th, (0, 0, -0.4))
    sphere(M["steel"], 0.075, (0, -0.035, 0), kn, scale=(1, 0.9, 1))
    cyl(M["steel"], 0.068, 0.32, (0, -0.005, -0.17), kn, r2=0.082, scale=(1, 1.05, 1))
    cube(M["leather"], (0.13, 0.25, 0.1), (0, -0.05, -0.37), kn, bevel=0.03)
    cube(M["steel"], (0.12, 0.08, 0.04), (0, -0.12, -0.33), kn, bevel=0.015)
    legs[side] = (th, kn)

chest = empty("chest", hips, (0, 0, 0.02))
# torso de malla
cube(M["mail"], (0.4, 0.26, 0.46), (0, 0, 0.25), chest, bevel=0.06)
# peto de acero bajo el tabardo (se ve en los laterales)
sphere(M["steel"], 0.2, (0, -0.02, 0.3), chest, scale=(1.08, 0.6, 1.05))
# tabardo delante y detrás
cube(M["cloth"], (0.34, 0.04, 0.5), (0, -0.14, 0.22), chest, bevel=0.015)
cube(M["cloth"], (0.34, 0.04, 0.5), (0, 0.14, 0.22), chest, bevel=0.015)
# ribetes dorados
for zz in (0.47, -0.03):
    cube(M["gold"], (0.35, 0.05, 0.025), (0, -0.142, zz), chest, bevel=0.006)
# emblema: cruz dorada
cube(M["gold"], (0.05, 0.02, 0.22), (0, -0.165, 0.24), chest, bevel=0.005)
cube(M["gold"], (0.16, 0.02, 0.05), (0, -0.165, 0.28), chest, bevel=0.005)
# cinturón y hebilla
cyl(M["leather"], 0.235, 0.07, (0, 0, 0.02), chest, scale=(1, 0.72, 1))
cube(M["gold"], (0.07, 0.03, 0.06), (0, -0.175, 0.02), chest, bevel=0.01)
# vaina de la espada en la cadera izquierda
cyl(M["leather"], 0.03, 0.55, (0.24, 0.05, -0.2), chest, rot=(0.35, 0, 0))
# gola
cyl(M["steel"], 0.12, 0.1, (0, 0, 0.5), chest, r2=0.1)

# cabeza / yelmo
head = empty("head", chest, (0, 0, 0.54))
cyl(M["steel"], 0.14, 0.3, (0, 0, 0.15), head, r2=0.13, v=24)
sphere(M["steel"], 0.131, (0, 0, 0.3), head, scale=(1, 1, 0.55))
cyl(M["gold"], 0.145, 0.035, (0, 0, 0.03), head, v=24)
cube(M["black"], (0.24, 0.04, 0.035), (0, -0.122, 0.185), head, bevel=0.008)
cube(M["gold"], (0.03, 0.03, 0.12), (0, -0.138, 0.09), head, bevel=0.006)
cube(M["gold"], (0.03, 0.03, 0.08), (0, -0.138, 0.25), head, bevel=0.006)
# agujeros de respiración
for i in range(3):
    for j in range(2):
        sphere(M["black"], 0.008, (0.045 + 0.02 * i, -0.13, 0.07 - 0.025 * j), head)
        sphere(M["black"], 0.008, (-0.045 - 0.02 * i, -0.13, 0.07 - 0.025 * j), head)
# cresta / penacho
cube(M["gold"], (0.03, 0.06, 0.06), (0, 0, 0.36), head, bevel=0.01)
for i in range(16):
    t = i / 15
    sphere(M["plume"], 0.075 - 0.035 * t,
           (0, -0.03 + 0.42 * t, 0.42 + 0.1 * math.sin(t * 2.6) - 0.25 * t * t),
           head, scale=(0.55, 1.3, 1.0))

# capa
def make_cape():
    me = bpy.data.meshes.new("cape")
    bm = bmesh.new()
    nx, nz = 10, 14
    grid = []
    for j in range(nz + 1):
        v = j / nz
        row = []
        w = 0.21 + 0.17 * v
        for i in range(nx + 1):
            u = i / nx * 2 - 1
            x = u * w
            y = 0.03 * (1 - u * u) + 0.025 * math.sin(u * math.pi * 2.5) * v + 0.06 * v
            z = -v * 0.92
            row.append(bm.verts.new((x, y, z)))
        grid.append(row)
    for j in range(nz):
        for i in range(nx):
            bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    bm.to_mesh(me)
    o = bpy.data.objects.new("cape", me)
    scene.collection.objects.link(o)
    me.shade_smooth()
    s = o.modifiers.new("sol", "SOLIDIFY")
    s.thickness = 0.02
    me.materials.append(M["cloth2"])
    return o

capep = empty("capep", chest, (0, 0.15, 0.47))
cape = make_cape()
cape.parent = capep

arms = {}
for side, sx in (("L", 1), ("R", -1)):
    sh = empty("shoulder" + side, chest, (0.27 * sx, 0, 0.4))
    sphere(M["steel"], 0.135, (0.03 * sx, 0, 0.02), sh, scale=(1, 1.05, 0.8))
    cyl(M["gold"], 0.13, 0.02, (0.03 * sx, 0, -0.04), sh, scale=(1, 1.05, 1))
    cyl(M["mail"], 0.065, 0.3, (0, 0, -0.15), sh)
    el = empty("elbow" + side, sh, (0, 0, -0.3))
    sphere(M["steel"], 0.065, (0, 0.01, 0), el)
    cyl(M["steel"], 0.065, 0.26, (0, 0, -0.13), el, r2=0.08)
    if side == "R":
        sphere(M["dsteel"], 0.072, (0, 0, -0.3), el, scale=(0.9, 1, 1.1))
    hand = empty("hand" + side, el, (0, 0, -0.3))
    arms[side] = (sh, el, hand)

# espada en la mano derecha (hoja a lo largo de -Y local)
grip = empty("grip", arms["R"][2])
sword = empty("sword", grip)
cyl(M["leather"], 0.022, 0.17, (0, 0, 0), sword, rot=(math.pi / 2, 0, 0), v=10)
sphere(M["gold"], 0.035, (0, 0.1, 0), sword)
cube(M["gold"], (0.26, 0.035, 0.035), (0, -0.1, 0), sword, bevel=0.012)
for sx in (1, -1):
    sphere(M["gold"], 0.025, (0.13 * sx, -0.1, 0), sword)
blade_pts = [(-0.032, 0), (0.032, 0), (0.028, 0.78), (0, 0.88), (-0.028, 0.78)]
bl = poly_obj("blade", blade_pts, 0.014, M["blade"], sword, (0, -0.115, 0), rot=(math.pi / 2, 0, 0))
# rotamos para que la hoja apunte a -Y
cube(M["dsteel"], (0.01, 0.6, 0.016), (0, -0.45, 0), sword, bevel=0)

# escudo (montado en el pecho, a la izquierda)
shieldp = empty("shieldp", chest, (0.3, -0.46, 0.16))
out = []
for i in range(9):
    t = i / 8
    out.append((0.22 * math.cos(t * math.pi / 2), 0.05 - 0.36 * math.sin(t * math.pi / 2)))
pts = [(-0.22, 0.3), (0.22, 0.3)] + out[:-1] + [(0, -0.31)] + [(-x, z) for x, z in reversed(out[:-1])]
# borde de acero (detrás) y cara del escudo
poly_obj("shield_rim", pts, 0.035, M["steel"], shieldp, (0, 0.012, 0), curve=0.9, scale=1.0)
poly_obj("shield", pts, 0.03, M["cloth"], shieldp, (0, -0.006, 0), curve=0.9, scale=0.92)
# emblema: león estilizado no; estrella de 8 puntas dorada + banda
star = []
for i in range(16):
    a = i / 16 * 2 * math.pi + math.pi / 2
    r = 0.11 if i % 2 == 0 else 0.045
    star.append((r * math.cos(a), r * math.sin(a) + 0.02))
poly_obj("emblem", star, 0.02, M["gold"], shieldp, (0, -0.095, 0), curve=0.9)
band = [(-0.2, 0.24), (-0.14, 0.24), (0.2, -0.12), (0.2, -0.06), (-0.2, 0.3)]
cube(M["gold"], (0.42, 0.02, 0.03), (0, -0.07, 0.22), shieldp, bevel=0.005)
for i in range(4):
    sphere(M["steel"], 0.014, (-0.15 + 0.1 * i, -0.075, 0.26), shieldp)

# ---------------------------------------------------------------- escena
world = bpy.data.worlds.new("w")
scene.world = world
world.use_nodes = True
wn = world.node_tree
bg = wn.nodes["Background"]
tc = wn.nodes.new("ShaderNodeTexCoord")
sep = wn.nodes.new("ShaderNodeSeparateXYZ")
ramp = wn.nodes.new("ShaderNodeValToRGB")
ramp.color_ramp.elements[0].position = 0.45
ramp.color_ramp.elements[0].color = (0.12, 0.09, 0.06, 1)
ramp.color_ramp.elements[1].position = 0.6
ramp.color_ramp.elements[1].color = (0.75, 0.85, 1.0, 1)
mapr = wn.nodes.new("ShaderNodeMapRange")
mapr.inputs["From Min"].default_value = -1
mapr.inputs["From Max"].default_value = 1
wn.links.new(tc.outputs["Generated"], sep.inputs[0])
wn.links.new(sep.outputs["Z"], mapr.inputs["Value"])
wn.links.new(mapr.outputs["Result"], ramp.inputs["Fac"])
wn.links.new(ramp.outputs["Color"], bg.inputs["Color"])
bg.inputs["Strength"].default_value = 0.55

def sun(name, energy, rot, color, cast=True):
    d = bpy.data.lights.new(name, "SUN")
    d.energy = energy
    d.color = color
    d.angle = math.radians(6)
    d.use_shadow = cast
    o = bpy.data.objects.new(name, d)
    scene.collection.objects.link(o)
    o.rotation_euler = [math.radians(a) for a in rot]
    return o

sun("key", 3.2, (38, 0, 20), (1.0, 0.94, 0.85))
sun("rim", 2.2, (65, 0, 200), (0.7, 0.8, 1.0), cast=False)

bpy.ops.mesh.primitive_plane_add(size=20)
ground = bpy.context.active_object
ground.is_shadow_catcher = True

cam_d = bpy.data.cameras.new("cam")
cam_d.type = "ORTHO"
cam = bpy.data.objects.new("cam", cam_d)
scene.collection.objects.link(cam)
scene.camera = cam
CAM_ROT = (math.radians(60), 0, math.radians(45))
def place_cam(target, scale):
    R = Matrix.Rotation(CAM_ROT[2], 4, "Z") @ Matrix.Rotation(CAM_ROT[0], 4, "X")
    cam.rotation_euler = CAM_ROT
    cam.location = Vector(target) + (R @ Vector((0, 0, 12, 0))).xyz
    cam_d.ortho_scale = scale

r = scene.render
r.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.use_denoising = True
scene.cycles.denoiser = "OPENIMAGEDENOISE"
r.film_transparent = True
r.image_settings.file_format = "PNG"
r.image_settings.color_mode = "RGBA"
scene.view_settings.view_transform = "Standard"
scene.cycles.max_bounces = 6

# ---------------------------------------------------------------- animación
P0 = dict(hipsZ=0, chestX=0, chestZ=0, headX=0, shRX=-0.35, shRZ=-0.1, elRX=-0.9, gripX=0.4,
          shLX=-0.35, shLZ=0.15, elLX=-0.45, thLX=-0.1, thRX=0.12, knLX=0.1, knRX=0.15,
          capeX=0.08, capeZ=0, shieldZ=-0.25, shieldX=0, rootZ=0)

def lerp_pose(a, b, t):
    t = t * t * (3 - 2 * t)
    return {k: a[k] + (b[k] - a[k]) * t for k in a}

def P(**kw):
    d = dict(P0); d.update(kw); return d

def pose_idle(p):
    s = math.sin(2 * math.pi * p)
    return P(hipsZ=0.008 * s, chestX=0.025 * s, headX=-0.03 * s, shRX=-0.35 + 0.04 * s,
             elRX=-0.9 - 0.05 * s, capeX=0.08 + 0.03 * math.sin(2 * math.pi * p + 1), shLX=-0.6 + 0.03 * s)

def pose_walk(p):
    a = 2 * math.pi * p
    s = math.sin(a)
    kL = 0.15 + 0.75 * max(0.0, math.sin(a - math.pi * 0.5 + math.pi)) * (1 if s < 0.3 else 0.6)
    kR = 0.15 + 0.75 * max(0.0, math.sin(a - math.pi * 0.5)) * (1 if s > -0.3 else 0.6)
    return P(hipsZ=-0.045 * abs(s) + 0.01, thLX=-0.55 * s, thRX=0.55 * s, knLX=kL, knRX=kR,
             shRX=-0.35 + 0.2 * s, chestZ=-0.08 * s, chestX=-0.06, headX=0.04,
             shLX=-0.6 - 0.1 * s, capeX=0.28 + 0.07 * math.sin(2 * a), capeZ=0.05 * s,
             shieldZ=-0.25 + 0.05 * s)

KEY_ATK = [
    (0.0, P()),
    (0.3, P(shRX=-2.7, shRZ=-0.35, elRX=-1.3, gripX=0.2, chestZ=-0.35, chestX=0.1, headX=-0.05,
            thLX=-0.2, thRX=0.25, hipsZ=-0.01, shieldZ=-0.05, shLX=-0.8, capeX=0.15)),
    (0.45, P(shRX=-1.3, shRZ=-0.1, elRX=-0.15, gripX=1.2, chestZ=0.35, chestX=-0.22, headX=0.12,
             thLX=-0.55, thRX=0.4, knLX=0.4, knRX=0.25, hipsZ=-0.06, shieldZ=-0.5, shLX=-0.4, capeX=0.35)),
    (0.6, P(shRX=-0.5, shRZ=0.15, elRX=-0.2, gripX=1.3, chestZ=0.45, chestX=-0.25, headX=0.12,
            thLX=-0.55, thRX=0.4, knLX=0.4, knRX=0.25, hipsZ=-0.07, shieldZ=-0.5, shLX=-0.4, capeX=0.3)),
    (1.0, P()),
]

def pose_attack(p):
    for (t0, a), (t1, b) in zip(KEY_ATK, KEY_ATK[1:]):
        if t0 <= p <= t1:
            return lerp_pose(a, b, (p - t0) / (t1 - t0))
    return P()

ANIMS = {"idle": (pose_idle, 8), "walk": (pose_walk, 12), "attack": (pose_attack, 12)}

O = bpy.data.objects
def apply(pp, facing):
    root.rotation_euler = (0, 0, facing)
    hips.location.z = 0.91 + pp["hipsZ"]
    chest.rotation_euler = (pp["chestX"], 0, pp["chestZ"])
    head.rotation_euler = (pp["headX"], 0, -pp["chestZ"] * 0.5)
    O["shoulderR"].rotation_euler = (pp["shRX"], 0, pp["shRZ"])
    O["elbowR"].rotation_euler = (pp["elRX"], 0, 0)
    grip.rotation_euler = (pp["gripX"], 0, 0)
    O["shoulderL"].rotation_euler = (pp["shLX"], 0, pp["shLZ"])
    O["elbowL"].rotation_euler = (pp["elLX"], 0, -0.4)
    O["thighL"].rotation_euler = (pp["thLX"], 0, 0.03)
    O["thighR"].rotation_euler = (pp["thRX"], 0, -0.03)
    O["kneeL"].rotation_euler = (pp["knLX"], 0, 0)
    O["kneeR"].rotation_euler = (pp["knRX"], 0, 0)
    capep.rotation_euler = (pp["capeX"], 0, pp["capeZ"])
    shieldp.rotation_euler = (pp["shieldX"], 0, pp["shieldZ"])

# 8 direcciones: 0 = mira a cámara (S); sentido horario en pantalla
DIRS = ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
def facing(i):
    return math.radians(45 - 45 * i) if False else math.radians(45 + 45 * i)

def render(path):
    r.filepath = path
    bpy.ops.render.render(write_still=True)

if MODE == "none":
    pass
elif MODE == "preview":
    r.resolution_x = r.resolution_y = 512
    scene.cycles.samples = 32
    place_cam((0, 0, 1.05), 2.9)
    for name, i, p in (("idle", 7, 0.0), ("attack", 7, 0.3), ("attack", 7, 0.5), ("walk", 0, 0.25)):
        fn, _ = ANIMS[name]
        apply(fn(p), facing(i))
        render(f"{OUT}/prev_{name}_{i}_{p}.png")
elif MODE == "hero":
    r.resolution_x = 1000
    r.resolution_y = 1200
    scene.cycles.samples = 128
    place_cam((0, 0, 1.05), 2.7)
    apply(pose_attack(0.3), facing(int(sys.argv[4]) if len(sys.argv) > 4 else 7))
    render(f"{OUT}/hero_{TEAM}.png")
else:
    r.resolution_x = r.resolution_y = 256
    scene.cycles.samples = 40
    place_cam((0, 0, 1.05), 2.9)
    only = sys.argv[4].split(",") if len(sys.argv) > 4 else list(ANIMS)
    for name in only:
        fn, n = ANIMS[name]
        for di, dn in enumerate(DIRS):
            for f in range(n):
                apply(fn(f / n), facing(di))
                render(f"{OUT}/{TEAM}/{name}/{dn}_{f:02d}.png")
