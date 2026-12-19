extends RefCounted
## Suelo de montaña (`terrain/mountain_0..3`): roca gris de 64×32 por la que no se pasa. Es el pie de las montañas: sobre
## ella se dibuja el pico (`resource/mountain_peak`, pico.gd). Base compartida con grano y vetas de estrato periódicas (enlaza
## sin costura con la losa de al lado) y por dentro, según la variante: 0 = grava y grietas; 1 = lajas planas; 2 = pedregal con
## musgo; 3 = peñascos con nieve en las grietas. Con luz arriba a la izquierda. Su borde con los demás terrenos es
## `terrain/fringe_mountain` (bordes.gd).

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Suelo := preload("res://art/codigo/lib/suelo.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/mountain_0": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/mountain_1": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/mountain_2": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/mountain_3": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
## Rampa de la roca, de oscuro a claro. La comparte el pico (pico.gd) para que el pie y la montaña sean de la misma piedra.
const ROCA: Array[Color] = [Color8(72, 72, 84), Color8(96, 96, 104), Color8(122, 118, 120), Color8(148, 142, 138),
	Color8(174, 166, 154)]
const PIEDRA := {"o": Color8(48, 48, 58), "s": Color8(96, 96, 104), "m": Color8(148, 142, 138), "c": Color8(190, 182, 168)}
const LAJA := {"o": Color8(48, 48, 58), "s": Color8(96, 96, 104), "m": Color8(148, 142, 138), "c": Color8(190, 182, 168),
	"n": Color8(214, 224, 238)}
const MUSGO := {"a": Color8(112, 138, 78), "b": Color8(76, 104, 62), "o": Color8(48, 70, 48)}
const NIEVE := {"w": Color8(244, 248, 252), "n": Color8(200, 214, 232), "b": Color8(150, 170, 200)}
const GRIETA := Color8(40, 40, 50)

static var _suave: Callable = Texturas.ruido_periodico(4, 111)
static var _medio: Callable = Texturas.ruido_periodico(8, 113)
static var _estrato: Callable = Texturas.ruido_periodico(3, 115)


func hojas() -> Dictionary:
	return HOJAS


## Nivel (0..1) de la roca lisa: manchas, estratos en diagonal y grano.
static func nivel(g: Vector2, x: int, y: int) -> float:
	var estrato: float = sin(TAU * 3.0 * (g.x + g.y + (float(_estrato.call(g.x, g.y)) - 0.5) * 0.7))
	return 0.48 + (float(_suave.call(g.x, g.y)) - 0.5) * 0.5 + (float(_medio.call(g.x, g.y)) - 0.5) * 0.24 \
		+ (Texturas.azar(x / 2, y, 117) - 0.5) * 0.22 + estrato * 0.07


## Color de la roca lisa: lo que comparten las cuatro variantes y el borde con otros terrenos.
static func suelo(g: Vector2, x: int, y: int) -> Color:
	var t: int = Suelo.tono(nivel(g, x, y), 5, x, y, 0.7)
	var r: float = Texturas.azar(x, y, 119)
	if r < 0.03:
		t = maxi(t - 1, 0)
	elif r > 0.97:
		t = mini(t + 1, 4)
	return ROCA[t]


func fotograma(clave: String, _d: int, _i: int) -> Losa:
	var v: int = int(clave.trim_prefix("terrain/mountain_"))
	var l := Losa.new()
	var propio: Callable = Texturas.ruido_periodico(6, 121 + v * 7)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var extra: float = (float(propio.call(g.x, g.y)) - 0.5) * 0.3 * Suelo.ventana(g)
			if extra == 0.0:
				l.poner(x, y, suelo(g, x, y))
			else:
				l.poner(x, y, ROCA[Suelo.tono(nivel(g, x, y) + extra, 5, x, y, 0.7)])
	match v:
		0:
			Suelo.esparcir(l, 131, 7, 8.0, ["cm.", "mso", ".oo"], PIEDRA, 0.14)
			Suelo.esparcir(l, 133, 4, 12.0, ["oo..", ".oo.", "..oo", "...o"], {"o": GRIETA}, 0.16)
			Suelo.esparcir(l, 135, 2, 18.0, [".mcc.", "mmcms", "msoos", ".oo.."], PIEDRA, 0.2)
		1:
			Suelo.esparcir(l, 137, 3, 16.0, ["ccccm", "mmmmso", ".ssoo"], LAJA, 0.18)
			Suelo.esparcir(l, 139, 3, 14.0, [".ccc.", "mmmms", ".sooo"], LAJA, 0.16)
			Suelo.esparcir(l, 141, 3, 12.0, ["oo..", ".ooo", "...o"], {"o": GRIETA}, 0.16)
		2:
			Suelo.esparcir(l, 143, 3, 12.0, ["..a..", ".bab.", "abbba", ".oo.."], MUSGO, 0.16)
			Suelo.esparcir(l, 145, 4, 9.0, ["cm.", "mso", ".oo"], PIEDRA, 0.14)
			Suelo.esparcir(l, 147, 2, 18.0, [".mcc.", "mmcms", "msoos", ".oo.."], PIEDRA, 0.2)
		_:
			Suelo.esparcir(l, 149, 2, 18.0, [".wwn.", "wwnns", "mnsos", ".ooo."], {"w": NIEVE["w"], "n": NIEVE["n"],
				"s": PIEDRA["s"], "m": PIEDRA["m"], "o": PIEDRA["o"]}, 0.2)
			Suelo.esparcir(l, 151, 4, 11.0, [".w.", "wnw", ".b."], NIEVE, 0.14)
			Suelo.esparcir(l, 153, 3, 10.0, ["cm.", "mso", ".oo"], PIEDRA, 0.14)
	return l
