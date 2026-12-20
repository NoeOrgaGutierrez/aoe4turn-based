extends RefCounted
## Centro urbano de la Edad Industrial: fabrica de ladrillo, ventanas, reloj y chimenea humeante.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Modelo := preload("res://art/codigo/lib/centro_urbano_epocas_tardias.gd")


func hojas() -> Dictionary:
	return Modelo.hojas(5)


func fotograma(clave: String, _direccion: int, i: int) -> Lienzo:
	return Modelo.fotograma(5, clave, i)
