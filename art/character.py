"""Personaje humano con esqueleto a partir de los modelos CC0 de Quaternius (014, FR-002, R1).

Monta con `bpy`: ropa `Legacy` de campesino + cabeza del cuerpo base + pelo, y asigna las acciones
de UAL1/UAL2 sin retargeting (todo comparte el esqueleto de 65 huesos). Ver
`art/source/quaternius/README.md` y `ejemplo_render.py`, de donde parte.

- La cabeza sale del cuerpo base borrando los vértices cuyo hueso principal no sea `Head`/`neck_01`.
- La túnica (`*_Peasant_Body`) lleva un material cuyo nombre empieza por `team`: la pasada de máscara
  de `common.py` la pinta de blanco y el juego la tiñe con el color del equipo. El resto de la ropa
  no es de equipo.
- El pelo llega gris: su color se da multiplicando la textura en el material.
- Blender añade un sufijo `_Armature.NNN` a las acciones: se buscan por prefijo.
- Las manos van vacías: `attach_to_hand` cuelga herramientas y cargas del hueso de la mano.
"""
import math
import os

import bmesh
import bpy

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "art", "source", "quaternius")
HEAD_BONES = ("Head", "neck_01")
HAND_BONE = "hand_r"
# Escala del modelo (1,8 m) para que quepa en el fotograma de 48×56 px a 45 px/m.
SCALE = 0.55
HAIR_COLOR = (0.30, 0.17, 0.08, 1.0)


def _import(rel):
    old = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SOURCE, rel))
    return [o for o in bpy.data.objects if o not in old]


def load_actions():
    """Importa UAL1 y UAL2, conserva solo sus acciones y devuelve {nombre sin sufijo: acción}."""
    for f in ("UAL1_Standard", "UAL2_Standard"):
        for o in _import("animaciones/%s.glb" % f):
            bpy.data.objects.remove(o)
    actions = {}
    for a in bpy.data.actions:
        a.use_fake_user = True
        actions[a.name.split("_Armature")[0]] = a
    return actions


def _keep_head(obj):
    """Borra de la malla los vértices cuyo hueso principal no es de la cabeza (atravesarían la ropa)."""
    ids = {g.index for g in obj.vertex_groups if g.name in HEAD_BONES}
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    bad = []
    for v in bm.verts:
        gs = obj.data.vertices[v.index].groups
        if not gs or max(gs, key=lambda g: g.weight).group not in ids:
            bad.append(v)
    bmesh.ops.delete(bm, geom=bad, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()


def _tint(mat, color):
    """Multiplica la textura base del material por `color` (el pelo llega en gris)."""
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    sock = bsdf.inputs["Base Color"]
    if sock.is_linked:
        src = sock.links[0].from_socket
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        nt.links.new(src, mix.inputs["A"])
        mix.inputs["B"].default_value = color
        nt.links.new(mix.outputs["Result"], sock)
    else:
        sock.default_value = color
    mat.diffuse_color = color


def build_person(sex="Male", hair=("Hair_SimpleParted", "Hair_Beard"), eyebrows="Eyebrows_Regular",
                 hair_color=HAIR_COLOR, skin="Light"):
    """Monta un aldeano. Devuelve `(root, armaduras, mallas)`; `root` es un Empty que se gira y escala.
    `sex` es «Male» o «Female»."""
    objs = _import("ropa/%s_Peasant.gltf" % sex)
    head_objs = _import("cabezas/Superhero_%s_FullBody.gltf" % sex)
    objs += head_objs
    for h in list(hair) + [eyebrows]:
        objs += _import("pelo/%s.gltf" % h)

    meshes = []
    for o in list(objs):
        if o.type == "MESH" and o.name.startswith("Icosphere"):   # forma auxiliar del glTF
            bpy.data.objects.remove(o)
            objs.remove(o)
        elif o.type == "MESH" and o in head_objs:
            if o.name.startswith("SuperHero"):
                _keep_head(o)
                meshes.append(o)
            elif o.name == "Eyes":
                meshes.append(o)
            else:                           # cejas del cuerpo base: se usan las del pack de pelo
                bpy.data.objects.remove(o)
                objs.remove(o)
        elif o.type == "MESH":
            meshes.append(o)

    for o in meshes:
        if o.name.startswith("Hair_") or o.name.startswith("Eyebrows"):
            for i, m in enumerate(o.data.materials):
                if m is not None:
                    c = m.copy()
                    o.data.materials[i] = c
                    _tint(c, hair_color)
        elif o.name.endswith("_Body"):      # túnica: zona de color de equipo
            m = o.data.materials[0].copy()
            m.name = "team_tunica"
            o.data.materials[0] = m

    scene = bpy.context.scene
    root = bpy.data.objects.new("persona", None)
    scene.collection.objects.link(root)
    root.scale = (SCALE, SCALE, SCALE)
    for o in objs:
        if o.parent is None:
            o.parent = root
    arms = [o for o in objs if o.type == "ARMATURE"]
    return root, arms, meshes


def set_pose(arms, action, phase):
    """Pone la pose de `action` en la fase 0..1 de su recorrido (sin retargeting)."""
    f0, f1 = action.frame_range
    for arm in arms:
        if arm.animation_data is None:
            arm.animation_data_create()
        arm.animation_data.action = action
        for t in list(arm.animation_data.nla_tracks):
            arm.animation_data.nla_tracks.remove(t)
    bpy.context.scene.frame_set(int(round(f0 + (f1 - f0) * phase)))
    bpy.context.view_layer.update()


def set_yaw(root, degrees):
    root.rotation_euler[2] = math.radians(degrees)


def hand_bone_parent(arms, bone=HAND_BONE):
    """Armadura que tiene el hueso de la mano (todas lo tienen; se usa la de la ropa)."""
    for arm in arms:
        if bone in arm.pose.bones:
            return arm
    raise RuntimeError("sin hueso %s" % bone)


def attach_to_hand(obj, arms, bone=HAND_BONE, loc=(0, 0, 0), rot=(0, 0, 0)):
    """Sujeta `obj` al hueso de la mano: se mueve con la animación. `loc`/`rot` son locales al hueso."""
    arm = hand_bone_parent(arms, bone)
    obj.parent = arm
    obj.parent_type = "BONE"
    obj.parent_bone = bone
    obj.location = loc
    obj.rotation_euler = rot
