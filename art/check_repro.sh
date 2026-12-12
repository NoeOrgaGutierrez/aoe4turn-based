#!/usr/bin/env bash
# Comprueba que el arte es reproducible (FR-016, R7): ejecuta art/build_art.sh dos veces y compara
# los PNG de assets/art/ píxel a píxel con numpy (el de Blender). Se admite que difieran menos de
# un 1 % de los píxeles (Cycles puede variar levemente entre ejecuciones). Sin red. Requiere Blender.
# Imprime «OK» y sale con 0 si cumple; si no, muestra las diferencias, imprime «ERROR» y sale con 1.
# Uso: art/check_repro.sh [modelo]   (sin argumento, todo el arte)
# Variable opcional: REPRO_LIMIT (fracción, por defecto 0.01).
set -euo pipefail
cd "$(dirname "$0")/.."
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
LIMIT="${REPRO_LIMIT:-0.01}"
for run in 1 2; do
  art/build_art.sh "$@" >/dev/null
  mkdir -p "$TMP/$run"
  cp -r assets/art/. "$TMP/$run/"
done
if OUT="$(blender --background --python art/compare_pngs.py -- "$TMP/1" "$TMP/2" "$LIMIT")"; then
  echo "$OUT" | grep -E "DIFF" || true
  echo "OK: dos generaciones difieren en menos del $(awk "BEGIN{print $LIMIT*100}") % de los píxeles"
else
  echo "$OUT" | grep -E "DIFF|ERROR|distintos" >&2 || true
  echo "ERROR: el arte no es reproducible (diferencias por encima del $(awk "BEGIN{print $LIMIT*100}") %; R7)" >&2
  exit 1
fi
