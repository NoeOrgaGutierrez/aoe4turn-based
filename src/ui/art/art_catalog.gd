class_name ArtCatalog
extends RefCounted
## Catálogo de arte (`assets/art/catalog.json`). Solo presentación.

const PATH := "res://assets/art/catalog.json"
const TEAM_SHADER := preload("res://src/ui/art/team_color.gdshader")

var entries: Dictionary = {}
var errors: Array[String] = []
var _textures: Dictionary = {}
var _portraits: Dictionary = {}
var _team_textures: Dictionary = {}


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


## Lo que ocupa en el mundo el dibujo de una clave puesto en `pos`; vacío si no existe. Los modelos 3D dicen qué parte del
## fotograma es el objeto, sin su sombra (`body`).
func body_rect(key: String, pos: Vector2) -> Rect2:
	if not has_entry(key):
		return Rect2()
	var e: Dictionary = get_entry(key)
	var body: Array = e.get("body", [0, 0, e["frame_size"][0], e["frame_size"][1]])
	return Rect2(pos + Vector2(int(body[0]) - int(e["anchor"][0]), int(body[1]) - int(e["anchor"][1])),
		Vector2(int(body[2]), int(body[3])))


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


## Hoja con el color de equipo ya aplicado sobre su máscara (misma fórmula que `team_color.gdshader`).
## Sirve para dibujar con `draw_texture_rect_region` dentro del orden de profundidad, donde no se
## puede cambiar de material a mitad de dibujo. Se cachea por clave y color; sin máscara, la hoja.
func team_texture(key: String, color: Color) -> Texture2D:
	var base := get_texture(key)
	var mask := get_texture(key, true)
	if base == null or mask == null:
		return base
	var id := "%s|%s" % [key, color.to_html()]
	if not _team_textures.has(id):
		var img: Image = base.get_image().duplicate()
		var m: Image = mask.get_image().duplicate()
		for i: Image in [img, m]:
			if i.is_compressed():
				i.decompress()
		img.convert(Image.FORMAT_RGBA8)
		m.convert(Image.FORMAT_LA8)
		# Byte a byte y saltando lo que no se tiñe, de cuatro en cuatro píxeles: una hoja de unidad tiene más de un millón.
		var px: PackedByteArray = img.get_data()
		var mp: PackedByteArray = m.get_data()
		mp.resize(ceili(mp.size() / 8.0) * 8)
		var fours: PackedInt64Array = mp.to_int64_array()
		var k := [color.r * 1.6, color.g * 1.6, color.b * 1.6]
		for q in fours.size():
			if fours[q] == 0:
				continue
			for i in range(q * 4, q * 4 + 4):
				var w: int = mp[i * 2 + 1]
				if w == 0:
					continue
				for c in 3:
					var v: int = px[i * 4 + c]
					px[i * 4 + c] = roundi(lerpf(v, minf(v * k[c], 255.0), w / 255.0))
		img = Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, px)
		_team_textures[id] = ImageTexture.create_from_image(img)
	return _team_textures[id]


## Dibujo de un modelo 3D para un panel o un botón: su último fotograma, recortado, con el color del jugador y reducido a `px`
## píxeles de lado con buen filtro. Se cachea.
func portrait_texture(key: String, color: Color, px: int) -> Texture2D:
	var id := "%s|%s|%d" % [key, color.to_html(), px]
	if not _portraits.has(id):
		var e: Dictionary = get_entry(key)
		var sheet: Texture2D = team_texture(key, color)
		if e.is_empty() or sheet == null:
			return null
		var cell := Vector2i(int(e["frame_size"][0]), int(e["frame_size"][1]))
		var img: Image = sheet.get_image().get_region(Rect2i(Vector2i((int(e["frames"]) - 1) * cell.x, 0), cell))
		if not key.begins_with("ui/"): # un edificio llega con aire alrededor; un retrato ya viene encuadrado
			var used: Rect2i = img.get_used_rect()
			var side: int = maxi(used.size.x, used.size.y)
			var square := Image.create_empty(side, side, false, img.get_format())
			square.blit_rect(img, used, Vector2i((side - used.size.x) / 2, side - used.size.y))
			img = square
		img.resize(px, px, Image.INTERPOLATE_LANCZOS)
		_portraits[id] = ImageTexture.create_from_image(img)
	return _portraits[id]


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
