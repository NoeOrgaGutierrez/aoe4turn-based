"""Iconos 24×24, retratos 48×48 y paneles de la interfaz con IA local.

    python art/ia/icons.py [--raw CARPETA] [nombre...]

Los iconos y retratos de edificios salen de las imágenes ya generadas por `buildings.py` y `nature.py`; si no
están en la carpeta, de la hoja terminada. Sin nombres, los hace todos.
"""
import os
import sys

import numpy as np
from PIL import Image

import comfy
import pixel
import sheets

ICON = ("Single game user interface icon, 16-bit pixel art, %s. Centered, fills the frame, bold simple silhouette with "
        "a thick dark outline, bright saturated colors, light from the upper left, readable at very small size. "
        "Plain flat solid magenta background, no shadow, no text, no border.")
ICONS = {
    "food": "two juicy red berries with one green leaf",
    "wood": "two stacked brown cut logs with pale ring ends",
    "gold": "a small pile of three shiny yellow gold nuggets",
    "stone": "a small pile of three rough light grey boulders with visible facets",
    "population": "the heads and shoulders of two medieval peasants side by side, warm tanned skin, "
                  "brown hair, blue tunics",
    "villager": "the head and shoulders of one bearded medieval peasant with warm tanned skin, brown hair and a blue "
                "tunic, front view",
    "rally": "a bright sky blue triangular flag waving on a brown wooden pole",
    "cancel": "a bold red letter X shaped cross mark",
}
PORTRAIT = ("Portrait of a friendly medieval peasant man, 16-bit pixel art game portrait, head and shoulders, front "
            "view, short brown hair and beard, warm tanned skin, bright royal blue tunic, clean dark outlines, light "
            "from the upper left. Plain flat solid magenta background, no text, no border.")
PANELS = {
    "wood": ("Top-down texture of dark brown horizontal wooden planks, 16-bit pixel art, even lighting, low contrast, "
             "fills the whole image, no objects, no text.", (104, 70, 42)),
    "stone": ("Texture of smooth dark grey slate stone, 16-bit pixel art, even lighting, very low contrast, fills the "
              "whole image, no objects, no text.", (92, 94, 104)),
}
BUILDINGS = ("house", "lumber_camp", "mill", "mining_camp", "town_center")


def raw(name, prompt, folder, size=(768, 768)):
    path = os.path.join(folder, "ui_%s.png" % name)
    if not os.path.exists(path):
        comfy.generate(prompt, [], size, 1).save(path)
        print("generado", path, flush=True)
    return Image.open(path).convert("RGB")


def fit(img, size, colors=24):
    """Recorta el objeto, lo encaja en `size` px y lo deja en pixel art con contorno."""
    a = np.asarray(img).astype(float)
    fg = ~pixel.background(a)
    ys, xs = np.nonzero(fg)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    side = max(y1 - y0, x1 - x0)
    k = (size - 2) / side
    w, h = max(1, round((x1 - x0) * k)), max(1, round((y1 - y0) * k))
    f = fg[y0:y1, x0:x1].astype(np.float32)
    parts = [np.asarray(Image.fromarray((a[y0:y1, x0:x1, c] * f).astype(np.float32)).resize((w, h), Image.BOX))
             for c in range(3)]
    cov = np.asarray(Image.fromarray(f).resize((w, h), Image.BOX))
    col, op = np.zeros((size, size, 3)), np.zeros((size, size), bool)
    oy, ox = (size - h) // 2, (size - w) // 2
    col[oy:oy + h, ox:ox + w] = np.stack(parts, -1) / np.maximum(cov, 1e-3)[..., None]
    op[oy:oy + h, ox:ox + w] = cov >= 0.5
    col = pixel.quantize(pixel.sharpen(col, op, 0.5), op, colors)
    p = np.pad(op, 1)
    ring = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~op
    out = np.zeros((size, size, 4), np.uint8)
    out[..., :3] = np.where(op[..., None], np.round(col), 0)
    out[op, 3] = 255
    out[ring] = (*pixel.OUTLINE, 255)
    return out


def framed(sprite):
    """Retrato sobre fondo verde apagado con marco de piedra."""
    n = sprite.shape[0]
    bg = np.zeros((n, n, 4), np.uint8)
    shade = np.linspace(1.12, 0.82, n)[:, None, None]
    bg[..., :3] = np.clip(np.round(np.array([104, 124, 92]) * shade / 6) * 6, 0, 255)
    bg[..., 3] = 255
    sel = sprite[..., 3] > 0
    bg[sel] = sprite[sel]
    for i, c in enumerate(((38, 26, 24), (168, 160, 146), (96, 90, 84))):
        bg[i, i:n - i, :3] = bg[n - 1 - i, i:n - i, :3] = bg[i:n - i, i, :3] = bg[i:n - i, n - 1 - i, :3] = c
    return bg


def panel(name, folder):
    """48×48 para 9-slice con margen de 6 px: borde biselado y centro con textura."""
    text, tone = PANELS[name]
    t = np.asarray(raw("panel_" + name, text, folder).resize((48, 48), Image.BOX)).astype(float)
    t = (t - t.mean((0, 1))).mean(-1, keepdims=True)
    t = np.array(tone, float) + t / max(t.std(), 1e-6) * 3.5
    light, dark = np.array(tone) * 1.5, np.array(tone) * 0.6
    for i, (a, b) in enumerate((((30, 22, 18),) * 2, (light, dark), (np.array(tone) * 1.2, np.array(tone) * 0.8),
                                (np.array(tone) * 1.1, np.array(tone) * 0.85), (dark, light * 0.85))):
        t[47 - i, i:48 - i] = t[i:48 - i, 47 - i] = b
        t[i, i:48 - i] = t[i:48 - i, i] = a
    op = np.ones((48, 48), bool)
    for y, x in ((0, 0), (0, 47), (47, 0), (47, 47)):
        op[y, x] = False
    col = pixel.quantize(np.clip(t, 0, 255), op, 16)
    out = np.zeros((48, 48, 4), np.uint8)
    out[op, :3], out[op, 3] = np.round(col[op]), 255
    return out


def finished(key):
    """Último fotograma de una hoja, con el azul de equipo, sobre magenta y a 8×."""
    path = os.path.join(sheets.ART, *key.split("/"))
    a, m = (np.asarray(Image.open(path + s).convert("RGBA")) for s in (".png", "_mask.png"))
    w = a.shape[1] // 4
    c = pixel.tint(a, m)[:, 3 * w:]
    out = Image.new("RGB", (w, a.shape[0]), (255, 0, 255))
    out.paste(Image.fromarray(c), (0, 0), Image.fromarray(c))
    return out.resize((w * 8, a.shape[0] * 8), Image.NEAREST)


def save(key, rgba, team=False):
    n = rgba.shape[0]
    mask = np.zeros_like(rgba)
    if team:
        sel = pixel.team_mask(rgba[..., :3].astype(float), rgba[..., 3] > 0)
        mask[sel] = 255
        lum = rgba[sel, :3] @ np.array([0.3, 0.5, 0.2])
        rgba = rgba.copy()
        rgba[sel, :3] = np.clip(165 + (lum - lum.mean()), 90, 235)[:, None]
    sheets.write(key, [(rgba, mask)], (n // 2, n // 2), team=team)


def main():
    args, folder = sys.argv[1:], "art_raw"
    if args[:1] == ["--raw"]:
        folder, args = args[1], args[2:]
    os.makedirs(folder, exist_ok=True)
    for n, text in ICONS.items():
        if args and n not in args:
            continue
        rgba = fit(raw(n, ICON % text, folder), 24, 16)
        save("ui/" + n, rgba)
        if n == "villager":
            small = np.pad(fit(raw(n, ICON % text, folder), 22, 16), ((1, 1), (1, 1), (0, 0)))
            small[0] = small[-1] = small[:, 0] = small[:, -1] = 0
            save("icon/villager", small, team=True)
    if not args or "portrait_villager" in args:
        save("ui/portrait_villager", framed(fit(raw("portrait", PORTRAIT, folder), 48, 32)))
    for n in BUILDINGS + ("farm",):
        if args and n not in args:
            continue
        path = os.path.join(folder, "farm_5.png" if n == "farm" else n + "_3.png")
        if n == "mill" or not os.path.exists(path):
            img = finished("building/" + n)      # las aspas del molino se añaden al montar la hoja
        else:
            img = Image.open(path).convert("RGB")
        save("ui/" + n, fit(img, 24, 20))
        save("ui/portrait_" + n, framed(np.pad(fit(img, 42, 32), ((3, 3), (3, 3), (0, 0)))))
    for n in PANELS:
        if not args or "panel_" + n in args:
            save("ui/panel_" + n, panel(n, folder))


if __name__ == "__main__":
    main()
