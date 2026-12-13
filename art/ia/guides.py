"""GuÃ­as de volumen de cada edificio: huella exacta, alturas y piezas que lo identifican.

`GUIDES[nombre](etapa)` devuelve un `iso.Scene`. Etapas: 0 = solar, 1 = media obra, 2 = obra avanzada,
3 = terminado.
"""
import math

from iso import Scene

WALL, TIMBER, STONE = (226, 205, 160), (112, 74, 44), (150, 148, 142)
THATCH, TILE, SHINGLE = (196, 152, 78), (170, 70, 48), (124, 88, 58)
EARTH, DARK, LOG = (136, 104, 66), (58, 40, 30), (134, 92, 54)
TEAM = (40, 90, 210)
GOLD, ROCK = (238, 190, 50), (168, 168, 172)


def _small():
    s = Scene((128, 160), (64, 128), (2, 2))
    s.plot(2, EARTH)
    return s


def _large():
    s = Scene((192, 192), (96, 144), (3, 3))
    s.plot(3, EARTH)
    return s


def _posts(s, x0, y0, x1, y1, h, n=3):
    for i in range(n):
        t = i / (n - 1)
        for x, y in ((x0 + (x1 - x0) * t, y0), (x0 + (x1 - x0) * t, y1),
                     (x0, y0 + (y1 - y0) * t), (x1, y0 + (y1 - y0) * t)):
            s.box(x - 0.04, y - 0.04, 0.04, x + 0.04, y + 0.04, h, TIMBER)


def _site(s, n, stage, h, x0=0.3, y0=0.3):
    """Etapas de obra comunes: solar con materiales, zÃ³calo con postes y muros a media altura."""
    x1, y1 = n - 0.3, n - 0.3
    if stage == 0:
        for x, y in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
            s.box(x - 0.04, y - 0.04, 0.04, x + 0.04, y + 0.04, 0.35, TIMBER)
        for i in range(3):
            s.log(0.6, n - 0.75 + i * 0.13, n - 0.9, n - 0.75 + i * 0.13, 0.11, 0.065, LOG)
        s.box(n - 0.75, 0.5, 0.04, n - 0.4, 0.85, 0.22, ROCK)
        return s
    s.box(x0, y0, 0.04, x1, y1, 0.2, STONE, top=EARTH)
    if stage == 1:
        _posts(s, x0, y0, x1, y1, h)
        return s
    for a in ((x0, y0, x1, y0 + 0.1), (x0, y0, x0 + 0.1, y1), (x1 - 0.1, y0, x1, y1), (x0, y1 - 0.1, x1, y1)):
        s.box(a[0], a[1], 0.2, a[2], a[3], h * 0.7, WALL)
    _posts(s, x0, y0, x1, y1, h * 1.15)
    for x, y in ((x0, None), (x1, None), (None, y0), (None, y1)):
        if y is None:
            s.box(x - 0.04, y0, h * 1.1, x + 0.04, y1, h * 1.18, TIMBER)
        else:
            s.box(x0, y - 0.04, h * 1.1, x1, y + 0.04, h * 1.18, TIMBER)
    return s


def _banner(s, x, y, z):
    """Estandarte azul puro: la zona que el juego tiÃ±e con el color de equipo."""
    s.box(x - 0.02, y - 0.02, 0.04, x + 0.02, y + 0.02, z, TIMBER)
    s.poly([(x, y, z), (x, y - 0.34, z), (x, y - 0.34, z - 0.42), (x, y, z - 0.42)], TEAM, shade=False)


def _house_walls(s, h, frame):
    """Casa en obra: zócalo de piedra y muros de entramado hasta `h`, con `frame` postes y vigas a la vista."""
    x0, y0, x1, y1 = 0.32, 0.3, 1.68, 1.6
    s.box(x0, y0, 0.04, x1, y1, 0.16, STONE, top=EARTH)
    for a in ((x0 + 0.04, y0 + 0.04, x1 - 0.04, y0 + 0.14), (x0 + 0.04, y0 + 0.04, x0 + 0.14, y1 - 0.04),
              (x1 - 0.14, y0 + 0.04, x1 - 0.04, y1 - 0.04), (x0 + 0.04, y1 - 0.14, x1 - 0.04, y1 - 0.04)):
        s.box(a[0], a[1], 0.16, a[2], a[3], h, WALL)
    for i in range(frame):
        t = i / (frame - 1)
        x = x0 + (x1 - x0) * t
        s.box(x - 0.03, y0, 0.16, x + 0.03, y0 + 0.06, h + 0.03, TIMBER)
        s.box(x - 0.03, y1 - 0.06, 0.16, x + 0.03, y1, h + 0.03, TIMBER)
        y = y0 + (y1 - y0) * t
        s.box(x0, y - 0.03, 0.16, x0 + 0.06, y + 0.03, h + 0.03, TIMBER)
        s.box(x1 - 0.06, y - 0.03, 0.16, x1, y + 0.03, h + 0.03, TIMBER)
    s.box(x0, y0, h, x1, y0 + 0.06, h + 0.05, TIMBER)
    s.box(x0, y1 - 0.06, h, x1, y1, h + 0.05, TIMBER)
    s.box(x0, y0, h, x0 + 0.06, y1, h + 0.05, TIMBER)
    s.box(x1 - 0.06, y0, h, x1, y1, h + 0.05, TIMBER)
    return x0, y0, x1, y1


def _rafters(s, x0, y0, x1, y1, z, rise, n=4, t=0.06):
    """Armazón de un tejado a dos aguas (cumbrera a lo largo de x): cerchas y cumbrera, sin cubierta."""
    m = (y0 + y1) / 2
    for i in range(n):
        x = x0 + 0.05 + (x1 - x0 - 0.1) * i / (n - 1)
        for ya in (y0, y1):             # la pendiente coincide con la vista: se apila en cajas para que se vea
            sgn = 1 if m > ya else -1
            for k in range(20):
                u = k / 20
                yy = ya + (m - ya) * u
                s.box(x - t / 2, min(yy, yy + sgn * 0.12), z + rise * u, x + t / 2, max(yy, yy + sgn * 0.12),
                      z + rise * u + 0.1, TIMBER)
        s.box(x - t / 2, y0, z, x + t / 2, y1, z + 0.05, TIMBER)
    s.box(x0, m - 0.04, z + rise, x1, m + 0.04, z + rise + 0.08, TIMBER)


def house(stage=3):
    s = _small()
    if stage == 0:
        return _site(s, 2, stage, 0.75)
    if stage == 1:
        _house_walls(s, 0.45, 3)
        s.box(1.0, 0.7, 0.16, 1.2, 0.9, 0.3, LOG)
        return s
    if stage == 2:
        x0, y0, x1, y1 = _house_walls(s, 0.82, 4)
        _rafters(s, x0, y0, x1, y1, 0.87, 0.75)
        return s
    s.box(0.32, 0.3, 0.04, 1.68, 1.6, 0.16, STONE)
    s.box(0.36, 0.34, 0.16, 1.64, 1.56, 0.82, WALL)
    s.gable(0.36, 0.34, 1.64, 1.56, 0.82, 0.8, THATCH, WALL, 0.15)
    s.box(0.62, 0.62, 0.9, 0.84, 0.84, 1.85, STONE)
    s.box(0.72, 1.56, 0.04, 1.0, 1.59, 0.62, DARK)
    s.box(1.64, 0.8, 0.4, 1.67, 1.1, 0.68, TEAM)
    s.box(1.2, 1.56, 0.4, 1.45, 1.59, 0.64, TEAM)
    return s


def lumber_camp(stage=3):
    s = _small()
    if stage == 0:
        return _site(s, 2, stage, 0.7)
    if stage < 3:
        # Cobertizo en obra: postes gruesos de la huella final, sin zócalo ni muros de piedra
        for x in (0.25, 1.0, 1.75):
            for y in (0.25, 1.05):
                s.box(x - 0.07, y - 0.07, 0.04, x + 0.07, y + 0.07, 0.82 if stage == 2 else 0.55, TIMBER)
        for r, n in enumerate((3, 2)):      # los troncos apilados están desde la media obra hasta el final
            for i in range(n):
                s.log(0.3, 1.4 + (i + r / 2) * 0.16, 1.1, 1.4 + (i + r / 2) * 0.16, 0.12 + r * 0.14, 0.08, LOG)
        if stage == 1:
            return s
        for y in (0.25, 1.05):
            s.box(0.22, y - 0.05, 0.78, 1.78, y + 0.05, 0.88, TIMBER)
        s.box(0.25, 0.2, 0.04, 1.75, 0.3, 0.3, LOG)
        _rafters(s, 0.25, 0.2, 1.75, 1.1, 0.88, 0.4, n=4)
        return s
    s.box(0.25, 0.2, 0.04, 1.75, 0.3, 0.8, SHINGLE)
    _posts(s, 0.25, 0.25, 1.75, 1.05, 0.82)
    s.gable(0.22, 0.2, 1.78, 1.1, 0.82, 0.45, SHINGLE, TIMBER, 0.1)
    for r, n in enumerate((4, 3, 2)):
        for i in range(n):
            s.log(0.2, 1.34 + (i + r / 2) * 0.16, 1.15, 1.34 + (i + r / 2) * 0.16, 0.12 + r * 0.14, 0.08, LOG)
    s.cylinder(1.5, 1.5, 0.13, 0.04, 0.28, LOG, top=(214, 176, 120))
    _banner(s, 1.82, 1.2, 1.15)
    return s


def _cone_frame(s, cx, cy, r, z, rise, n=8):
    """Armazón cónico sin cubierta: n varas inclinadas del borde a la punta."""
    for i in range(n):
        a = 2 * 3.14159265 * i / n
        for k in range(14):
            u = k / 14
            rr = r * (1 - u)
            x, y = cx + rr * math.cos(a), cy + rr * math.sin(a)
            s.box(x - 0.035, y - 0.035, z + rise * u, x + 0.035, y + 0.035, z + rise * u + 0.1, TIMBER)


def mill(stage=3):
    s = _small()
    if stage == 0:
        return _site(s, 2, stage, 0.9)
    if stage < 3:
        # Torre redonda propia: la base de piedra sube y luego el muro de la torre; sin caseta ni muros cuadrados
        s.cylinder(0.95, 0.95, 0.66, 0.04, 0.5 if stage == 2 else 0.32, STONE)
        if stage == 1:
            for a in range(6):
                x, y = 0.95 + 0.6 * math.cos(a * 1.047), 0.95 + 0.6 * math.sin(a * 1.047)
                s.box(x - 0.04, y - 0.04, 0.32, x + 0.04, y + 0.04, 0.62, TIMBER)
            s.box(1.4, 1.5, 0.04, 1.7, 1.75, 0.2, ROCK)
            return s
        s.cylinder(0.95, 0.95, 0.6, 0.5, 1.1, WALL, r1=0.52)
        s.box(1.2, 1.36, 0.04, 1.46, 1.46, 0.5, DARK)
        _cone_frame(s, 0.95, 0.95, 0.54, 1.1, 0.7, n=10)
        s.box(1.4, 1.5, 0.04, 1.7, 1.75, 0.2, ROCK)
        return s
    s.cylinder(0.95, 0.95, 0.66, 0.04, 0.5, STONE)
    s.cylinder(0.95, 0.95, 0.6, 0.5, 1.45, WALL, r1=0.46)
    s.cylinder(0.95, 0.95, 0.6, 1.45, 2.1, THATCH, r1=0.0)
    s.box(1.2, 1.36, 0.04, 1.46, 1.46, 0.5, DARK)
    s.cylinder(1.68, 1.0, 0.13, 0.04, 0.32, (214, 190, 140))
    s.cylinder(1.66, 1.35, 0.12, 0.04, 0.28, (214, 190, 140))
    _banner(s, 1.84, 0.7, 1.1)
    return s


def mining_camp(stage=3):
    s = _small()
    if stage == 0:
        return _site(s, 2, stage, 0.7)
    if stage < 3:
        # Caseta en obra: muros de piedra con hueco (bajos en la media obra, completos en la avanzada)
        x0, y0, x1, y1, h = 0.25, 0.22, 1.2, 1.05, (0.72 if stage == 2 else 0.3)
        for a in ((x0, y0, x1, y0 + 0.12), (x0, y1 - 0.12, x1, y1), (x0, y0, x0 + 0.12, y1), (x1 - 0.12, y0, x1, y1)):
            s.box(a[0], a[1], 0.04, a[2], a[3], h, STONE)
        for x, y, r, hh in ((1.5, 0.5, 0.2, 0.34), (1.68, 0.8, 0.16, 0.26), (0.6, 1.45, 0.18, 0.28)):
            s.cylinder(x, y, r, 0.04, hh, ROCK, r1=r * 0.5, sides=6)
        if stage == 1:
            return s
        _rafters(s, x0, y0, x1, y1, h, 0.48, n=4)
        s.box(1.3, 1.25, 0.14, 1.75, 1.6, 0.36, TIMBER)
        return s
    s.box(0.25, 0.22, 0.04, 1.2, 1.05, 0.72, STONE)
    s.gable(0.25, 0.22, 1.2, 1.05, 0.72, 0.48, SHINGLE, TIMBER, 0.1)
    s.box(1.2, 0.5, 0.04, 1.23, 0.8, 0.52, DARK)
    for x, y, r, h in ((0.5, 1.5, 0.2, 0.32), (0.8, 1.62, 0.17, 0.24), (0.62, 1.3, 0.15, 0.2)):
        s.cylinder(x, y, r, 0.04, h, GOLD, r1=r * 0.45, sides=6)
    for x, y, r, h in ((1.5, 0.4, 0.2, 0.32), (1.7, 0.62, 0.17, 0.24), (1.48, 0.65, 0.15, 0.2)):
        s.cylinder(x, y, r, 0.04, h, ROCK, r1=r * 0.5, sides=6)
    s.box(1.3, 0.9, 0.14, 1.75, 1.2, 0.4, TIMBER, top=ROCK)
    for x in (1.4, 1.65):
        s.cylinder(x, 1.22, 0.07, 0.04, 0.2, DARK)
    s.box(1.0, 1.3, 0.14, 1.45, 1.6, 0.4, TIMBER, top=GOLD)
    for x in (1.1, 1.35):
        s.cylinder(x, 1.62, 0.07, 0.04, 0.2, DARK)
    _banner(s, 1.84, 1.15, 1.15)
    return s


def town_center(stage=3):
    s = _large()
    if stage == 0:
        return _site(s, 3, stage, 0.95)
    if stage < 3:
        # Planta ancha propia: muros bajos con huecos y arranque de torre; la avanzada casi cierra la planta
        h = 0.8 if stage == 2 else 0.38
        s.box(0.25, 0.25, 0.04, 2.75, 2.75, 0.22, STONE, top=EARTH)
        gap = 2.2 if stage == 2 else 1.9      # hueco de la puerta en el muro delantero
        for a in ((0.4, 0.4, 2.6, 0.55), (0.4, 0.4, 0.55, 2.6), (2.45, 0.4, 2.6, 2.6),
                  (0.4, 2.45, 1.85, 2.6), (gap + 0.4, 2.45, 2.6, 2.6)):
            s.box(a[0], a[1], 0.22, a[2], a[3], h, WALL if stage == 2 else STONE)
        s.box(1.0, 1.0, 0.22, 1.8, 1.8, 0.8 if stage == 1 else 1.5, STONE)     # arranque de la torre
        _posts(s, 0.4, 0.4, 2.6, 2.6, h + 0.3, n=4)
        if stage == 2:
            for y in (0.45, 2.55):
                s.box(0.4, y - 0.04, h + 0.25, 2.6, y + 0.04, h + 0.33, TIMBER)
        s.log(2.05, 2.7, 2.45, 2.7, 0.1, 0.07, LOG)
        return s
    s.box(0.25, 0.25, 0.04, 2.75, 2.75, 0.22, STONE)
    s.box(0.4, 0.4, 0.22, 2.6, 2.6, 1.0, WALL)
    s.gable(0.4, 0.4, 2.6, 1.5, 1.0, 0.7, TILE, WALL, 0.12)
    s.gable(0.4, 1.5, 1.5, 2.6, 1.0, 0.7, TILE, WALL, 0.12, axis="y")
    s.box(1.5, 1.5, 0.22, 2.64, 2.64, 1.02, STONE)
    s.box(1.0, 1.0, 1.0, 1.8, 1.8, 2.1, STONE)
    s.pyramid(1.0, 1.0, 1.8, 1.8, 2.1, 0.75, TILE)
    s.box(1.85, 2.64, 0.22, 2.3, 2.67, 0.82, DARK)
    for x in (0.62, 1.3):
        s.poly([(x, 2.66, 0.95), (x + 0.24, 2.66, 0.95), (x + 0.24, 2.66, 0.45), (x, 2.66, 0.45)], TEAM, shade=False)
    for y in (0.75, 1.75):
        s.poly([(2.66, y, 0.95), (2.66, y + 0.24, 0.95), (2.66, y + 0.24, 0.45), (2.66, y, 0.45)], TEAM, shade=False)
    return s


GUIDES = {"house": house, "lumber_camp": lumber_camp, "mill": mill, "mining_camp": mining_camp,
          "town_center": town_center}
