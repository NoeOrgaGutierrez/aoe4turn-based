extends RefCounted

const Modelo := preload("res://art/codigo/lib/centro_urbano_mongolia.gd")
const B := Modelo.B
var edad: int = 1


func hojas() -> Dictionary:
	return B.hojas("mongolia", edad)


func fotograma(clave: String, _direccion: int, i: int) -> B.Lienzo:
	return Modelo.fotograma(edad, clave, i)
