extends RefCounted
## Agua (`terrain/water`): 16 losas de 64×32, una por cada combinación de vecinas de tierra (el fotograma es la máscara de
## orilla de `ArtVariation.shore_mask`: bit 1 = tierra al sureste, 2 = suroeste, 4 = noroeste, 8 = noreste).
## El agua de fondo es la misma en todas y periódica, así que enlaza sin costura entre losas; la orilla (hierba, arena,
## espuma y aguas someras) sigue una línea ondulada que continúa igual en la losa de al lado. Las olitas claras quedan
## siempre en el interior.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/water": {"fotogramas": 16, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const AGUA: Array[Color] = [Color8(34, 86, 138), Color8(40, 98, 150), Color8(48, 112, 162), Color8(62, 130, 176),
	Color8(88, 158, 194), Color8(150, 202, 224)]
const ARENA: Array[Color] = [Color8(176, 152, 100), Color8(198, 176, 120), Color8(216, 198, 144)]
const ESPUMA := Color8(214, 236, 226)
## Dónde acaba cada franja, medido desde el borde con tierra (0..1 de la losa).
const HIERBA_HASTA := 0.10
const ARENA_HASTA := 0.20
const ESPUMA_HASTA := 0.26
const SOMERA_HASTA := 0.44


func hojas() -> Dictionary:
	return HOJAS


func fotograma(_clave: String, _d: int, mascara: int) -> Losa:
	var l := Losa.new()
	var suave: Callable = Texturas.ruido_periodico(4, 31)
	var fino: Callable = Texturas.ruido_periodico(8, 37)
	var hierba: Callable = Texturas.ruido_periodico(4, 11) # el de la hierba: la orilla enlaza con la losa de tierra de al lado
	var orilla: Callable = Texturas.ruido_linea(6, 43)
	var espuma: Callable = Texturas.ruido_periodico(8, 47)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var d: float = _distancia(g, mascara, orilla)
			if d < HIERBA_HASTA:
				var n: float = 0.52 + (hierba.call(g.x, g.y) - 0.5) * 0.36 + (Texturas.azar(x / 2, y, 3) - 0.5) * 0.22
				l.poner(x, y, Losa.HIERBA[Losa.tono(n, 5)])
			elif d < ARENA_HASTA:
				# Más clara hacia la hierba, y la franja de abajo (la que recibe la luz) con su grano.
				var n: float = 0.55 + (Texturas.azar(x, y, 9) - 0.5) * 0.7 - (d - HIERBA_HASTA) * 2.0
				l.poner(x, y, ARENA[Losa.tono(n, 3)])
			elif d < ESPUMA_HASTA and espuma.call(g.x, g.y) + (Texturas.azar(x, y, 5) - 0.5) * 0.3 > 0.42:
				l.poner(x, y, ESPUMA)
			else:
				l.poner(x, y, AGUA[_agua(g, d, suave, fino, x, y)])
	# Olitas: una raya clara con su sombra debajo, solo donde el agua es profunda y lejos de los bordes.
	for p: Vector2i in Losa.puntos(71, 4, 0.24, 16.0):
		var g := Losa.coords(p.x, p.y)
		if _distancia(g, mascara, orilla) > SOMERA_HASTA + 0.1:
			for k in 2:
				l.poner(p.x + k, p.y, AGUA[3])
	return l


## Tono del agua: las aguas someras (cerca de la orilla) son más claras.
func _agua(g: Vector2, d: float, suave: Callable, fino: Callable, x: int, y: int) -> int:
	var n: float = 0.45 + (suave.call(g.x, g.y) - 0.5) * 0.5 + (fino.call(g.x, g.y) - 0.5) * 0.2 \
		+ (Texturas.azar(x / 2, y, 7) - 0.5) * 0.14
	var tono: int = Losa.tono(n, 3)
	if d < SOMERA_HASTA:
		tono += 2 if d < ESPUMA_HASTA + 0.08 else 1
	return tono


## Distancia a la tierra más cercana (1 si no hay), con la orilla ondulada.
func _distancia(g: Vector2, mascara: int, orilla: Callable) -> float:
	var r := 1.0
	if mascara & 1:
		r = minf(r, 1.0 - g.x + _ola(orilla, g.y))
	if mascara & 2:
		r = minf(r, 1.0 - g.y + _ola(orilla, g.x))
	if mascara & 4:
		r = minf(r, g.x + _ola(orilla, g.y + 0.31))
	if mascara & 8:
		r = minf(r, g.y + _ola(orilla, g.x + 0.31))
	return r


static func _ola(orilla: Callable, t: float) -> float:
	return (float(orilla.call(t)) - 0.5) * 0.09
