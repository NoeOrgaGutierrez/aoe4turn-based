extends "res://tests/base_test.gd"
## Cimientos de los edificios por bioma (#210, parte 6): cada bioma tiene su losa de 64×32 en el catálogo.


func test_cada_bioma_tiene_su_cimiento() -> void:
	var d := GameData.new()
	assert_true(d.load_all(), "datos cargados: %s" % str(d.errors))
	var c := ArtCatalog.load_default()
	for id: String in d.biome_ids():
		var key: String = IsoMapView.foundation_key(id)
		assert_true(c.has_entry(key), "el catálogo tiene %s" % key)
		var e: Dictionary = c.get_entry(key)
		assert_eq(int(e["frames"]), 1, "%s: una losa" % key)
		assert_eq([int(e["frame_size"][0]), int(e["frame_size"][1])], [64, 32], "%s: encaja con la casilla" % key)


func test_el_cimiento_llena_el_rombo_entero() -> void:
	var d := GameData.new()
	d.load_all()
	var c := ArtCatalog.load_default()
	for id: String in d.biome_ids():
		var img: Image = c.get_texture(IsoMapView.foundation_key(id)).get_image()
		assert_eq(img.get_pixel(32, 16).a, 1.0, "%s: centro opaco" % id)
		assert_eq(img.get_pixel(0, 0).a, 0.0, "%s: esquina fuera del rombo transparente" % id)
		assert_eq(img.get_pixel(32, 0).a, 1.0, "%s: vértice norte dentro" % id)


func test_suelo_pisado_distinto_por_bioma_y_pradera_marron() -> void:
	var c := ArtCatalog.load_default()
	var colores: Array[Color] = []
	for id: String in ["meadow", "forest", "desert", "snow"]:
		var img: Image = c.get_texture(IsoMapView.foundation_key(id)).get_image()
		var centro := img.get_pixel(32, 16)
		assert_true(centro not in colores, id + ": tono propio")
		colores.append(centro)
		if id == "meadow":
			for y in img.get_height():
				for x in img.get_width():
					var pixel := img.get_pixel(x, y)
					if pixel.a > 0.0:
						assert_true(pixel.r > pixel.g and pixel.g > pixel.b, "pradera: tierra marrón")
	assert_true(colores[1].get_luminance() < colores[0].get_luminance(), "bosque más oscuro que pradera")
	assert_true(colores[2].get_luminance() > colores[0].get_luminance(), "desierto más claro que pradera")
	assert_true(colores[3].b > colores[3].r, "nieve compactada de tono frío")
