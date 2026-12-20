extends RefCounted
## Bordes entre terrenos (`terrain/fringe_sand|snow|leaf|mountain`): 15 losas de 64×32 por terreno. Se dibujan encima de la casilla
## vecina (de menor prioridad) y meten en ella el suelo del terreno que tiene al lado (el mismo dibujo y los mismos colores que
## su losa lisa), recortado por una línea ondulada con degradado de tramado y lengüetas sueltas: así en el lado de contacto
## ambas losas son idénticas (no hay costura) y hacia dentro el terreno se deshace poco a poco. El fotograma es `máscara - 1`
## (la máscara 0 no dibuja nada): bit 1 = el terreno al sureste, 2 = suroeste, 4 = noroeste, 8 = noreste (el mismo orden
## que `ArtVariation.shore_mask`).

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Suelo := preload("res://art/codigo/lib/suelo.gd")
const Arena := preload("res://art/codigo/terreno/arena.gd")
const Nieve := preload("res://art/codigo/terreno/nieve.gd")
const Hojarasca := preload("res://art/codigo/terreno/hojarasca.gd")
const Montana := preload("res://art/codigo/terreno/montana.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/fringe_sand": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/fringe_snow": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/fringe_leaf": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"terrain/fringe_mountain": {"fotogramas": 15, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
## Hasta dónde llega el borde, medido desde el lado de la losa (0..1).
const PROFUNDIDAD := 0.40
## La montaña es una masa angulosa: su borde entra menos pero con más vaivén, para no dibujar una sierra de esquinas de rombo.
const PROFUNDIDAD_MONTANA := 0.34
const ONDA_MONTANA := 2.3

static var _onda: Callable = Texturas.ruido_linea(6, 101)


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, indice: int) -> Losa:
	var mascara: int = indice + 1
	var montana: bool = clave == "terrain/fringe_mountain"
	var hondo: float = PROFUNDIDAD_MONTANA if montana else PROFUNDIDAD
	var l := Losa.new()
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var d: float = distancia(g, mascara, ONDA_MONTANA if montana else 1.0)
			if d + Suelo.umbral(x, y) * 0.16 + (Texturas.azar(x, y, 103) - 0.5) * 0.1 < hondo:
				l.poner(x, y, _suelo(clave, g, x, y))
	return l


static func _suelo(clave: String, g: Vector2, x: int, y: int) -> Color:
	match clave:
		"terrain/fringe_sand":
			return Arena.suelo(g, x, y)
		"terrain/fringe_snow":
			return Nieve.suelo(g, x, y)
		"terrain/fringe_mountain":
			return Montana.suelo(g, x, y)
	return Hojarasca.suelo(g, x, y)


## Distancia al lado más cercano de los marcados en la máscara (1 si ninguno), con el borde ondulado: la onda depende de la
## posición a lo largo del lado, así que continúa igual en la losa de al lado.
static func distancia(g: Vector2, mascara: int, onda: float = 1.0) -> float:
	var r := 1.0
	if mascara & 1:
		r = minf(r, 1.0 - g.x + _lengua(g.y) * onda)
	if mascara & 2:
		r = minf(r, 1.0 - g.y + _lengua(g.x) * onda)
	if mascara & 4:
		r = minf(r, g.x + _lengua(g.y + 0.31) * onda)
	if mascara & 8:
		r = minf(r, g.y + _lengua(g.x + 0.31) * onda)
	return r


static func _lengua(t: float) -> float:
	return (float(_onda.call(t)) - 0.5) * 0.24
