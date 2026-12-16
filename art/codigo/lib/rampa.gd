extends RefCounted
## Rampas del relieve (`terrain/rampa_grass|sand|snow|leaf`, #210): una casilla de suelo inclinado cuyas esquinas altas están
## una altura (16 píxeles) más arriba. 14 fotogramas de 64×64 por terreno, uno por máscara de esquinas altas (1..14, el
## fotograma `i` es la máscara `i + 1`, con los bits de `GameMap`: 1 noroeste, 2 noreste, 4 sureste, 8 suroeste). Con ellos salen
## las 8 direcciones de subida: 4 rectas (dos esquinas contiguas: +x, +y, -x, -y) y 4 en diagonal (una esquina: la ladera sube
## hacia una esquina de la casilla, sin pared), más las 4 esquinas entrantes (tres esquinas) y las 2 sillas (dos opuestas), que
## aparecen donde una colina tiene un entrante.
##
## La altura de un punto de la casilla es la interpolación bilineal de las esquinas (`GameMap.ramp_rise`), así que el suelo enlaza
## sin costura con el de las casillas vecinas, sean llanas, colinas u otras rampas. El rombo de la casilla está en las filas
## 16..47 del fotograma (centro en 32) y la cara sube hasta 16 píxeles por encima de él.
##
## Se dibuja punto a punto sobre la superficie (de atrás adelante, así lo que queda delante tapa lo de detrás). La textura es la
## de la losa llana del terreno, tomada en la misma posición sobre el suelo, así que enlaza con las casillas de al lado. La luz
## viene de arriba a la izquierda: las caras que bajan hacia -x salen un tono más claras y las que bajan hacia +x, uno más oscuras.
## Curvas de nivel suaves (cada cuarto de subida) y un pie algo más oscuro hacen que se lea la cuesta incluso de canto.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Arena := preload("res://art/codigo/terreno/arena.gd")
const Nieve := preload("res://art/codigo/terreno/nieve.gd")
const Hojarasca := preload("res://art/codigo/terreno/hojarasca.gd")

## Terreno de la rampa (grass, sand, snow, leaf); lo fija cada asset de `terreno/rampa_*.gd`.
var material: String = "grass"

const TAM := Vector2i(64, 64)
const CENTRO_Y := 32 ## Fila del centro del rombo en el fotograma.
const SUBE := 16 ## Píxeles que sube la cara de una esquina baja a una alta.
const FRAMES := 14
const MUESTRAS := 160 ## Puntos por lado de la casilla al dibujar la superficie.
const FUENTE := {"grass": "terrain/grass_1", "sand": "terrain/sand_1", "snow": "terrain/snow_1", "leaf": "terrain/leaf_1"}
const HOJAS_RAMPA := {
	"terrain/rampa_grass": {"fotogramas": FRAMES, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAM, "ancla": Vector2i(32, 32)},
	"terrain/rampa_sand": {"fotogramas": FRAMES, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAM, "ancla": Vector2i(32, 32)},
	"terrain/rampa_snow": {"fotogramas": FRAMES, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAM, "ancla": Vector2i(32, 32)},
	"terrain/rampa_leaf": {"fotogramas": FRAMES, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAM, "ancla": Vector2i(32, 32)},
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


## Cuánto ha subido (0..1) el punto (gx, gy) de la casilla con la máscara de esquinas altas `mascara`.
static func subida(mascara: int, gx: float, gy: float) -> float:
	return float(mascara & 1) * (1.0 - gx) * (1.0 - gy) + float((mascara >> 1) & 1) * gx * (1.0 - gy) \
		+ float((mascara >> 2) & 1) * gx * gy + float((mascara >> 3) & 1) * (1.0 - gx) * gy


func fotograma(_clave: String, _dir: int, indice: int) -> Fotograma:
	var f := Fotograma.new()
	var mascara: int = indice + 1
	var fuente: Image = Image.load_from_file("res://assets/art/%s.png" % FUENTE[material])
	var paleta: Array[Color] = _suelo()
	var n: int = MUESTRAS
	# Por diagonales (gx + gy creciente): lo de delante se dibuja después y tapa lo de detrás.
	for s in range(0, 2 * n - 1):
		for i in range(maxi(0, s - n + 1), mini(s, n - 1) + 1):
			var gx: float = (i + 0.5) / n
			var gy: float = (s - i + 0.5) / n
			var alto: float = subida(mascara, gx, gy)
			var x: int = clampi(int(32.0 + (gx - gy) * 32.0), 0, TAM.x - 1)
			var y: int = int(16.0 + (gx + gy) * 16.0 - alto * SUBE)
			if y < 0 or y >= TAM.y:
				continue
			var sx: int = clampi(int(32.0 + (gx - gy) * 32.0), 0, 63)
			var sy: int = clampi(int((gx + gy) * 16.0), 0, 31)
			var c: Color = fuente.get_pixel(sx, sy)
			# Pendiente en x (positiva: sube hacia +x, cara a la luz) para el sombreado.
			var d: float = 1.0 / n
			var luz: float = (subida(mascara, minf(gx + d, 1.0), gy) - subida(mascara, maxf(gx - d, 0.0), gy)) / (2.0 * d)
			var pendiente: bool = alto > 0.02 and alto < 0.98
			var t: int = 1 if luz > 0.25 else (-2 if luz < -0.25 else (-1 if pendiente else 0))
			if pendiente and alto < 0.14:
				t -= 1 # pie de la cuesta, a la sombra
			elif pendiente and fposmod(alto * 4.0, 1.0) < 0.16:
				t -= 1 # curvas de nivel suaves: se lee la cuesta aunque se vea de canto
			elif alto >= 0.9 and alto < 0.98:
				t += 1 # el labio de arriba pilla la luz
			c = _tono(c, paleta, t)
			f.img.set_pixel(x, y, c)
	return f


func _suelo() -> Array[Color]:
	match material:
		"sand":
			return Arena.ARENA
		"snow":
			return Nieve.NIEVE
		"leaf":
			return Hojarasca.SUELO
	return Losa.HIERBA


## Cambia el tono del color de la textura: `luz` sube o baja un puesto en la rampa de tonos del terreno.
func _tono(c: Color, paleta: Array[Color], luz: int) -> Color:
	if luz == 0:
		return c
	for i in paleta.size():
		if paleta[i].is_equal_approx(c):
			return paleta[clampi(i + luz, 0, paleta.size() - 1)]
	return c
