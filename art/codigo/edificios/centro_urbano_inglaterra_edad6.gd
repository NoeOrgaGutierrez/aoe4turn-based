extends RefCounted

const Modelo := preload("res://art/codigo/lib/centro_urbano_inglaterra.gd")
const Lienzo := preload("res://art/codigo/lib/lienzo.gd")

func hojas() -> Dictionary:
	return Modelo.hojas(6)

func fotograma(clave: String, _direccion: int, i: int) -> Lienzo:
	return Modelo.fotograma(6, clave, i)
