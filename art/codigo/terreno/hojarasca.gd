extends RefCounted
## Hojarasca (`terrain/leaf_0..1`): suelo del bosque de 64×32. Verdes oscuros con parches de musgo y de tierra, hojas caídas
## repartidas por todo el suelo (periódico: enlaza sin costura con la losa de al lado) y por dentro lo propio de cada
## variante: 0 = hojas grandes con nervio y helechos; 1 = ramitas, setas, bellotas y musgo. Luz arriba a la izquierda.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Suelo := preload("res://art/codigo/lib/suelo.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/leaf_0": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/leaf_1": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const SUELO: Array[Color] = [Color8(52, 84, 46), Color8(62, 98, 50), Color8(72, 110, 54), Color8(84, 124, 58), Color8(98, 138, 64)]
const HOJA: Array[Color] = [Color8(150, 96, 40), Color8(184, 128, 50), Color8(168, 70, 44), Color8(206, 156, 62)]
const RAMA := {"o": Color8(60, 42, 30), "m": Color8(98, 70, 46), "c": Color8(136, 104, 66)}
const SETA := {"r": Color8(200, 58, 46), "w": Color8(246, 238, 218), "d": Color8(140, 34, 34), "t": Color8(226, 214, 186),
	"s": Color8(160, 148, 124)}
const GLANDE := {"c": Color8(196, 150, 70), "m": Color8(150, 106, 48), "o": Color8(92, 60, 34)}
const HELECHO := {"a": Color8(120, 168, 74), "b": Color8(84, 130, 58), "o": Color8(46, 76, 42)}
const HOJA_GRANDE := {"y": Color8(190, 146, 58), "o": Color8(160, 112, 46), "n": Color8(112, 72, 36), "r": Color8(150, 76, 44),
	"d": Color8(122, 52, 36)}

static var _suave: Callable = Texturas.ruido_periodico(4, 91)
static var _medio: Callable = Texturas.ruido_periodico(8, 93)


func hojas() -> Dictionary:
	return HOJAS


## Nivel (0..1) del suelo del bosque liso: musgo, sombras y grano.
static func nivel(g: Vector2, x: int, y: int) -> float:
	return 0.5 + (float(_suave.call(g.x, g.y)) - 0.5) * 0.52 + (float(_medio.call(g.x, g.y)) - 0.5) * 0.2 \
		+ (Texturas.azar(x / 2, y, 95) - 0.5) * 0.24


## Color del suelo del bosque liso, con las hojas caídas menudas por todas partes.
static func suelo(g: Vector2, x: int, y: int) -> Color:
	var t: int = Suelo.tono(nivel(g, x, y), 5, x, y, 0.7)
	var r: float = Texturas.azar(x, y, 17)
	if r < 0.045:
		return HOJA[int(Texturas.azar(x, y, 19) * 4.0)]
	if Texturas.azar(x - 1, y, 17) < 0.045 and Texturas.azar(x, y, 21) < 0.6:
		return HOJA[0]
	return SUELO[t]


func fotograma(clave: String, _d: int, _i: int) -> Losa:
	var v: int = int(clave.trim_prefix("terrain/leaf_"))
	var l := Losa.new()
	var propio: Callable = Texturas.ruido_periodico(6, 101 + v * 5)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var w: float = Suelo.ventana(g)
			var extra: float = (float(propio.call(g.x, g.y)) - 0.5) * 0.3 * w
			if extra == 0.0:
				l.poner(x, y, suelo(g, x, y))
				continue
			var base: Color = suelo(g, x, y)
			if SUELO.has(base):
				base = SUELO[Suelo.tono(nivel(g, x, y) + extra, 5, x, y, 0.7)]
			l.poner(x, y, base)
	if v == 0:
		Suelo.esparcir(l, 41, 6, 9.0, [".yy.", "yony", ".rd."], HOJA_GRANDE, 0.14)
		Suelo.esparcir(l, 43, 2, 16.0, ["..a..", ".bab.", "ab.ba", "..o.."], HELECHO, 0.2)
	else:
		Suelo.esparcir(l, 47, 2, 18.0, ["...cm", "..cm.", ".mo..", "co..."], RAMA, 0.18)
		Suelo.esparcir(l, 49, 1, 16.0, [".rr.", "rwrd", "rrrd", ".t..", ".s.."], SETA, 0.2)
		Suelo.esparcir(l, 53, 3, 10.0, ["mc", "mo"], GLANDE, 0.14)
		Suelo.esparcir(l, 55, 2, 14.0, ["..a..", ".bab.", "ab.ba", "..o.."], HELECHO, 0.2)
	return l
