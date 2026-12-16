extends RefCounted
## Rampas del relieve (`terrain/rampa_grass|sand|snow|leaf`, #210): una casilla de suelo inclinado que sube una altura
## (16 píxeles) a lo largo de la casilla. 4 fotogramas de 64×64, uno por dirección de subida en el orden de
## `GameMap.RAMP_DIRS` (+x, +y, -x, -y). El rombo de la casilla está en las filas 16..47 del fotograma (centro en 32): la
## cara inclinada sube hasta 16 píxeles por encima de él, y en los lados que miran al jugador (suroeste y sureste) hay una
## cuña de ladera (el costado de la rampa) hasta la arista inferior del rombo.
##
## La textura de la cara es la de la losa llana del terreno, remuestreada sobre el plano inclinado, así que enlaza con las
## casillas de al lado. La luz viene de arriba a la izquierda: la cara que baja hacia -x sale un tono más clara y la que baja
## hacia +x, uno más oscura.

const Pared := preload("res://art/codigo/lib/pared.gd")

## Terreno de la rampa (grass, sand, snow, leaf); lo fija cada asset de `terreno/rampa_*.gd`.
var material: String = "grass"

const TAM := Vector2i(64, 64)
const CENTRO_Y := 32 ## Fila del centro del rombo en el fotograma.
const SUBE := 16 ## Píxeles que sube la cara de lado a lado.
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
const FUENTE := {"grass": "terrain/grass_1", "sand": "terrain/sand_1", "snow": "terrain/snow_1", "leaf": "terrain/leaf_1"}
const HOJAS_RAMPA := {
	"terrain/rampa_grass": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAM, "ancla": Vector2i(32, 32)},
	"terrain/rampa_sand": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAM, "ancla": Vector2i(32, 32)},
	"terrain/rampa_snow": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAM, "ancla": Vector2i(32, 32)},
	"terrain/rampa_leaf": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAM, "ancla": Vector2i(32, 32)},
}


## Un fotograma de rampa: imagen de 64×64 con `resolver()` como `Losa`.
class Fotograma extends RefCounted:
	var visibles: Dictionary = {}
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)

	func resolver() -> Array[Image]:
		var n := 0
		for y in 64:
			for x in 64:
				if img.get_pixel(x, y).a > 0.0:
					n += 1
		visibles = {"suelo": n}
		return [img, Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)]


func hojas() -> Dictionary:
	return {"terrain/rampa_" + material: HOJAS_RAMPA["terrain/rampa_" + material]}


## Cuánto ha subido (0..1) el punto (gx, gy) de la casilla en la rampa de dirección `d`.
static func avance(d: Vector2i, gx: float, gy: float) -> float:
	if d.x != 0:
		return gx if d.x > 0 else 1.0 - gx
	return gy if d.y > 0 else 1.0 - gy


func fotograma(_clave: String, _dir: int, indice: int) -> Fotograma:
	var f := Fotograma.new()
	var base := Pared.new()
	base.material = material
	var d: Vector2i = DIRS[indice]
	var fuente: Image = Image.load_from_file("res://assets/art/%s.png" % FUENTE[material])
	var paleta: Array[Color] = base._suelo()
	# Luz: la cara que baja hacia -x (sube hacia +x) mira a la luz; la que baja hacia +x, a la sombra.
	var luz: int = 1 if d.x > 0 else (-1 if d.x < 0 else 0)
	# Cuñas laterales primero (la cara inclinada las tapa donde se cruzan).
	_cuna(f.img, d, true, paleta, base)
	_cuna(f.img, d, false, paleta, base)
	for y in TAM.y:
		for x in TAM.x:
			var g: Vector2 = _punto(d, x, y)
			if g.x < 0.0 or g.x > 1.0 or g.y < 0.0 or g.y > 1.0:
				continue
			var sx: int = clampi(int(32.0 + (g.x - g.y) * 32.0), 0, 63)
			var sy: int = clampi(int((g.x + g.y) * 16.0), 0, 31)
			var c: Color = _tono(fuente.get_pixel(sx, sy), paleta, luz)
			# Contorno oscuro en los dos costados de la subida y degradado: más sombra cuanto más abajo (se lee como pendiente).
			var costado: float = g.y if d.x != 0 else g.x
			if costado < 0.07 or costado > 0.93:
				c = paleta[0]
			elif avance(d, g.x, g.y) < 0.25:
				c = _tono(c, paleta, -1)
			elif fposmod(avance(d, g.x, g.y) * 4.0, 1.0) < 0.2:
				c = _tono(c, paleta, -1) # peldaños suaves de tierra pisada: se lee que es una cuesta aunque se vea de canto
			f.img.set_pixel(x, y, c)
	return f


## Punto (gx, gy) de la casilla que cae en el píxel (x, y) del fotograma, sobre el plano inclinado (resuelve la proyección:
## la fila del píxel es 16 + 16 (gx + gy) - 16 × avance).
static func _punto(d: Vector2i, x: int, y: int) -> Vector2:
	var u: float = (x + 0.5 - 32.0) / 32.0 # gx - gy
	var v: float = (y + 0.5 - float(CENTRO_Y - 16)) / 16.0 # gx + gy - avance
	if d.x > 0:
		return Vector2(v + u, v)
	if d.y > 0:
		return Vector2(v, v - u)
	if d.x < 0:
		var gx: float = (v + u + 1.0) / 3.0
		return Vector2(gx, gx - u)
	var gy: float = (v - u + 1.0) / 3.0
	return Vector2(gy + u, gy)


## Cuña de ladera en una de las dos aristas que miran al jugador (suroeste o sureste), si esa arista sube y no es la alta.
func _cuna(img: Image, d: Vector2i, sur_oeste: bool, paleta: Array[Color], base: Pared) -> void:
	if (sur_oeste and d.y > 0) or (not sur_oeste and d.x > 0):
		return # es su arista alta: ahí empieza la casilla de arriba
	for xx in 32:
		var x: int = xx if sur_oeste else 32 + xx
		var t: float = (xx + 0.5) / 32.0 # 0..1 a lo largo de la arista, del extremo hacia el sur
		# Arista suroeste: gy = 1, gx = t (de oeste a sur). Arista sureste: gx = 1, gy = 1 - t (de sur a este).
		var gx: float = t if sur_oeste else 1.0
		var gy: float = 1.0 if sur_oeste else 1.0 - t
		var alto: int = roundi(SUBE * avance(d, gx, gy))
		var fondo: int = base._borde(x) + CENTRO_Y - 16 # fila de abajo del rombo en esta columna
		for k in alto:
			var tono: int = 1 if sur_oeste else 0
			if k == alto - 1 and k > 0:
				tono += 1 # el filo de la cuña pilla la luz
			if k == 0:
				tono -= 1 # pie a la sombra
			img.set_pixel(x, fondo - k, paleta[clampi(tono + 1, 0, paleta.size() - 1)])


## Cambia el tono del color de la textura: `luz` sube o baja un puesto en la rampa de tonos del terreno.
func _tono(c: Color, paleta: Array[Color], luz: int) -> Color:
	if luz == 0:
		return c
	for i in paleta.size():
		if paleta[i].is_equal_approx(c):
			return paleta[clampi(i + luz, 0, paleta.size() - 1)]
	return c
