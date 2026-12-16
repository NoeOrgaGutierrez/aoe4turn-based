extends RefCounted
## Base de las paredes (`terreno/pared_*.gd` fijan el material). Paredes del relieve (`terrain/pared_grass|sand|snow|leaf`): 15 losas de 64×32 por terreno. Cada losa se coloca 16 píxeles
## por debajo del rombo de una casilla elevada y cubre la banda de 16 píxeles bajo sus dos aristas inferiores (la cara hacia
## abajo a la izquierda, más clara, y la de abajo a la derecha, en sombra).
##
## El fotograma es `tipo_SW * 4 + tipo_SE - 1`, con tipo 0 nada, 1 ladera (desnivel 1: suelo inclinado del propio terreno),
## 2 parte alta de un acantilado (con el borde de hierba o arena arriba) y 3 base del acantilado (con el contorno oscuro
## abajo). Un desnivel de 2 pone una losa de tipo 2 y debajo otra de tipo 3. Todo es periódico a lo largo de la cara: las
## paredes de casillas vecinas enlazan sin costura. La geometría es la de `src/ui/art/relief_shape.gd` (lo comprueba un test).

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Arena := preload("res://art/codigo/terreno/arena.gd")
const Nieve := preload("res://art/codigo/terreno/nieve.gd")
const Hojarasca := preload("res://art/codigo/terreno/hojarasca.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/pared_grass": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/pared_sand": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/pared_snow": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/pared_leaf": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const NADA := 0
const LADERA := 1
const ALTO := 2
const BASE := 3
const PROFUNDO := 16 ## Píxeles de pared de cada losa.

## Roca de cada terreno, de oscura a clara (5 tonos; el 0 es el contorno de la base).
const ROCA_GRASS: Array[Color] = [Color8(52, 46, 44), Color8(86, 78, 72), Color8(112, 102, 92), Color8(140, 128, 114), Color8(168, 154, 136)]
const ROCA_SAND: Array[Color] = [Color8(98, 66, 46), Color8(140, 98, 66), Color8(170, 124, 84), Color8(198, 150, 102), Color8(222, 178, 126)]
const ROCA_SNOW: Array[Color] = [Color8(44, 52, 68), Color8(76, 88, 108), Color8(104, 118, 140), Color8(138, 154, 176), Color8(184, 204, 224)]
const ROCA_LEAF: Array[Color] = [Color8(36, 38, 34), Color8(62, 66, 56), Color8(88, 92, 76), Color8(112, 116, 94), Color8(138, 140, 112)]


## Una losa de pared: como `Losa`, pero sus píxeles caen fuera del rombo (en la banda bajo las aristas inferiores).
class Pared extends Losa:
	func poner(x: int, y: int, c: Color) -> void:
		if x >= 0 and y >= 0 and x < Losa.ANCHO and y < Losa.ALTO:
			_img.set_pixel(x, y, c)


## Terreno de la pared (grass, sand, snow, leaf); lo fija cada asset de `terreno/pared_*.gd`.
var material: String = "grass"


func hojas() -> Dictionary:
	return {"terrain/pared_" + material: HOJAS["terrain/pared_" + material]}


func fotograma(clave: String, _d: int, indice: int) -> Pared:
	var tipos: Array[int] = [(indice + 1) / 4, (indice + 1) % 4] # [cara SW, cara SE]
	var l := Pared.new()
	for x in Losa.ANCHO:
		var este: bool = x >= Losa.ANCHO / 2
		var tipo: int = tipos[1 if este else 0]
		if tipo == NADA:
			continue
		var borde: int = _borde(x)
		for v in PROFUNDO:
			var y: int = borde - PROFUNDO + 1 + v
			l.poner(x, y, _pixel(tipo, este, x % (Losa.ANCHO / 2), v, x))
	return l


## Fila del borde del rombo en la columna `x` (la misma cuenta que `relief_shape.gd`).
func _borde(x: int) -> int:
	var b := -1
	for y in Losa.ALTO:
		if Losa.dentro(x, y):
			b = y
	return b if b >= 0 else Losa.ALTO / 2 - 1


func _suelo() -> Array[Color]:
	match material:
		"sand":
			return Arena.ARENA
		"snow":
			return Nieve.NIEVE
		"leaf":
			return Hojarasca.SUELO
	return Losa.HIERBA


func _roca() -> Array[Color]:
	match material:
		"sand":
			return ROCA_SAND
		"snow":
			return ROCA_SNOW
		"leaf":
			return ROCA_LEAF
	return ROCA_GRASS


## Color del píxel: `s` es la posición a lo largo de la cara (0..31, periódica), `v` la profundidad bajo el borde (0..15).
func _pixel(tipo: int, este: bool, s: int, v: int, x: int) -> Color:
	# Cara izquierda a la luz (un tono más), derecha en sombra (uno menos).
	var luz: int = -1 if este else 1
	var semilla: int = 200 + (1 if este else 0)
	if tipo == LADERA:
		var suelo: Array[Color] = _suelo()
		var n: float = Texturas.azar(s, v / 2, semilla) # moteado en bloques de 1×2
		var t: int = 1 + luz - (v / 7)
		if Texturas.azar(s, 0, semilla + 3) < 0.28 and v > 1:
			t -= 1 # vetas verticales de erosión
		if n > 0.8:
			t += 1
		if v == 0:
			t += 2 # el labio de arriba enlaza con el suelo de la casilla
		if v >= PROFUNDO - 1:
			t -= 1 # el pie de la ladera, a la sombra
		return suelo[clampi(t, 0, suelo.size() - 1)]
	var roca: Array[Color] = _roca()
	var suelo2: Array[Color] = _suelo()
	if tipo == ALTO and v == 0:
		return suelo2[clampi(3 + luz, 0, suelo2.size() - 1)] # labio de hierba, arena o nieve
	if tipo == ALTO and v == 1 and Texturas.azar(s, 1, semilla + 5) < 0.55:
		return suelo2[clampi(2 + luz, 0, suelo2.size() - 1)] # el labio cae irregular
	# Sillares de roca en hiladas que siguen la arista; cada piedra con su tono y la junta oscura. Con ancho 8 el patrón
	# enlaza con la pared de la casilla de al lado (la cara mide 32 píxeles).
	var banda: int = (v + 1) / 4
	var desfase: int = int(Texturas.azar(banda, 3, semilla + 13) * 8.0)
	var piedra: int = (s + desfase) / 8
	var t2: int = 2 + luz + int(Texturas.azar(piedra + banda * 5, banda, semilla + 7) * 3.0) - 1
	if (s + desfase) % 8 == 0 or (v + 1) % 4 == 0:
		t2 -= 1 if este else 2 # juntas (menos marcadas en la cara en sombra)
	elif (v + 1) % 4 == 1 and not este:
		t2 += 1 # el filo alto de cada piedra pilla la luz
	if Texturas.azar(s, v, semilla + 9) > 0.9:
		t2 += 1 # granos claros
	if s == (Losa.ANCHO / 2 - 1 if not este else 0):
		t2 += (1 if not este else -1) # esquina: arista clara a la izquierda, sombra a la derecha
	if tipo == BASE:
		if v == PROFUNDO - 1:
			return roca[0] # contorno oscuro
		if v == PROFUNDO - 2:
			t2 -= 1 # sombra al pie
	return roca[clampi(t2 + 1, 1, roca.size() - 1)]
