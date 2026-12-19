extends RefCounted
## Hierba (`terrain/grass_0..2`): tres losas de 64×32 que se mezclan por el mapa sin que se note el patrón.
## Comparten un suelo de césped con parches y tramado (`suelo()`, periódico: enlaza sin costura entre sí, con la orilla del
## agua y con los bordes de otros terrenos) y cada una añade por dentro su propio relieve y sus detalles:
## 0 = matas de hierba alta y brotes; 1 = piedras con sombra y briznas sueltas; 2 = florecillas de varios colores.
## Luz arriba a la izquierda: las briznas son claras por arriba y llevan su sombra abajo a la derecha.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Suelo := preload("res://art/codigo/lib/suelo.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/grass_0": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/grass_1": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/grass_2": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const OSCURO := Color8(60, 96, 44)
const PIEDRA := {"o": Color8(58, 56, 52), "s": Color8(98, 96, 88), "m": Color8(140, 136, 124), "c": Color8(186, 182, 168)}
const FLORES: Array[String] = ["b", "y", "l", "r", "b", "y"]
const COLOR_FLOR := {"b": Color8(248, 244, 224), "y": Color8(240, 206, 72), "l": Color8(176, 142, 218), "r": Color8(230, 128, 160)}

static var _suave: Callable = Texturas.ruido_periodico(4, 11)
static var _medio: Callable = Texturas.ruido_periodico(8, 5)


func hojas() -> Dictionary:
	return HOJAS


## Nivel (0..1) del césped liso en el píxel, sin tramar.
static func nivel(g: Vector2, x: int, y: int) -> float:
	return 0.5 + (float(_suave.call(g.x, g.y)) - 0.5) * 0.40 + (float(_medio.call(g.x, g.y)) - 0.5) * 0.16 \
		+ (Texturas.azar(x / 2, y, 3) - 0.5) * 0.26


## Tono del césped en el píxel: el nivel tramado más briznas cortas repartidas por todo el suelo (oscura abajo, clara la punta).
static func tono(n: float, x: int, y: int) -> int:
	var t: int = Suelo.tono(n, 5, x, y, 0.7)
	if Texturas.azar(x, y, 7) < 0.07:
		return maxi(t - 1, 0)
	if Texturas.azar(x, y + 1, 7) < 0.07:
		return mini(t + 1, 4)
	return t


## Color del césped liso de la losa en el píxel: lo que comparten las tres variantes, la orilla del agua y los bordes.
static func suelo(g: Vector2, x: int, y: int) -> Color:
	return Losa.HIERBA[tono(nivel(g, x, y), x, y)]


func fotograma(clave: String, _d: int, _i: int) -> Losa:
	var v: int = int(clave.trim_prefix("terrain/grass_"))
	var l := Losa.new()
	var propio: Callable = Texturas.ruido_periodico(6, 21 + v * 3)
	var fino: Callable = Texturas.ruido_periodico(12, 29 + v)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var w: float = Suelo.ventana(g)
			var extra: float = ((float(propio.call(g.x, g.y)) - 0.5) * 0.34 + (float(fino.call(g.x, g.y)) - 0.5) * 0.18) * w
			l.poner(x, y, Losa.HIERBA[tono(nivel(g, x, y) + extra, x, y)])
	match v:
		0:
			for p: Vector2i in Losa.puntos(40, 5, 0.14, 9.0):
				_mata(l, p, 3 + (p.x + p.y) % 2)
			for p: Vector2i in Losa.puntos(44, 7, 0.14, 6.0):
				_brote(l, p)
		1:
			for p: Vector2i in Losa.puntos(77, 3, 0.22, 13.0):
				_piedra(l, p, (p.x + p.y) % 2)
			for p: Vector2i in Losa.puntos(48, 7, 0.14, 6.0):
				_brizna(l, p, (p.x * 3 + p.y) % 3 - 1)
			for p: Vector2i in Losa.puntos(52, 2, 0.16, 12.0):
				_mata(l, p, 3)
		_:
			for p: Vector2i in Losa.puntos(91, 9, 0.16, 7.0):
				_flor(l, p, FLORES[(p.x + p.y * 2) % FLORES.size()])
			for p: Vector2i in Losa.puntos(56, 3, 0.14, 12.0):
				_mata(l, p, 3)
			for p: Vector2i in Losa.puntos(60, 5, 0.14, 6.0):
				_brote(l, p)
	return l


## Mata de hierba alta: tres briznas, la del medio más alta; base oscura, punta clara y sombra a la derecha.
func _mata(l: Losa, p: Vector2i, alto: int) -> void:
	for dx in [-1, 0, 1]:
		var a: int = alto - (1 if dx != 0 else 0)
		l.poner(p.x + dx, p.y, OSCURO)
		for k in range(1, a):
			l.poner(p.x + dx, p.y - k, Losa.HIERBA[2 if k < a - 1 else 3])
		l.poner(p.x + dx, p.y - a + 1, Losa.HIERBA[4])
	l.poner(p.x + 1, p.y + 1, Losa.HIERBA[0])
	l.poner(p.x + 2, p.y, Losa.HIERBA[0])


## Brote: dos píxeles, la punta clara.
func _brote(l: Losa, p: Vector2i) -> void:
	l.poner(p.x, p.y, Losa.HIERBA[0])
	l.poner(p.x, p.y - 1, Losa.HIERBA[4])


## Brizna suelta que se inclina a un lado.
func _brizna(l: Losa, p: Vector2i, inclina: int) -> void:
	l.poner(p.x, p.y, Losa.HIERBA[0])
	l.poner(p.x, p.y - 1, Losa.HIERBA[3])
	l.poner(p.x + inclina, p.y - 2, Losa.HIERBA[4])


func _flor(l: Losa, p: Vector2i, c: String) -> void:
	var color: Color = COLOR_FLOR[c]
	l.poner(p.x, p.y, Color8(214, 150, 40) if c == "y" else Color8(236, 188, 52))
	l.poner(p.x - 1, p.y, color)
	l.poner(p.x + 1, p.y, color)
	l.poner(p.x, p.y - 1, color)
	l.poner(p.x, p.y + 1, OSCURO)
	l.poner(p.x + 1, p.y + 1, Losa.HIERBA[0])


func _piedra(l: Losa, p: Vector2i, forma: int) -> void:
	if forma == 0:
		Suelo.sello(l, p + Vector2i(-2, -1), [".mcc.", "mmcms", ".ssoo"], PIEDRA)
		l.poner(p.x + 3, p.y + 2, Losa.HIERBA[0])
		l.poner(p.x + 2, p.y + 2, Losa.HIERBA[0])
	else:
		Suelo.sello(l, p + Vector2i(-1, -1), ["mcm.", "msso", ".oo."], PIEDRA)
		l.poner(p.x + 3, p.y + 1, Losa.HIERBA[0])
		l.poner(p.x + 2, p.y + 1, Losa.HIERBA[0])
