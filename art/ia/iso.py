"""Rasterizador isométrico mínimo (numpy) para las guías que recibe la IA local.

La proyección es la del juego (casilla 64×32): el eje x baja hacia la derecha, el eje y baja hacia la
izquierda y z sube. Una guía es un volumen simple con colores planos que fija huella, cámara y alturas;
la IA solo pone el detalle. Se dibuja a `SCALE`× el tamaño del fotograma final.
"""
import numpy as np

SCALE = 8                 # px de guía por px de juego
Z_PX = 39.2               # altura en px de juego de 1 casilla (vista 2:1)
LIGHT = np.array([0.30, 0.62, 0.72])   # cara izquierda (+y) más clara que la derecha (+x)


class Scene:
    """Lienzo con z-buffer. `size` = fotograma del juego, `anchor` = centro de la huella en él."""

    def __init__(self, size, anchor, footprint, bg=(255, 0, 255)):
        self.w, self.h = size[0] * SCALE, size[1] * SCALE
        self.anchor, self.center = anchor, (footprint[0] / 2.0, footprint[1] / 2.0)
        self.rgb = np.zeros((self.h, self.w, 3), np.uint8)
        self.rgb[:] = bg
        self.depth = np.full((self.h, self.w), -1e9)
        self.ground = np.zeros((self.h, self.w), bool)   # píxeles de la parcela de tierra
        self.on_ground = False

    def project(self, p):
        x, y, z = p[0] - self.center[0], p[1] - self.center[1], p[2]
        sx = self.anchor[0] + (x - y) * 32.0
        sy = self.anchor[1] + (x + y) * 16.0 - z * Z_PX
        return sx * SCALE, sy * SCALE, x + y + z * 0.82

    def poly(self, pts, color, shade=True):
        """Polígono convexo. La luz se calcula con la normal orientada hacia la cámara."""
        pts = [np.array(p, float) for p in pts]
        n = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        n /= max(np.linalg.norm(n), 1e-9)
        if n @ np.array([1.0, 1.0, 0.82]) < 0:
            n = -n
        k = 0.45 + 0.62 * max(0.0, float(n @ LIGHT)) if shade else 1.0
        col = np.clip(np.array(color, float) * k, 0, 255).astype(np.uint8)
        pr = [self.project(p) for p in pts]
        for i in range(1, len(pr) - 1):
            self._tri(pr[0], pr[i], pr[i + 1], col)

    def _tri(self, a, b, c, col):
        x0 = max(int(min(a[0], b[0], c[0])), 0)
        x1 = min(int(max(a[0], b[0], c[0])) + 2, self.w)
        y0 = max(int(min(a[1], b[1], c[1])), 0)
        y1 = min(int(max(a[1], b[1], c[1])) + 2, self.h)
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if x0 >= x1 or y0 >= y1 or abs(area) < 1e-6:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1] + 0.5
        w1 = ((xx - a[0]) * (c[1] - a[1]) - (yy - a[1]) * (c[0] - a[0])) / area
        w2 = ((b[0] - a[0]) * (yy - a[1]) - (b[1] - a[1]) * (xx - a[0])) / area
        z = a[2] + w1 * (b[2] - a[2]) + w2 * (c[2] - a[2])
        view = self.depth[y0:y1, x0:x1]
        ok = (w1 >= -1e-6) & (w2 >= -1e-6) & (w1 + w2 <= 1 + 1e-6) & (z > view)
        view[ok] = z[ok]
        self.rgb[y0:y1, x0:x1][ok] = col
        self.ground[y0:y1, x0:x1][ok] = self.on_ground

    # ---- piezas ----

    def box(self, x0, y0, z0, x1, y1, z1, color, top=None):
        self.poly([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], color)
        self.poly([(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], color)
        self.poly([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], top or color)

    def plot(self, n, color):
        """Parcela de tierra de `n`×`n` casillas."""
        self.on_ground = True
        self.box(0.07, 0.07, -0.01, n - 0.07, n - 0.07, 0.04, color)
        self.on_ground = False

    def gable(self, x0, y0, x1, y1, z, rise, color, wall, over=0.12, axis="x"):
        """Tejado a dos aguas con la cumbrera a lo largo de `axis` y alero `over`."""
        if axis == "x":
            m, drop = (y0 + y1) / 2, rise * over / ((y1 - y0) / 2)
            for y, s in ((y0, -1), (y1, 1)):
                self.poly([(x0 - over, y + s * over, z - drop), (x1 + over, y + s * over, z - drop),
                           (x1 + over, m, z + rise), (x0 - over, m, z + rise)], color)
            self.poly([(x1, y0, z), (x1, y1, z), (x1, m, z + rise)], wall)
        else:
            m, drop = (x0 + x1) / 2, rise * over / ((x1 - x0) / 2)
            for x, s in ((x0, -1), (x1, 1)):
                self.poly([(x + s * over, y0 - over, z - drop), (x + s * over, y1 + over, z - drop),
                           (m, y1 + over, z + rise), (m, y0 - over, z + rise)], color)
            self.poly([(x0, y1, z), (x1, y1, z), (m, y1, z + rise)], wall)

    def pyramid(self, x0, y0, x1, y1, z, rise, color, over=0.1):
        x0, y0, x1, y1 = x0 - over, y0 - over, x1 + over, y1 + over
        top = ((x0 + x1) / 2, (y0 + y1) / 2, z + rise)
        c = [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)]
        for i in range(4):
            self.poly([c[i], c[(i + 1) % 4], top], color)

    def cylinder(self, cx, cy, r, z0, z1, color, top=None, r1=None, sides=20):
        r1 = r if r1 is None else r1
        ang = np.linspace(0, 2 * np.pi, sides + 1)
        low = [(cx + r * np.cos(a), cy + r * np.sin(a), z0) for a in ang]
        high = [(cx + r1 * np.cos(a), cy + r1 * np.sin(a), z1) for a in ang]
        for i in range(sides):
            self.poly([low[i], low[i + 1], high[i + 1], high[i]] if r1 > 1e-6
                      else [low[i], low[i + 1], high[i]], color)
        if r1 > 1e-6:
            self.poly(high[:-1], top or color)

    def log(self, x0, y0, x1, y1, z, r, color, end=(214, 176, 120)):
        """Tronco tumbado entre dos puntos del suelo."""
        d = np.array([x1 - x0, y1 - y0, 0.0])
        d /= np.linalg.norm(d)
        s = np.array([-d[1], d[0], 0.0])
        ring = [s * np.cos(a) * r + np.array([0, 0, np.sin(a) * r]) for a in np.linspace(0, 2 * np.pi, 11)]
        a, b = np.array([x0, y0, z]), np.array([x1, y1, z])
        for i in range(10):
            self.poly([a + ring[i], b + ring[i], b + ring[i + 1], a + ring[i + 1]], color)
        self.poly([b + q for q in ring[:-1]], end)
