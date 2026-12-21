extends RefCounted

const Modelo := preload("res://art/codigo/lib/centro_urbano_francia.gd")
const B := Modelo.B
var edad: int = 1


func hojas() -> Dictionary:
	return B.hojas("francia", edad)


func fotograma(clave: String, _direccion: int, i: int) -> B.Lienzo:
	return Modelo.fotograma(edad, clave, i)
