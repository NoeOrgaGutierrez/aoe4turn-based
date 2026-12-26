"""Copia las canciones de cada carpeta a DESTINO y escribe `lista.json`: {carpeta: [dirección relativa, ...]}, lo que lee el juego."""
import hashlib
import json
import os
import shutil
import sys
import urllib.parse

CARPETAS = ["general", "inglaterra", "francia", "alemania", "rus", "china", "japon", "mongolia", "otomanos"]
destino = sys.argv[1]
lista = {}
for carpeta in CARPETAS:
    for nombre in sorted(os.listdir(carpeta)) if os.path.isdir(carpeta) else []:
        ruta = os.path.join(carpeta, nombre)
        if not nombre.lower().endswith((".mp3", ".ogg")):
            continue
        os.makedirs(os.path.join(destino, carpeta), exist_ok=True)
        shutil.copy(ruta, os.path.join(destino, ruta))
        # La marca cambia si se sustituye la canción por otra con el mismo nombre: así el navegador no usa la vieja.
        with open(ruta, "rb") as f:
            marca = hashlib.sha256(f.read()).hexdigest()[:8]
        lista.setdefault(carpeta, []).append(urllib.parse.quote(ruta) + "?v=" + marca)
os.makedirs(destino, exist_ok=True)
with open(os.path.join(destino, "lista.json"), "w") as f:
    json.dump(lista, f, indent=1)
for carpeta in CARPETAS:
    print("%-11s %d canciones" % (carpeta, len(lista.get(carpeta, []))))
for raiz, carpetas, archivos in os.walk("."):
    carpetas[:] = [c for c in carpetas if c != ".git"]
    for a in archivos:
        if a.lower().endswith((".mp3", ".ogg", ".wav", ".m4a", ".flac")) and (
                os.path.relpath(raiz) not in CARPETAS or not a.lower().endswith((".mp3", ".ogg"))):
            print("::warning::%s no se usa: tiene que ser .mp3 u .ogg y estar en una de las carpetas de la tabla." % os.path.join(raiz, a))
