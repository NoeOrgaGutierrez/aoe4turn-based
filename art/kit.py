"""Kit de modelado compartido (014), extraído de `art/reference/knight.py` (T002/T004).

Helpers a extraer del caballero de referencia (T002), tras leer knight.py, compose.py y caballero.jpg:
  - `mat(...)`            -> `material()`: Principled BSDF con metal/rugosidad/«sheen» y bump opcional.
  - `finish(...)`         -> `_finish()`: aplica escala y rotación a la malla, la cuelga de un padre,
                             suaviza con ángulo de 40° y añade bisel (2 segmentos, límite por ángulo).
  - `cube/cyl/sphere`     -> `cube()`, `cyl()`, `sphere()`: primitivas con bisel.
  - `empty(...)`          -> `joint()`: articulación (Empty) para animar por jerarquía.
  - `poly_obj(...)`       -> `poly()`: polígono 2D extruido (solidify + bisel).
  - luces y cielo         -> viven en `art/style.py` (sol, relleno y contorno).
  - `compose.py` (recolor por tono) NO se reutiliza: la máscara de equipo usa materiales `team*` (R4).
El aspecto del caballero (caballero.jpg): biseles pequeños que cazan la luz, metales brillantes,
telas mate con «sheen», contraste de color entre piezas y siluetas con volumen.

Los materiales `team*` se crean en blanco aditivo y marcan la zona de color de equipo: la pasada de
máscara de `common.py` solo renderiza los objetos cuyo primer material empieza por «team».
Todo se ejecuta dentro de Blender (`bpy`, `bmesh` y `mathutils` solo existen allí).
"""
import math

import bpy
import bmesh
from mathutils import Matrix, Vector

TEAM_PREFIX = "team"


def material(name, color, metal=0.0, rough=0.5, sheen=0.0, bump=None, emit=None):
    """Material Principled. `color` es RGB o RGBA; también fija `diffuse_color` (vista previa/máscara)."""
    rgba = tuple(color) + (1.0,) if len(color) == 3 else tuple(color)
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.diffuse_color = rgba
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = rgba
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


def team_material(name="team"):
    """Zona de color de equipo: blanca (la máscara usa su alfa; el color real se aplica en el juego)."""
    if not name.startswith(TEAM_PREFIX):
        name = TEAM_PREFIX + name
    return material(name, (1.0, 1.0, 1.0), rough=0.7, sheen=0.4)


def is_team(mat):
    return mat is not None and mat.name.startswith(TEAM_PREFIX)


def joint(scene, name, parent=None, loc=(0, 0, 0)):
    """Articulación: Empty al que se cuelgan las piezas y que se gira para animar."""
    o = bpy.data.objects.new(name, None)
    scene.collection.objects.link(o)
    o.parent = parent
    o.location = loc
    return o


def _finish(o, m, scale, rot, loc, parent, bevel, smooth):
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
    """Caja de lado 1 escalada a `scale`, con bisel."""
    bpy.ops.mesh.primitive_cube_add(size=1)
    return _finish(bpy.context.active_object, m, scale, rot, loc, parent, bevel, smooth)


def cyl(m, r, depth, loc=(0, 0, 0), parent=None, rot=(0, 0, 0), scale=(1, 1, 1), v=20, r2=None,
        bevel=0.008):
    """Cilindro (o cono truncado si `r2`) con bisel."""
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=v, radius=r, depth=depth)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=v, radius1=r, radius2=r2, depth=depth)
    return _finish(bpy.context.active_object, m, scale, rot, loc, parent, bevel, True)


def sphere(m, r, loc=(0, 0, 0), parent=None, scale=(1, 1, 1), rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, radius=r)
    return _finish(bpy.context.active_object, m, scale, rot, loc, parent, 0, True)


def poly(scene, name, pts2d, thick, m, parent, loc, curve=0.0, rot=(0, 0, 0), scale=1.0):
    """Polígono 2D (x, z) extruido en Y, con curvatura opcional, solidify y bisel."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    vs = [bm.verts.new((x * scale, -curve * (x * scale) ** 2, z * scale)) for x, z in pts2d]
    bm.faces.new(vs)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(me)
    bm.free()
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
