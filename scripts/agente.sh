#!/usr/bin/env bash
# Ejecuta el agente (GitHub Copilot CLI, `copilot`) con un prompt guardado en un archivo. Lo usan los workflows
# `agente-issue.yml`, `agente.yml` y `nueva-issue.yml`; la configuración está en docs/WORKFLOW.md.
#
# Uso (desde la raíz del repo, con RUNNER_TEMP y COPILOT_GITHUB_TOKEN en el entorno):
#   scripts/agente.sh NOMBRE [opciones extra de copilot...]
#
#   Lee      $RUNNER_TEMP/NOMBRE-prompt.md
#   Escribe  $RUNNER_TEMP/NOMBRE-respuesta.md       lo último que dice el agente (para el panel o el PR)
#            $RUNNER_TEMP/NOMBRE-transcripcion.md   la sesión entera (se sube como artefacto del run)
#   Sale con el código de `copilot` (distinto de 0 si falla o termina sin respuesta).
#
# Variables opcionales:
#   MODELO            modelo a usar (--model). Vacío = el que elija Copilot CLI.
#   AGENTE_OPCIONES   opciones extra de copilot separadas por espacios (p. ej. "--effort high").
#   AGENTE_DENEGAR_EXTRA  más patrones para --deny-tool, separados por comas (p. ej. "shell(git push:*)").
#   AGENTE_FINAL      "archivo" (por defecto): la salida de `copilot -s` puede traer también lo que el agente va contando
#                     mientras trabaja, así que se le pide que guarde su mensaje final en un archivo y ese es el que se
#                     publica (si no lo escribe, se usa la salida entera). "salida": se usa siempre la salida.
set -uo pipefail

NOMBRE="${1:?Falta el nombre (prefijo de los archivos)}"
shift
TMP="${RUNNER_TEMP:?Falta RUNNER_TEMP}"
PROMPT="$TMP/$NOMBRE-prompt.md"
RESPUESTA="$TMP/$NOMBRE-respuesta.md"
TRANSCRIPCION="$TMP/$NOMBRE-transcripcion.md"
SALIDA="$TMP/$NOMBRE-salida.md"
FINAL="$TMP/$NOMBRE-final.md"

[ -s "$PROMPT" ] || { echo "::error::Falta el prompt ($PROMPT)."; exit 2; }
command -v copilot > /dev/null || { echo "::error::Copilot CLI no está instalado (npm install -g @github/copilot)."; exit 2; }
[ -n "${COPILOT_GITHUB_TOKEN:-}" ] || {
  echo "::error::Falta el secreto COPILOT_GITHUB_TOKEN. Mira «Configuración inicial con Copilot» en docs/WORKFLOW.md."
  exit 2
}

TEXTO="$(cat "$PROMPT")"
if [ "${AGENTE_FINAL:-archivo}" = archivo ]; then
  TEXTO+=$'\n\n---\nEntrega: lo que se publica es tu mensaje final. Para que no se mezcle con lo que vayas contando por el\n'
  TEXTO+="camino, al terminar guarda ese mismo mensaje, completo y sin nada más, en el archivo \`$FINAL\` (créalo con la"
  TEXTO+=$'\nherramienta de crear archivos; está fuera del repositorio, no hagas commit de él) y pégalo también como tu último mensaje.'
fi

# Sin preguntas (nadie contesta), sin actualizaciones a mitad del run y con la sesión guardada.
ARGS=(-s --no-ask-user --no-auto-update --share "$TRANSCRIPCION")
[ -z "${MODELO:-}" ] || ARGS+=(--model "$MODELO")

# El runner es desechable: el agente puede usar cualquier comando (git, gh, godot, scripts...). Los límites de
# seguridad están en AGENTS.md; esto es una defensa extra (las denegaciones mandan sobre --allow-all): nada de
# force push, ni tocar secretos, variables o ajustes del repositorio.
DENEGAR='shell(git push --force:*),shell(git push -f:*),shell(git push --force-with-lease:*),shell(gh secret:*),shell(gh variable:*),shell(gh repo edit:*),shell(gh repo delete:*)'
[ -z "${AGENTE_DENEGAR_EXTRA:-}" ] || DENEGAR+=",$AGENTE_DENEGAR_EXTRA"
ARGS+=(--allow-all "--deny-tool=$DENEGAR")

rm -f "$RESPUESTA" "$TRANSCRIPCION" "$SALIDA" "$FINAL"
# `-p` espera a los comandos que sigan en marcha al terminar; las pruebas largas pueden tardar.
export COPILOT_TASK_WAIT_TIMEOUT_SECONDS="${COPILOT_TASK_WAIT_TIMEOUT_SECONDS:-3600}"
export COPILOT_AUTO_UPDATE=false

echo "Agente «$NOMBRE»: modelo ${MODELO:-por defecto}."
# shellcheck disable=SC2086  # AGENTE_OPCIONES son varias opciones separadas por espacios
copilot -p "$TEXTO" "${ARGS[@]}" ${AGENTE_OPCIONES:-} "$@" | tee "$SALIDA"
CODIGO=${PIPESTATUS[0]}

if [ "${AGENTE_FINAL:-archivo}" = archivo ] && [ -s "$FINAL" ]; then cp "$FINAL" "$RESPUESTA"; else cp "$SALIDA" "$RESPUESTA"; fi

# El repositorio es público y los artefactos y el panel los puede leer cualquiera: fuera los tokens.
python3 - "$RESPUESTA" "$TRANSCRIPCION" <<'PY'
import os, re, sys
secretos = [v for k in ("COPILOT_GITHUB_TOKEN", "GH_TOKEN", "GITHUB_TOKEN") if len(v := os.environ.get(k, "")) >= 8]
patron = re.compile(r"(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})")
for ruta in sys.argv[1:]:
    if not os.path.isfile(ruta):
        continue
    texto = open(ruta, encoding="utf-8", errors="replace").read()
    for s in secretos:
        texto = texto.replace(s, "***")
    open(ruta, "w", encoding="utf-8").write(patron.sub("***", texto))
PY

if [ "$CODIGO" -ne 0 ]; then
  echo "::error::Copilot CLI ha terminado con el código $CODIGO (autenticación, cuota de Copilot, modelo no disponible o sesión interrumpida)."
elif [ ! -s "$RESPUESTA" ]; then
  echo "::warning::El agente no ha dejado respuesta."
fi
exit "$CODIGO"
