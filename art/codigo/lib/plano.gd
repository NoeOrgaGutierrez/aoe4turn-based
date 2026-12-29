extends RefCounted
## Lienzo plano de píxeles para la interfaz (paneles de 9 trozos): se pinta píxel a píxel, sin proyección ni contorno
## automático. Tiene la misma interfaz que `Lienzo` para `Hoja.dibujar`: `resolver()` y `visibles`.

var ancho: int
var alto: int
var visibles: Dictionary = {}
var _img: Image


func _init(p_ancho: int, p_alto: int) -> void:
	ancho = p_ancho
	alto = p_alto
	_img = Image.create_empty(ancho, alto, false, Image.FORMAT_RGBA8)


func poner(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < ancho and y < alto:
		_img.set_pixel(x, y, c)


## Rectángulo relleno de x0..x1 y y0..y1, ambos incluidos.
func rect(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			poner(x, y, c)


## [hoja, máscara de equipo (vacía)].
func resolver() -> Array[Image]:
	var n := 0
	for y in alto:
		for x in ancho:
			if _img.get_pixel(x, y).a > 0.0:
				n += 1
	visibles = {"panel": n}
	return [_img, Image.create_empty(ancho, alto, false, Image.FORMAT_RGBA8)]
