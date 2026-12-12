#!/usr/bin/env bash
# Regenera el arte: art/build_art.sh [modelo]. Sin red. Requiere Blender (art/BLENDER_VERSION).
set -euo pipefail
cd "$(dirname "$0")/.."
WANT="$(tr -d '[:space:]' < art/BLENDER_VERSION)"
command -v blender >/dev/null || { echo "Blender no encontrado (se necesita $WANT)" >&2; exit 1; }
HAVE="$(blender --version | head -n1 | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n1)"
case "$HAVE" in
  "$WANT"*|"${WANT%.*}"*) ;;
  *) echo "Versión de Blender $HAVE; se espera $WANT" >&2; exit 1 ;;
esac
if [ $# -ge 1 ]; then
  MODELS=("$1")
else
  MODELS=()
  for f in art/models/*.py; do MODELS+=("$(basename "$f" .py)"); done
fi
for m in "${MODELS[@]}"; do
  [ -f "art/models/$m.py" ] || { echo "Modelo desconocido: $m" >&2; exit 1; }
  echo "Generando $m"
  blender --background --python art/common.py -- "$m"
done
