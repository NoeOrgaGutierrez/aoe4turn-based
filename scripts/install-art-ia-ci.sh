#!/usr/bin/env bash
# Instala ComfyUI y FLUX.2 klein 4B en un runner de GitHub sin tarjeta gráfica y lo deja escuchando en
# 127.0.0.1:8188, listo para los scripts de art/ia. Las versiones y los modelos van fijados por hash.
# Uso: bash scripts/install-art-ia-ci.sh [carpeta]
set -euo pipefail

DEST="${1:-$HOME/arte-ia}"
COMFY_COMMIT=6e6edc6617abd25c22ee730eee65404aa7dd7236
HF=https://huggingface.co/Comfy-Org/flux2-klein-4B/resolve/main/split_files

mkdir -p "$DEST" && cd "$DEST"
if [ ! -d ComfyUI ]; then
  git init -q ComfyUI
  git -C ComfyUI fetch -q --depth 1 https://github.com/comfyanonymous/ComfyUI "$COMFY_COMMIT"
  git -C ComfyUI checkout -q FETCH_HEAD
fi
[ -d venv ] || python3 -m venv venv
venv/bin/pip install -q --no-cache-dir torch==2.11.0 torchvision torchaudio --index-url https://download.pytorch.org/whl/cpu
venv/bin/pip install -q --no-cache-dir -r ComfyUI/requirements.txt

model() {  # carpeta archivo sha256
  local f="ComfyUI/models/$1/$2"
  [ -f "$f" ] || curl -fsSL --retry 5 --retry-all-errors -o "$f" "$HF/$1/$2"
  echo "$3  $f" | sha256sum -c --quiet -
}
model diffusion_models flux-2-klein-4b.safetensors ec3d4e733a771f61c052fb4856c48b336c55eaf2c65487c2a1faeb9bbda7a343
model text_encoders qwen_3_4b_fp4_flux2.safetensors 3eab03a77adb0ee5304a4e677d5c10ac22f9049c1d7c894adca4f8bb39206ca8
model vae flux2-vae.safetensors 868fe7b343cc8f3a19dbcfcafbc3d5f888802be3f89bd81b65b3621a066ce8f3

cd ComfyUI
nohup ../venv/bin/python main.py --cpu --listen 127.0.0.1 --port 8188 --disable-auto-launch --disable-api-nodes \
  --use-pytorch-cross-attention --bf16-unet \
  > ../comfy.log 2>&1 &
for _ in $(seq 120); do
  curl -fs http://127.0.0.1:8188/queue >/dev/null && { echo "ComfyUI listo"; exit 0; }
  sleep 2
done
tail -50 ../comfy.log; exit 1