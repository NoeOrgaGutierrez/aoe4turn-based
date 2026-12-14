"""Motor de dibujo ligero: Stable Diffusion 1.5 + LCM en CPU (sustituye a FLUX.2 klein en los runners).

Misma llamada que `comfy.generate` (prompt, guías, tamaño, semilla); `trabajos.py` elige el motor con `ARTE_MOTOR`
(`ligero` por defecto, `flux` para volver a ComfyUI). Medido en un runner de GitHub: ~1,5 min por imagen y ~10 GB,
frente a 7-15 min y 16 GB + swap de FLUX.

Tres casos, según la guía:
- **Personaje** (la guía tiene un esqueleto que OpenPose reconoce): fondo de la guía a gris, ControlNet de pose,
  IP-Adapter con la referencia del pedido (mismo personaje en todos los fotogramas), recorte del fondo con rembg,
  rejilla de 8x8 (un bloque = un píxel del juego) y comprobación automática. Si el fotograma sale vacío, cortado,
  en varios trozos o con sombra, se redibuja con otra semilla **hasta que salga bien** (solo ese fotograma).
- **Otra guía** (edificios, naturaleza, iconos): img2img sobre la guía con el fondo en gris y vuelta a magenta.
- **Sin guía** (texturas como la niebla): texto a imagen.

El texto largo pensado para FLUX se codifica por trozos de 75 tokens (CLIP de SD 1.5 solo lee 77 de una vez).
"""
import os
import time
from collections import deque

import numpy as np
from PIL import Image, ImageDraw

LCM = "SimianLuo/LCM_Dreamshaper_v7"
POSE_CN = "lllyasviel/control_v11p_sd15_openpose"
ANNOTATORS = "lllyasviel/Annotators"
IP_ADAPTER = ("h94/IP-Adapter", "models", "ip-adapter_sd15.bin")
PIXEL_LORA = ("artificialguybr/pixelartredmond-1-5v-pixel-art-loras-for-sd-1-5", "PixArFK")
STEPS, STRENGTH, IP_SCALE, CN_SCALE, LORA = 8, 0.75, 0.55, 0.8, 1.0
GUIDE_STRENGTH = 0.7          # img2img sin ControlNet (edificios, naturaleza)
GREY, MAGENTA = (128, 128, 128), (255, 0, 255)
CELL = 8                      # la IA dibuja a 8x el tamaño del sprite (iso.SCALE, villager.SCALE)
EXTRA = "pixel art, 16-bit game sprite, clean dark outlines, no shadow, no scenery"
MAX_SECONDS = float(os.environ.get("ARTE_MAX_SEGUNDOS_IMAGEN", 4.5 * 3600))

_pipes = {}
_ref = {"path": None}         # referencia del personaje del pedido en curso (la pone trabajos.py)


def log(*a):
    print(*a, flush=True)


def set_reference(path):
    _ref["path"] = path


# --- modelos ---------------------------------------------------------------------------------------------------------

def _torch():
    import torch
    torch.set_num_threads(os.cpu_count() or 4)
    return torch


def _lora(pipe):
    try:
        pipe.load_lora_weights(PIXEL_LORA[0], adapter_name="pixel")
        pipe.set_adapters(["pixel"], adapter_weights=[LORA])
        return PIXEL_LORA[1] + ", "
    except Exception as e:  # sin el LoRA sigue dibujando, con menos aspecto de píxel
        log("sin LoRA de pixel art:", str(e)[:200])
        return ""


def _pipe(kind):
    if kind in _pipes:
        return _pipes[kind]
    torch = _torch()
    import diffusers as d
    args = dict(torch_dtype=torch.float32, safety_checker=None, requires_safety_checker=False)
    if kind == "pose":
        cn = d.ControlNetModel.from_pretrained(POSE_CN, torch_dtype=torch.float32)
        pipe = d.StableDiffusionControlNetImg2ImgPipeline.from_pretrained(LCM, controlnet=cn, **args)
        pipe.scheduler = d.LCMScheduler.from_config(pipe.scheduler.config)
        pipe.load_ip_adapter(IP_ADAPTER[0], subfolder=IP_ADAPTER[1], weight_name=IP_ADAPTER[2])
        pipe.set_ip_adapter_scale(IP_SCALE)
    elif kind == "img2img":
        pipe = d.AutoPipelineForImage2Image.from_pretrained(LCM, **args)
    else:
        pipe = d.AutoPipelineForText2Image.from_pretrained(LCM, **args)
    trigger = _lora(pipe)
    pipe.set_progress_bar_config(disable=True)
    _pipes[kind] = (pipe, trigger)
    return _pipes[kind]


def _embeds(pipe, text):
    """Codifica un texto de cualquier longitud por trozos de 75 tokens (como A1111)."""
    torch = _torch()
    tok, enc = pipe.tokenizer, pipe.text_encoder
    ids = tok(text, truncation=False, add_special_tokens=False).input_ids
    chunks = [ids[i:i + 75] for i in range(0, max(len(ids), 1), 75)][:4]
    out = []
    with torch.no_grad():
        for c in chunks:
            c = [tok.bos_token_id] + c + [tok.eos_token_id] * (76 - len(c))
            out.append(enc(torch.tensor([c]))[0])
    return torch.cat(out, dim=1)


# Frases de instrucciones para FLUX ("mantén la pose", "fondo liso"...) que en SD 1.5 solo restan peso a la descripción.
_DROP = ("keep ", "there is only", "no ", "plain ", "clean ", "simple ", "light from")


def condense(prompt):
    """Deja solo la descripción del personaje: SD 1.5 sigue peor un texto largo y el personaje cambiaba entre fotogramas."""
    import re
    keep = []
    for sentence in re.split(r"(?<=[.!?])\s*", prompt):
        s = sentence.strip()
        low = s.lower()
        if not s or low.startswith(_DROP):
            continue
        s = re.sub(r"^redraw this .*? as (finished )?(16-bit )?pixel art of ", "", s, flags=re.I)
        s = re.sub(r"^realistic adult proportions,\s*", "", s, flags=re.I)
        keep.append(s)
    return " ".join(keep)


def _text(prompt, trigger):
    # El fondo lo pone el motor (gris para dibujar, magenta al final): que el texto no pida magenta.
    return trigger + EXTRA + ", " + prompt.replace("magenta", "grey")


def models():
    """Descarga todo lo que usa el motor (para llenar la caché antes de repartir el dibujo)."""
    from huggingface_hub import hf_hub_download, snapshot_download
    snapshot_download(LCM)
    snapshot_download(POSE_CN)
    hf_hub_download(ANNOTATORS, "body_pose_model.pth")
    snapshot_download(IP_ADAPTER[0], allow_patterns=["models/ip-adapter_sd15.bin", "models/image_encoder/*"])
    snapshot_download(PIXEL_LORA[0])
    _cut(Image.new("RGB", (64, 64), GREY))


# --- imagen ----------------------------------------------------------------------------------------------------------

def to_grey(img):
    a = np.asarray(img.convert("RGB")).copy()
    m = (a[..., 0] > 200) & (a[..., 2] > 200) & (a[..., 1] < 80)
    a[m] = GREY
    return Image.fromarray(a)


def to_magenta(img):
    img = img.convert("RGB")
    for xy in [(0, 0), (img.width - 1, 0), (0, img.height - 1), (img.width - 1, img.height - 1)]:
        if max(abs(a - b) for a, b in zip(img.getpixel(xy), GREY)) < 60:
            ImageDraw.floodfill(img, xy, MAGENTA, thresh=45)
    return img


_rembg = {}


def unhalo(img):
    """Quita el halo y el suelo grises que rembg deja pegados a la figura: crece el fondo por lo gris poco saturado."""
    a = np.asarray(img.convert("RGB")).astype(int).copy()
    bg = np.abs(a - MAGENTA).sum(-1) < 60
    hi, lo = a.max(-1), a.min(-1)
    grey = (hi - lo < 25) & (hi > 85) & (hi < 225)
    h, w = bg.shape
    q = deque(zip(*np.nonzero(bg)))
    while q:
        y, x = q.popleft()
        for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= ny < h and 0 <= nx < w and grey[ny, nx] and not bg[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))
    a[bg] = MAGENTA
    return Image.fromarray(a.astype("uint8"))


def _cut(img):
    """Figura sobre magenta, con rembg (u2netp, 5 MB) y sin halo gris; si falla, relleno desde los bordes."""
    return unhalo(_rembg_cut(img))


def _rembg_cut(img):
    try:
        import rembg
        if "s" not in _rembg:
            _rembg["s"] = rembg.new_session("u2netp")
        alpha = rembg.remove(img.convert("RGB"), session=_rembg["s"]).getchannel("A")
        out = Image.new("RGB", img.size, MAGENTA)
        out.paste(img.convert("RGB"), mask=alpha.point(lambda v: 255 if v > 128 else 0))
        return out
    except Exception as e:
        log("sin rembg:", str(e)[:200])
        return to_magenta(img)


def snap(img):
    """Rejilla de CELLxCELL: un color por bloque, o fondo si el bloque es sobre todo fondo."""
    a = np.asarray(img.convert("RGB")).astype(float)
    h, w = a.shape[0] // CELL, a.shape[1] // CELL
    a = a[:h * CELL, :w * CELL].reshape(h, CELL, w, CELL, 3).transpose(0, 2, 1, 3, 4).reshape(h, w, CELL * CELL, 3)
    fg = np.abs(a - MAGENTA).sum(-1) >= 60
    n = fg.sum(-1)
    col = (a * fg[..., None]).sum(2) / np.maximum(n, 1)[..., None]
    col[n < CELL * CELL / 2] = MAGENTA
    small = Image.fromarray(col.round().astype("uint8"))
    return small, small.resize((w * CELL, h * CELL), Image.NEAREST)


def _pieces(m, labels=False):
    seen, sizes, groups = np.zeros_like(m), [], []
    h, w = m.shape
    for y, x in zip(*np.nonzero(m)):
        if seen[y, x]:
            continue
        q, size, cells = deque([(y, x)]), 0, []
        seen[y, x] = True
        while q:
            cy, cx = q.popleft()
            size += 1
            cells.append((cy, cx))
            for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                if 0 <= ny < h and 0 <= nx < w and m[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    q.append((ny, nx))
        sizes.append(size)
        groups.append(cells)
    return groups if labels else sorted(sizes, reverse=True)


def clean(small):
    """Quita las motas sueltas (hasta 3 píxeles) que deja el recorte; lo que sea más grande lo juzga `check`."""
    a = np.asarray(small.convert("RGB")).copy()
    m = np.abs(a.astype(int) - MAGENTA).sum(-1) >= 60
    groups = sorted(_pieces(m, labels=True), key=len, reverse=True)
    for g in groups[1:]:
        if len(g) <= 3:
            for y, x in g:
                a[y, x] = MAGENTA
    return Image.fromarray(a)


def check(small):
    """'' si el fotograma vale; si no, el motivo. Sobre el sprite ya reducido (un píxel = un píxel del juego)."""
    a = np.asarray(small.convert("RGB")).astype(int)
    m = np.abs(a - MAGENTA).sum(-1) >= 60
    h, w = m.shape
    total = int(m.sum())
    if total < 0.03 * h * w or total > 0.45 * h * w:
        return "tamaño raro (%d px)" % total
    if m[0].any() or m[-1].any() or m[:, 0].any() or m[:, -1].any():
        return "toca el borde"
    sizes = _pieces(m)
    if len(sizes) > 1:
        return "trozos sueltos (%d px fuera de la figura)" % sum(sizes[1:])
    ys, xs = np.nonzero(m)
    top, bottom, left, right = ys.min(), ys.max(), xs.min(), xs.max()
    if bottom - top < 0.35 * h:
        return "figura demasiado baja"
    # Halo gris: el contorno de la figura es casi todo gris poco saturado (el gris de dentro es sombreado y vale).
    rgb = a.astype(float)
    sat = rgb.max(-1) - rgb.min(-1)
    p = np.pad(m, 1)
    rim = m & ~(p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:])
    if (rim & (sat < 30) & (rgb.max(-1) > 60)).sum() > 0.3 * rim.sum():
        return "halo gris"
    # Sombra o suelo: filas de abajo anchas y grises poco saturadas.
    dull = m & (sat < 35)
    for y in range(bottom - max(2, (bottom - top) // 8), bottom + 1):
        row = m[y]
        if row.sum() >= 0.45 * (right - left + 1) and dull[y].sum() >= 0.5 * row.sum():
            return "sombra bajo los pies"
    return ""


def _pose(guide):
    """Esqueleto de la guía; None si no hay una persona (edificios, naturaleza)."""
    try:
        from controlnet_aux import OpenposeDetector
        if "det" not in _pipes:
            _pipes["det"] = OpenposeDetector.from_pretrained(ANNOTATORS)
        p = _pipes["det"](guide, detect_resolution=512, image_resolution=max(guide.size)).resize(guide.size)
        return p if np.asarray(p).max() > 0 else None
    except Exception as e:
        log("sin openpose:", str(e)[:200])
        return None


# --- llamada pública -------------------------------------------------------------------------------------------------

def reference(prompt, guide, size, seed=7):
    """Referencia del personaje de un pedido: dibujada sobre su primera guía, sin decorado, sobre gris."""
    torch = _torch()
    pipe, trigger = _pipe("img2img")
    w, h = (v // 8 * 8 for v in size)
    img = pipe(prompt_embeds=_embeds(pipe, _text(condense(prompt), trigger)), image=to_grey(guide).resize((w, h)),
               num_inference_steps=STEPS, strength=GUIDE_STRENGTH, guidance_scale=1.0,
               generator=torch.Generator().manual_seed(seed)).images[0]
    return to_grey(_cut(img))


def generate(prompt, refs, size, seed=1, steps=4, loras=()):
    torch = _torch()
    w, h = (v // 8 * 8 for v in size)
    if not refs:
        pipe, trigger = _pipe("txt2img")
        img = pipe(prompt_embeds=_embeds(pipe, _text(prompt, trigger)), width=w, height=h,
                   num_inference_steps=STEPS, guidance_scale=1.0,
                   generator=torch.Generator().manual_seed(seed)).images[0]
        return img.resize(size, Image.LANCZOS)
    guide = refs[0].convert("RGB").resize((w, h), Image.LANCZOS)
    pose = _pose(guide)
    if pose is None:
        pipe, trigger = _pipe("img2img")
        img = pipe(prompt_embeds=_embeds(pipe, _text(prompt, trigger)), image=to_grey(guide),
                   num_inference_steps=STEPS, strength=GUIDE_STRENGTH, guidance_scale=1.0,
                   generator=torch.Generator().manual_seed(seed)).images[0]
        return to_magenta(img).resize(size, Image.LANCZOS)
    # Personaje: se redibuja con otra semilla hasta que pase la comprobación (sin límite de intentos; si se acaba
    # el tiempo del runner, el job falla y arte-ia-reintentar lo relanza con semillas nuevas).
    pipe, trigger = _pipe("pose")
    ref = Image.open(_ref["path"]).convert("RGB") if _ref["path"] else to_grey(guide)
    embeds = _embeds(pipe, _text(condense(prompt), trigger))
    # Cada relanzamiento del workflow prueba semillas nuevas (no repite las ya rechazadas).
    start, attempt, base = time.time(), 0, 100000 * (int(os.environ.get("GITHUB_RUN_ATTEMPT", 1)) - 1)
    while True:
        s = seed + base + 1000 * attempt
        img = pipe(prompt_embeds=embeds, image=to_grey(guide), control_image=pose, ip_adapter_image=ref,
                   num_inference_steps=STEPS, strength=STRENGTH, guidance_scale=1.0,
                   controlnet_conditioning_scale=CN_SCALE, generator=torch.Generator().manual_seed(s)).images[0]
        small, _ = snap(_cut(img))
        small = clean(small)
        big = small.resize((small.width * CELL, small.height * CELL), Image.NEAREST)
        why = check(small)
        if not why:
            return big.resize(size, Image.NEAREST)
        log("  semilla %d rechazada: %s" % (s, why))
        attempt += 1
        if time.time() - start > MAX_SECONDS:
            raise SystemExit("Sin tiempo y sin un fotograma válido: el reintento seguirá con otras semillas.")
