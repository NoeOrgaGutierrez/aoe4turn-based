extends "res://tests/base_test.gd"
## Calidad automática de los fotogramas del catálogo (014, FR-010, R5).
## Por celda: no vacía; salvo `terrain/`, sin píxeles opacos en el borde (recorte); el `anchor`
## cae dentro del fotograma. En `unit/` (pixel art, SC-009, R6): alfa solo 0 o 255 y como máximo
## MAX_COLORS colores distintos por personaje (todas sus animaciones juntas). Los iconos y paneles de `ui/` pueden ocupar toda su celda
## (decisión D2 pendiente de Noe): se les exime del chequeo de borde, no del de celda vacía.

const OPAQUE := 0.5
## Categorías cuyas celdas pueden llegar al borde.
const EDGE_EXEMPT: Array[String] = ["terrain", "ui"]
## Arte de la 006 aún no sustituido: recorta en el borde. Cada historia de 014 borra su línea al
## regenerar su arte (US1: unit/, US2: building/ ya migrados), de modo que el chequeo se activa por fases.
const LEGACY_PREFIXES: Array[String] = []
## Tope de colores por personaje; debe coincidir con `MAX_COLORS` de art/style.py.
const MAX_COLORS := 32
## Categorías a las que se exige pixel art estricto (alfa binario y pocos colores).
const PIXEL_ART_CATEGORIES: Array[String] = ["unit", "building"]
## Margen en px del chequeo de huella (el contorno de 1 px y el redondeo de la base).
const FOOTPRINT_TOLERANCE := 1.0


func _category(key: String) -> String:
	return key.get_slice("/", 0)


func _edge_checked(key: String) -> bool:
	if _category(key) in EDGE_EXEMPT:
		return false
	for p in LEGACY_PREFIXES:
		if key.begins_with(p):
			return false
	return true


func _pixel_art_checked(key: String) -> bool:
	if not (_category(key) in PIXEL_ART_CATEGORIES):
		return false
	for p in LEGACY_PREFIXES:
		if key.begins_with(p):
			return false
	return true


## Personaje de una clave `unit/<personaje>_<animación>`.
## Los edificios se comprueban hoja a hoja (sus claves llevan guiones bajos: `town_center_anim`).
func _character(key: String) -> String:
	if _category(key) == "building":
		return key
	return "%s/%s" % [_category(key), key.get_slice("/", 1).get_slice("_", 0)]


## Tipo de edificio de una clave `building/<tipo>[_anim|_<estado>]`: el nombre más largo de
## `data/buildings.json` que es prefijo del nombre; "" si no hay.
func _building_type(key: String, sizes: Dictionary) -> String:
	var name: String = key.get_slice("/", 1)
	var best := ""
	for t: String in sizes:
		if (name == t or name.begins_with(t + "_")) and t.length() > best.length():
			best = t
	return best


func _building_sizes() -> Dictionary:
	var f := FileAccess.open("res://data/buildings.json", FileAccess.READ)
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	var out := {}
	for t: String in data:
		var s: Array = data[t]["size"]
		out[t] = Vector2i(int(s[0]), int(s[1]))
	return out


## Cuenta los píxeles opacos de la celda (cx, cy) fuera de la huella de `size` casillas: el rombo
## del suelo centrado en `anchor` (mitad inferior) y el ancho de la huella (el resto). El volumen
## puede subir sobre el rombo, pero no salirse de sus lados.
func _pixels_outside_footprint(img: Image, fs: Vector2i, anchor: Vector2, size: Vector2i, cx: int, cy: int) -> int:
	var n: int = size.x + size.y
	var half_w: float = n * 16.0
	var half_h: float = n * 8.0
	var bad := 0
	for y in fs.y:
		for x in fs.x:
			if img.get_pixel(cx * fs.x + x, cy * fs.y + y).a <= 0.0:
				continue
			var dx: float = absf(x + 0.5 - anchor.x)
			var dy: float = y + 0.5 - anchor.y
			if dx > half_w + FOOTPRINT_TOLERANCE:
				bad += 1
			elif dy > 0.0 and dx / 2.0 + dy > half_h + FOOTPRINT_TOLERANCE:
				bad += 1
	return bad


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


## Pixel art estricto en `unit/`: alfa solo 0 o 255 y ≤ MAX_COLORS colores por personaje (SC-009).
func test_units_are_strict_pixel_art() -> void:
	var c := ArtCatalog.load_default()
	var per_character := {}
	for key: String in c.entries:
		if not _pixel_art_checked(key):
			continue
		var tex: Texture2D = c.get_texture(key)
		if tex == null:
			continue
		var stats := _pixel_art_stats(tex.get_image())
		assert_eq(int(stats["bad_alpha"]), 0, "%s: píxeles con alfa distinto de 0 y 255" % key)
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
	assert_true(_pixel_art_checked("building/house"), "los edificios ya son pixel art")
	assert_eq(_character("building/town_center_anim"), "building/town_center_anim", "edificio: hoja a hoja")
	assert_true(not _pixel_art_checked("terrain/water"), "el terreno aún no es pixel art")


## Cada edificio ocupa exactamente su huella: ningún píxel opaco fuera del rombo de su tamaño
## (casillas de `data/buildings.json`) ni invade las casillas vecinas (SC-005, FR-010).
func test_buildings_stay_within_their_footprint() -> void:
	var c := ArtCatalog.load_default()
	var sizes := _building_sizes()
	var checked := 0
	for key: String in c.entries:
		if _category(key) != "building":
			continue
		var t := _building_type(key, sizes)
		assert_true(t != "", "%s: tipo de edificio desconocido" % key)
		if t == "":
			continue
		var tex: Texture2D = c.get_texture(key)
		if tex == null:
			continue
		var e: Dictionary = c.entries[key]
		var fs := Vector2i(int(e["frame_size"][0]), int(e["frame_size"][1]))
		var anchor := Vector2(float(e["anchor"][0]), float(e["anchor"][1]))
		var img: Image = tex.get_image()
		for f in int(e["frames"]):
			var bad := _pixels_outside_footprint(img, fs, anchor, sizes[t], f, 0)
			assert_eq(bad, 0, "%s: %d píxeles fuera de la huella (fotograma %d)" % [key, bad, f])
		checked += 1
	assert_true(checked >= 6, "se comprueban los edificios del catálogo")


## El detector de huella distingue un píxel dentro de la huella de otro que invade una vecina.
func test_footprint_detector() -> void:
	var fs := Vector2i(128, 160)
	var anchor := Vector2(64.0, 128.0)
	var img := Image.create(fs.x, fs.y, false, Image.FORMAT_RGBA8)
	img.set_pixel(64, 128, Color(1, 1, 1, 1))   # centro de la huella
	img.set_pixel(64, 40, Color(1, 1, 1, 1))    # volumen sobre el rombo
	assert_eq(_pixels_outside_footprint(img, fs, anchor, Vector2i(2, 2), 0, 0), 0, "dentro de la huella")
	img.set_pixel(5, 150, Color(1, 1, 1, 1))    # esquina inferior izquierda: casilla vecina
	assert_eq(_pixels_outside_footprint(img, fs, anchor, Vector2i(2, 2), 0, 0), 1, "fuera del rombo")
