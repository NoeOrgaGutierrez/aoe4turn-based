#!/usr/bin/env python3
"""Parte `index.pck` del juego web en trozos, porque GitHub no admite archivos de más de 100 MB.

Uso: python3 scripts/partir_web.py build/web

Deja `index.<huella>.NN.pck` y la lista `index.pck.json`, borra `index.pck` y añade a `index.html` el código que,
cuando Godot pide `index.pck`, baja los trozos en orden y se los da como si fueran un solo archivo.
"""
import hashlib
import json
import sys
from pathlib import Path

TROZO = 8 * 1024 * 1024  # pequeño para que la barra de carga avance seguido y reintentar un trozo cueste poco
ANTES_DE = '<script src="index.js"></script>'
CARGADOR = Path(__file__).with_name("cargar_trozos.js")


def partir(carpeta: Path, trozo: int = TROZO) -> dict:
    html = carpeta / "index.html"
    pagina = html.read_text(encoding="utf-8")
    if pagina.count(ANTES_DE) != 1:
        raise SystemExit(f"{html}: no encuentro {ANTES_DE}; ¿ha cambiado la plantilla web de Godot?")

    pck = carpeta / "index.pck"
    datos = pck.read_bytes()
    # La huella en el nombre evita que el navegador mezcle trozos guardados de dos versiones.
    huella = hashlib.sha256(datos).hexdigest()[:12]
    trozos = []
    for i, inicio in enumerate(range(0, len(datos), trozo)):
        nombre = f"index.{huella}.{i:02d}.pck"
        (carpeta / nombre).write_bytes(datos[inicio:inicio + trozo])
        trozos.append(nombre)
    lista = {"bytes": len(datos), "trozos": trozos}
    (carpeta / "index.pck.json").write_text(json.dumps(lista), encoding="utf-8")

    cargador = CARGADOR.read_text(encoding="utf-8")
    html.write_text(pagina.replace(ANTES_DE, f"<script>\n{cargador}</script>\n\t\t{ANTES_DE}"), encoding="utf-8")
    pck.unlink()
    return lista


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    hecho = partir(Path(sys.argv[1]))
    print(f"index.pck: {hecho['bytes']} bytes en {len(hecho['trozos'])} trozos")
