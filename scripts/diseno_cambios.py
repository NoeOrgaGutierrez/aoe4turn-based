"""Imprime solo las secciones de un documento de diseño que cambia un PR.

El panel del issue mostraba cada `docs/diseño/*.md` tocado entero, así que un PR que cambia una línea de
`mapa.md` enseñaba también toda la niebla de guerra, aunque no tuviera que ver con el pedido. Con esto se
ven el título, los encabezados de las secciones con cambios y solo las viñetas, filas o párrafos que
añaden, cambian o borran algo. Si no hay parche (archivo nuevo o muy grande), se imprime el documento entero.

Uso: diseno_cambios.py DOCUMENTO PARCHE    (PARCHE = campo `patch` de la API de archivos del PR)
"""
import re
import sys


def lineas_cambiadas(parche: str) -> set[int]:
    """Números de línea (desde 1) del archivo nuevo que el parche añade, o junto a los que borra."""
    cambiadas: set[int] = set()
    nueva = 0
    for linea in parche.splitlines():
        m = re.match(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,\d+)? @@", linea)
        if m:
            nueva = int(m.group(1))
            continue
        if linea.startswith("+"):
            cambiadas.add(nueva)
            nueva += 1
        elif linea.startswith("-"):
            cambiadas.add(max(nueva, 1))
        elif not linea.startswith("\\"):
            nueva += 1
    return cambiadas


def elementos(lineas: list[str]) -> list[tuple[int, int]]:
    """Trozos [a, b) de líneas: cada viñeta con sus líneas de continuación, cada fila de tabla o cada párrafo."""
    trozos: list[tuple[int, int]] = []
    a = None
    for i, l in enumerate(lineas):
        nuevo = (not l.strip() or l.startswith("#") or l.startswith("|")
                 or re.match(r"^\s{0,3}(-|\*|\d+\.) ", l) is not None)
        if a is not None and (nuevo or not lineas[i - 1].strip()):
            trozos.append((a, i))
            a = None
        if l.strip() and a is None:
            a = i
        if l.startswith("#") or l.startswith("|"):
            trozos.append((i, i + 1))
            a = None
    if a is not None:
        trozos.append((a, len(lineas)))
    return trozos


def main() -> None:
    doc, parche_f = sys.argv[1], sys.argv[2]
    texto = open(doc, encoding="utf-8").read()
    parche = open(parche_f, encoding="utf-8").read().strip()
    lineas = texto.splitlines()
    cambiadas = lineas_cambiadas(parche) if parche else set()
    if not cambiadas:
        print(texto)
        return

    # Se ven el título, los encabezados de las secciones con cambios y solo las viñetas, filas o párrafos
    # cambiados; "…" marca lo que se salta dentro de una sección.
    trozos = elementos(lineas)
    toca = lambda a, b: any(a < n <= b for n in cambiadas)
    secciones = [i for i, l in enumerate(lineas) if l.startswith("## ")] + [len(lineas)]
    salida: list[str] = []
    if lineas and lineas[0].startswith("# "):
        salida += [lineas[0], ""]
    omitidas = 0
    for s0, s1 in zip([0] + secciones[:-1], secciones):
        dentro = [(a, b) for a, b in trozos if s0 <= a < s1 and not lineas[a].startswith("#")]
        cambian = [t for t in dentro if toca(*t)]
        if not cambian:
            omitidas += s0 > 0
            continue
        if s0 > 0:
            salida += [lineas[s0], ""]
        if lineas[cambian[0][0]].startswith("|") and s0 + 2 < s1:  # tabla: su cabecera también
            cab = [t for t in dentro if lineas[t[0]].startswith("|")][:2]
            cambian = sorted(set(cab + cambian))
        prev = None
        for a, b in cambian:
            if prev is not None and dentro.index((a, b)) != dentro.index(prev) + 1 and not lineas[a].startswith("|"):
                salida.append("  …")
            parrafo = re.match(r"^\s{0,3}(-|\*|\d+\.|\|) ?", lineas[a]) is None
            if parrafo and salida and salida[-1]:
                salida.append("")
            salida += lineas[a:b] + ([""] if parrafo else [])
            prev = (a, b)
        if salida and salida[-1]:
            salida.append("")
    print("\n".join(salida).rstrip())
    if omitidas:
        n = "1 sección sin cambios no se muestra" if omitidas == 1 else f"{omitidas} secciones sin cambios no se muestran"
        print(f"\n_(Solo lo que cambia; {n}.)_")


if __name__ == "__main__":
    main()
