extends "res://tests/base_test.gd"
## Calidad automática de los fotogramas del catálogo (014, FR-010, R5).
## Por celda: no vacía; salvo `ground/`, sin píxeles opacos en el borde (recorte); el `anchor`
## cae dentro del fotograma. En pixel art estricto (SC-009, R6): alfa solo 0 o 255; y en `unit/`, como máximo
## MAX_COLORS colores distintos por personaje (todas sus animaciones juntas). Los iconos y paneles de `ui/` pueden ocupar toda su celda
## (decisión D2 pendiente de Noe): se les exime del chequeo de borde, no del de celda vacía.

const OPAQUE := 0.5
## Categorías cuyas celdas pueden llegar al borde.
const EDGE_EXEMPT: Array[String] = ["ground", "ui"]
## Prefijos de claves exentos mientras su arte antiguo no se sustituya. Ya no queda ninguno (014).
const LEGACY_PREFIXES: Array[String] = []
## Tope de colores por personaje; debe coincidir con `MAX_COLORES` de art/codigo/lib/validacion.gd.
const MAX_COLORS := 48
const Validacion := preload("res://art/codigo/lib/validacion.gd")
## Categorías a las que se exige pixel art estricto (alfa binario).
const PIXEL_ART_CATEGORIES: Array[String] = ["unit", "building", "resource", "terrain"]
## Claves exentas del alfa binario: la niebla es un velo con opacidad parcial (007, US5a).
const ALPHA_EXEMPT: Array[String] = ["terrain/fog"]
## Hojas del aldeano con el dibujo anterior, que usa otra paleta: no cuentan para el tope de colores del personaje
## hasta que la 017 (US2) las redibuje. Quitar esta lista entonces.
const LEGACY_COLOR_KEYS: Array[String] = [
	"unit/villager_chop", "unit/villager_mine", "unit/villager_build", "unit/villager_berries", "unit/villager_farm",
]


func _category(key: String) -> String:
	return key.get_slice("/", 0)


func _edge_checked(key: String) -> bool:
	if key.ends_with("_tramos"):
		return false # las piezas de muralla llegan al borde para empalmar con la casilla vecina
	if _category(key) in EDGE_EXEMPT:
		return false
	for p in LEGACY_PREFIXES:
		if key.begins_with(p):
			return false
	return true


func _pixel_art_checked(key: String) -> bool:
	if not (_category(key) in PIXEL_ART_CATEGORIES) or key in ALPHA_EXEMPT:
		return false
	for p in LEGACY_PREFIXES:
		if key.begins_with(p):
			return false
	return true


## Personaje de una clave `unit/<personaje>_<animación>`.
func _character(key: String) -> String:
	return "%s/%s" % [_category(key), key.get_slice("/", 1).get_slice("_", 0)]


## Recorre los píxeles de `img`: devuelve {bad_alpha: int, colors: Dictionary} (colores de los
## píxeles opacos; la clave es el color como entero RGB de 24 bits).
func _pixel_art_stats(img: Image) -> Dictionary:
	var bad_alpha := 0
	var colors := {}
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			var a8: int = roundi(c.a * 255.0)
			if a8 != 0 and a8 != 255:
				bad_alpha += 1
			if a8 > 0:
				colors[(c.r8 << 16) | (c.g8 << 8) | c.b8] = true
	return {"bad_alpha": bad_alpha, "colors": colors}


## Devuelve {empty: bool, edge: bool} para la celda (cx, cy) de la hoja.
func _inspect_cell(img: Image, fs: Vector2i, cx: int, cy: int) -> Dictionary:
	var x0: int = cx * fs.x
	var y0: int = cy * fs.y
	var any_pixel := false
	var edge := false
	for y in fs.y:
		for x in fs.x:
			if img.get_pixel(x0 + x, y0 + y).a <= 0.0:
				continue
			any_pixel = true
			var on_edge: bool = x == 0 or y == 0 or x == fs.x - 1 or y == fs.y - 1
			if on_edge and img.get_pixel(x0 + x, y0 + y).a > OPAQUE:
				edge = true
	return {"empty": not any_pixel, "edge": edge}


func test_every_cell_is_non_empty_and_not_clipped() -> void:
	var c := ArtCatalog.load_default()
	assert_true(c.entries.size() > 0, "catálogo no vacío")
	for key: String in c.entries:
		var e: Dictionary = c.entries[key]
		var tex: Texture2D = c.get_texture(key)
		if tex == null:
			continue # test_art_catalog ya avisa de PNG ausentes
		var img: Image = tex.get_image()
		var fs := Vector2i(int(e["frame_size"][0]), int(e["frame_size"][1]))
		var check_edge: bool = _edge_checked(key)
		for d in int(e["directions"]):
			for f in int(e["frames"]):
				var r := _inspect_cell(img, fs, f, d)
				assert_true(not bool(r["empty"]), "%s: celda vacía (dirección %d, fotograma %d)" % [key, d, f])
				if check_edge:
					assert_true(not bool(r["edge"]),
						"%s: píxeles opacos en el borde (dirección %d, fotograma %d)" % [key, d, f])


func test_anchor_is_inside_the_frame() -> void:
	var c := ArtCatalog.load_default()
	for key: String in c.entries:
		var e: Dictionary = c.entries[key]
		var a: Array = e["anchor"]
		var fs: Array = e["frame_size"]
		assert_true(int(a[0]) >= 0 and int(a[1]) >= 0, "%s: anclaje con coordenadas negativas" % key)
		assert_true(int(a[0]) <= int(fs[0]) and int(a[1]) <= int(fs[1]), "%s: anclaje fuera del fotograma" % key)


## Cada edificio se apoya dentro de su huella (data/buildings.json) sin invadir casillas vecinas (SC-005).
func test_buildings_stay_inside_their_footprint() -> void:
	var c := ArtCatalog.load_default()
	var defs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/buildings.json"))
	for key: String in c.entries:
		if _category(key) != "building":
			continue
		var kind := ""
		for k: String in defs:
			if key.get_slice("/", 1).begins_with(k):
				kind = k
		assert_true(kind != "", "%s: edificio sin datos" % key)
		if kind == "":
			continue
		var e: Dictionary = c.entries[key]
		var half := Vector2(int(defs[kind]["size"][0]) * 32.0, int(defs[kind]["size"][1]) * 16.0)
		var fs := Vector2i(int(e["frame_size"][0]), int(e["frame_size"][1]))
		var anchor := Vector2(float(e["anchor"][0]), float(e["anchor"][1]))
		var img: Image = c.get_texture(key).get_image()
		for f in int(e["frames"]):
			var outside := 0
			for y in fs.y:
				for x in fs.x:
					if img.get_pixel(f * fs.x + x, y).a <= 0.0:
						continue
					var d := (Vector2(x + 0.5, y + 0.5) - anchor).abs() / half
					# Por encima del centro solo se limita el ancho: ahí sube el edificio.
					if d.x > 1.0 or (y >= anchor.y and d.x + d.y > 1.0):
						outside += 1
			assert_eq(outside, 0, "%s: píxeles fuera de la huella (fotograma %d)" % [key, f])


## El detector funciona: una celda vacía y otra con el borde ocupado se distinguen de una correcta.
func test_cell_inspection_detects_empty_and_clipped() -> void:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	var fs := Vector2i(8, 8)
	var r := _inspect_cell(img, fs, 0, 0)
	assert_true(bool(r["empty"]), "celda transparente = vacía")
	img.set_pixel(4, 4, Color(1, 1, 1, 1))
	r = _inspect_cell(img, fs, 0, 0)
	assert_true(not bool(r["empty"]) and not bool(r["edge"]), "píxel interior = correcta")
	img.set_pixel(0, 3, Color(1, 1, 1, 1))
	r = _inspect_cell(img, fs, 0, 0)
	assert_true(bool(r["edge"]), "píxel opaco en el borde = recorte")


## Pixel art estricto: alfa solo 0 o 255 y, en `unit/`, ≤ MAX_COLORS colores por personaje (SC-009).
func test_world_art_is_strict_pixel_art() -> void:
	var c := ArtCatalog.load_default()
	var per_character := {}
	for key: String in c.entries:
		if not _pixel_art_checked(key) or c.entries[key].get("render", "") == "3d":
			continue # los modelos 3D fotografiados llevan sombra y bordes suaves
		var tex: Texture2D = c.get_texture(key)
		if tex == null:
			continue
		var stats := _pixel_art_stats(tex.get_image())
		assert_eq(int(stats["bad_alpha"]), 0, "%s: píxeles con alfa distinto de 0 y 255" % key)
		if _category(key) != "unit" or key in LEGACY_COLOR_KEYS:
			continue
		var who := _character(key)
		if not per_character.has(who):
			per_character[who] = {}
		per_character[who].merge(stats["colors"])
	for who: String in per_character:
		var n: int = per_character[who].size()
		assert_true(n <= MAX_COLORS, "%s: %d colores distintos (máximo %d)" % [who, n, MAX_COLORS])


## El detector de pixel art distingue alfa intermedio y cuenta colores.
func test_pixel_art_detector() -> void:
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, Color8(10, 20, 30, 255))
	img.set_pixel(1, 0, Color8(10, 20, 30, 255))
	img.set_pixel(2, 0, Color8(200, 20, 30, 255))
	var s := _pixel_art_stats(img)
	assert_eq(int(s["bad_alpha"]), 0, "alfa 0/255 = correcto")
	assert_eq((s["colors"] as Dictionary).size(), 2, "dos colores distintos")
	img.set_pixel(3, 3, Color8(10, 20, 30, 128))
	s = _pixel_art_stats(img)
	assert_eq(int(s["bad_alpha"]), 1, "alfa intermedio detectado")
	assert_eq(_character("unit/villager_walk_wood"), "unit/villager", "personaje de la clave")
	assert_true(_pixel_art_checked("unit/villager_idle"), "el aldeano ya es pixel art")
	assert_true(_pixel_art_checked("unit/scout_walk"), "el explorador es pixel art")
	assert_eq(_character("unit/scout_walk"), "unit/scout", "personaje del explorador")
	assert_true(not _pixel_art_checked("terrain/fog"), "la niebla es un velo semitransparente")
	assert_true(_pixel_art_checked("building/house"), "los edificios ya son pixel art")
	assert_true(not _pixel_art_checked("ui/flag"), "la interfaz queda fuera")


func test_new_unit_portraits_may_fill_their_cells() -> void:
	for id: String in ["clubman", "crossbowman", "slinger", "swordsman"]:
		assert_true(Validacion.retrato_de_unidad("res://assets/art/ui/portrait_%s.png" % id),
			"portrait_%s debe reconocerse como retrato de unidad" % id)
