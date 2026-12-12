#!/usr/bin/env bash
# Comprueba que el arte es reproducible (FR-003, SC-009): ejecuta art/build_art.sh dos veces
# y compara los hashes de todos los PNG de assets/art/. Sin red. Requiere Blender.
set -euo pipefail
cd "$(dirname "$0")/.."
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
hashes() { find assets/art -name '*.png' -print0 | sort -z | xargs -0 sha256sum; }
art/build_art.sh >/dev/null
hashes > "$TMP/1.txt"
art/build_art.sh >/dev/null
hashes > "$TMP/2.txt"
if diff -u "$TMP/1.txt" "$TMP/2.txt"; then
  echo "OK: dos generaciones dan PNG idénticos ($(wc -l < "$TMP/1.txt") archivos)"
else
  echo "ERROR: el arte no es reproducible" >&2
  exit 1
fi
