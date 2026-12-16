extends RefCounted
## Arena (`terrain/sand_0..1`): suelo del desierto de 64×32. Beige con ondulaciones suaves y periódicas (enlaza sin costura
## con la losa de al lado). La variante 0 lleva rizos de duna; la 1, rocas y grietas. Luz arriba a la izquierda.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/sand_0": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/sand_1": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const ARENA: Array[Color] = [Color8(190, 158, 98), Color8(204, 172, 108), Color8(218, 188, 122), Color8(230, 202, 138),
	Color8(240, 216, 158)]
const ROCA: Array[Color] = [Color8(96, 78, 62), Color8(142, 118, 92), Color8(176, 150, 118)]


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, _i: int) -> Losa:
	var v: int = int(clave.trim_prefix("terrain/sand_"))
	var l := Losa.new()
	var suave: Callable = Texturas.ruido_periodico(4, 71)
	var duna: Callable = Texturas.ruido_periodico(8, 73 + v)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var n: float = 0.5 + (suave.call(g.x, g.y) - 0.5) * 0.5 + (duna.call(g.x, g.y) - 0.5) * 0.3 \
				+ (Texturas.azar(x / 2, y, 75) - 0.5) * 0.22
			l.poner(x, y, ARENA[Losa.tono(n, 5)])
	if v == 0:
		# Rizos de duna: una raya clara con su sombra debajo.
		for p: Vector2i in Losa.puntos(76, 5, 0.16, 12.0):
			for k in 4:
				l.poner(p.x + k, p.y, ARENA[4])
				l.poner(p.x + k + 1, p.y + 1, ARENA[0])
	else:
		for p: Vector2i in Losa.puntos(77, 3, 0.2, 14.0):
			_roca(l, p)
		for p: Vector2i in Losa.puntos(78, 3, 0.18, 12.0):
			l.poner(p.x, p.y, ARENA[0])
			l.poner(p.x + 1, p.y + 1, ARENA[0])
			l.poner(p.x + 2, p.y + 1, ARENA[0])
	return l


func _roca(l: Losa, p: Vector2i) -> void:
	l.poner(p.x, p.y, ROCA[2])
	l.poner(p.x + 1, p.y, ROCA[2])
	l.poner(p.x + 2, p.y, ROCA[1])
	l.poner(p.x, p.y + 1, ROCA[1])
	l.poner(p.x + 1, p.y + 1, ROCA[1])
	l.poner(p.x + 2, p.y + 1, ROCA[0])
	l.poner(p.x + 1, p.y + 2, ROCA[0])
	l.poner(p.x + 2, p.y + 2, ROCA[0])
