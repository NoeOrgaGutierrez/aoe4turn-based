extends RefCounted
## Centro urbano de la Edad del Hierro: fortaleza almenada con torres, porton y estandarte.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Modelo := preload("res://art/codigo/lib/centro_urbano_epocas_tardias.gd")


func hojas() -> Dictionary:
	return Modelo.hojas(3)


func fotograma(clave: String, _direccion: int, i: int) -> Lienzo:
	return Modelo.fotograma(3, clave, i)
