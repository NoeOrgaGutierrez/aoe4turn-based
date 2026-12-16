extends RefCounted
## Hojarasca (`terrain/leaf_0..1`): suelo del bosque de 64×32. Hierba oscura con moteado periódico (enlaza sin costura) y hojas
## caídas ocres y rojizas; la variante 1 añade una ramita. Luz arriba a la izquierda.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/leaf_0": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/leaf_1": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const SUELO: Array[Color] = [Color8(52, 84, 46), Color8(62, 98, 50), Color8(72, 110, 54), Color8(84, 124, 58), Color8(98, 138, 64)]
const HOJA: Array[Color] = [Color8(150, 96, 40), Color8(184, 128, 50), Color8(168, 70, 44)]
const RAMA := Color8(92, 66, 44)


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, _i: int) -> Losa:
	var v: int = int(clave.trim_prefix("terrain/leaf_"))
	var l := Losa.new()
	var suave: Callable = Texturas.ruido_periodico(4, 91)
	var parche: Callable = Texturas.ruido_periodico(8, 93 + v)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var n: float = 0.5 + (suave.call(g.x, g.y) - 0.5) * 0.55 + (parche.call(g.x, g.y) - 0.5) * 0.24 \
				+ (Texturas.azar(x / 2, y, 95) - 0.5) * 0.26
			l.poner(x, y, SUELO[Losa.tono(n, 5)])
	for p: Vector2i in Losa.puntos(96 + v, 7, 0.14, 8.0):
		var c: Color = HOJA[int(Texturas.azar(p.x, p.y, 97) * 3.0)]
		l.poner(p.x, p.y, c)
		l.poner(p.x + 1, p.y, c)
		l.poner(p.x + 1, p.y + 1, HOJA[0])
	if v == 1:
		for p: Vector2i in Losa.puntos(99, 2, 0.2, 18.0):
			for k in 4:
				l.poner(p.x + k, p.y - k / 2, RAMA)
	return l
