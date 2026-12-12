"""Conversión de un render a pixel art (014, FR-001, FR-002; R2 y R5 de research.md).

Solo numpy (el de Blender): sin Pillow ni `bpy`, así que también se puede importar y probar fuera
de Blender. Pasos, en este orden:

1. Reducción por promedio desde `oversample`× (color ponderado por el alfa: sin halos oscuros).
2. Alfa binario: opaco si el alfa medio >= 0,5.
3. Cuantización a la paleta fija, sin tramado.
4. Contorno oscuro de 1 px alrededor de la silueta (casillas vecinas en cruz).
5. La máscara de equipo se reduce y binariza igual y se limita al sprite, para que coincida
   píxel a píxel con él (los píxeles de contorno nunca son de equipo).

Se aplica a **un fotograma** cada vez (el contorno no debe cruzar celdas contiguas de la hoja).
"""
import numpy as np

import style

ALPHA_THRESHOLD = 0.5


def _block_mean(a, f):
    """Promedio de bloques f×f de un array (H*f, W*f, ...) -> (H, W, ...)."""
    h, w = a.shape[0] // f, a.shape[1] // f
    a = a[:h * f, :w * f]
    return a.reshape(h, f, w, f, *a.shape[2:]).mean(axis=(1, 3))


def _quantize(rgb, palette):
    """Color de `palette` (N×3, 0-1) más cercano a cada píxel de `rgb` (H×W×3, 0-1)."""
    d = ((rgb[:, :, None, :] - palette[None, None, :, :]) ** 2).sum(axis=3)
    return palette[d.argmin(axis=2)]


def _outline_ring(opaque):
    """Píxeles transparentes con algún vecino opaco en cruz (arriba, abajo, izquierda, derecha)."""
    p = np.pad(opaque, 1, constant_values=False)
    near = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    return near & ~opaque


def pixelize(rgba, mask, palette, oversample=None, outline=None):
    """Devuelve `(rgba, mask)` en pixel art.

    - `rgba`: float (H*f, W*f, 4) en 0-1, fila 0 arriba, sin alfa premultiplicado.
    - `mask`: alfa de la máscara de equipo, float (H*f, W*f) o (H*f, W*f, 4) (se usa el canal
      alfa), o `None`.
    - `palette`: secuencia de colores RGB 0-255 (p. ej. `style.PALETTE_COLORS`); si no incluye el
      color del contorno, se añade.
    - `oversample` (f): por defecto `style.RENDER_OVERSAMPLE`. `outline`: RGB 0-255 del contorno
      (por defecto `style.OUTLINE_COLOR`); `False` lo desactiva.

    Salida: `rgba` float (H, W, 4) con alfa solo 0 o 1 y colores solo de la paleta (más el
    contorno); `mask` float (H, W) con 0 o 1 (o `None`), siempre dentro del sprite.
    """
    f = style.RENDER_OVERSAMPLE if oversample is None else int(oversample)
    rgba = np.asarray(rgba, dtype=np.float64)
    if rgba.ndim != 3 or rgba.shape[2] != 4:
        raise ValueError("rgba debe ser (alto, ancho, 4)")
    if rgba.shape[0] % f or rgba.shape[1] % f:
        raise ValueError("el tamaño del render no es múltiplo de %d" % f)

    pal = [tuple(int(v) for v in c) for c in palette]
    ol = style.OUTLINE_COLOR if outline is None else outline
    if ol is not False and tuple(ol) not in pal:
        pal.append(tuple(int(v) for v in ol))
    pal_f = np.array(pal, dtype=np.float64) / 255.0

    alpha_o = rgba[:, :, 3]
    alpha = _block_mean(alpha_o, f)
    weighted = _block_mean(rgba[:, :, :3] * alpha_o[:, :, None], f)
    rgb = weighted / np.maximum(alpha, 1e-9)[:, :, None]

    opaque = alpha >= ALPHA_THRESHOLD
    out = np.zeros(alpha.shape + (4,), dtype=np.float64)
    out[:, :, :3] = _quantize(np.clip(rgb, 0.0, 1.0), pal_f)
    out[:, :, 3] = opaque

    if ol is not False:
        ring = _outline_ring(opaque)
        out[ring, :3] = np.array(ol, dtype=np.float64) / 255.0
        out[ring, 3] = 1.0
    out[~(out[:, :, 3] > 0), :3] = 0.0   # transparente: RGB limpio y estable

    out_mask = None
    if mask is not None:
        m = np.asarray(mask, dtype=np.float64)
        if m.ndim == 3:
            m = m[:, :, 3]
        if m.shape != alpha_o.shape:
            raise ValueError("la máscara debe tener el tamaño del render")
        out_mask = ((_block_mean(m, f) >= ALPHA_THRESHOLD) & opaque).astype(np.float64)
    return out, out_mask
