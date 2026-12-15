extends RefCounted
## Tierra (`terrain/dirt`): suelo pisado de 64×32, marrón con moteado periódico (enlaza con la losa de al lado), terrones
## claros con su sombra, piedrecitas y alguna brizna seca. Luz arriba a la izquierda.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/dirt": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const TIERRA: Array[Color] = [Color8(112, 82, 50), Color8(126, 93, 57), Color8(140, 104, 64), Color8(154, 116, 72),
	Color8(168, 130, 84)]
const PIEDRA: Array[Color] = [Color8(84, 70, 58), Color8(144, 128, 108), Color8(184, 168, 144)]
const SECA := Color8(176, 152, 88)


func hojas() -> Dictionary:
	return HOJAS


func fotograma(_clave: String, _d: int, _i: int) -> Losa:
	var l := Losa.new()
	var suave: Callable = Texturas.ruido_periodico(4, 23)
	var parche: Callable = Texturas.ruido_periodico(8, 29)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var n: float = 0.5 + (suave.call(g.x, g.y) - 0.5) * 0.55 + (parche.call(g.x, g.y) - 0.5) * 0.22 \
				+ (Texturas.azar(x / 2, y, 17) - 0.5) * 0.26
			l.poner(x, y, TIERRA[Losa.tono(n, 5)])
	for p: Vector2i in Losa.puntos(61, 6, 0.14, 8.0):
		_terron(l, p)
	for p: Vector2i in Losa.puntos(62, 4, 0.14, 10.0):
		_piedra(l, p)
	for p: Vector2i in Losa.puntos(63, 3, 0.18, 12.0):
		l.poner(p.x, p.y, SECA)
		l.poner(p.x + 1, p.y - 1, SECA)
		l.poner(p.x + 2, p.y - 1, SECA)
	return l


## Terrón: dos píxeles claros arriba, uno de sombra abajo a la derecha.
func _terron(l: Losa, p: Vector2i) -> void:
	l.poner(p.x, p.y, TIERRA[4])
	l.poner(p.x + 1, p.y, TIERRA[3])
	l.poner(p.x + 1, p.y + 1, TIERRA[0])
	l.poner(p.x + 2, p.y + 1, TIERRA[0])


func _piedra(l: Losa, p: Vector2i) -> void:
	l.poner(p.x, p.y, PIEDRA[1])
	l.poner(p.x + 1, p.y, PIEDRA[1])
	l.poner(p.x, p.y - 1, PIEDRA[2])
	l.poner(p.x + 1, p.y + 1, PIEDRA[0])
	l.poner(p.x, p.y + 1, PIEDRA[0])
