"""Cliente mínimo de ComfyUI en local: edita una imagen guía con FLUX.2 klein 4B.

Necesita ComfyUI arrancado en 127.0.0.1:8188 (ver docs/ART.md). Solo habla con ese ordenador.
"""
import io
import json
import os
import time
import urllib.request
import uuid

from PIL import Image

URL = "http://127.0.0.1:8188"
UNET = "flux-2-klein-4b.safetensors"
CLIP = "qwen_3_4b_fp4_flux2.safetensors"
VAE = "flux2-vae.safetensors"
# fp8 para caber en 8 GB de tarjeta; en los runners, sin tarjeta, va más rápido sin convertir.
DTYPE = os.environ.get("ARTE_DTYPE", "fp8_e4m3fn")
# Los runners se quedan sin memoria con más de 1,3 Mpx: se dibuja más pequeño y se amplía al final.
MAX_PX = int(os.environ.get("ARTE_MAX_PX", 1 << 30))


def _post(path, data, headers):
    req = urllib.request.Request(URL + path, data=data, headers=headers)
    try:
        with urllib.request.urlopen(req) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        raise RuntimeError("%s: %s" % (path, e.read().decode("utf-8", "replace")[:3000]))


def upload(img):
    name, b = "guia_%s.png" % uuid.uuid4().hex[:8], uuid.uuid4().hex
    buf = io.BytesIO()
    img.convert("RGB").save(buf, "PNG")
    body = ("--%s\r\nContent-Disposition: form-data; name=\"image\"; filename=\"%s\"\r\n"
            "Content-Type: image/png\r\n\r\n" % (b, name)).encode() + buf.getvalue() + ("\r\n--%s--\r\n" % b).encode()
    return _post("/upload/image", body, {"Content-Type": "multipart/form-data; boundary=" + b})["name"]


def workflow(prompt, refs, size, seed, steps, loras):
    g = {
        "unet": {"class_type": "UNETLoader", "inputs": {"unet_name": UNET, "weight_dtype": DTYPE}},
        "clip": {"class_type": "CLIPLoader", "inputs": {"clip_name": CLIP, "type": "flux2"}},
        "vae": {"class_type": "VAELoader", "inputs": {"vae_name": VAE}},
        "pos": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt, "clip": ["clip", 0]}},
        "neg": {"class_type": "ConditioningZeroOut", "inputs": {"conditioning": ["pos", 0]}},
        "noise": {"class_type": "RandomNoise", "inputs": {"noise_seed": seed}},
        "sampler": {"class_type": "KSamplerSelect", "inputs": {"sampler_name": "euler"}},
        "sigmas": {"class_type": "Flux2Scheduler", "inputs": {"steps": steps, "width": size[0], "height": size[1]}},
        "latent": {"class_type": "EmptyFlux2LatentImage",
                   "inputs": {"width": size[0], "height": size[1], "batch_size": 1}},
    }
    model, pos, neg = ["unet", 0], ["pos", 0], ["neg", 0]
    for i, (name, strength) in enumerate(loras):
        g["lora%d" % i] = {"class_type": "LoraLoaderModelOnly",
                           "inputs": {"model": model, "lora_name": name, "strength_model": strength}}
        model = ["lora%d" % i, 0]
    for i, ref in enumerate(refs):
        g["img%d" % i] = {"class_type": "LoadImage", "inputs": {"image": ref}}
        g["enc%d" % i] = {"class_type": "VAEEncode", "inputs": {"pixels": ["img%d" % i, 0], "vae": ["vae", 0]}}
        for tag in ("p", "n"):
            src = pos if tag == "p" else neg
            g["ref%s%d" % (tag, i)] = {"class_type": "ReferenceLatent",
                                      "inputs": {"conditioning": src, "latent": ["enc%d" % i, 0]}}
        pos, neg = ["refp%d" % i, 0], ["refn%d" % i, 0]
    g["guider"] = {"class_type": "CFGGuider", "inputs": {"model": model, "positive": pos, "negative": neg, "cfg": 1.0}}
    g["run"] = {"class_type": "SamplerCustomAdvanced", "inputs": {
        "noise": ["noise", 0], "guider": ["guider", 0], "sampler": ["sampler", 0],
        "sigmas": ["sigmas", 0], "latent_image": ["latent", 0]}}
    g["dec"] = {"class_type": "VAEDecode", "inputs": {"samples": ["run", 0], "vae": ["vae", 0]}}
    g["save"] = {"class_type": "SaveImage", "inputs": {"images": ["dec", 0], "filename_prefix": "aoe"}}
    return g


def generate(prompt, refs, size, seed=1, steps=4, loras=()):
    """`refs`: lista de imágenes PIL (la primera es la guía). Devuelve una imagen PIL."""
    full = size
    if size[0] * size[1] > MAX_PX:
        k = (MAX_PX / (size[0] * size[1])) ** 0.5
        size = tuple(int(v * k) // 16 * 16 for v in size)
        refs = [r.convert("RGB").resize(size, Image.LANCZOS) for r in refs]
    names = [upload(r) for r in refs]
    body = json.dumps({"prompt": workflow(prompt, names, size, seed, steps, loras)}).encode()
    pid = _post("/prompt", body, {"Content-Type": "application/json"})["prompt_id"]
    while True:
        with urllib.request.urlopen("%s/history/%s" % (URL, pid)) as r:
            h = json.load(r).get(pid)
        if h and h["status"].get("status_str") == "error":
            raise RuntimeError(json.dumps(h["status"]["messages"])[-3000:])
        if h and h.get("outputs"):
            o = h["outputs"]["save"]["images"][0]
            q = "filename=%s&subfolder=%s&type=%s" % (o["filename"], o["subfolder"], o["type"])
            with urllib.request.urlopen("%s/view?%s" % (URL, q)) as r:
                img = Image.open(io.BytesIO(r.read())).convert("RGB")
            return img if img.size == tuple(full) else img.resize(full, Image.LANCZOS)
        time.sleep(0.5)
