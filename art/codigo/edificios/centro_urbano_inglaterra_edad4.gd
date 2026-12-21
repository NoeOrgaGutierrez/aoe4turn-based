extends RefCounted

const Modelo := preload("res://art/codigo/lib/centro_urbano_inglaterra.gd")
const Lienzo := preload("res://art/codigo/lib/lienzo.gd")

func hojas() -> Dictionary:
	return Modelo.hojas(4)

func fotograma(clave: String, _direccion: int, i: int) -> Lienzo:
	return Modelo.fotograma(4, clave, i)
