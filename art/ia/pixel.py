"""Convierte la imagen grande de la IA en un sprite de pixel art del tamaño del juego.

Recorta el fondo magenta, reduce por bloques, limita los colores, marca el contorno hacia dentro (para no
salirse de la huella) y saca la máscara de equipo de las zonas azules.
"""
from collections import deque

import numpy as np
from PIL import Image

from iso import SCALE

OUTLINE = np.array([38, 26, 24])
SOIL = np.array([158, 94, 56])              # tierra de las parcelas, con el tono de las hojas existentes


def background(rgb):
    """Fondo = magenta, más lo conectado con el borde que se le parece."""
    a = rgb.astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    top = a[:6].reshape(-1, 3)        # la IA no siempre respeta el magenta exacto: se mide arriba
    rg, bg_ = np.median(top[:, 0] - top[:, 1]), np.median(top[:, 2] - top[:, 1])
    strong = (r - g > 0.72 * rg) & (b - g > 0.66 * bg_)
    weak = (r - g > 0.34 * rg) & (b - g > 0.34 * bg_)
    h, w = strong.shape
    bg, queue = strong.copy(), deque(zip(*np.nonzero(strong & ~_eroded(strong))))
    while queue:                      # crece por el halo rosado de los bordes
        y, x = queue.popleft()
        for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= yy < h and 0 <= xx < w and weak[yy, xx] and not bg[yy, xx]:
                bg[yy, xx] = True
                queue.append((yy, xx))
    return bg


def mend_ground(img, plot):
    """Tierra que la IA tiñe de rosa o deja sin pintar dentro de la parcela: le devuelve el color de la tierra.

    Todo lo que cae en el rombo tiene suelo detrás, así que ahí el rosa nunca es fondo.
    """
    a = np.asarray(img.convert("RGB")).astype(float)
    h, w = a.shape[:2]
    f = h // (plot.h // SCALE)
    yy, xx = np.mgrid[0:h, 0:w] + 0.5
    hw, hh = w / 2.0, w / 4.0
    inside = np.abs(xx - plot.anchor[0] * f) / hw + np.abs(yy - plot.anchor[1] * f) / hh < 0.94
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pink = inside & (r - g > 40) & (b - g > -22)
    if not pink.any():
        return img
    blank = background(a) & pink
    lum = a @ np.array([0.3, 0.5, 0.2])
    shade = np.where(blank, 1.0, np.clip(lum / np.median(lum[pink & ~blank]) if (pink & ~blank).any() else 1.0, 0.6, 1.15))
    rng = np.random.default_rng(5)
    grain = np.kron(rng.normal(1, 0.035, (h // f, w // f)), np.ones((f, f)))
    out = a.copy()
    out[pink] = np.clip(SOIL * (shade * grain)[..., None], 0, 255)[pink]
    return Image.fromarray(out.astype(np.uint8))


def open_gaps(img):
    """Huecos entre vigas que la IA tiñe de rosa apagado (el fondo visto a través): los pasa a magenta."""
    a = np.asarray(img.convert("RGB")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    rest = ~background(a)
    tint = rest & (r - g > 40) & (b - g > -22)
    inner = rest & (r - g > 60) & (b - g > -16)
    for _ in range(3):                # el halo fino de los bordes no cuenta como hueco
        inner = _eroded(inner)
    gap, queue = inner.copy(), deque(zip(*np.nonzero(inner)))
    h, w = gap.shape
    while queue:
        y, x = queue.popleft()
        for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= yy < h and 0 <= xx < w and tint[yy, xx] and not gap[yy, xx]:
                gap[yy, xx] = True
                queue.append((yy, xx))
    out = a.astype(np.uint8)
    out[gap] = np.median(out[:6].reshape(-1, 3), 0)
    return Image.fromarray(out)


def _eroded(m):
    p = np.pad(m, 1, constant_values=True)
    return p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:] & m


def reduce(rgb, size):
    """(color medio de lo opaco, opaco) al tamaño `size` = (ancho, alto)."""
    w, h = size
    f = rgb.shape[1] // w
    fg = (~background(rgb)).astype(float)
    cov = fg.reshape(h, f, w, f).mean((1, 3))
    # En la mezcla pesa más el centro del bloque: conserva detalles finos sin ruido.
    k = np.hanning(f + 2)[1:-1]
    weight = fg * np.tile(np.outer(k, k), (h, w))
    tot = weight.reshape(h, f, w, f).sum((1, 3))
    col = (rgb * weight[..., None]).reshape(h, f, w, f, 3).sum((1, 3)) / np.maximum(tot, 1e-6)[..., None]
    return col, _clean(cov >= 0.5)


def _clean(m, minimum=12):
    """Quita islas sueltas de menos de `minimum` píxeles."""
    out, seen = m.copy(), np.zeros_like(m)
    h, w = m.shape
    for y0, x0 in zip(*np.nonzero(m)):
        if seen[y0, x0]:
            continue
        seen[y0, x0], comp, i = True, [(y0, x0)], 0
        while i < len(comp):
            y, x = comp[i]
            i += 1
            for yy in (y - 1, y, y + 1):
                for xx in (x - 1, x, x + 1):
                    if 0 <= yy < h and 0 <= xx < w and m[yy, xx] and not seen[yy, xx]:
                        seen[yy, xx] = True
                        comp.append((yy, xx))
        if len(comp) < minimum:
            for y, x in comp:
                out[y, x] = False
    return out


def sharpen(col, opaque, amount=0.55):
    c = np.where(opaque[..., None], col, 0)
    p, q = np.pad(c, ((1, 1), (1, 1), (0, 0))), np.pad(opaque.astype(float), 1)
    s = n = 0
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            s = s + np.roll(p, (dy, dx), (0, 1))
            n = n + np.roll(q, (dy, dx), (0, 1))
    blur = (s / np.maximum(n, 1)[..., None])[1:-1, 1:-1]
    return np.clip(col + amount * (col - blur), 0, 255)


def team_mask(col, opaque):
    r, g, b = col[..., 0], col[..., 1], col[..., 2]
    return opaque & (b > 70) & (b - r > 45) & (b - g > 22)


def quantize(col, opaque, colors):
    px = col[opaque].astype(np.uint8)
    if len(px) == 0:
        return col
    img = Image.fromarray(px[None])
    q = img.quantize(colors, method=Image.Quantize.MEDIANCUT, kmeans=3, dither=Image.Dither.NONE).convert("RGB")
    out = col.copy()
    out[opaque] = np.asarray(q)[0]
    return out


def _rim(op, plot, depth=5):
    """Borde de la parcela de tierra: píxeles de suelo cercanos al filo del rombo, que se deshilachan."""
    h, w = op.shape
    hw, hh = w / 2.0, w / 4.0
    yy, xx = np.mgrid[0:h, 0:w] + 0.5
    inside = 1 - np.abs(xx - plot.anchor[0]) / hw - np.abs(yy - plot.anchor[1]) / hh   # 0 en el filo
    dist = inside * hh
    f = plot.rgb.shape[1] // w
    ground = plot.ground.reshape(h, f, w, f).mean((1, 3)) > 0.5
    # Donde algo asoma por detrás del borde (rocas, oro), la parcela no se deshilacha: lo partiría en dos.
    over = op & (dist < -2) & (yy < plot.anchor[1])
    for _ in range(7):
        p = np.pad(over, 1)
        over = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    return op & ground & (dist < depth) & ~over, dist


def sprite(img, size, colors=40, outline=True, team=True, saturation=1.1, plot=None):
    """Imagen PIL grande -> (sprite RGBA, máscara RGBA) en arrays uint8."""
    col, op = reduce(np.asarray(img).astype(float), size)
    op[0, :] = op[-1, :] = op[:, 0] = op[:, -1] = False      # nunca toca el borde de la celda
    col = sharpen(col, op)
    grey = col.mean(-1, keepdims=True)
    col = np.clip(grey + (col - grey) * saturation, 0, 255)
    ground = np.zeros_like(op)
    if plot is not None:              # la tierra se funde con la hierba en vez de acabar en un rombo duro
        rim, dist = _rim(op, plot)
        r, g, b = col[..., 0], col[..., 1], col[..., 2]
        soil = rim & (((r > g) & (g > b)) | (dist < 2.5))
        rng = np.random.default_rng(7)
        noise = rng.random(op.shape)
        noise = (noise + np.roll(noise, 1, 1) + np.roll(noise, 2, 1)) / 3
        op &= ~(soil & (dist < 1.2 + noise * 5.0))
        yy = np.mgrid[0:op.shape[0], 0:op.shape[1]][0]
        op &= ~((dist < 1.5) & (yy > plot.anchor[1]))   # sin filo suelto bajo la parcela
        op = _clean(op)
        ground = soil
    mask = team_mask(col, op) if team else np.zeros_like(op)
    col = quantize(col, op, colors)
    if outline:
        p = np.pad(op, 1)
        edge = op & ~(p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]) & ~ground
        col[edge] = col[edge] * 0.25 + OUTLINE * 0.75
        mask = mask & ~edge
    if mask.any():                    # base clara y neutra: el juego la multiplica por el color de equipo
        lum = col[mask] @ np.array([0.3, 0.5, 0.2])
        lum = 165 + (lum - lum.mean()) * 1.1
        col[mask] = np.clip(np.round(lum / 14) * 14, 90, 235)[:, None]
    out = np.zeros(op.shape + (4,), np.uint8)
    out[..., :3] = np.where(op[..., None], np.round(col), 0)
    out[..., 3] = op * 255
    m = np.zeros_like(out)
    m[mask] = 255
    return out, m


def tint(out, m, color=(51, 89, 204)):
    """Vista previa con el mismo cálculo que team_color.gdshader."""
    res = out.copy()
    sel = m[..., 3] > 0
    res[sel, :3] = np.clip(out[sel, :3] * np.array(color) / 255.0 * 1.6, 0, 255)
    return res
