extends "res://tests/base_test.gd"
## Tests de 006 (catálogo de arte): validación de entradas e integridad con las hojas PNG.


func _entry() -> Dictionary:
	return {
		"sheet": "res://assets/art/terrain/grass_0.png", "frame_size": [64, 32], "frames": 1,
		"directions": 1, "fps": 1.0, "loop": false, "anchor": [32, 16],
	}


func test_valid_entry_accepted() -> void:
	assert_eq(ArtCatalog.validate_entry(_entry()), "")


func test_invalid_entries_rejected() -> void:
	var e := _entry()
	e["directions"] = 4
	assert_true(ArtCatalog.validate_entry(e) != "", "directions 4 rechazado")
	e = _entry()
	e["anchor"] = [100, 16]
	assert_true(ArtCatalog.validate_entry(e) != "", "anclaje fuera del fotograma")
	e = _entry()
	e["frames"] = 0
	assert_true(ArtCatalog.validate_entry(e) != "", "0 fotogramas")
	e = _entry()
	e.erase("sheet")
	assert_true(ArtCatalog.validate_entry(e) != "", "sin hoja")
	e = _entry()
	e["fps"] = 0
	assert_true(ArtCatalog.validate_entry(e) != "", "fps 0")


func test_directions_8_accepted() -> void:
	var e := _entry()
	e["directions"] = 8
	assert_eq(ArtCatalog.validate_entry(e), "")


func test_get_entry_and_has_entry() -> void:
	var c := ArtCatalog.new()
	assert_true(c.load_entries({"terrain/grass_0": _entry()}), "carga correcta")
	assert_true(c.has_entry("terrain/grass_0"))
	assert_true(not c.has_entry("nope"), "clave inexistente detectada sin fallar")
	assert_eq(c.get_entry("terrain/grass_0")["frames"], 1)


func test_load_reports_bad_entries() -> void:
	var c := ArtCatalog.new()
	var bad := _entry()
	bad["loop"] = "si"
	assert_true(not c.load_entries({"x": bad}), "entrada inválida notificada")
	assert_eq(c.errors.size(), 1)


## Integridad: toda clave del catálogo tiene PNG y es coherente con la hoja.
func test_catalog_integrity() -> void:
	var c := ArtCatalog.load_default()
	assert_eq(c.errors.size(), 0, "catálogo válido: %s" % str(c.errors))
	assert_true(c.entries.size() > 0, "catálogo no vacío")
	assert_true(c.has_entry("terrain/grass_0"), "modelo mínimo presente")
	for key in c.entries:
		var e: Dictionary = c.entries[key]
		var tex: Texture2D = c.get_texture(key)
		assert_true(tex != null, "%s: falta el PNG %s" % [key, e["sheet"]])
		if tex == null:
			continue
		var fs: Array = e["frame_size"]
		assert_eq(tex.get_width(), int(fs[0]) * int(e["frames"]), "%s: ancho de hoja" % key)
		assert_eq(tex.get_height(), int(fs[1]) * int(e["directions"]), "%s: alto de hoja" % key)
		var a: Array = e["anchor"]
		assert_true(int(a[0]) <= int(fs[0]) and int(a[1]) <= int(fs[1]), "%s: anclaje dentro" % key)
		if e.has("mask"):
			assert_true(c.get_texture(key, true) != null, "%s: falta la máscara" % key)
