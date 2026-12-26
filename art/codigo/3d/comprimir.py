#!/usr/bin/env python3
"""Reduce el peso de las hojas de `generar.gd`: las guarda con paleta de 256 colores (transparencia incluida).

    pip install pillow imagequant
    python3 art/codigo/3d/comprimir.py assets/art/building/*_inglaterra*.png
"""
import sys

import imagequant
from PIL import Image

for ruta in sys.argv[1:]:
    im = Image.open(ruta)
    if im.mode != "P":
        imagequant.quantize_pil_image(im.convert("RGBA"), dithering_level=0.4, max_colors=256).save(ruta, optimize=True)
