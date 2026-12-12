"""Comprobación: ropa + cabeza + pelo + animaciones de Quaternius en Blender con cámara y luces del juego."""
import bpy, os, sys
sys.path.insert(0, "art")
import style
S = "art/source/quaternius/"
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
def imp(p):
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.abspath(S + p)); return [o for o in bpy.data.objects if o not in old]
for f in ("UAL1_Standard", "UAL2_Standard"):
    for o in imp(f"animaciones/{f}.glb"): bpy.data.objects.remove(o)
acts = {a.name: a for a in bpy.data.actions}
for a in acts.values(): a.use_fake_user = True
print("ACCIONES", sorted(acts))
def person(sexo, pelo):
    objs = imp(f"ropa/{sexo}_Peasant.gltf")
    cab = imp(f"cabezas/Superhero_{sexo}_FullBody.gltf"); objs += cab
    for o in cab:
        if o.type == "MESH" and len(o.data.vertices) > 2000 or o.type == "MESH" and "uperhero" in o.name + o.data.name or "Sphere" in o.name:
            ids = {g.index for g in o.vertex_groups if g.name in ("Head", "neck_01")}
            bad = [v.index for v in o.data.vertices if not v.groups or max(v.groups, key=lambda g: g.weight).group not in ids]
            import bmesh
            bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table()
            bmesh.ops.delete(bm, geom=[bm.verts[i] for i in bad], context="VERTS"); bm.to_mesh(o.data); bm.free()
            print("cabeza", sexo, len(o.data.vertices), "vértices")
    for h in pelo: objs += imp(f"pelo/{h}.gltf")
    root = bpy.data.objects.new(sexo, None); sc.collection.objects.link(root)
    for o in objs:
        if o.parent is None: o.parent = root
    return root, [o for o in objs if o.type == "ARMATURE"], objs
P = {"m": person("Male", ["Hair_SimpleParted", "Hair_Beard", "Eyebrows_Regular"]), "f": person("Female", ["Hair_Buns", "Eyebrows_Female"])}
style.setup_camera(bpy, sc); style.setup_lights(bpy, sc); style.setup_world(bpy, sc); style.setup_render(bpy, sc)
sc.cycles.samples = 16
N = 640; sc.render.resolution_x = sc.render.resolution_y = N
cam = sc.camera.data; cam.ortho_scale = 2.6; cam.shift_x = 0; cam.shift_y = 0.30
def go(who, name, nf, rots):
    import math
    for k, (root, arms, objs) in P.items():
        for o in objs: o.hide_render = k != who
    root, arms, _ = P[who]; a = next(v for k, v in acts.items() if k.startswith(name)); f0, f1 = a.frame_range
    for arm in arms:
        arm.animation_data_create(); arm.animation_data.action = a
        for t in list(arm.animation_data.nla_tracks): arm.animation_data.nla_tracks.remove(t)
    for d in rots:
        root.rotation_euler[2] = math.radians(45 * d)
        for i in range(nf):
            sc.frame_set(round(f0 + (f1 - f0) * i / nf))
            sc.render.filepath = os.path.abspath(f"out/{who}_{name}_{d}_{i}.png"); bpy.ops.render.render(write_still=True)
go("m", "Idle_Loop", 1, range(8)); go("f", "Idle_Loop", 1, range(8))
go("m", "Walk_Loop", 8, [1]); go("m", "TreeChopping_Loop", 8, [1]); go("m", "Farm_Harvest", 8, [1])
go("m", "Walk_Carry_Loop", 4, [1]); go("m", "Fixing_Kneeling", 4, [1]); go("f", "TreeChopping_Loop", 4, [1])
