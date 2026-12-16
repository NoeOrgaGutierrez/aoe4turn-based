extends RefCounted
## Bordes entre terrenos (`terrain/fringe_sand|snow|leaf`): 15 losas de 64×32 por terreno, casi transparentes. Se dibujan
## encima de la casilla vecina (de menor prioridad) y le meten granos del terreno que tiene al lado, como un degradado
## punteado de 1-2 casillas. El fotograma es `máscara - 1` (la máscara 0 no dibuja nada): bit 1 = el terreno al sureste,
## 2 = suroeste, 4 = noroeste, 8 = noreste (el mismo orden que `ArtVariation.shore_mask`).

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Arena := preload("res://art/codigo/terreno/arena.gd")
const Nieve := preload("res://art/codigo/terreno/nieve.gd")
const Hojarasca := preload("res://art/codigo/terreno/hojarasca.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/fringe_sand": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/fringe_snow": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/fringe_leaf": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
## Hasta dónde llega el borde, medido desde el lado de la losa (0..1).
const PROFUNDIDAD := 0.34


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, indice: int) -> Losa:
	var paleta: Array[Color] = _paleta(clave)
	var mascara: int = indice + 1
	var l := Losa.new()
	var onda: Callable = Texturas.ruido_linea(6, 101)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var d: float = _distancia(g, mascara)
			if d >= PROFUNDIDAD:
				continue
			# Probabilidad de grano: 1 en el lado, 0 al fondo del borde; el azar es por píxel (punteado).
			var p: float = 1.0 - d / PROFUNDIDAD
			p = p * p + (float(onda.call(g.x + g.y)) - 0.5) * 0.2
			if Texturas.azar(x, y, 103) < p:
				var n: float = Texturas.azar(x / 2, y, 105)
				l.poner(x, y, paleta[Losa.tono(n * 0.7 + 0.15, paleta.size())])
	return l


func _paleta(clave: String) -> Array[Color]:
	match clave:
		"terrain/fringe_sand":
			return Arena.ARENA
		"terrain/fringe_snow":
			return Nieve.NIEVE
	return Hojarasca.SUELO


## Distancia al lado más cercano de los marcados en la máscara (1 si ninguno).
func _distancia(g: Vector2, mascara: int) -> float:
	var r := 1.0
	if mascara & 1:
		r = minf(r, 1.0 - g.x)
	if mascara & 2:
		r = minf(r, 1.0 - g.y)
	if mascara & 4:
		r = minf(r, g.x)
	if mascara & 8:
		r = minf(r, g.y)
	return r
