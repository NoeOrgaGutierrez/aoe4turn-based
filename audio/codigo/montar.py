#!/usr/bin/env python3
"""Monta los efectos de sonido del juego (`assets/audio/<nombre>_<n>.ogg`) a partir de grabaciones con licencia CC0.

Uso: python3 audio/codigo/montar.py CARPETA [nombre...]
`CARPETA` es un clon de https://github.com/Robj1925/free-sfx-library (fuentes y autores en CREDITS.md). Necesita ffmpeg y numpy.

Cada sonido tiene una o más variantes (el juego elige una al azar). Una variante es una mezcla de capas separadas por « + »:
`paquete/archivo @segundo *volumen ~velocidad <duración` (todo menos el archivo es opcional). `~0.8` suena más grave y lento.
"""
import os
import subprocess
import sys

import numpy as np

RITMO = 44100
SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
BASE = "sounds/lavender-cc0-sounds/"
PAQUETES = {
    "imp": BASE + "kenney_impactsounds/Audio/",
    "rpg": BASE + "kenney_rpgaudio/Audio/",
    "ui": BASE + "kenney_interfacesounds/Audio/",
    "piz": BASE + "kenney_musicjingles/Audio/Pizzicato jingles/",
    "cien": BASE + "100-CC0-SFX/",
    "mad": BASE + "100-CC0-wood-metal-SFX/",
    "och": BASE + "80-CC0-RPG-SFX/",
    "voz": BASE + "80-CC0-creature-SFX/",
    "rot": BASE + "75-cc0-breaking-falling-hit-sfx/bfh1_",
    "bang": BASE + "25-CC0-bang-sfx/",
    "aire": BASE + "Micro Pack - Organic Wooshes/",
    "chelo": BASE + "bb - Novice Cello (Nov 2021)/",
    "motor": BASE + "MMRetroArcadeSoundsPack1_0_5/Vehicles/ogg/",
    "kit": "sounds/soundkit/sfx/",
}
GALOPE = "rpg/footstep0{a}.ogg @0 ~0.8 + rpg/footstep0{b}.ogg @0.11 *0.8 ~0.85 + rpg/footstep0{c}.ogg @0.2 ~0.75" \
    " + rpg/footstep0{b}.ogg @0.46 *0.9 ~0.8 + rpg/footstep0{c}.ogg @0.57 *0.75 ~0.85 + rpg/footstep0{a}.ogg @0.66 ~0.78"

RECETAS = {
    "ui_clic": ["mad/wood_hit_07.ogg ~1.6"],
    "ui_hover": ["ui/tick_001.ogg"],
    "ui_error": ["mad/wood_hit_09.ogg + mad/wood_hit_09.ogg @0.13 ~0.85"],
    "ui_abrir": ["rpg/bookFlip3.ogg + rpg/bookPlace1.ogg @0.08 *0.4"],
    "ui_cerrar": ["rpg/bookClose.ogg"],
    "orden_aldeano": ["och/item_wood_02.ogg + rpg/cloth2.ogg *0.6", "mad/wood_hit_08.ogg ~1.2 + rpg/cloth3.ogg *0.6"],
    "orden_explorador": ["rpg/clothBelt2.ogg + rpg/footstep01.ogg @0.12 *0.6 + rpg/footstep07.ogg @0.3 *0.6"],
    "orden_infanteria": ["rpg/drawKnife1.ogg *1 + rpg/dropLeather.ogg *0.35", "rpg/drawKnife2.ogg + rpg/dropLeather.ogg *0.35",
                         "och/blade_03.ogg *0.7 + rpg/dropLeather.ogg *0.5"],
    "orden_caballeria": [GALOPE.format(a=0, b=7, c=8), GALOPE.format(a=1, b=8, c=3)],
    "orden_arquero": ["rpg/creak3.ogg ~1.2 *0.7 + rpg/handleSmallLeather.ogg *0.6",
                      "rpg/creak1.ogg ~1.3 *0.7 + rpg/handleSmallLeather2.ogg *0.6"],
    "orden_maquina": ["rpg/creak2.ogg ~0.8 + mad/wood_close_01.ogg @0.55", "mad/wood_squeak_01.ogg ~0.8 *0.6 + mad/wood_close_02.ogg @0.4"],
    "orden_blindado": ["motor/Rev4.ogg ~0.7", "motor/Rev5.ogg ~0.7"],
    "trabajo_talar": ["rpg/chop.ogg", "rpg/chop.ogg ~0.9 + imp/impactPlank_medium_000.ogg *0.4",
                      "mad/wood_hit_03.ogg + imp/impactPlank_medium_002.ogg *0.5"],
    "trabajo_arbol_cae": ["mad/wood_cracking_04.ogg + mad/wood_cracking_02.ogg @0.18 + mad/wood_breaking_01.ogg @0.35 ~0.8"
                          " + mad/wood_falling_01.ogg @0.7 ~0.7 + imp/impactPunch_heavy_000.ogg @0.75 ~0.8"],
    "trabajo_picar_piedra": ["mad/hammer_01.ogg *0.55 + rot/rock_falling_04.ogg @0.03 *0.5 + imp/impactMining_000.ogg *0.6",
                             "mad/hammer_02.ogg *0.55 + rot/rock_falling_05.ogg @0.03 *0.5 + imp/impactMining_002.ogg *0.6",
                             "mad/hammer_03.ogg *0.55 + och/stones_04.ogg @0.02 *0.5 + imp/impactMining_004.ogg *0.6"],
    "trabajo_picar_oro": ["mad/hammer_04.ogg *0.6 + imp/impactMetal_light_000.ogg *0.6 + imp/impactMining_001.ogg *0.4",
                          "mad/hammer_02.ogg *0.6 + imp/impactMetal_light_003.ogg *0.6 + imp/impactMining_003.ogg *0.4"],
    "trabajo_bayas": ["rpg/cloth2.ogg + rpg/handleSmallLeather2.ogg @0.1", "rpg/bookFlip2.ogg ~0.8 *0.6 + rpg/cloth4.ogg"],
    "trabajo_cultivar": ["imp/footstep_grass_001.ogg ~0.8 + rot/rock_falling_08.ogg @0.05 *0.25 ~0.8",
                         "imp/footstep_grass_002.ogg ~0.8 + och/stones_04.ogg @0.06 *0.2 ~0.7"],
    "trabajo_construir": ["mad/wood_hammer_01.ogg", "mad/wood_hammer_02.ogg", "mad/wood_hit_08.ogg + mad/hammer_04.ogg *0.25"],
    "trabajo_depositar": ["och/item_wood_01.ogg", "och/item_wood_03.ogg", "rpg/dropLeather.ogg + rpg/bookPlace1.ogg @0.1 *0.7"],
    "combate_espada": ["och/blade_01.ogg *0.6 + rot/metal_hit_02.ogg @0.07", "och/blade_03.ogg *0.6 + rot/metal_hit_03.ogg @0.06",
                       "rpg/knifeSlice2.ogg *0.7 + rot/metal_hit_04.ogg @0.03", "och/blade_02.ogg *0.6 + rot/metal_hit_06.ogg @0.1"],
    "combate_garrote": ["aire/Swish 1.wav *0.6 + imp/impactPunch_heavy_001.ogg @0.06 + mad/wood_hit_05.ogg @0.06 *0.6",
                        "aire/Swish 4.wav *0.6 + imp/impactPunch_heavy_003.ogg @0.06 + mad/wood_hit_08.ogg @0.06 *0.6"],
    "combate_lanza": ["aire/Slash.wav *0.7 + rpg/knifeSlice.ogg @0 *0.5 + imp/impactPunch_medium_001.ogg @0.08",
                      "aire/Swish 6.wav *0.7 + rpg/knifeSlice2.ogg @0.05 *0.4 + imp/impactPunch_medium_003.ogg @0.08"],
    "combate_flecha": ["mad/wood_hit_02.ogg *0.35 ~0.8 + chelo/D3 - Pluck 2.wav *0.6 ~2 <0.16 + aire/Classic Swish 2.wav @0.03 *0.9 ~1.3",
                       "mad/wood_hit_01.ogg *0.35 ~0.8 + chelo/A3 - Pluck 1.wav *0.6 ~1.5 <0.16 + aire/Swish 5.wav @0.03 *0.9 ~1.3"],
    "combate_flecha_impacto": ["mad/wood_hit_04.ogg + imp/impactPunch_medium_000.ogg *0.6",
                               "mad/wood_hit_06.ogg + imp/impactPunch_medium_002.ogg *0.6"],
    "combate_honda": ["aire/Whistle 2.wav + aire/Swish 2.wav @0.16", "aire/Whistle 3.wav + aire/Classic Swish 1.wav @0.15"],
    "combate_mosquete": ["bang/bang_06.ogg", "bang/bang_02.ogg + bang/shot_01.ogg *0.6"],
    "combate_fusil": ["bang/shot_01.ogg + bang/bang_05.ogg *0.4", "bang/shot_02.ogg + bang/bang_05.ogg *0.4"],
    "combate_canon": ["bang/cannon_02.ogg ~0.85", "bang/cannon_01.ogg ~0.8"],
    "combate_tanque_motor": ["motor/Engine2Loop.ogg ~0.7"],
    "combate_tanque_disparo": ["bang/cannon_04.ogg ~0.75 + rot/metal_hit_05.ogg *0.3"],
    "combate_caza_motor": ["motor/HelicopterLoop2.ogg ~0.8"],
    "combate_caza_rafaga": ["bang/shot_01.ogg + bang/shot_03.ogg @0.075 + bang/shot_01.ogg @0.15 + bang/shot_03.ogg @0.225"
                            " + bang/shot_01.ogg @0.3 + bang/shot_03.ogg @0.375"],
    "combate_muerte": ["voz/hurt_03.ogg *0.8 + imp/impactSoft_heavy_001.ogg @0.35", "voz/hurt_05.ogg *0.8 + imp/impactSoft_heavy_002.ogg @0.35",
                       "voz/hurt_04.ogg *0.8 + imp/impactSoft_heavy_003.ogg @0.32"],
    "combate_edificio_cae": ["rot/wood_breaking_03.ogg ~0.7 + rot/rock_breaking_01.ogg @0.15 ~0.7 + rot/rock_falling_01.ogg @0.45 ~0.7"
                             " + mad/wood_falling_05.ogg @0.7 ~0.75 + rot/rock_falling_03.ogg @1.0 ~0.7 + bang/bang_10.ogg @0.2 *0.7 ~0.6"],
    "aviso_unidad_lista": ["piz/jingles_PIZZI04.ogg"],
    "aviso_edificio_listo": ["mad/wood_hammer_01.ogg *0.7 + mad/wood_hammer_02.ogg @0.16 *0.7 + imp/impactBell_heavy_000.ogg @0.34 ~1.5"],
    "aviso_ataque": ["imp/impactBell_heavy_001.ogg + imp/impactBell_heavy_001.ogg @0.28 + imp/impactBell_heavy_001.ogg @0.56"],
    "aviso_epoca": ["kit/brass-fanfare-stinger.wav"],
    "aviso_victoria": ["kit/success-fanfare.wav"],
    "aviso_derrota": ["chelo/D3 - Sforzando 1.wav <0.9 + chelo/C2 - Sforzando 1.wav @0.75 <3 + imp/impactBell_heavy_001.ogg @0.75 *0.5 ~0.6"],
    "paso_suelo": ["rpg/footstep00.ogg", "rpg/footstep01.ogg", "rpg/footstep07.ogg", "rpg/footstep08.ogg"],
    "paso_caballo": ["rpg/footstep03.ogg ~0.75", "rpg/footstep08.ogg ~0.75"],
}
# Sonoridad a la que se igualan todos (dB).
NIVEL = -17.0
# Sonidos en el paquete de fanfarrias con mucho silencio o reverberación al final: se cortan con caída suave.
TOPE = {"aviso_epoca": 3.2, "aviso_victoria": 3.4, "aviso_derrota": 3.6, "orden_blindado": 1.1, "combate_tanque_motor": 0.9}


def leer(ruta: str, velocidad: float) -> np.ndarray:
    """Mono a `RITMO`, sin silencio delante; `velocidad` cambia a la vez el tono y la duración."""
    crudo = subprocess.run(["ffmpeg", "-v", "error", "-i", ruta, "-ac", "1", "-ar", str(RITMO), "-f", "f32le", "-"],
                           capture_output=True, check=True).stdout
    x = np.frombuffer(crudo, np.float32).astype(np.float64)
    fuerte = np.nonzero(np.abs(x) > np.abs(x).max() * 0.02)[0]
    x = x[max(int(fuerte[0]) - 60, 0):]
    if velocidad != 1.0:
        x = np.interp(np.arange(0, len(x) - 1, velocidad), np.arange(len(x)), x)
    return x / np.abs(x).max()


def capa(raiz: str, texto: str) -> tuple[float, np.ndarray]:
    marcas = {"@": 0.0, "*": 1.0, "~": 1.0, "<": 0.0}
    trozos = texto.strip().split(" ")
    while trozos[-1][0] in marcas:
        marca = trozos.pop()
        marcas[marca[0]] = float(marca[1:])
    paquete, archivo = " ".join(trozos).split("/", 1)
    x = leer(os.path.join(raiz, PAQUETES[paquete] + archivo), marcas["~"]) * marcas["*"]
    if marcas["<"] > 0.0:
        x = caida(x, marcas["<"], 0.4)
    return marcas["@"], x


def caida(x: np.ndarray, dura: float, parte: float) -> np.ndarray:
    n = min(int(dura * RITMO), len(x))
    x = x[:n].copy()
    m = int(n * parte)
    x[n - m:] *= np.linspace(1.0, 0.0, m) ** 2
    return x


def montar(raiz: str, nombre: str, receta: str) -> np.ndarray:
    capas = [capa(raiz, t) for t in receta.split(" + ")]
    y = np.zeros(max(int(t * RITMO) + len(x) for t, x in capas))
    for t, x in capas:
        y[int(t * RITMO):int(t * RITMO) + len(x)] += x
    if nombre in TOPE:
        y = caida(y, TOPE[nombre], 0.35)
    # Fuera la cola inaudible y un final sin chasquido.
    fuerte = np.nonzero(np.abs(y) > np.abs(y).max() * 0.004)[0]
    y = y[:int(fuerte[-1]) + 200]
    m = min(len(y) // 4, 900)
    y[-m:] *= np.linspace(1.0, 0.0, m)
    return nivelar(y)


def nivelar(y: np.ndarray) -> np.ndarray:
    """Deja todos los sonidos igual de fuertes al oído (`NIVEL`, curva A, en su décima de segundo más fuerte), recortando con
    suavidad los picos que pasen. El volumen de cada uno lo pone después `Sonidos.DATOS`."""
    y = y / np.abs(y).max()
    ganancia = min(10 ** ((NIVEL - sonoridad(y)) / 20), 1.8)
    y = y * ganancia
    return np.where(np.abs(y) > 0.6, np.sign(y) * (0.6 + 0.3 * np.tanh((np.abs(y) - 0.6) / 0.3)), y)


def sonoridad(y: np.ndarray) -> float:
    f2 = np.fft.rfftfreq(len(y), 1 / RITMO) ** 2
    curva = 1.26 * 12194**2 * f2**2 / ((f2 + 20.6**2) * np.sqrt((f2 + 107.7**2) * (f2 + 737.9**2)) * (f2 + 12194**2))
    oido = np.pad(np.fft.irfft(np.fft.rfft(y) * curva, len(y)), (0, RITMO // 10)) ** 2
    suma = np.cumsum(oido)
    return 10 * np.log10((suma[RITMO // 10:] - suma[:-(RITMO // 10)]).max() / (RITMO // 10))


def main() -> None:
    raiz = sys.argv[1]
    os.makedirs(SALIDA, exist_ok=True)
    for nombre in sys.argv[2:] or RECETAS:
        for i, receta in enumerate(RECETAS[nombre]):
            y = montar(raiz, nombre, receta)
            destino = os.path.join(SALIDA, "%s_%d.ogg" % (nombre, i + 1))
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RITMO), "-ac", "1", "-i", "-", "-c:a", "libvorbis",
                            "-q:a", "4", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", destino],
                           input=y.astype(np.float32).tobytes(), check=True)


if __name__ == "__main__":
    main()
