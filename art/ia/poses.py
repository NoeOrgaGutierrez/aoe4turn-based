"""Guías de pose del aldeano: `blender --background --python art/ia/poses.py -- CARPETA [animación...]`.

Reutiliza el esqueleto, las animaciones y las herramientas de `art/models/villager.py` (modelos CC0 de
Quaternius), con la túnica azul del equipo, y guarda una tira PNG por animación y dirección a
`SCALE`× el fotograma del juego sobre fondo magenta. La IA las redibuja en `villager.py`.
"""
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.dirname(HERE)
sys.path[:0] = [ART, os.path.join(ART, "models")]
import character  # noqa: E402
import common  # noqa: E402
import style  # noqa: E402
import villager  # noqa: E402
import villager_props as props  # noqa: E402

SCALE = 6          # múltiplo entero del fotograma del juego
BLUE = (0.03, 0.13, 0.62, 1.0)


def recolor(meshes):
    """Túnica azul lisa (zona de equipo); el resto conserva sus texturas."""
    for o in meshes:
        for m in o.data.materials:
            if m and m.name.startswith("team"):
                sock = m.node_tree.nodes["Principled BSDF"].inputs["Base Color"]
                src = sock.links[0].from_socket if sock.is_linked else None
                if src:                       # conserva los pliegues: textura en gris × azul
                    nt = m.node_tree
                    bw = nt.nodes.new("ShaderNodeRGBToBW")
                    ramp = nt.nodes.new("ShaderNodeMapRange")
                    ramp.inputs["From Max"].default_value = 0.45
                    ramp.inputs["To Min"].default_value = 0.55
                    ramp.inputs["To Max"].default_value = 1.5
                    mul = nt.nodes.new("ShaderNodeVectorMath")
                    mul.operation = "SCALE"
                    mul.inputs[0].default_value = BLUE[:3]
                    nt.links.new(src, bw.inputs[0])
                    nt.links.new(bw.outputs[0], ramp.inputs["Value"])
                    nt.links.new(ramp.outputs[0], mul.inputs["Scale"])
                    nt.links.new(mul.outputs[0], sock)
                else:
                    sock.default_value = BLUE


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    out, only = args[0], args[1:]
    os.makedirs(out, exist_ok=True)
    scene = common.setup_scene(bpy)
    scene.cycles.samples = 12
    scene.cycles.use_denoising = True
    actions = character.load_actions()
    person = character.build_person()
    root, arms, meshes = person
    recolor(meshes)
    w, h = villager.FRAME
    scene.render.resolution_x, scene.render.resolution_y = w * SCALE, h * SCALE
    style.frame_camera(scene, w, h, villager.ANCHOR)
    tmp = os.path.join(out, "_tmp.png")
    for anim, (frames, _fps, tool, carry, _a) in villager.STATES.items():
        if only and anim not in only:
            continue
        extra = (props.make_tool(tool, arms) if tool else []) + (props.make_load(carry, arms) if carry else [])
        for d in range(8):
            character.set_yaw(root, villager.DIRECTION_YAW[d])
            cells = []
            for i in range(frames):
                villager.pose_for(person, actions, anim, i, frames)
                a = common._render_raw(bpy, tmp)
                k = a[:, :, 3:4]
                cells.append(np.concatenate([a[:, :, :3] * k + np.array([1.0, 0.0, 1.0]) * (1 - k),
                                             np.ones_like(k)], 2))
            common._write_png(bpy, "t", np.concatenate(cells, 1), os.path.join(out, "%s_%d.png" % (anim, d)))
        for o in extra:
            bpy.data.objects.remove(o, do_unlink=True)
        print("poses", anim, flush=True)


main()
