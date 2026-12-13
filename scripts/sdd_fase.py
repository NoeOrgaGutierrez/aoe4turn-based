"""Elige qué toca implementar en un `tasks.md`: "nombre|tareas pendientes|last si no queda nada después".

Un PR por fase ("## Phase N: ..."), con dos excepciones: Setup y Foundational van juntas, y las fases seguidas que
dibujan (tienen pendiente una tarea con `pedido.txt`) también, para que todos sus modelos se dibujen a la vez.
Una fase con "depende de USn" en el título espera a que esa historia esté fusionada.
"""
import re
import sys


def phases(text):
    out = []
    for line in text.splitlines():
        if line.startswith("## Phase"):
            out.append({"name": re.sub(r"^## Phase \d+: *", "", line).strip(), "ids": [], "draws": False})
        m = re.match(r"- \[ \] (T\d+)", line)
        if m and out:
            out[-1]["ids"].append(m.group(1))
            out[-1]["draws"] |= "pedido.txt" in line
    return out


def waits(phase, chosen):
    needs = set()
    for part in re.findall(r"depende de ((?:US\d+(?:, | y )?)+)", phase["name"]):
        needs |= set(re.findall(r"US\d+", part))
    return any(re.match(r"(US\d+)\b", c["name"]) and re.match(r"US\d+", c["name"]).group() in needs for c in chosen)


def select(text):
    """(nombre, tareas, ¿es lo último?) o None si no hay fases con tareas pendientes."""
    todo = phases(text)
    i = next((n for n, p in enumerate(todo) if p["ids"]), None)
    if i is None:
        return None
    chosen, i = [todo[i]], i + 1
    if chosen[0]["name"].startswith("Setup") and i < len(todo) and todo[i]["name"].startswith("Foundational"):
        chosen.append(todo[i])
        i += 1
    elif chosen[0]["draws"]:
        while i < len(todo) and (not todo[i]["ids"] or todo[i]["draws"] and not waits(todo[i], chosen)):
            if todo[i]["ids"]:
                chosen.append(todo[i])
            i += 1
    ids = [t for p in chosen for t in p["ids"]]
    return " + ".join(p["name"] for p in chosen), ids, not any(p["ids"] for p in todo[i:])


if __name__ == "__main__":
    with open(sys.argv[1], encoding="utf-8") as f:
        found = select(f.read())
    if found:
        print("%s|%s|%s" % (found[0].replace("|", "/"), ", ".join(found[1]), "last" if found[2] else ""))