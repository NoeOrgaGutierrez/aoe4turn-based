extends RefCounted
## Assets que se dibujan por código: cada script de estas carpetas es uno, con el nombre del archivo.

const CARPETAS: Array[String] = ["unidades", "edificios", "recursos", "terreno", "interfaz"]
## Modelos de guía. No entran en el juego: solo se dibujan para mirarlos y para probar la librería.
const EJEMPLOS := "ejemplos"


## {nombre: ruta del script}
static func lista() -> Dictionary:
	var r := {}
	for c in CARPETAS:
		r.merge(_carpeta(c))
	return r


static func ejemplos() -> Dictionary:
	return _carpeta(EJEMPLOS)


static func _carpeta(c: String) -> Dictionary:
	var r := {}
	var ruta := "res://art/codigo/%s" % c
	if DirAccess.dir_exists_absolute(ruta):
		for f in DirAccess.get_files_at(ruta):
			if f.ends_with(".gd"):
				r[f.get_basename()] = ruta.path_join(f)
	return r
