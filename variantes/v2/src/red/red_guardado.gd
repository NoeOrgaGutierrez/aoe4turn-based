class_name RedGuardado
extends RefCounted
## Lo que el navegador recuerda de las partidas en red (#230): la ficha de cada sala (para volver), con quién se juega
## y en qué turno iba (`user://red.cfg`), y una copia del estado del inicio del último turno visto por sala
## (`user://red/<clave>.json`), para no reconstruir la partida desde el turno 1 al volver.

static var archivo: String = "user://red.cfg"
static var carpeta: String = "user://red"


static func clave(prefijo: String, codigo: String) -> String:
	return ("%s_%s" % [prefijo, codigo]) if prefijo != "" else codigo


## Guarda o actualiza los datos de una sala (los campos que vengan).
static func recordar(prefijo: String, codigo: String, datos: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.load(archivo)
	var k: String = clave(prefijo, codigo)
	cfg.set_value(k, "prefijo", prefijo)
	cfg.set_value(k, "codigo", codigo)
	for campo: String in datos:
		cfg.set_value(k, campo, datos[campo])
	cfg.set_value(k, "tocada", int(Time.get_unix_time_from_system()))
	cfg.save(archivo)


## Datos de una sala ({} si no se conoce).
static func sala(prefijo: String, codigo: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(archivo) != OK:
		return {}
	var k: String = clave(prefijo, codigo)
	if not cfg.has_section(k):
		return {}
	var out: Dictionary = {}
	for campo in cfg.get_section_keys(k):
		out[campo] = cfg.get_value(k, campo)
	return out


## Salas de este prefijo, la más reciente primero: [{codigo, ficha, plaza, amigo, turno, ...}].
static func salas(prefijo: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cfg := ConfigFile.new()
	if cfg.load(archivo) != OK:
		return out
	for k in cfg.get_sections():
		if String(cfg.get_value(k, "prefijo", "")) != prefijo or String(cfg.get_value(k, "ficha", "")) == "":
			continue
		var d: Dictionary = {}
		for campo in cfg.get_section_keys(k):
			d[campo] = cfg.get_value(k, campo)
		out.append(d)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("tocada", 0)) > int(b.get("tocada", 0)))
	return out


static func olvidar(prefijo: String, codigo: String) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(archivo) == OK and cfg.has_section(clave(prefijo, codigo)):
		cfg.erase_section(clave(prefijo, codigo))
		cfg.save(archivo)
	borrar_estado(prefijo, codigo)


static func _ruta_estado(prefijo: String, codigo: String) -> String:
	return "%s/%s.json" % [carpeta, clave(prefijo, codigo)]


## Copia del estado del inicio del turno `turno` (lo que da `GameState.to_dict()`), con las jugadas que ya lleva dentro.
static func guardar_estado(prefijo: String, codigo: String, turno: int, estado: Dictionary, jugadas: int = 0) -> void:
	DirAccess.make_dir_recursive_absolute(carpeta)
	var f := FileAccess.open(_ruta_estado(prefijo, codigo), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"turno": turno, "estado": estado, "jugadas": jugadas}))


## {turno, estado, jugadas} guardados, o {} si no hay o no se leen.
static func leer_estado(prefijo: String, codigo: String) -> Dictionary:
	var ruta: String = _ruta_estado(prefijo, codigo)
	if not FileAccess.file_exists(ruta):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(ruta)) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	if not d.get("estado") is Dictionary or not d.has("jugadas"): # sin ese número es de una versión anterior
		return {}
	return {"turno": int(d.get("turno", 0)), "estado": d["estado"], "jugadas": int(d["jugadas"])}


static func borrar_estado(prefijo: String, codigo: String) -> void:
	var ruta: String = _ruta_estado(prefijo, codigo)
	if FileAccess.file_exists(ruta):
		DirAccess.remove_absolute(ruta)
