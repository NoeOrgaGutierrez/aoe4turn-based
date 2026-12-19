extends RefCounted
## Agua (`terrain/water`) y el material común de toda el agua del juego: `deep_water` (aguaprofunda.gd) y `ford` (vado.gd) usan
## `pintar()` y comparten orilla, así que sus bancos de hierba, arena y espuma coinciden entre sí.
##
## `terrain/water`: 16 losas de 64×32, una por combinación de vecinas de tierra (el fotograma es la máscara de orilla de
## `ArtVariation.shore_mask`: bit 1 = tierra al sureste, 2 = suroeste, 4 = noroeste, 8 = noreste). El agua de fondo es
## periódica y enlaza sin costura entre losas; la orilla (arena mojada, espuma y aguas someras) sigue una línea
## ondulada que continúa igual en la losa de al lado. Las olas son rayas claras onduladas con destellos.
##
## Bordes entre aguas (15 losas cada uno, fotograma = máscara - 1, bits como arriba pero marcando dónde está el agua
## más somera): `terrain/fringe_water` se dibuja sobre el agua profunda y `terrain/fringe_ford` sobre el agua y el agua
## profunda: meten por ese lado el agua más somera, con un degradado de tramado.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Suelo := preload("res://art/codigo/lib/suelo.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/water": {"fotogramas": 16, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/fringe_water": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/fringe_ford": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
## Rampas del agua, de oscuro a claro: la normal, la profunda y la del vado (turquesa, de poco fondo).
const AGUA: Array[Color] = [Color8(34, 86, 138), Color8(40, 98, 150), Color8(48, 112, 162), Color8(62, 130, 176),
	Color8(88, 158, 194), Color8(150, 202, 224)]
const PROFUNDA: Array[Color] = [Color8(16, 40, 88), Color8(20, 52, 104), Color8(26, 64, 118), Color8(36, 82, 136),
	Color8(58, 110, 164), Color8(112, 164, 204)]
const VADO: Array[Color] = [Color8(46, 126, 148), Color8(62, 146, 164), Color8(86, 168, 178), Color8(116, 190, 192),
	Color8(158, 214, 208), Color8(220, 244, 232)]
## Fondo de grava y arena que se ve a través del vado.
const FONDO: Array[Color] = [Color8(168, 152, 116), Color8(192, 176, 134), Color8(218, 204, 160)]
## Arena mojada de la orilla, de la más oscura (junto al agua) a la más seca (junto a la tierra).
const ARENA: Array[Color] = [Color8(146, 124, 84), Color8(176, 152, 100), Color8(198, 176, 120), Color8(216, 198, 144)]
const ESPUMA := Color8(214, 236, 226)
## Dónde acaba cada franja, medido desde el borde con tierra (0..1 de la losa).
const ARENA_HASTA := 0.15
const ESPUMA_HASTA := 0.26
const SOMERA_HASTA := 0.44
## Hasta dónde llega un borde entre aguas, desde el lado de la losa.
const PROFUNDIDAD := 0.40

static var _suave: Callable = Texturas.ruido_periodico(4, 31)
static var _fino: Callable = Texturas.ruido_periodico(8, 37)
static var _orilla: Callable = Texturas.ruido_linea(6, 43)
static var _espuma: Callable = Texturas.ruido_periodico(8, 47)
static var _viento: Callable = Texturas.ruido_periodico(3, 61)
static var _fondo: Callable = Texturas.ruido_periodico(5, 71)


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, indice: int) -> Losa:
	var l := Losa.new()
	match clave:
		"terrain/water":
			pintar(l, indice, {"paleta": AGUA})
		"terrain/fringe_water":
			borde(l, indice + 1, AGUA, false)
		_:
			borde(l, indice + 1, VADO, true)
	return l


## Pinta una losa de agua con orilla en `l`. Opciones: `paleta` (6 tonos), `fase` (0..3, solo si `animada`: mueve las olas y
## la espuma; tras 4 fases el ciclo se cierra), `animada`, `fondo` (se ve el fondo: vado), `ondas` (fuerza del oleaje 0..1),
## `espuma` (cuánta espuma hay en la orilla 0..1).
static func pintar(l: Losa, mascara: int, p: Dictionary) -> void:
	var pal: Array = p["paleta"]
	var tf: float = float(p.get("fase", 0)) / 4.0
	var fondo: bool = p.get("fondo", false)
	var ondas: float = p.get("ondas", 0.6)
	var espuma: float = p.get("espuma", 1.0)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var d: float = distancia(g, mascara)
			if d < ARENA_HASTA:
				# Más oscura y húmeda junto al agua, más seca hacia la tierra, con su grano.
				var n: float = 1.0 - d / ARENA_HASTA * 0.9 + (Texturas.azar(x, y, 9) - 0.5) * 0.5
				l.poner(x, y, ARENA[3 - Suelo.tono(n, 4, x, y, 0.6)])
			else:
				var lim: float = ESPUMA_HASTA + 0.035 * sin(TAU * (tf + float(_orilla.call(g.x + g.y)))) * ondas
				var f: float = float(_espuma.call(g.x, g.y)) + (Texturas.azar(x, y, 5) - 0.5) * 0.3
				if d < lim and f > 1.0 - 0.58 * espuma:
					l.poner(x, y, ESPUMA if d < lim - 0.04 else pal[5])
				else:
					l.poner(x, y, cuerpo(pal, g, x, y, d, tf, fondo, ondas))


## Color del agua en el píxel: tonos con tramado, olas onduladas (rayas claras y destellos que se mueven con `tf`) y, cerca de la
## orilla, más claro.
static func cuerpo(pal: Array, g: Vector2, x: int, y: int, d: float, tf: float, fondo: bool, ondas: float) -> Color:
	var warp: float = (float(_viento.call(g.x, g.y)) - 0.5) * 0.35
	var n: float = 0.45 + (float(_suave.call(g.x, g.y)) - 0.5) * 0.46 + (float(_fino.call(g.x, g.y)) - 0.5) * 0.18 \
		+ (Texturas.azar(x / 2, y, 7) - 0.5) * 0.12
	var w1: float = sin(TAU * (4.0 * (g.x + g.y + warp) - tf))
	var w2: float = sin(TAU * (3.0 * (g.x - g.y + warp * 1.7) - tf))
	var nivel: float = (n - 0.15) * 3.4 + w1 * 0.3 * ondas
	if d < SOMERA_HASTA:
		nivel += clampf((SOMERA_HASTA - d) / (SOMERA_HASTA - ESPUMA_HASTA), 0.0, 1.0) * 2.2
	var t: int = clampi(int(floorf(nivel + 0.5 + Suelo.umbral(x, y) * 0.8)), 0, 5)
	if fondo and float(_fondo.call(g.x, g.y)) + (Texturas.azar(x, y, 11) - 0.5) * 0.24 > 0.68 - (0.1 if d < SOMERA_HASTA else 0.0):
		return FONDO[Suelo.tono(n + w1 * 0.1, 3, x, y, 0.8)]
	if ondas > 0.0 and t < 4:
		if w1 * w2 > 0.9:
			return pal[5]
		if w1 > 0.94:
			t += 1
	return pal[t]


## Distancia (0..1) a la tierra más cercana de las marcadas en la máscara (1 si no hay), con la orilla ondulada.
static func distancia(g: Vector2, mascara: int) -> float:
	var r := 1.0
	if mascara & 1:
		r = minf(r, 1.0 - g.x + _ola(g.y))
	if mascara & 2:
		r = minf(r, 1.0 - g.y + _ola(g.x))
	if mascara & 4:
		r = minf(r, g.x + _ola(g.y + 0.31))
	if mascara & 8:
		r = minf(r, g.y + _ola(g.x + 0.31))
	return r


static func _ola(t: float) -> float:
	return (float(_orilla.call(t)) - 0.5) * 0.09


## Borde entre aguas: el agua más somera (`pal`) entra por los lados marcados con un degradado de tramado y lengüetas.
static func borde(l: Losa, mascara: int, pal: Array, fondo: bool) -> void:
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var d: float = distancia_borde(g, mascara)
			if d + Suelo.umbral(x, y) * 0.16 + (Texturas.azar(x, y, 103) - 0.5) * 0.1 < PROFUNDIDAD:
				l.poner(x, y, cuerpo(pal, g, x, y, 1.0, 0.0, fondo, 0.4))


static func distancia_borde(g: Vector2, mascara: int) -> float:
	var r := 1.0
	if mascara & 1:
		r = minf(r, 1.0 - g.x + _lengua(g.y))
	if mascara & 2:
		r = minf(r, 1.0 - g.y + _lengua(g.x))
	if mascara & 4:
		r = minf(r, g.x + _lengua(g.y + 0.31))
	if mascara & 8:
		r = minf(r, g.y + _lengua(g.x + 0.31))
	return r


static func _lengua(t: float) -> float:
	return (float(_orilla.call(t * 1.0 + 0.5)) - 0.5) * 0.2
