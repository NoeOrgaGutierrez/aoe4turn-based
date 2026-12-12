class_name ArtCatalog
extends RefCounted
## Catálogo de arte (`assets/art/catalog.json`). Solo presentación.

const PATH := "res://assets/art/catalog.json"
const TEAM_SHADER := preload("res://src/ui/art/team_color.gdshader")

var entries: Dictionary = {}
var errors: Array[String] = []
var _textures: Dictionary = {}


static func load_default() -> ArtCatalog:
	var c := ArtCatalog.new()
	c.load_file(PATH)
	return c


func load_file(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		errors.append("no se pudo abrir %s" % path)
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		errors.append("%s no es un objeto JSON" % path)
		return false
	return load_entries(parsed)


func load_entries(d: Dictionary) -> bool:
	errors.clear()
	entries.clear()
	for key in d:
		var e: Variant = d[key]
		if typeof(e) != TYPE_DICTIONARY:
			errors.append("%s: la entrada no es un objeto" % key)
			continue
		var err := validate_entry(e)
		if err != "":
			errors.append("%s: %s" % [key, err])
			continue
		entries[key] = e
	return errors.is_empty()


func has_entry(key: String) -> bool:
	return entries.has(key)


## Devuelve la entrada; falla de forma explícita si la clave no existe.
func get_entry(key: String) -> Dictionary:
	if not entries.has(key):
		push_error("ArtCatalog: clave de arte inexistente '%s'" % key)
		assert(false, "ArtCatalog: clave de arte inexistente '%s'" % key)
		return {}
	return entries[key]


## Textura de la hoja (o de su máscara) de una clave; null si falta el recurso.
func get_texture(key: String, mask: bool = false) -> Texture2D:
	var e: Dictionary = get_entry(key)
	if e.is_empty():
		return null
	var path: String = String(e.get("mask", "")) if mask else String(e["sheet"])
	if path == "":
		return null
	if not _textures.has(path):
		_textures[path] = load(path) as Texture2D
	return _textures[path]


## Material con el color de equipo sobre la máscara de la entrada (null si no tiene máscara).
func team_material(key: String, color: Color) -> ShaderMaterial:
	var mask := get_texture(key, true)
	if mask == null:
		return null
	var m := ShaderMaterial.new()
	m.shader = TEAM_SHADER
	m.set_shader_parameter("team_mask", mask)
	m.set_shader_parameter("team_color", color)
	return m


## Comprueba los campos de una entrada; "" si es válida.
static func validate_entry(e: Dictionary) -> String:
	if typeof(e.get("sheet")) != TYPE_STRING or String(e["sheet"]) == "":
		return "sheet requerido"
	if e.has("mask") and typeof(e["mask"]) != TYPE_STRING:
		return "mask debe ser texto"
	var fs: Variant = e.get("frame_size")
	if typeof(fs) != TYPE_ARRAY or fs.size() != 2 or int(fs[0]) <= 0 or int(fs[1]) <= 0:
		return "frame_size debe ser [ancho, alto] positivos"
	if typeof(e.get("frames")) not in [TYPE_INT, TYPE_FLOAT] or int(e["frames"]) < 1:
		return "frames debe ser >= 1"
	var dirs: int = int(e.get("directions", 0))
	if dirs != 1 and dirs != 8:
		return "directions debe ser 1 u 8"
	if typeof(e.get("fps")) not in [TYPE_INT, TYPE_FLOAT] or float(e["fps"]) <= 0.0:
		return "fps debe ser > 0"
	if typeof(e.get("loop")) != TYPE_BOOL:
		return "loop debe ser booleano"
	var a: Variant = e.get("anchor")
	if typeof(a) != TYPE_ARRAY or a.size() != 2:
		return "anchor debe ser [x, y]"
	if int(a[0]) < 0 or int(a[1]) < 0 or int(a[0]) > int(fs[0]) or int(a[1]) > int(fs[1]):
		return "anchor fuera del fotograma"
	return ""
