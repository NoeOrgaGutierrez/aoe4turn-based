extends "res://tests/base_test.gd"
## Calidad automática de los fotogramas del catálogo (014, FR-010, R5).
## Por celda: no vacía; salvo `terrain/`, sin píxeles opacos en el borde (recorte); el `anchor`
## cae dentro del fotograma. Los iconos y paneles de `ui/` pueden ocupar toda su celda
## (decisión D2 pendiente de Noe): se les exime del chequeo de borde, no del de celda vacía.

const OPAQUE := 0.5
## Categorías cuyas celdas pueden llegar al borde.
const EDGE_EXEMPT: Array[String] = ["terrain", "ui"]
## Arte de la 006 aún no sustituido: recorta en el borde. Cada historia de 014 borra su línea al
## regenerar su arte (US1: unit/, US2: building/), de modo que el chequeo se activa por fases.
const LEGACY_PREFIXES: Array[String] = ["unit/villager_", "building/"]


func _category(key: String) -> String:
	return key.get_slice("/", 0)


func _edge_checked(key: String) -> bool:
	if _category(key) in EDGE_EXEMPT:
		return false
	for p in LEGACY_PREFIXES:
		if key.begins_with(p):
			return false
	return true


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
