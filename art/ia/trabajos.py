"""Reparte el dibujo con IA entre runners de GitHub (workflows `arte-ia.yml` y `arte-ia-revisar.yml`).

    python3 art/ia/trabajos.py planificar CARPETA [--previas CARPETA] [--grupos 256]
    python3 art/ia/trabajos.py referencias CARPETA
    python3 art/ia/trabajos.py dibujar CARPETA GRUPO SALIDA
    python3 art/ia/trabajos.py montar CARPETA DIBUJOS

Lee `art/ia/pedido.txt`: una orden por línea, el nombre de un script de esta carpeta y sus argumentos.

    buildings house mill
    poses POSES walk
    villager --poses POSES walk

`planificar` ejecuta esas órdenes sin IA: cada imagen pedida queda como un trabajo (texto, semilla y guía PNG).
`referencias` dibuja, para cada orden con personajes, una referencia del personaje (motor ligero: mismo aspecto en
todos los fotogramas). `dibujar` hace los de un grupo con el motor de `ARTE_MOTOR`: `ligero` (SD 1.5 + LCM en CPU,
por defecto, `ligero.py`) o `flux` (FLUX.2 klein en ComfyUI, `comfy.py`). `montar` repite las órdenes con los dibujos.
"""
import hashlib
import json
import os
import runpy
import shlex
import shutil
import subprocess
import sys
import time

from PIL import Image, ImageDraw

import comfy

HERE = os.path.dirname(os.path.abspath(__file__))
ORDERS = os.path.join(HERE, "pedido.txt")
MAX_SECONDS = 5 * 3600            # GitHub corta los jobs a las 6 h: se guarda lo hecho antes


def orders():
    with open(ORDERS, encoding="utf-8") as f:
        return [shlex.split(line) for line in (x.split("#")[0].strip() for x in f) if line]


CURRENT = {"orden": 0}        # línea del pedido que se está ejecutando (cada una tiene su referencia)


def motor():
    if os.environ.get("ARTE_MOTOR", "ligero") == "flux":
        return comfy
    import ligero
    return ligero


def run_orders(folder, raw):
    """Ejecuta las órdenes; las imágenes grandes van a `raw` y las poses de Blender a CARPETA/poses."""
    shutil.rmtree(raw, ignore_errors=True)
    poses = os.path.join(folder, "poses")
    for n, (name, *args) in enumerate(orders()):
        CURRENT["orden"] = n
        path = os.path.join(HERE, name + ".py")
        if not name.isidentifier() or not os.path.exists(path):
            raise SystemExit("pedido.txt: no existe art/ia/%s.py" % name)
        args = [poses if a == "POSES" else a for a in args]
        with open(path, encoding="utf-8") as f:
            blender = "import bpy" in f.read()
        if blender:
            if not os.path.exists(os.path.join(poses, ".listo_" + name)):
                subprocess.run(["blender", "--background", "--python-exit-code", "1", "--python", path, "--"] + args,
                               check=True)
                open(os.path.join(poses, ".listo_" + name), "w").close()
            continue
        sys.argv = [path, "--raw", raw] + args
        runpy.run_path(path, run_name="__main__")


def stand_in(refs, size):
    """Imagen provisional para que el script siga: la guía, o una mancha sobre magenta si no hay guía."""
    if refs:
        return refs[0].convert("RGB").resize(size)
    img = Image.new("RGB", size, (255, 0, 255))
    ImageDraw.Draw(img).ellipse([size[0] // 4, size[1] // 4, size[0] * 3 // 4, size[1] * 3 // 4], fill=(120, 90, 60),
                                outline=(40, 90, 210), width=size[0] // 12)
    return img


def key_of(prompt, refs, size, seed, steps, loras):
    data = [prompt, list(size), seed, steps, list(loras)]
    if os.environ.get("ARTE_MOTOR", "ligero") != "flux":
        data.append("ligero-2")   # otro motor (o versión del ligero), otro dibujo: no se reaprovechan los viejos
    h = hashlib.sha256(json.dumps(data).encode())
    for r in refs:
        h.update(r.convert("RGB").tobytes())
    return h.hexdigest()[:20]


def plan(folder, previous, groups):
    os.makedirs(os.path.join(folder, "guias"), exist_ok=True)
    os.makedirs(os.path.join(folder, "previas"), exist_ok=True)
    jobs = []

    def record(prompt, refs, size, seed=1, steps=4, loras=()):
        key, names = key_of(prompt, refs, size, seed, steps, loras), []
        for i, r in enumerate(refs):
            names.append("%s_%d.png" % (key, i))
            r.convert("RGB").save(os.path.join(folder, "guias", names[-1]))
        jobs.append({"key": key, "prompt": prompt, "refs": names, "size": list(size), "seed": seed, "steps": steps,
                     "loras": list(loras), "orden": CURRENT["orden"]})
        return stand_in(refs, size)

    comfy.generate = record
    run_orders(folder, os.path.join(folder, "_raw"))
    shutil.rmtree(os.path.join(folder, "_raw"), ignore_errors=True)
    todo = {}
    for j in jobs:
        old = os.path.join(previous, j["key"] + ".png") if previous else ""
        if old and os.path.exists(old):
            shutil.copy(old, os.path.join(folder, "previas"))
        else:
            todo.setdefault(j["key"], j["size"][0] * j["size"][1])
    # Una imagen por runner (un runner con varias se sobrecarga y GitHub lo pierde). Solo si hay más de
    # `groups` (256, el tope de jobs de una matriz) le tocan varias: las más grandes primero, al que menos tenga.
    n = min(groups, len(todo))
    share, load = [[] for _ in range(n)], [0] * n
    for key, cost in sorted(todo.items(), key=lambda kv: -kv[1]):
        g = load.index(min(load))
        share[g].append(key)
        load[g] += cost
    with open(os.path.join(folder, "plan.json"), "w", encoding="utf-8") as f:
        json.dump({"orden": jobs, "grupos": share}, f, indent=1, ensure_ascii=False)
    print("%d imágenes: %d por dibujar en %d grupos" % (len(jobs), len(todo), n))
    if os.environ.get("GITHUB_OUTPUT"):
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as f:
            f.write("grupos=%s\n" % json.dumps(list(range(n))))


def load_plan(folder):
    with open(os.path.join(folder, "plan.json"), encoding="utf-8") as f:
        return json.load(f)


def references(folder):
    """Una referencia por orden del pedido, sobre la guía de su primer trabajo (solo motor ligero y personajes)."""
    import ligero
    os.makedirs(os.path.join(folder, "referencias"), exist_ok=True)
    done = set()
    for j in load_plan(folder)["orden"]:
        if j["orden"] in done or not j["refs"]:
            continue
        done.add(j["orden"])
        guide = Image.open(os.path.join(folder, "guias", j["refs"][0])).convert("RGB")
        if ligero._pose(guide.resize(tuple(v // 8 * 8 for v in j["size"]))) is None:
            continue
        t = time.time()
        ligero.reference(j["prompt"], guide, tuple(j["size"])).save(
            os.path.join(folder, "referencias", "%d.png" % j["orden"]))
        print("referencia de la orden %d en %d s" % (j["orden"], time.time() - t), flush=True)


def draw(folder, group, out):
    data, start = load_plan(folder), time.time()
    engine = motor()
    jobs = {j["key"]: j for j in data["orden"]}
    os.makedirs(out, exist_ok=True)
    keys, slowest = data["grupos"][int(group)], 0
    for i, key in enumerate(keys):
        if time.time() - start + slowest > MAX_SECONDS:
            print("::warning::Sin tiempo para %d imágenes: relanza el workflow y seguirá por ahí." % (len(keys) - i))
            break
        j, t = jobs[key], time.time()
        refs = [Image.open(os.path.join(folder, "guias", r)) for r in j["refs"]]
        if hasattr(engine, "set_reference"):
            ref = os.path.join(folder, "referencias", "%d.png" % j.get("orden", 0))
            engine.set_reference(ref if os.path.exists(ref) else None)
        engine.generate(j["prompt"], refs, tuple(j["size"]), j["seed"], j["steps"],
                       [tuple(x) for x in j["loras"]]).save(os.path.join(out, key + ".png"))
        slowest = max(slowest, time.time() - t)
        print("%d/%d %s %d s" % (i + 1, len(keys), key, time.time() - t), flush=True)


def build(folder, drawings):
    """Repite las órdenes en el mismo orden que el plan, con cada dibujo en su sitio."""
    queue = load_plan(folder)["orden"]
    missing = {j["key"] for j in queue if not os.path.exists(os.path.join(drawings, j["key"] + ".png"))}
    if missing:
        raise SystemExit("Faltan %d dibujos: relanza el workflow (los hechos se aprovechan)." % len(missing))

    def drawn(prompt, refs, size, seed=1, steps=4, loras=()):
        j = queue.pop(0)
        if (j["prompt"], j["size"], j["seed"]) != (prompt, list(size), seed):
            raise SystemExit("El pedido ha cambiado desde el plan: relanza el workflow.")
        return Image.open(os.path.join(drawings, j["key"] + ".png")).convert("RGB")

    comfy.generate = drawn
    run_orders(folder, os.path.join(folder, "raw"))


def option(args, name, default):
    if name in args:
        i = args.index(name)
        value = args[i + 1]
        del args[i:i + 2]
        return value
    return default


def main():
    args = sys.argv[1:]
    previous, groups = option(args, "--previas", ""), int(option(args, "--grupos", 256))
    if len(args) == 2 and args[0] == "planificar":
        plan(os.path.abspath(args[1]), previous, groups)
    elif len(args) == 2 and args[0] == "referencias":
        references(os.path.abspath(args[1]))
    elif args == ["modelos"]:
        import ligero
        ligero.models()
    elif len(args) == 4 and args[0] == "dibujar":
        draw(args[1], args[2], args[3])
    elif len(args) == 3 and args[0] == "montar":
        build(os.path.abspath(args[1]), os.path.abspath(args[2]))
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    main()