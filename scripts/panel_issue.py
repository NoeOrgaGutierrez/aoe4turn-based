"""Panel único de cada issue: UN comentario de github-actions que se edita en el sitio.

Todos los workflows (resumen del PR, fotos del arte, comandos, piloto automático y las respuestas del
agente, que es GitHub Copilot CLI) escriben su parte en este comentario en vez de dejar uno nuevo. Editar un comentario no avisa
a nadie; cuando Noe tiene que hacer algo (revisar, probar, aprobar, contestar) se usa `--avisar`: el
panel se borra y se vuelve a publicar, así queda el último del issue y GitHub envía la notificación.

Uso (GH_TOKEN y REPO en el entorno):
  panel_issue.py set ISSUE [--estado T] [--espera-preview PR] [--respuesta-file F] [--pedido T]
                           [--seccion NOMBRE=ARCHIVO]... [--quitar-pr PR] [--historial T]
                           [--consulta-file F] [--avisar] [--avisar-si-espera PR] [--spec DIR]
  panel_issue.py fin-agente ISSUE [--respuesta F] [--sha-antes SHA] [--pedido T] [--run-url URL]
                           [--estado-sin-pr T]   → F: archivo de texto con lo último que dijo el agente
  panel_issue.py issue-de-pr PR          → imprime el issue del PR ("Closes #N"; si no, "Refs #N")
  panel_issue.py preview-fallida PR --run-url URL
  panel_issue.py respuesta ISSUE        → imprime la última respuesta del agente (sin la cita ni la hora)
  panel_issue.py cuerpo ISSUE "## Título" ARCHIVO   → pone (o sustituye) esa sección en la descripción del issue
  panel_issue.py parte-siguiente ISSUE  → "K|texto" de la primera parte sin hacer de `## Partes` (vacío si no hay)
  panel_issue.py marcar-parte ISSUE [K] → marca hecha la parte K (o la primera sin hacer); imprime las que quedan

Cada parte va entre `<!-- s:nombre -->` y `<!-- /s:nombre -->`; quien escribe una parte no toca las demás.
"""
import argparse
import json
import os
import re
import subprocess
import sys
import time
import urllib.request
from datetime import datetime

try:
    from zoneinfo import ZoneInfo
    ZONA = ZoneInfo("Europe/Madrid")  # la hora de Noe
except Exception:
    ZONA = None

MARK = "<!-- sdd-panel -->"
BOT = "github-actions[bot]"
LIMITE = 64000  # GitHub corta los comentarios a 65536 caracteres
MAX_RESPUESTAS = 4  # respuestas anteriores del agente que se guardan plegadas
SEP = "\n<!-- r -->\n"
REPO = os.environ.get("REPO") or os.environ.get("GITHUB_REPOSITORY", "")
TIPOS_CON_PREVIEW = ("feat", "fix", "implement")


def ahora():
    return datetime.now(ZONA).strftime("%d/%m %H:%M") if ZONA else datetime.utcnow().strftime("%d/%m %H:%M UTC")


# ---------------------------------------------------------------- GitHub
def gh(*args, data=None):
    cmd = ["gh", "api", *args]
    if data is not None:
        cmd += ["--input", "-"]
    r = subprocess.run(cmd, input=json.dumps(data) if data is not None else None,
                       capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(f"gh api {' '.join(args)}: {r.stderr.strip()}")
    return json.loads(r.stdout) if r.stdout.strip() else None


def comentarios(issue):
    out, page = [], 1
    while True:
        lote = gh(f"repos/{REPO}/issues/{issue}/comments?per_page=100&page={page}")
        out += lote
        if len(lote) < 100:
            return out
        page += 1


def paneles(issue):
    return [c for c in comentarios(issue) if c["user"]["login"] == BOT and c["body"].startswith(MARK)]


def pr_json(pr):
    return gh(f"repos/{REPO}/pulls/{pr}")


CIERRA = r"\b(?:close[sd]?|fix(?:es|ed)?|resolve[sd]?) #(\d+)"


def issue_de_pr(pr=None, body=None):
    if body is None:
        body = pr_json(pr).get("body") or ""
    m = re.search(CIERRA, body, re.I) or re.search(r"\brefs? #(\d+)", body, re.I)
    return m.group(1) if m else ""


def pr_abierto(issue):
    """El último PR abierto a develop que cierra el issue (los "Refs #N" de mantenimiento no cuentan)."""
    prs = gh(f"repos/{REPO}/pulls?state=open&base=develop&per_page=100")
    pat = re.compile(r"\b(?:close[sd]?|fix(?:es|ed)?|resolve[sd]?) #" + str(issue) + r"\b", re.I)
    prs = [p for p in prs if pat.search(p.get("body") or "")]
    return max(prs, key=lambda p: p["number"]) if prs else None


def tipo_pr(titulo):
    m = re.match(r"^(diseño|feat|fix|implement)(\([^)]*\))?:", titulo or "")
    return m.group(1) if m else ""


def preview_url(pr):
    owner, name = REPO.split("/")
    return f"https://{owner.lower()}.github.io/{name}/pr-{pr}/"


def preview_publicada(pr, sha):
    try:
        url = f"{preview_url(pr)}version.txt?v={sha[:8]}-{int(time.time())}"
        with urllib.request.urlopen(url, timeout=15) as r:
            return r.read().decode().strip() == sha
    except Exception:
        return False


# ---------------------------------------------------------------- partes del panel
def partes(body):
    return {m.group(1): m.group(2) for m in
            re.finditer(r"<!-- s:([\w.-]+) -->\n(.*?)\n<!-- /s:\1 -->", body or "", re.S)}


def orden(nombre):
    fijo = {"estado": (0,), "consulta": (1,), "respuesta": (2,), "anteriores": (3,),
            "historial": (8,), "ayuda": (9,), "meta": (10,)}
    if nombre in fijo:
        return fijo[nombre]
    m = re.match(r"(rev|arte|jugar)-(\d+)$", nombre)
    if m:  # cada PR con su resumen y justo debajo sus fotos (arte y prueba jugando)
        return (5, int(m.group(2)), ("rev", "arte", "jugar").index(m.group(1)))
    return (7, nombre)


AYUDA = """---
**Qué puedes escribir en el issue:**
- `/aprobar` → das el visto bueno a lo que tengas delante: que el agente empiece, el plan propuesto o el PR abierto
  (lo fusiona si el CI está en verde y sigue con lo siguiente).
- `@agente <cambio o pregunta>` → el agente cambia el plan o el PR abierto (o empieza, si no hay nada) y contesta aquí.
- `/estado` → trae este panel al final con el modo, el PR abierto, sus checks y las partes hechas.

<sub>Este panel se actualiza solo y sin avisar. Solo vuelve a aparecer al final del issue (con notificación) cuando te toca hacer algo.</sub>"""


def render(p):
    p = {k: v for k, v in p.items() if v.strip()}
    p["ayuda"] = AYUDA
    trozos = [MARK, "## 🧭 Panel del issue", ""]
    for nombre in sorted(p, key=orden):
        cuerpo = f"<!-- s:{nombre} -->\n{p[nombre]}\n<!-- /s:{nombre} -->"
        if nombre == "respuesta":
            cuerpo = "### 💬 Agente (Copilot)\n\n" + cuerpo
        elif nombre == "anteriores":
            cuerpo = f"<details><summary>Respuestas anteriores del agente</summary>\n\n{cuerpo}\n\n</details>"
        elif nombre == "historial":
            cuerpo = f"<details><summary>🗂 Historial</summary>\n\n{cuerpo}\n\n</details>"
        trozos += [cuerpo, ""]
    return "\n".join(trozos)


def recortar(p):
    """Si el panel no cabe, recorta los resúmenes de PR (el contenido completo está en el PR)."""
    while len(render(p)) > LIMITE:
        revs = sorted((k for k in p if k.startswith("rev-")), key=lambda k: -len(p[k]))
        if revs and len(p[revs[0]]) > 2000:
            k = revs[0]
            sobra = len(render(p)) - LIMITE + 300
            corte = p[k][: max(1000, len(p[k]) - sobra)]
            pr = k.split("-")[1]
            p[k] = corte + f"\n\n</details>\n\n> ⚠️ Recortado por tamaño. Versión completa en el PR #{pr}."
        elif p.get("anteriores"):
            p["anteriores"] = SEP.join(p["anteriores"].split(SEP)[:-1])
        else:
            p["respuesta"] = p.get("respuesta", "")[:20000]
            break
    return p


def escribir(issue, aplicar, esperado=None, avisar=False, avisar_si_espera=None):
    """`aplicar` recibe las partes actuales y devuelve las nuevas; `esperado` son las partes que deben
    quedar tal cual (para detectar que otro workflow ha escrito a la vez y repetir)."""
    for intento in range(4):
        existentes = paneles(issue)
        actual = existentes[-1] if existentes else None
        p = partes(actual["body"]) if actual else {}
        p.pop("consulta", None)  # lo de /estado solo vale hasta el siguiente cambio
        p = {k: v.strip() for k, v in aplicar(p).items()}
        if avisar_si_espera and f"<!-- espera-preview:{avisar_si_espera} -->" in p.get("estado", ""):
            pr = avisar_si_espera
            p["estado"] = (f"🔔 **Te toca:** la prueba de #{pr} ya está publicada. Pruébala en el navegador "
                           f"({preview_url(pr)}) y escribe `/aprobar` si te convence, o `@agente` y qué cambiar.")
            avisar = True
        body = render(recortar(p))
        if actual and not avisar:
            if actual["body"] != body:
                gh("-X", "PATCH", f"repos/{REPO}/issues/comments/{actual['id']}", data={"body": body})
            viejos = existentes[:-1]
        else:
            gh("-X", "POST", f"repos/{REPO}/issues/{issue}/comments", data={"body": body})
            viejos = existentes
        for c in viejos:  # el panel anterior (al volver a publicarlo) o duplicados por carreras
            try:
                gh("-X", "DELETE", f"repos/{REPO}/issues/comments/{c['id']}")
            except RuntimeError:
                pass
        # Otro workflow puede haber escrito a la vez: si lo nuestro no sigue ahí, se repite.
        time.sleep(2)
        quedan = paneles(issue)
        if quedan:
            pq = partes(quedan[-1]["body"])
            # (solo el principio: un resumen largo puede haberse recortado)
            if quedan[-1]["body"] == body or all(pq.get(k, "").strip()[:1000] == v.strip()[:1000]
                                                 for k, v in (esperado or {}).items()):
                return
        avisar = False  # si ya se publicó con aviso, la repetición solo corrige el contenido
        time.sleep(3 * (intento + 1))
    print("::warning::El panel del issue ha cambiado a la vez desde otro workflow; puede faltar algo.")


# ---------------------------------------------------------------- comandos
def bloque_respuesta(texto, pedido):
    bloque = ""
    if pedido:
        pedido = re.sub(r"\s+", " ", pedido).strip()
        bloque += f"> **Le pediste:** {pedido[:300]}{'…' if len(pedido) > 300 else ''}\n\n"
    return bloque + texto.strip() + f"\n\n<sub>{ahora()}</sub>"


def cmd_set(a):
    cambios = {}
    if a.estado is not None:
        cambios["estado"] = (f"<!-- espera-preview:{a.espera_preview} -->\n" if a.espera_preview else "") + a.estado
    for s in a.seccion or []:
        nombre, archivo = s.split("=", 1)
        cambios[nombre] = open(archivo, encoding="utf-8").read().strip() if archivo else ""
    if a.consulta_file:
        cambios["consulta"] = open(a.consulta_file, encoding="utf-8").read().strip()
    if a.spec:
        cambios["meta"] = f"<!-- spec: <code>{a.spec}</code> -->"
    texto = open(a.respuesta_file, encoding="utf-8").read().strip() if a.respuesta_file else ""
    esperado = dict(cambios)
    if texto:
        esperado["respuesta"] = bloque = bloque_respuesta(texto, a.pedido)

    def aplicar(p):
        p.update(cambios)
        if a.quitar_pr:  # PR fusionado o cerrado: su resumen y sus fotos ya no hacen falta
            p.pop(f"rev-{a.quitar_pr}", None)
            p.pop(f"arte-{a.quitar_pr}", None)
            p.pop(f"jugar-{a.quitar_pr}", None)
        if a.historial:
            lineas = [x for x in p.get("historial", "").splitlines() if x.strip()]
            if not any(a.historial in x for x in lineas):
                lineas.append(f"- {ahora()} · {a.historial}")
            p["historial"] = "\n".join(lineas)
        if texto and p.get("respuesta") != bloque:
            if p.get("respuesta"):
                antes = [p["respuesta"]] + [x for x in p.get("anteriores", "").split(SEP) if x.strip()]
                p["anteriores"] = SEP.join(antes[:MAX_RESPUESTAS])
            p["respuesta"] = bloque
        return p

    escribir(a.issue, aplicar, esperado, avisar=a.avisar, avisar_si_espera=a.avisar_si_espera)


TOKENS = re.compile(r"(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})")


def texto_final(archivo):
    """Lo último que dijo el agente (la salida de `copilot -s`, guardada en un archivo de texto)."""
    try:
        texto = open(archivo, encoding="utf-8", errors="replace").read()
    except Exception:
        return ""
    return TOKENS.sub("***", texto).strip()


def cmd_fin_agente(a):
    """Tras una ejecución del agente en el issue: publica su respuesta y decide si avisar a Noe."""
    texto = texto_final(a.respuesta) if a.respuesta else ""
    if not texto:
        texto = f"⚠️ El agente no ha dejado respuesta: puede que no haya terminado bien. [Ver la ejecución]({a.run_url})"
    pr = pr_abierto(a.issue)
    espera = None
    if not pr:
        estado = a.estado_sin_pr or "🔔 **Te toca:** lee la respuesta del agente (abajo) y contesta con `@agente` si hace falta."
        avisar = True
    else:
        n, sha, tipo = pr["number"], pr["head"]["sha"], tipo_pr(pr["title"])
        cambio = sha != (a.sha_antes or "")
        if cambio and tipo in TIPOS_CON_PREVIEW and not preview_publicada(n, sha):
            estado = (f"⏳ El agente ha terminado #{n}. Se está publicando la prueba en el navegador: "
                      "te aviso aquí en cuanto esté (unos minutos). No tienes que hacer nada todavía.")
            avisar, espera = False, n
        else:
            probar = f" Pruébalo en el navegador ({preview_url(n)}) y" if tipo in TIPOS_CON_PREVIEW else ""
            estado = (f"🔔 **Te toca:** revisa [#{n}]({pr['html_url']}) (resumen abajo).{probar} "
                      "escribe `/aprobar` si te convence, o `@agente` y qué cambiar.")
            avisar = True
    tmp = os.path.join(os.environ.get("RUNNER_TEMP", "/tmp"), "panel-respuesta.md")
    open(tmp, "w", encoding="utf-8").write(texto)
    cmd_set(argparse.Namespace(issue=a.issue, estado=estado, espera_preview=espera, respuesta_file=tmp,
                               pedido=a.pedido, seccion=None, quitar_pr=None, historial=None,
                               consulta_file=None, avisar=avisar, avisar_si_espera=None, spec=None))


def cmd_preview_fallida(a):
    issue = issue_de_pr(a.pr)
    marca = f"<!-- espera-preview:{a.pr} -->"
    existentes = paneles(issue) if issue else []
    if not existentes or marca not in partes(existentes[-1]["body"]).get("estado", ""):
        return  # nadie está esperando esta preview: no hay que avisar

    def aplicar(p):
        p["estado"] = (f"🔔 **Te toca:** no he podido publicar la prueba en el navegador de #{a.pr} "
                       f"([ver la ejecución]({a.run_url})). Puedes revisar el PR igualmente y escribir "
                       "`/aprobar`, o relanzar *Web preview*.")
        return p
    escribir(issue, aplicar, avisar=True)


# ---------------------------------------------------------------- descripción del issue (plan y partes)
def cuerpo_issue(issue):
    return gh(f"repos/{REPO}/issues/{issue}").get("body") or ""


def guardar_cuerpo(issue, body):
    gh("-X", "PATCH", f"repos/{REPO}/issues/{issue}", data={"body": body})


def seccion_re(titulo):
    # Desde el título hasta el siguiente título del mismo nivel o menor (o el final).
    nivel = len(titulo) - len(titulo.lstrip("#"))
    return re.compile(r"(?ms)^" + re.escape(titulo) + r"[ \t]*\n.*?(?=^#{1," + str(nivel) + r"} |\Z)")


def poner_seccion(issue, titulo, texto):
    body = cuerpo_issue(issue).rstrip()
    nueva = f"{titulo}\n\n{texto.strip()}\n\n"
    pat = seccion_re(titulo)
    body = pat.sub(lambda _: nueva, body, count=1) if pat.search(body) else f"{body}\n\n{nueva}"
    guardar_cuerpo(issue, body.rstrip() + "\n")


PARTE = re.compile(r"^- \[( |x|X)\] *(?:(\d+)[.)] *)?(.*)$")


def partes_de(body):
    """[(k, hecha, texto, nº de línea)] de la sección `## Partes` de la descripción."""
    m = seccion_re("## Partes").search(body)
    if not m:
        return []
    inicio = body[: m.start()].count("\n")
    out, k = [], 0
    for i, linea in enumerate(m.group(0).splitlines()):
        p = PARTE.match(linea.strip())
        if p:
            k += 1
            out.append((int(p.group(2) or k), p.group(1) != " ", p.group(3).strip(), inicio + i))
    return out


def siguiente_parte(body):
    for k, hecha, texto, _ in partes_de(body):
        if not hecha:
            return k, texto
    return None, ""


def cmd_marcar_parte(a):
    body = cuerpo_issue(a.issue)
    partes = partes_de(body)
    pend = [p for p in partes if not p[1]]
    elegida = next((p for p in pend if str(p[0]) == a.k), pend[0] if pend else None)
    if elegida:
        lineas = body.split("\n")
        lineas[elegida[3]] = re.sub(r"\[ \]", "[x]", lineas[elegida[3]], count=1)
        guardar_cuerpo(a.issue, "\n".join(lineas))
    print(len(pend) - (1 if elegida else 0))


def cmd_respuesta(a):
    existentes = paneles(a.issue)
    texto = partes(existentes[-1]["body"]).get("respuesta", "") if existentes else ""
    texto = re.sub(r"(?s)^> \*\*Le pediste:\*\*.*?\n\n", "", texto)
    texto = re.sub(r"\n*<sub>[^<]*</sub>\s*$", "", texto)
    print(texto.strip())


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("set")
    s.add_argument("issue")
    s.add_argument("--estado")
    s.add_argument("--espera-preview")
    s.add_argument("--respuesta-file")
    s.add_argument("--pedido", default="")
    s.add_argument("--seccion", action="append")
    s.add_argument("--quitar-pr")
    s.add_argument("--historial")
    s.add_argument("--consulta-file")
    s.add_argument("--spec")
    s.add_argument("--avisar", action="store_true")
    s.add_argument("--avisar-si-espera")
    f = sub.add_parser("fin-agente")
    f.add_argument("issue")
    f.add_argument("--respuesta", default="")
    f.add_argument("--sha-antes", default="")
    f.add_argument("--pedido", default="")
    f.add_argument("--run-url", default="")
    f.add_argument("--estado-sin-pr", default="")
    r = sub.add_parser("respuesta")
    r.add_argument("issue")
    c = sub.add_parser("cuerpo")
    c.add_argument("issue")
    c.add_argument("titulo")
    c.add_argument("archivo")
    ps = sub.add_parser("parte-siguiente")
    ps.add_argument("issue")
    mp = sub.add_parser("marcar-parte")
    mp.add_argument("issue")
    mp.add_argument("k", nargs="?", default="")
    i = sub.add_parser("issue-de-pr")
    i.add_argument("pr")
    pf = sub.add_parser("preview-fallida")
    pf.add_argument("pr")
    pf.add_argument("--run-url", default="")
    a = ap.parse_args()
    if not REPO:
        sys.exit("Falta REPO")
    if a.cmd == "set":
        cmd_set(a)
    elif a.cmd == "fin-agente":
        cmd_fin_agente(a)
    elif a.cmd == "issue-de-pr":
        print(issue_de_pr(a.pr))
    elif a.cmd == "respuesta":
        cmd_respuesta(a)
    elif a.cmd == "cuerpo":
        poner_seccion(a.issue, a.titulo, open(a.archivo, encoding="utf-8").read())
    elif a.cmd == "parte-siguiente":
        k, texto = siguiente_parte(cuerpo_issue(a.issue))
        print(f"{k}|{texto}" if k else "")
    elif a.cmd == "marcar-parte":
        cmd_marcar_parte(a)
    else:
        cmd_preview_fallida(a)


if __name__ == "__main__":
    main()
