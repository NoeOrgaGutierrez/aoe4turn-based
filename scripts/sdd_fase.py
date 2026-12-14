"""Elige qué toca implementar en un `tasks.md`: "nombre|tareas pendientes|last si no queda nada después".

Un PR por fase ("## Phase N: ..."); solo Setup y Foundational van juntas.
"""
import re
import sys


def phases(text):
    out = []
    for line in text.splitlines():
        if line.startswith("## Phase"):
            out.append({"name": re.sub(r"^## Phase \d+: *", "", line).strip(), "ids": []})
        m = re.match(r"- \[ \] (T\d+)", line)
        if m and out:
            out[-1]["ids"].append(m.group(1))
    return out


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
    ids = [t for p in chosen for t in p["ids"]]
    return " + ".join(p["name"] for p in chosen), ids, not any(p["ids"] for p in todo[i:])


if __name__ == "__main__":
    with open(sys.argv[1], encoding="utf-8") as f:
        found = select(f.read())
    if found:
        print("%s|%s|%s" % (found[0].replace("|", "/"), ", ".join(found[1]), "last" if found[2] else ""))
