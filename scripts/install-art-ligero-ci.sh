#!/usr/bin/env bash
# Instala el motor ligero de arte (Stable Diffusion 1.5 + LCM en CPU, art/ia/ligero.py) en un runner de GitHub.
# Uso: bash scripts/install-art-ligero-ci.sh [carpeta]   (por defecto ~/arte-ligero; el workflow la guarda en caché)
# Los modelos se descargan de Hugging Face la primera vez que se usan (`trabajos.py modelos`) y también van en caché.
set -euo pipefail
D="${1:-$HOME/arte-ligero}"
if [ -x "$D/venv/bin/python" ] && "$D/venv/bin/python" -c "import diffusers, rembg, controlnet_aux" 2>/dev/null; then
  echo "Motor ligero: en caché"
else
  rm -rf "$D/venv"
  mkdir -p "$D"
  python3 -m venv "$D/venv"
  "$D/venv/bin/pip" install -q torch torchvision --index-url https://download.pytorch.org/whl/cpu
  "$D/venv/bin/pip" install -q diffusers transformers accelerate peft safetensors controlnet_aux "rembg[cpu]" \
    -r art/ia/requirements.txt
fi
"$D/venv/bin/pip" list 2>/dev/null | grep -iE "^(torch|diffusers|transformers|peft|rembg|controlnet.aux) " || true
