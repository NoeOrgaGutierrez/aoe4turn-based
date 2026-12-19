extends RefCounted
## Tierra (`terrain/dirt`): suelo pisado de 64×32. Marrón con parches y polvo claro (periódico: enlaza sin costura con la
## losa de al lado), grietas, terrones con su sombra, piedrecitas, matas secas y huellas de botas. Luz arriba a la izquierda.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Suelo := preload("res://art/codigo/lib/suelo.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/dirt": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const TIERRA: Array[Color] = [Color8(112, 82, 50), Color8(126, 93, 57), Color8(140, 104, 64), Color8(154, 116, 72),
	Color8(168, 130, 84)]
const PIEDRA := {"o": Color8(70, 56, 46), "s": Color8(112, 96, 80), "m": Color8(150, 132, 110), "c": Color8(190, 172, 146)}
const SECA := {"y": Color8(176, 152, 88), "o": Color8(128, 104, 60), "k": Color8(90, 66, 42)}
const GRIETA := Color8(86, 62, 40)

static var _suave: Callable = Texturas.ruido_periodico(4, 23)
static var _medio: Callable = Texturas.ruido_periodico(8, 29)


func hojas() -> Dictionary:
	return HOJAS


## Nivel (0..1) de la tierra lisa.
static func nivel(g: Vector2, x: int, y: int) -> float:
	return 0.5 + (float(_suave.call(g.x, g.y)) - 0.5) * 0.5 + (float(_medio.call(g.x, g.y)) - 0.5) * 0.22 \
		+ (Texturas.azar(x / 2, y, 17) - 0.5) * 0.24


## Color de la tierra lisa en el píxel, con motas de polvo y de sombra.
static func suelo(g: Vector2, x: int, y: int) -> Color:
	var t: int = Suelo.tono(nivel(g, x, y), 5, x, y, 0.7)
	var r: float = Texturas.azar(x, y, 15)
	if r < 0.04:
		t = maxi(t - 1, 0)
	elif r > 0.965:
		t = mini(t + 1, 4)
	return TIERRA[t]


func fotograma(_clave: String, _d: int, _i: int) -> Losa:
	var l := Losa.new()
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if Losa.dentro(x, y):
				l.poner(x, y, suelo(Losa.coords(x, y), x, y))
	Suelo.esparcir(l, 61, 6, 8.0, ["cm.", "mso", ".oo"], {"c": TIERRA[4], "m": TIERRA[3], "s": TIERRA[1], "o": TIERRA[0]}, 0.14)
	Suelo.esparcir(l, 62, 3, 14.0, [".mcc.", "mmcms", ".soos"], PIEDRA, 0.18)
	Suelo.esparcir(l, 64, 3, 10.0, ["mcm.", "msso", ".oo."], PIEDRA, 0.14)
	Suelo.esparcir(l, 63, 3, 12.0, ["y.y.y", ".yoy.", "..k.."], SECA, 0.16)
	Suelo.esparcir(l, 65, 3, 12.0, ["oo..", ".oo.", "..oo"], {"o": GRIETA}, 0.18)
	_huellas(l, Vector2i(24, 17))
	return l


## Un par de huellas de bota: óvalos hundidos con el borde de abajo claro.
func _huellas(l: Losa, p: Vector2i) -> void:
	for q: Vector2i in [Vector2i(0, 0), Vector2i(7, 2)]:
		Suelo.sello(l, p + q, ["oo", "oo", "mm"], {"o": TIERRA[0], "m": TIERRA[3]})
