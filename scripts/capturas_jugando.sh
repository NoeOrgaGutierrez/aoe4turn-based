#!/usr/bin/env bash
# Capturas de la prueba jugando (docs/PROBAR.md) a la vista de Noe: sube `.jugar/*.png` a la rama `fotos-arte`
# (carpeta jugar/pr-N/<commit>/), y las enseña como imágenes en la sección `## Capturas de la prueba jugando`
# de la descripción del PR y en el panel del issue. Antes solo se subían como artefacto del run (un zip que
# había que descargar) y, además, upload-artifact se salta las carpetas ocultas como `.jugar/`.
#
# Uso (GH_TOKEN y REPO en el entorno, desde la raíz del repo): scripts/capturas_jugando.sh PR
set -euo pipefail
PR="${1:?Falta el número del PR}"
shopt -s nullglob
FOTOS=(.jugar/*.png)
[ ${#FOTOS[@]} -gt 0 ] || { echo "No hay capturas en .jugar/."; exit 0; }

SHA=$(gh api "repos/$REPO/pulls/$PR" -q .head.sha)
DEST="jugar/pr-$PR/${SHA:0:8}"
TMP="${RUNNER_TEMP:-/tmp}/fotos-jugar"
URL="https://${GH_TOKEN:+x-access-token:${GH_TOKEN}@}github.com/${REPO}.git"
git config --global user.name "github-actions[bot]"
git config --global user.email "41898282+github-actions[bot]@users.noreply.github.com"
rm -rf "$TMP"
if git ls-remote --exit-code --heads "$URL" fotos-arte > /dev/null; then
  git clone -q --depth 1 --branch fotos-arte "$URL" "$TMP"
else
  git init -q -b fotos-arte "$TMP"
  git -C "$TMP" remote add origin "$URL"
  echo "Fotos de los PR (arte y prueba jugando). No forma parte del juego." > "$TMP/README.md"
fi
# Otros PR suben fotos a la vez: si el push pierde la carrera, se trae lo último y se reintenta.
for i in 1 2 3 4 5 6; do
  mkdir -p "$TMP/$DEST"
  cp "${FOTOS[@]}" "$TMP/$DEST/"
  git -C "$TMP" add -A
  git -C "$TMP" diff --cached --quiet && { SUBIDO=1; break; }
  git -C "$TMP" commit -q -m "Capturas de la prueba jugando del PR #$PR (${SHA:0:8})"
  git -C "$TMP" push -q origin fotos-arte && { SUBIDO=1; break; }
  echo "fotos-arte ha cambiado mientras tanto; reintento ($i)."
  sleep $((i * 5))
  git -C "$TMP" fetch -q --depth 1 origin fotos-arte
  git -C "$TMP" reset -q --hard origin/fotos-arte
done
[ -n "${SUBIDO:-}" ] || { echo "::error::No he podido subir las capturas a fotos-arte."; exit 1; }

RAW="https://raw.githubusercontent.com/${REPO}/fotos-arte/${DEST}"
SECCION="${TMP}-seccion.md"
{
  echo "<details open><summary>Capturas que ha hecho el agente al jugar (commit <code>${SHA:0:8}</code>)</summary>"
  echo
  for f in "${FOTOS[@]}"; do
    n=$(basename "$f" .png)
    echo "**\`$n\`**"
    echo
    echo "<img src=\"$RAW/$n.png\" width=\"640\">"
    echo
  done
  echo "</details>"
} > "$SECCION"

# Descripción del PR: se pone (o sustituye) la sección entre marcas, sin tocar lo que ha escrito el agente.
gh api "repos/$REPO/pulls/$PR" -q '.body // ""' > "${TMP}-body.md"
python3 - "${TMP}-body.md" "$SECCION" <<'PY'
import re, sys
body = open(sys.argv[1], encoding="utf-8").read().rstrip("\n")
sec = open(sys.argv[2], encoding="utf-8").read().strip()
bloque = f"<!-- capturas-jugando -->\n## Capturas de la prueba jugando\n\n{sec}\n<!-- /capturas-jugando -->"
pat = re.compile(r"<!-- capturas-jugando -->.*?<!-- /capturas-jugando -->", re.S)
body = pat.sub(lambda _: bloque, body) if pat.search(body) else body + "\n\n" + bloque
open(sys.argv[1], "w", encoding="utf-8").write(body + "\n")
PY
gh api -X PATCH "repos/$REPO/pulls/$PR" -F "body=@${TMP}-body.md" > /dev/null
echo "Capturas puestas en la descripción del PR #$PR."

# Panel del issue (sin avisar: el aviso lo da quien toca). Es de github-actions: solo desde un workflow.
[ "${GITHUB_ACTIONS:-}" = true ] || exit 0
DIR=$(cd "$(dirname "$0")" && pwd)
ISSUE=$(python3 "$DIR/panel_issue.py" issue-de-pr "$PR" || true)
if [ -n "$ISSUE" ]; then
  { echo "#### 🎮 Prueba jugando del PR #$PR"; echo; cat "$SECCION"; } > "${TMP}-panel.md"
  python3 "$DIR/panel_issue.py" set "$ISSUE" --seccion "jugar-$PR=${TMP}-panel.md" \
    && echo "Capturas puestas en el panel del issue #$ISSUE." || echo "::warning::No he podido ponerlas en el panel."
fi
