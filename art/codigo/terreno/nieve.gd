extends RefCounted
## Nieve (`terrain/snow_0..1`): suelo nevado de 64×32. Blanco azulado con ventisqueros suaves (bandas y parches periódicos:
## enlazan sin costura con la losa de al lado), sombras azules y chispas de escarcha. Por dentro:
## 0 = montoncitos de nieve, destellos y huellas de animal; 1 = placas de hielo con grietas y piedras con capa de nieve.
## Luz arriba a la izquierda.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Suelo := preload("res://art/codigo/lib/suelo.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/snow_0": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/snow_1": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const NIEVE: Array[Color] = [Color8(170, 190, 214), Color8(190, 208, 228), Color8(208, 222, 238), Color8(226, 236, 246),
	Color8(244, 248, 252)]
const HIELO: Array[Color] = [Color8(96, 150, 196), Color8(128, 182, 216), Color8(170, 214, 236), Color8(214, 238, 248)]
const PIEDRA := {"o": Color8(88, 96, 114), "s": Color8(122, 132, 150), "m": Color8(164, 174, 188), "w": Color8(244, 248, 252),
	"n": Color8(208, 222, 238)}

static var _suave: Callable = Texturas.ruido_periodico(4, 81)
static var _medio: Callable = Texturas.ruido_periodico(8, 83)
static var _viento: Callable = Texturas.ruido_periodico(3, 89)


func hojas() -> Dictionary:
	return HOJAS


## Nivel (0..1) de la nieve lisa: ventisqueros, parches y grano.
static func nivel(g: Vector2, x: int, y: int) -> float:
	var duna: float = sin(TAU * 2.0 * (g.x + g.y + (float(_viento.call(g.x, g.y)) - 0.5) * 0.5))
	return 0.62 + (float(_suave.call(g.x, g.y)) - 0.5) * 0.46 + (float(_medio.call(g.x, g.y)) - 0.5) * 0.16 \
		+ (Texturas.azar(x / 2, y, 85) - 0.5) * 0.14 + duna * 0.06


static func tono(n: float, x: int, y: int) -> int:
	var t: int = Suelo.tono(n, 5, x, y, 0.7)
	var r: float = Texturas.azar(x, y, 12)
	if r < 0.025:
		return mini(t + 2, 4)
	if r > 0.97:
		return maxi(t - 1, 0)
	return t


## Color de la nieve lisa: lo que comparten las dos variantes y los bordes con otros terrenos.
static func suelo(g: Vector2, x: int, y: int) -> Color:
	return NIEVE[tono(nivel(g, x, y), x, y)]


func fotograma(clave: String, _d: int, _i: int) -> Losa:
	var v: int = int(clave.trim_prefix("terrain/snow_"))
	var l := Losa.new()
	var propio: Callable = Texturas.ruido_periodico(6, 91 + v * 5)
	var hielo: Callable = Texturas.ruido_periodico(4, 97)
	var placa: Dictionary = {}
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var w: float = Suelo.ventana(g)
			var n: float = nivel(g, x, y) + (float(propio.call(g.x, g.y)) - 0.5) * 0.26 * w
			l.poner(x, y, NIEVE[tono(n, x, y)])
			if v == 1 and w > 0.8 and float(hielo.call(g.x + 0.37, g.y + 0.11)) < 0.30 + (Texturas.azar(x, y, 99) - 0.5) * 0.06:
				placa[Vector2i(x, y)] = n
	for p: Vector2i in placa:
		# Hielo: tonos azules con tramado; el borde de arriba y de la izquierda, claro; el de abajo, en sombra.
		var n: float = float(placa[p]) - 0.25
		var t: int = Suelo.tono(n + 0.4, 4, p.x, p.y, 0.9)
		if not placa.has(p + Vector2i(0, -1)) or not placa.has(p + Vector2i(-1, 0)):
			t = 3
		elif not placa.has(p + Vector2i(0, 1)) or not placa.has(p + Vector2i(1, 0)):
			t = 0
		l.poner(p.x, p.y, HIELO[t])
	if v == 0:
		for p: Vector2i in Losa.puntos(86, 4, 0.16, 11.0):
			_monton(l, p)
		for p: Vector2i in Losa.puntos(88, 5, 0.14, 9.0):
			_destello(l, p)
		for p: Vector2i in Losa.puntos(46, 1, 0.26, 30.0):
			_huellas(l, p)
	else:
		Suelo.esparcir(l, 87, 2, 16.0, [".wm.", "wnsm", ".oo."], PIEDRA, 0.2)
		Suelo.esparcir(l, 89, 3, 11.0, [".w.", "wnw", ".s."], PIEDRA, 0.18)
		for p: Vector2i in Losa.puntos(101, 4, 0.18, 12.0):
			_destello(l, p)
	return l


## Montoncito: luz arriba a la izquierda y sombra azul abajo a la derecha.
func _monton(l: Losa, p: Vector2i) -> void:
	Suelo.sello(l, p, [".ww.", "wwwn", "nnnb", ".bb."], {"w": NIEVE[4], "n": NIEVE[3], "b": NIEVE[0]})


## Destello de escarcha: una cruz pequeña.
func _destello(l: Losa, p: Vector2i) -> void:
	l.poner(p.x, p.y, NIEVE[4])
	l.poner(p.x - 1, p.y, NIEVE[3])
	l.poner(p.x + 1, p.y, NIEVE[3])
	l.poner(p.x, p.y - 1, NIEVE[3])
	l.poner(p.x, p.y + 1, NIEVE[3])


## Huellas de un animal: pares de puntos hundidos, con el borde de abajo en sombra.
func _huellas(l: Losa, p: Vector2i) -> void:
	for q: Vector2i in [Vector2i(0, 0), Vector2i(7, 1), Vector2i(14, 2)]:
		l.poner(p.x + q.x, p.y + q.y, NIEVE[0])
		l.poner(p.x + q.x + 2, p.y + q.y, NIEVE[0])
		l.poner(p.x + q.x + 1, p.y + q.y + 1, NIEVE[1])
