extends RefCounted
## Centro urbano de la Edad Moderna: puesto de mando de hormigon con helipuerto, radar y antenas.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Modelo := preload("res://art/codigo/lib/centro_urbano_epocas_tardias.gd")


func hojas() -> Dictionary:
	return Modelo.hojas(6)


func fotograma(clave: String, _direccion: int, i: int) -> Lienzo:
	return Modelo.fotograma(6, clave, i)
