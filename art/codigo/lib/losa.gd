extends RefCounted
## Losa de terreno: un rombo de 64×32 pintado píxel a píxel, sin contorno (las losas se tocan y deben enlazar).
##
## Coordenadas de losa (gx, gy) de 0 a 1: gx crece hacia el sureste (+x del mapa) y gy hacia el suroeste (+y). Todo lo que
## sea función periódica de ellas (`Texturas.ruido_periodico`) enlaza sin costura con la losa vecina.
## Tiene la misma interfaz que `Lienzo` para `Hoja.dibujar`: `resolver()` y `visibles`.

const ANCHO := 64
const ALTO := 32
## Tonos del césped, de oscuro a claro. Los comparten la hierba, la orilla del agua y la tierra de borde.
const HIERBA: Array[Color] = [Color8(78, 118, 52), Color8(90, 132, 56), Color8(102, 146, 62), Color8(116, 160, 68),
	Color8(132, 174, 78)]

var visibles: Dictionary = {}
var _img := Image.create_empty(ANCHO, ALTO, false, Image.FORMAT_RGBA8)


## ¿Cae el píxel dentro del rombo? Filas de 2, 6, 10... 62 píxeles y otra vez a la inversa: encaja con la casilla del juego.
static func dentro(x: int, y: int) -> bool:
	return absf(x + 0.5 - ANCHO / 2.0) / (ANCHO / 2.0) + absf(y + 0.5 - ALTO / 2.0) / (ALTO / 2.0) <= 1.0


## Coordenadas de losa del píxel (centro del píxel).
static func coords(x: int, y: int) -> Vector2:
	var dx: float = (x + 0.5 - ANCHO / 2.0) / (ANCHO / 2.0)
	var dy: float = (y + 0.5 - ALTO / 2.0) / (ALTO / 2.0)
	return Vector2((dx + dy) / 2.0 + 0.5, 0.5 - (dx - dy) / 2.0)


## Distancia (0..1) del píxel al borde del rombo.
static func al_borde(x: int, y: int) -> float:
	var g := coords(x, y)
	return minf(minf(g.x, 1.0 - g.x), minf(g.y, 1.0 - g.y))


## Tono 0..n-1 de una rampa a partir de un valor 0..1.
static func tono(v: float, n: int) -> int:
	return clampi(int(v * n), 0, n - 1)


## `n` puntos de la losa elegidos con semilla fija, a más de `margen` (0..1) del borde y a `sep` píxeles unos de otros.
static func puntos(semilla: int, n: int, margen: float, sep: float) -> Array[Vector2i]:
	const Texturas := preload("res://art/codigo/lib/texturas.gd")
	var r: Array[Vector2i] = []
	var k := 0
	while r.size() < n and k < 4000:
		var p := Vector2i(int(Texturas.azar(k, 1, semilla) * ANCHO), int(Texturas.azar(k, 2, semilla) * ALTO))
		k += 1
		if not dentro(p.x, p.y) or al_borde(p.x, p.y) < margen:
			continue
		var libre := true
		for q: Vector2i in r:
			if Vector2(p - q).length() < sep:
				libre = false
		if libre:
			r.append(p)
	return r


func poner(x: int, y: int, c: Color) -> void:
	if dentro(x, y):
		_img.set_pixel(x, y, c)


func leer(x: int, y: int) -> Color:
	return _img.get_pixel(x, y)


## [hoja, máscara de equipo (vacía)].
func resolver() -> Array[Image]:
	var n := 0
	for y in ALTO:
		for x in ANCHO:
			if _img.get_pixel(x, y).a > 0.0:
				n += 1
	visibles = {"suelo": n}
	return [_img, Image.create_empty(ANCHO, ALTO, false, Image.FORMAT_RGBA8)]
