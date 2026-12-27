#!/usr/bin/env bash
# Borra de una copia de gh-pages las carpetas pr-N de los PR que ya no están abiertos y las deja en el índice de git.
# No hace commit ni push. Uso: GH_TOKEN=… GITHUB_REPOSITORY=dueño/repo limpiar_previews.sh CARPETA_DE_GH_PAGES
#
# Se barren todas cada vez, y no solo la del PR que se cierra, porque GitHub no avisa del cierre de los PR que
# fusiona el bot ni de los que tienen conflictos: sus carpetas se acumulaban y Pages tardaba cada vez más.
set -euo pipefail
W=$1
# La lista se pide después de traer gh-pages: así toda carpeta de un PR abierto sale en ella.
# Si la consulta falla no se borra nada.
ABIERTOS=$(gh api "repos/$GITHUB_REPOSITORY/pulls?state=open&per_page=100" --paginate -q '.[].number') || {
  echo "::warning::No he podido saber qué PR están abiertos; no limpio las previews viejas."; exit 0; }
for d in "$W"/pr-*/; do
  D=$(basename "$d")
  [[ "$D" =~ ^pr-([0-9]+)$ ]] || continue
  grep -qx "${BASH_REMATCH[1]}" <<< "$ABIERTOS" && continue
  git -C "$W" rm -rq "$D"
  echo "Borrada $D: su PR ya no está abierto."
done
