extends RefCounted
## Hierba (`terrain/grass_0..2`): tres losas de 64×32 que se mezclan por el mapa sin que se note el patrón. Las tres comparten
## un moteado suave y periódico (enlazan sin costura entre sí y consigo mismas) y cada una añade lo suyo en el interior:
## matas de hierba alta, un par de piedrecitas o florecillas. Luz arriba a la izquierda: las matas son claras por arriba.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/grass_0": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/grass_1": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/grass_2": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
## Matas por variante.
const MATAS := [6, 8, 5]
const FLOR := Color8(246, 236, 200)
const CENTRO := Color8(236, 188, 52)
const PIEDRA := [Color8(86, 84, 78), Color8(150, 146, 134), Color8(188, 184, 170)]


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, _i: int) -> Losa:
	var v: int = int(clave.trim_prefix("terrain/grass_"))
	var l := Losa.new()
	var suave: Callable = Texturas.ruido_periodico(4, 11) # el mismo en las tres: así enlazan entre sí
	var parche: Callable = Texturas.ruido_periodico(8, 5 + v)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var grano: float = Texturas.azar(x / 2, y, 3 + v)
			var n: float = 0.52 + (suave.call(g.x, g.y) - 0.5) * 0.36 + (parche.call(g.x, g.y) - 0.5) * 0.14 + (grano - 0.5) * 0.22
			l.poner(x, y, Losa.HIERBA[Losa.tono(n, 5)])
	for p: Vector2i in Losa.puntos(40 + v, MATAS[v], 0.14, 9.0):
		_mata(l, p, v)
	if v == 1:
		for p: Vector2i in Losa.puntos(77, 2, 0.2, 14.0):
			_piedra(l, p)
	if v == 2:
		for p: Vector2i in Losa.puntos(91, 4, 0.2, 10.0):
			l.poner(p.x, p.y, FLOR)
			l.poner(p.x, p.y + 1, CENTRO)
	return l


## Mata de hierba alta: tres briznas, la del medio más alta; sombra abajo y punta clara.
func _mata(l: Losa, p: Vector2i, v: int) -> void:
	var alto: int = 3 + (p.x + p.y + v) % 2
	for dx in [-1, 0, 1]:
		var a: int = alto - (1 if dx != 0 else 0)
		l.poner(p.x + dx, p.y, Losa.HIERBA[0])
		for k in range(1, a):
			l.poner(p.x + dx, p.y - k, Losa.HIERBA[2 if k < a - 1 else 4])
		l.poner(p.x + dx, p.y - a + 1, Losa.HIERBA[4])
	l.poner(p.x, p.y + 1, Losa.HIERBA[0])


func _piedra(l: Losa, p: Vector2i) -> void:
	l.poner(p.x, p.y, PIEDRA[1])
	l.poner(p.x + 1, p.y, PIEDRA[1])
	l.poner(p.x, p.y - 1, PIEDRA[2])
	l.poner(p.x, p.y + 1, PIEDRA[0])
	l.poner(p.x + 1, p.y + 1, PIEDRA[0])
