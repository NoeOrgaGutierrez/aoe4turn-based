extends RefCounted
## Suelo pisado bajo cada casilla de un edificio, con colores propios del bioma.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Suelo := preload("res://art/codigo/lib/suelo.gd")
const Tierra := preload("res://art/codigo/terreno/tierra.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/foundation_meadow": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/foundation_desert": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/foundation_snow": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/foundation_forest": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const PALETAS := {
	"meadow": Tierra.TIERRA,
	"desert": [Color8(148, 116, 72), Color8(162, 130, 80), Color8(176, 144, 90),
		Color8(190, 158, 102), Color8(204, 174, 116)],
	"snow": [Color8(130, 145, 160), Color8(148, 163, 178), Color8(166, 181, 196),
		Color8(184, 198, 212), Color8(202, 214, 224)],
	"forest": [Color8(76, 62, 42), Color8(90, 72, 48), Color8(104, 83, 54),
		Color8(118, 94, 62), Color8(132, 106, 72)],
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, _i: int) -> Losa:
	var bioma: String = clave.trim_prefix("terrain/foundation_")
	var paleta: Array = PALETAS[bioma]
	var l := Losa.new()
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var t: int = Suelo.tono(Tierra.nivel(g, x, y), paleta.size(), x, y, 0.7)
			var grano: float = Texturas.azar(x, y, 135)
			if grano < 0.04:
				t = maxi(0, t - 1)
			elif grano > 0.965:
				t = mini(paleta.size() - 1, t + 1)
			l.poner(x, y, paleta[t])
	return l
