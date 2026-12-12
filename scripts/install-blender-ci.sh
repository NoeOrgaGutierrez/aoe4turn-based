#!/usr/bin/env bash
# Instala en un runner de GitHub la versión de Blender fijada en art/BLENDER_VERSION.
# Si BLENDER_CACHE (por defecto ~/.cache/blender-ci) ya tiene el paquete, no descarga nada.
# download.blender.org rechaza a veces a los runners (403): se prueban también espejos públicos.
# Venga de donde venga, el paquete debe coincidir con art/BLENDER_SHA256 (hash oficial de blender.org).
set -euo pipefail
V="$(tr -d '[:space:]' < art/BLENDER_VERSION)"
SHA="$(tr -d '[:space:]' < art/BLENDER_SHA256)"
CACHE="${BLENDER_CACHE:-$HOME/.cache/blender-ci}"
NAME="blender-${V}-linux-x64.tar.xz"
FILE="$CACHE/$NAME"
mkdir -p "$CACHE"
valid() { [ -f "$FILE" ] && echo "$SHA  $FILE" | sha256sum -c --status; }

if valid; then
  echo "Blender $V: paquete en caché"
else
  for base in \
    https://download.blender.org \
    https://mirrors.dotsrc.org/blender \
    https://ftp.nluug.nl/pub/graphics/blender \
    https://ftp.halifax.rwth-aachen.de/blender \
    https://mirror.clarkson.edu/blender; do
    rm -f "$FILE"
    if curl -fsSL --connect-timeout 20 --max-time 300 "$base/release/Blender${V%.*}/$NAME" -o "$FILE" && valid; then
      echo "Blender $V: descargado de $base"; break
    fi
    echo "::warning::No se pudo descargar Blender de $base; pruebo el siguiente."
    rm -f "$FILE"
  done
  valid || { echo "::error::Blender $V no se pudo descargar de ningún servidor."; exit 1; }
fi

sudo tar -xf "$FILE" -C /opt
sudo ln -sf "/opt/blender-${V}-linux-x64/blender" /usr/local/bin/blender
sudo apt-get update -qq
sudo apt-get install -y -qq libxi6 libxxf86vm1 libxfixes3 libxrender1 libgl1 libegl1 libsm6 libxkbcommon0 >/dev/null
blender --version | head -n1
