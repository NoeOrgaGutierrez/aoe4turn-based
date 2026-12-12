"""Prueba de `art/pixelize.py` (014, T009). Se ejecuta con el Python de Blender, que trae numpy:

    blender --background --python art/test_pixelize.py

Sale con código 1 si algo falla.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixelize  # noqa: E402
import style  # noqa: E402

F = style.RENDER_OVERSAMPLE
PAL = style.PALETTE_COLORS
failures = []


def check(cond, msg):
    if not cond:
        failures.append(msg)
        print("FALLO:", msg)


def disc(w, h, color, radius, noise=0.0):
    """Disco de `color` (0-1) centrado en un render de (h*F, w*F), borde antialiasado."""
    ys, xs = np.mgrid[0:h * F, 0:w * F]
    d = np.hypot(xs + 0.5 - w * F / 2, ys + 0.5 - h * F / 2)
    a = np.clip(radius * F - d + 0.5, 0.0, 1.0)
    img = np.zeros((h * F, w * F, 4))
    img[:, :, :3] = np.array(color) + noise * np.random.RandomState(1).randn(h * F, w * F, 1)
    img[:, :, 3] = a
    return img


def main():
    w, h = 16, 16
    pal_f = {tuple(c) for c in PAL}
    img = disc(w, h, (0.5, 0.4, 0.3), 5, noise=0.02)
    mask = np.zeros(img.shape[:2])
    mask[: h * F // 2] = 1.0                      # mitad superior del render
    mask[:, :, ] *= img[:, :, 3] > 0.5
    out, m = pixelize.pixelize(img, mask, PAL)

    check(out.shape == (h, w, 4), "tamaño de salida (alto, ancho, 4): %s" % (out.shape,))
    check(m.shape == (h, w), "tamaño de la máscara")
    check(set(np.unique(out[:, :, 3])) <= {0.0, 1.0}, "alfa solo 0 o 1")
    check(set(np.unique(m)) <= {0.0, 1.0}, "máscara solo 0 o 1")

    px = out[out[:, :, 3] > 0][:, :3]
    cols = {tuple(int(round(v * 255)) for v in c) for c in px}
    check(cols <= pal_f, "todos los colores son de la paleta: %s" % (cols - pal_f))
    check(len(cols) <= style.MAX_COLORS, "≤ MAX_COLORS colores")

    # Sin tramado: el relleno uniforme con ruido leve da un único color en el interior.
    inner = out[6:10, 6:10, :3].reshape(-1, 3)
    check(len({tuple(c) for c in inner}) == 1, "sin tramado en zona uniforme")

    # Contorno: anillo de OUTLINE_COLOR fuera del disco, 1 px de grosor.
    ol = np.array(style.OUTLINE_COLOR) / 255.0
    opaque = out[:, :, 3] > 0
    is_ol = opaque & np.all(np.isclose(out[:, :, :3], ol, atol=1e-6), axis=2)
    check(is_ol.sum() > 0, "hay contorno")
    body = _sprite_alpha(img)
    check(not (is_ol & body).any(), "el contorno queda fuera de la silueta")
    check(((opaque & ~body) == is_ol & ~body).all(), "todo píxel fuera de la silueta es contorno")
    ring = pixelize._outline_ring(body)
    check((opaque & ~body == ring).all(), "el contorno es exactamente el anillo de 1 px")

    # La máscara coincide con el sprite: nunca fuera de él ni en el contorno.
    check(not (m.astype(bool) & ~body).any(), "máscara dentro del sprite")
    check(m.sum() > 0 and m.sum() < body.sum(), "máscara parcial no vacía")

    # Sin contorno.
    out2, _ = pixelize.pixelize(img, None, PAL, outline=False)
    check((out2[:, :, 3] > 0).sum() == body.sum(), "outline=False no añade píxeles")

    # Determinismo.
    out3, m3 = pixelize.pixelize(img, mask, PAL)
    check(np.array_equal(out, out3) and np.array_equal(m, m3), "determinista")

    # Máscara RGBA (se usa el canal alfa) y errores de tamaño.
    mrgba = np.stack([mask] * 4, axis=2)
    _, m4 = pixelize.pixelize(img, mrgba, PAL)
    check(np.array_equal(m, m4), "máscara RGBA = máscara alfa")
    try:
        pixelize.pixelize(img[:-1], None, PAL)
        check(False, "tamaño no múltiplo debe fallar")
    except ValueError:
        pass

    # Imagen vacía.
    empty, _ = pixelize.pixelize(np.zeros((h * F, w * F, 4)), None, PAL)
    check(not (empty[:, :, 3] > 0).any(), "imagen vacía queda vacía")

    print("test_pixelize: %s" % ("OK" if not failures else "%d fallos" % len(failures)))
    sys.exit(1 if failures else 0)


def _sprite_alpha(img):
    return pixelize._block_mean(img[:, :, 3], F) >= pixelize.ALPHA_THRESHOLD


main()
