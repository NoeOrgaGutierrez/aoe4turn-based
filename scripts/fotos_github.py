"""Descarga las fotos que Noe (o un colaborador) pega en un issue o PR para que el agente pueda verlas.

Las fotos pegadas en GitHub son enlaces `github.com/user-attachments/assets/...` que piden sesión iniciada:
El agente no puede abrirlas. La API devuelve el texto en HTML (`body_html`) con un enlace firmado de pocos
minutos (`private-user-images.githubusercontent.com/...?jwt=...`); este script lo pide y descarga la foto al
momento en una carpeta del runner. Después el agente la abre con la herramienta `view`.

Lee la descripción y los comentarios del issue o PR (en un PR, también las revisiones y los comentarios del
código). No cuenta los comentarios de bots (el panel). Se queda con las fotos más recientes (máx. --max).

Uso (GH_TOKEN y REPO en el entorno):
  fotos_github.py NUMERO [NUMERO...] [--dir .fotos] [--max 20]
Imprime una línea Markdown por foto descargada (ruta y de dónde sale); nada si no hay fotos.
"""
import argparse
import html
import json
import os
import re
import subprocess
import sys
import urllib.request

FULL = "Accept: application/vnd.github.full+json"
TIPOS = {"image/png": ".png", "image/jpeg": ".jpg", "image/gif": ".gif", "image/webp": ".webp"}
URL_FOTO = re.compile(
    r'<img[^>]+src="(https://(?:private-user-images\.githubusercontent\.com|user-images\.githubusercontent\.com'
    r'|github\.com/user-attachments/assets)/[^"]+)"'
)
MAX_BYTES = 20 * 1024 * 1024


def api(ruta):
    r = subprocess.run(["gh", "api", "-H", FULL, ruta], capture_output=True, text=True)
    if r.returncode != 0:
        return None
    return json.loads(r.stdout)


def api_lista(ruta):
    """Todas las páginas de una lista (sin --paginate, que a veces se para en la primera)."""
    todo, pagina = [], 1
    while True:
        sep = "&" if "?" in ruta else "?"
        datos = api(f"{ruta}{sep}per_page=100&page={pagina}")
        if not datos:
            return todo
        todo += datos
        if len(datos) < 100:
            return todo
        pagina += 1


def textos(repo, n):
    """(fecha, de dónde, html) de la descripción y los comentarios del issue o PR n."""
    out = []
    issue = api(f"repos/{repo}/issues/{n}")
    if not issue:
        return out
    es_pr = "pull_request" in issue
    tipo = "PR" if es_pr else "issue"
    if issue.get("user", {}).get("type") != "Bot":
        out.append((issue["created_at"], f"descripción del {tipo} #{n}", issue.get("body_html") or ""))
    fuentes = [(f"repos/{repo}/issues/{n}/comments", "comentario")]
    if es_pr:
        fuentes += [(f"repos/{repo}/pulls/{n}/comments", "comentario en el código"),
                    (f"repos/{repo}/pulls/{n}/reviews", "revisión")]
    for ruta, que in fuentes:
        for c in api_lista(ruta):
            if (c.get("user") or {}).get("type") == "Bot":
                continue
            fecha = c.get("created_at") or c.get("submitted_at") or ""
            quien = (c.get("user") or {}).get("login", "?")
            out.append((fecha, f"{que} de {quien} en el {tipo} #{n} ({fecha[:16].replace('T', ' ')} UTC)",
                        c.get("body_html") or ""))
    return out


def descargar(url, destino_sin_ext):
    req = urllib.request.Request(url, headers={"User-Agent": "fotos-github"})
    with urllib.request.urlopen(req, timeout=60) as r:
        tipo = (r.headers.get("Content-Type") or "").split(";")[0].strip()
        ext = TIPOS.get(tipo)
        if not ext:
            return None, f"tipo {tipo or 'desconocido'}"
        datos = r.read(MAX_BYTES + 1)
    if len(datos) > MAX_BYTES:
        return None, "demasiado grande"
    ruta = destino_sin_ext + ext
    with open(ruta, "wb") as f:
        f.write(datos)
    return ruta, None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("numeros", nargs="+")
    ap.add_argument("--dir", default=".fotos")
    ap.add_argument("--max", type=int, default=20)
    a = ap.parse_args()
    repo = os.environ["REPO"]

    fotos, vistas = [], set()
    for n in dict.fromkeys(x for x in a.numeros if x):
        for fecha, origen, cuerpo in textos(repo, n):
            for url in URL_FOTO.findall(cuerpo):
                url = html.unescape(url)
                clave = url.split("?")[0]
                if clave not in vistas:
                    vistas.add(clave)
                    fotos.append((fecha, origen, url))
    fotos.sort(key=lambda f: f[0])
    fotos = fotos[-a.max:]
    if not fotos:
        return

    os.makedirs(a.dir, exist_ok=True)
    # El enlace firmado caduca a los 5 minutos: se bajan nada más leerlas.
    for i, (_, origen, url) in enumerate(fotos, 1):
        try:
            ruta, error = descargar(url, os.path.join(a.dir, f"foto-{i:02d}"))
        except Exception as e:  # noqa: BLE001 — una foto rota no para a las demás
            ruta, error = None, str(e)[:120]
        if ruta:
            print(f"- `{ruta}`: {origen}")
        else:
            print(f"(no se pudo bajar una foto de {origen}: {error})", file=sys.stderr)


if __name__ == "__main__":
    main()
