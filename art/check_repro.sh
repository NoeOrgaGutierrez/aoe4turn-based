#!/usr/bin/env bash
# Comprueba que el arte es reproducible (FR-016, SC-009): ejecuta art/build_art.sh dos veces
# y compara los hashes de todos los PNG de assets/art/. Sin red. Requiere Blender.
# Imprime «OK» y sale con 0 si coinciden; si no, muestra las diferencias, imprime «ERROR» y sale con 1.
# Uso: art/check_repro.sh [modelo]   (sin argumento, todo el arte)
set -euo pipefail
cd "$(dirname "$0")/.."
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
hashes() { find assets/art -name '*.png' -print0 | sort -z | xargs -0 sha256sum; }
for run in 1 2; do
  art/build_art.sh "$@" >/dev/null
  hashes > "$TMP/$run.txt"
done
if diff -u "$TMP/1.txt" "$TMP/2.txt"; then
  echo "OK: dos generaciones dan PNG idénticos ($(wc -l < "$TMP/1.txt") archivos)"
else
  echo "ERROR: el arte no es reproducible (con denoise, quitarlo en art/style.py y subir SAMPLES; R1)" >&2
  exit 1
fi
