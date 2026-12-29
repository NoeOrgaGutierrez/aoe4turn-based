extends RefCounted
## Centro urbano de la Edad de la Polvora: bastion de piedra artillado.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Modelo := preload("res://art/codigo/lib/centro_urbano_epocas_tardias.gd")


func hojas() -> Dictionary:
	return Modelo.hojas(4)


func fotograma(clave: String, _direccion: int, i: int) -> Lienzo:
	return Modelo.fotograma(4, clave, i)
