#!/usr/bin/env bash
# Instala en un runner de GitHub la versión de Blender fijada en art/BLENDER_VERSION.
set -euo pipefail
V="$(tr -d '[:space:]' < art/BLENDER_VERSION)"
TMP="$(mktemp -d)"
curl -fsSL "https://download.blender.org/release/Blender${V%.*}/blender-${V}-linux-x64.tar.xz" -o "$TMP/blender.tar.xz"
sudo tar -xf "$TMP/blender.tar.xz" -C /opt
rm -rf "$TMP"
sudo ln -sf "/opt/blender-${V}-linux-x64/blender" /usr/local/bin/blender
sudo apt-get update -qq
sudo apt-get install -y -qq libxi6 libxxf86vm1 libxfixes3 libxrender1 libgl1 libegl1 libsm6 libxkbcommon0 >/dev/null
blender --version | head -n1
