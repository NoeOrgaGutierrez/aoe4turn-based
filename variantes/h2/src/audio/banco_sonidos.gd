class_name BancoSonidos
extends RefCounted
## Banco de efectos de sonido: grabaciones de `assets/audio/<nombre>_<n>.ogg` (fuentes y licencias en `CREDITS.md`; las monta
## `audio/codigo/montar.py`). Un sonido puede tener varias variantes y suena una al azar, sin repetir la última. Todas están al
## mismo volumen y se mezclan con `Sonidos.DATOS[nombre].db`.

const CARPETA := "res://assets/audio/"

static var _variantes: Dictionary = {} # nombre -> Array[AudioStream]
static var _ultima: Dictionary = {}


## Variantes de `nombre` (cacheadas); vacío si no existe.
static func variantes(nombre: StringName) -> Array[AudioStream]:
	if not _variantes.has(nombre):
		var lista: Array[AudioStream] = []
		while Sonidos.existe(nombre) and ResourceLoader.exists("%s%s_%d.ogg" % [CARPETA, nombre, lista.size() + 1]):
			lista.append(load("%s%s_%d.ogg" % [CARPETA, nombre, lista.size() + 1]))
		_variantes[nombre] = lista
	return _variantes[nombre]


## Una variante de `nombre` al azar; `null` si no existe.
static func obtener(nombre: StringName) -> AudioStream:
	var lista: Array[AudioStream] = variantes(nombre)
	if lista.is_empty():
		return null
	var i: int = randi() % lista.size()
	if lista.size() > 1 and i == int(_ultima.get(nombre, -1)):
		i = (i + 1) % lista.size()
	_ultima[nombre] = i
	return lista[i]
