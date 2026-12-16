extends RefCounted
## Cimientos (`terrain/foundation_meadow|desert|snow|forest`): losa de 64×32 que se pone bajo cada casilla de la huella de un
## edificio, según el bioma de esa casilla. Adoquines irregulares con juntas oscuras, de piedra del color del suelo
## (tierra pisada en la pradera, arenisca en el desierto, pizarra con escarcha en la nieve y piedra con musgo en el bosque).
## Llena el rombo entero (las losas vecinas enlazan sin costura), así el edificio nunca queda flotando ni con huecos.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/foundation_meadow": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/foundation_desert": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/foundation_snow": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/foundation_forest": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
## Rampas de piedra (oscuro → claro) y color de junta por bioma.
const PIEDRA := {
	"meadow": [Color8(104, 92, 70), Color8(122, 108, 82), Color8(140, 124, 94), Color8(158, 141, 108)],
	"desert": [Color8(168, 134, 86), Color8(186, 152, 98), Color8(204, 170, 112), Color8(220, 188, 130)],
	"snow": [Color8(110, 120, 138), Color8(130, 142, 160), Color8(152, 164, 182), Color8(184, 198, 214)],
	"forest": [Color8(84, 82, 66), Color8(100, 98, 78), Color8(116, 114, 90), Color8(132, 130, 102)],
}
const JUNTA := {
	"meadow": Color8(66, 56, 42), "desert": Color8(112, 86, 54), "snow": Color8(70, 80, 98), "forest": Color8(50, 52, 40),
}
const MUSGO: Array[Color] = [Color8(62, 98, 50), Color8(84, 124, 58)]
const ESCARCHA := Color8(238, 246, 252)
## Adoquines por lado (en coordenadas de losa): 4×4, con las juntas desplazadas cada fila para que no parezca una rejilla.
const N := 4


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, _i: int) -> Losa:
	var bioma: String = clave.trim_prefix("terrain/foundation_")
	var paleta: Array = PIEDRA[bioma]
	var l := Losa.new()
	var grano: Callable = Texturas.ruido_periodico(6, 131)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			# Fila de adoquines según gy; cada fila se desplaza medio adoquín.
			var fila: int = mini(int(g.y * N), N - 1)
			var u: float = g.x * N + (0.5 if fila % 2 == 1 else 0.0)
			var col: int = int(floor(u))
			var fu: float = u - floor(u)
			var fv: float = g.y * N - float(fila)
			# Junta: el borde del adoquín (más fina en vertical porque el rombo es más ancho).
			if fu < 0.09 or fv < 0.12:
				l.poner(x, y, JUNTA[bioma])
				continue
			var n: float = Texturas.azar(col + 7 * fila, fila, 133) * 0.55 + float(grano.call(g.x, g.y)) * 0.3
			# Luz arriba a la izquierda: el borde de arriba y de la izquierda del adoquín, más claro.
			if fu < 0.2 or fv < 0.26:
				n += 0.22
			elif fu > 0.85 or fv > 0.86:
				n -= 0.18
			var c: Color = paleta[Losa.tono(n, paleta.size())]
			if Texturas.azar(x, y, 135) < 0.04:
				c = paleta[0]
			l.poner(x, y, c)
	_toques(l, bioma)
	return l


## Detalle propio del bioma: musgo en el bosque, escarcha en la nieve, arena en las juntas del desierto, hierbas en la pradera.
func _toques(l: Losa, bioma: String) -> void:
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var junta: bool = l.leer(x, y) == JUNTA[bioma]
			var r: float = Texturas.azar(x, y, 137)
			match bioma:
				"forest":
					if r < (0.34 if junta else 0.07):
						l.poner(x, y, MUSGO[int(Texturas.azar(x, y, 139) * 2)])
				"snow":
					if r < (0.08 if junta else 0.07) and y < Losa.ALTO / 2 + 4:
						l.poner(x, y, ESCARCHA)
				"desert":
					if junta and r < 0.5:
						l.poner(x, y, PIEDRA[bioma][1])
				"meadow":
					if junta and r < 0.22:
						l.poner(x, y, Losa.HIERBA[int(Texturas.azar(x, y, 139) * 3)])
