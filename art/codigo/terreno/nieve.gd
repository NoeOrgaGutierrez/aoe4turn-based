extends RefCounted
## Nieve (`terrain/snow_0..1`): suelo nevado de 64×32. Blanco azulado con moteado periódico (enlaza sin costura). La variante 0
## es nieve con montoncitos y chispas; la 1 lleva placas de hielo y piedrecitas. Luz arriba a la izquierda.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/snow_0": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/snow_1": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const NIEVE: Array[Color] = [Color8(170, 190, 214), Color8(190, 208, 228), Color8(208, 222, 238), Color8(226, 236, 246),
	Color8(244, 248, 252)]
const HIELO: Array[Color] = [Color8(112, 164, 200), Color8(142, 192, 220), Color8(190, 226, 240)]
const PIEDRA: Array[Color] = [Color8(78, 84, 96), Color8(128, 136, 148)]


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, _i: int) -> Losa:
	var v: int = int(clave.trim_prefix("terrain/snow_"))
	var l := Losa.new()
	var suave: Callable = Texturas.ruido_periodico(4, 81)
	var parche: Callable = Texturas.ruido_periodico(8, 83 + v)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var n: float = 0.6 + (suave.call(g.x, g.y) - 0.5) * 0.5 + (parche.call(g.x, g.y) - 0.5) * 0.26 \
				+ (Texturas.azar(x / 2, y, 85) - 0.5) * 0.18
			l.poner(x, y, NIEVE[Losa.tono(n, 5)])
			if v == 1 and parche.call(g.x, g.y) < 0.3 and suave.call(g.x, g.y) < 0.5:
				l.poner(x, y, HIELO[1 if (x + y) % 5 else 2])
	if v == 0:
		for p: Vector2i in Losa.puntos(86, 5, 0.14, 10.0):
			l.poner(p.x, p.y, NIEVE[4])
			l.poner(p.x + 1, p.y, NIEVE[4])
			l.poner(p.x + 1, p.y + 1, NIEVE[0])
			l.poner(p.x + 2, p.y + 1, NIEVE[0])
	else:
		for p: Vector2i in Losa.puntos(87, 3, 0.2, 14.0):
			l.poner(p.x, p.y, PIEDRA[1])
			l.poner(p.x + 1, p.y, PIEDRA[1])
			l.poner(p.x, p.y + 1, PIEDRA[0])
			l.poner(p.x + 1, p.y + 1, PIEDRA[0])
	return l
