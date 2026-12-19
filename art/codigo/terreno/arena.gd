extends RefCounted
## Arena (`terrain/sand_0..1`): suelo del desierto de 64×32. Beige con dunas suaves (bandas onduladas periódicas: enlazan sin
## costura con la losa de al lado), granos oscuros y claros, y por dentro lo propio de cada variante:
## 0 = rizos de viento marcados y alguna huella; 1 = rocas con sombra, grietas y matas secas. Luz arriba a la izquierda.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Suelo := preload("res://art/codigo/lib/suelo.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/sand_0": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/sand_1": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const ARENA: Array[Color] = [Color8(190, 158, 98), Color8(204, 172, 108), Color8(218, 188, 122), Color8(230, 202, 138),
	Color8(240, 216, 158)]
const ROCA := {"o": Color8(86, 68, 54), "s": Color8(124, 100, 78), "m": Color8(160, 134, 104), "c": Color8(196, 170, 136)}
const SECA := {"y": Color8(182, 154, 84), "o": Color8(132, 102, 58), "k": Color8(106, 84, 52)}
const GRIETA := Color8(150, 118, 70)

static var _suave: Callable = Texturas.ruido_periodico(4, 71)
static var _medio: Callable = Texturas.ruido_periodico(8, 73)
static var _viento: Callable = Texturas.ruido_periodico(3, 79)


func hojas() -> Dictionary:
	return HOJAS


## Nivel (0..1) de la arena lisa: dunas, parches y grano.
static func nivel(g: Vector2, x: int, y: int) -> float:
	var duna: float = sin(TAU * 3.0 * (g.x + g.y + (float(_viento.call(g.x, g.y)) - 0.5) * 0.4))
	return 0.5 + (float(_suave.call(g.x, g.y)) - 0.5) * 0.42 + (float(_medio.call(g.x, g.y)) - 0.5) * 0.14 \
		+ (Texturas.azar(x / 2, y, 75) - 0.5) * 0.18 + duna * 0.07


static func tono(n: float, x: int, y: int) -> int:
	var t: int = Suelo.tono(n, 5, x, y, 0.7)
	var r: float = Texturas.azar(x, y, 9)
	if r < 0.04:
		return maxi(t - 1, 0)
	if r > 0.965:
		return mini(t + 1, 4)
	return t


## Color de la arena lisa: lo que comparten las dos variantes y los bordes con otros terrenos.
static func suelo(g: Vector2, x: int, y: int) -> Color:
	return ARENA[tono(nivel(g, x, y), x, y)]


func fotograma(clave: String, _d: int, _i: int) -> Losa:
	var v: int = int(clave.trim_prefix("terrain/sand_"))
	var l := Losa.new()
	var propio: Callable = Texturas.ruido_periodico(6, 81 + v * 5)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var w: float = Suelo.ventana(g)
			var extra: float = (float(propio.call(g.x, g.y)) - 0.5) * 0.3 * w
			if v == 0:
				# Rizos de viento: cresta clara y sombra debajo.
				var rizo: float = sin(TAU * 6.0 * (g.x + g.y + (float(_viento.call(g.y, g.x)) - 0.5) * 0.3))
				extra += rizo * 0.12 * w
			l.poner(x, y, ARENA[tono(nivel(g, x, y) + extra, x, y)])
	if v == 0:
		for p: Vector2i in Losa.puntos(76, 5, 0.16, 11.0):
			_rizo(l, p)
		for p: Vector2i in Losa.puntos(46, 1, 0.26, 30.0):
			_huellas(l, p)
	else:
		Suelo.esparcir(l, 77, 1, 16.0, [".mcc.", "mmcms", "msoos", ".oo.."], ROCA, 0.2)
		Suelo.esparcir(l, 79, 1, 14.0, ["mcm.", "msso", ".oo."], ROCA, 0.18)
		Suelo.esparcir(l, 78, 2, 11.0, ["y.y.y", ".yoy.", "..k.."], SECA, 0.16)
		Suelo.esparcir(l, 80, 2, 12.0, ["oo..", ".oo.", "..oo"], {"o": GRIETA}, 0.18)
	return l


## Rizo de duna: una raya clara con su sombra debajo.
func _rizo(l: Losa, p: Vector2i) -> void:
	for k in 5:
		l.poner(p.x + k, p.y + (1 if k > 2 else 0), ARENA[4])
		l.poner(p.x + k + 1, p.y + (2 if k > 2 else 1), ARENA[0])


## Dos huellas de pie en fila.
func _huellas(l: Losa, p: Vector2i) -> void:
	for q: Vector2i in [Vector2i(0, 0), Vector2i(6, 2)]:
		l.poner(p.x + q.x, p.y + q.y, ARENA[0])
		l.poner(p.x + q.x, p.y + q.y + 1, ARENA[0])
		l.poner(p.x + q.x + 1, p.y + q.y + 1, ARENA[1])
		l.poner(p.x + q.x + 1, p.y + q.y, ARENA[4])
