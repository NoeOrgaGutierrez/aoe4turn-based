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


# ---- US2: edificios (FR-013/014/018, SC-004) ----

## Cada edificio de `data/buildings.json` tiene hoja de etapas (obra + terminado) cuya anchura
## cubre exactamente su huella y con el anclaje en el centro de esa huella.
func test_every_building_has_art_matching_its_footprint() -> void:
	var d := GameData.new()
	assert_true(d.load_all(), "load_all: %s" % str(d.errors))
	var c := ArtCatalog.load_default()
	var v := VisualState.load_default()
	for kind: String in d.buildings:
		var key := "building/" + kind
		assert_true(c.has_entry(key), "%s: falta la clave de arte" % kind)
		if not c.has_entry(key):
			continue
		var e: Dictionary = c.get_entry(key)
		var size: Vector2i = d.building_size(kind)
		var fs: Array = e["frame_size"]
		assert_eq(int(fs[0]), (size.x + size.y) * 32, "%s: ancho = huella %dx%d" % [kind, size.x, size.y])
		assert_eq(int(e["anchor"][0]) * 2, int(fs[0]), "%s: anclaje centrado en la huella" % kind)
		# Bajo el anclaje solo cabe la mitad inferior del rombo del suelo: nada invade otras casillas.
		assert_eq(int(fs[1]) - int(e["anchor"][1]), (size.x + size.y) * 8, "%s: nada bajo la huella" % kind)
		var stages: int = (v.rules["build_stages"].get(kind, v.rules["build_stages"]["default"]) as Array).size() + 2
		assert_eq(int(e["frames"]), stages, "%s: etapas de obra + terminado" % kind)
		assert_true(e.has("mask"), "%s: máscara de equipo" % kind)
		if kind != "farm":
			var anim := key + "_anim"
			assert_true(c.has_entry(anim), "%s: animación discreta" % kind)
			if c.has_entry(anim):
				var a: Dictionary = c.get_entry(anim)
				assert_true(bool(a["loop"]) and int(a["frames"]) > 1, "%s: anim en bucle" % kind)
				assert_eq(a["frame_size"], e["frame_size"], "%s: misma huella en la animación" % kind)
				assert_eq(a["anchor"], e["anchor"], "%s: mismo anclaje en la animación" % kind)


func test_farm_has_a_sprite_per_crop_state() -> void:
	var c := ArtCatalog.load_default()
	var v := VisualState.load_default()
	for state: String in VisualState.FARM_STAGES + ["depleted"]:
		assert_true(c.has_entry("building/farm_" + state), "granja: falta %s" % state)
	assert_true(c.has_entry("icon/villager"), "icono de aldeano del indicador de producción")
	assert_eq(v.farm_stage(0.0), "planted")
	assert_eq(v.farm_stage(0.5), "growing")


func test_team_texture_tints_only_masked_pixels() -> void:
	var c := ArtCatalog.load_default()
	var key := "building/house"
	var plain: Image = c.get_texture(key).get_image()
	var tinted: Image = c.team_texture(key, Color(0.2, 0.35, 0.8)).get_image()
	var mask: Image = c.get_texture(key, true).get_image()
	assert_eq(plain.get_size(), tinted.get_size())
	var changed := 0
	var leaked := 0
	var opaque_pixels := 0
	var masked_pixels := 0
	for y in plain.get_height():
		for x in plain.get_width():
			if plain.get_pixel(x, y).a > 0.0:
				opaque_pixels += 1
				if mask.get_pixel(x, y).a > 0.0:
					masked_pixels += 1
			var same: bool = plain.get_pixel(x, y).is_equal_approx(tinted.get_pixel(x, y))
			if mask.get_pixel(x, y).a > 0.0 and plain.get_pixel(x, y).a > 0.0:
				changed += 0 if same else 1
			elif not same:
				leaked += 1
	assert_true(changed > 0, "el color de equipo se aplica sobre la máscara")
	assert_eq(leaked, 0, "fuera de la máscara no cambia nada")
	assert_true(float(masked_pixels) / float(opaque_pixels) <= 0.15,
			"el color cubre como máximo el 15 % de la estructura, sin teñirla entera")


func test_cascada_de_arte_prioriza_civilizacion_y_edad_y_luego_recupera_compatibilidad() -> void:
	var c := ArtCatalog.new()
	var entry := _entry()
	entry["frames"] = 3
	assert_true(c.load_entries({
		"building/house": _entry(),
		"building/house_age2": _entry(),
		"building/house_inglaterra": _entry(),
		"building/house_inglaterra_age2": _entry(),
		"building/house_inglaterra_age4": _entry(),
		"building/house_inglaterra_age2_anim": entry,
	}))

	assert_eq(VisualState.building_sheet("house", 3, false, c, "inglaterra"), "building/house_inglaterra_age2")
	assert_eq(VisualState.building_sheet("house", 6, false, c, "inglaterra"), "building/house_inglaterra_age4")
	assert_eq(VisualState.building_sheet("house", 3, true, c, "inglaterra"),
			"building/house_inglaterra_age2_anim")
	assert_eq(VisualState.building_sheet("house", 6, false, c, "rus"), "building/house_age2")

	assert_true(c.load_entries({"building/house": _entry(), "building/house_age2": _entry(),
		"building/house_inglaterra": _entry()}))
	assert_eq(VisualState.building_sheet("house", 3, false, c, "inglaterra"), "building/house_inglaterra")
	assert_eq(VisualState.building_sheet("house", 3, false, c, "rus"), "building/house_age2")
	assert_eq(VisualState.building_sheet("house", 1, false, c, "rus"), "building/house")


func test_cascada_de_unidades_admite_modelo_propio_y_fallback_comun() -> void:
	var c := ArtCatalog.new()
	var entry := _entry()
	assert_true(c.load_entries({
		"unit/villager_walk": entry,
		"unit/villager_walk_inglaterra_age2": entry,
	}))

	assert_eq(VisualState.unit_sheet("villager", "walk", c, "inglaterra", 2),
			"unit/villager_walk_inglaterra_age2")
	assert_eq(VisualState.unit_sheet("villager", "walk", c, "rus", 2), "unit/villager_walk")


func test_casa_peninsular_tiene_fases_y_animacion() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 1, false, c, "espana")
	assert_eq(key, "building/house_espana")
	assert_eq(VisualState.building_sheet("house", 1, true, c, "espana"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4, "solar, muros, estructura y casa terminada")
	assert_eq([int(obra["frame_size"][0]), int(obra["frame_size"][1])], [128, 160])
	assert_eq([int(obra["anchor"][0]), int(obra["anchor"][1])], [64, 128])
	assert_true(obra.has("mask") and anim.has("mask"), "color de equipo en obra y animación")
	assert_eq(anim["frame_size"], obra["frame_size"])
	assert_eq(anim["anchor"], obra["anchor"])
	assert_eq(VisualState.building_sheet("house", 1, false, c, "francia"), "building/house")


func test_casa_de_cazadores_del_bosque_tiene_fases_y_animacion() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 1, false, c, "rus")
	assert_eq(key, "building/house_rus")
	assert_eq(VisualState.building_sheet("house", 1, true, c, "rus"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_inglaterra").get_image().get_data(), "la casa distingue civilizaciones")


func test_casa_eslava_cambia_al_bronce() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 2, false, c, "rus")
	assert_eq(key, "building/house_rus_age2")
	assert_eq(VisualState.building_sheet("house", 2, true, c, "rus"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_rus").get_image().get_data(), "la casa cambia de época")


func test_izba_de_rus_cambia_al_hierro() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 3, false, c, "rus")
	assert_eq(key, "building/house_rus_age3")
	assert_eq(VisualState.building_sheet("house", 3, true, c, "rus"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_rus_age2").get_image().get_data(), "la casa cambia de época")


func test_casa_de_moscovia_cambia_a_polvora() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 4, false, c, "rus")
	assert_eq(key, "building/house_rus_age4")
	assert_eq(VisualState.building_sheet("house", 4, true, c, "rus"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_rus_age3").get_image().get_data(), "la casa cambia de época")


func test_casa_rusa_cambia_a_industrial() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 5, false, c, "rus")
	assert_eq(key, "building/house_rus_age5")
	assert_eq(VisualState.building_sheet("house", 5, true, c, "rus"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_rus_age4").get_image().get_data(), "la casa cambia de época")


func test_casa_rusa_cambia_a_moderna() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 6, false, c, "rus")
	assert_eq(key, "building/house_rus_age6")
	assert_eq(VisualState.building_sheet("house", 6, true, c, "rus"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_rus_age5").get_image().get_data(), "la casa cambia de época")


func test_casa_de_los_bosques_orientales_tiene_fases_y_animacion() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 1, false, c, "eeuu")
	assert_eq(key, "building/house_eeuu")
	assert_eq(VisualState.building_sheet("house", 1, true, c, "eeuu"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_rus").get_image().get_data(), "la casa distingue civilizaciones")


func test_casa_britanica_tiene_fases_y_animacion() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 1, false, c, "inglaterra")
	assert_eq(key, "building/house_inglaterra")
	assert_eq(VisualState.building_sheet("house", 1, true, c, "inglaterra"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_espana").get_image().get_data(), "la casa distingue civilizaciones")


func test_casa_britanica_cambia_al_bronce() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 2, false, c, "inglaterra")
	assert_eq(key, "building/house_inglaterra_age2")
	assert_eq(VisualState.building_sheet("house", 2, true, c, "inglaterra"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_inglaterra").get_image().get_data(), "la casa cambia de época")


func test_casa_inglesa_cambia_al_hierro() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 3, false, c, "inglaterra")
	assert_eq(key, "building/house_inglaterra_age3")
	assert_eq(VisualState.building_sheet("house", 3, true, c, "inglaterra"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_inglaterra_age2").get_image().get_data(), "la casa cambia de época")


func test_casa_inglesa_cambia_a_polvora() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 4, false, c, "inglaterra")
	assert_eq(key, "building/house_inglaterra_age4")
	assert_eq(VisualState.building_sheet("house", 4, true, c, "inglaterra"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_inglaterra_age3").get_image().get_data(), "la casa cambia de época")


func test_casa_inglesa_cambia_a_industrial() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 5, false, c, "inglaterra")
	assert_eq(key, "building/house_inglaterra_age5")
	assert_eq(VisualState.building_sheet("house", 5, true, c, "inglaterra"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_inglaterra_age4").get_image().get_data(), "la casa cambia de época")


func test_casa_inglesa_cambia_a_moderna() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 6, false, c, "inglaterra")
	assert_eq(key, "building/house_inglaterra_age6")
	assert_eq(VisualState.building_sheet("house", 6, true, c, "inglaterra"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_inglaterra_age5").get_image().get_data(), "la casa cambia de época")


func test_casa_peninsular_cambia_al_bronce() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 2, false, c, "espana")
	assert_eq(key, "building/house_espana_age2")
	assert_eq(VisualState.building_sheet("house", 2, true, c, "espana"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_espana").get_image().get_data(), "la casa cambia de diseño")


func test_casa_peninsular_cambia_al_hierro() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 3, false, c, "espana")
	assert_eq(key, "building/house_espana_age3")
	assert_eq(VisualState.building_sheet("house", 3, true, c, "espana"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_espana_age2").get_image().get_data(), "la casa cambia de diseño")


func test_casa_peninsular_cambia_a_polvora() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 4, false, c, "espana")
	assert_eq(key, "building/house_espana_age4")
	assert_eq(VisualState.building_sheet("house", 4, true, c, "espana"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_espana_age3").get_image().get_data(), "la casa cambia de diseño")


func test_casa_peninsular_cambia_a_industrial() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 5, false, c, "espana")
	assert_eq(key, "building/house_espana_age5")
	assert_eq(VisualState.building_sheet("house", 5, true, c, "espana"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_espana_age4").get_image().get_data(), "la casa cambia de diseño")


func test_casa_peninsular_cambia_a_moderna() -> void:
	var c := ArtCatalog.load_default()
	var key := VisualState.building_sheet("house", 6, false, c, "espana")
	assert_eq(key, "building/house_espana_age6")
	assert_eq(VisualState.building_sheet("house", 6, true, c, "espana"), key + "_anim")
	if not c.has_entry(key) or not c.has_entry(key + "_anim"):
		return
	var obra: Dictionary = c.get_entry(key)
	var anim: Dictionary = c.get_entry(key + "_anim")
	assert_eq(int(obra["frames"]), 4)
	assert_eq(int(anim["frames"]), 3)
	assert_eq(obra["frame_size"], anim["frame_size"])
	assert_eq(obra["anchor"], anim["anchor"])
	assert_true(obra.has("mask") and anim.has("mask"))
	assert_true(c.get_texture(key).get_image().get_data() !=
		c.get_texture("building/house_espana_age5").get_image().get_data(), "la casa cambia de diseño")


# ---- 014: regresión de claves (SC-004, contrato del pipeline) ----

## Claves de arte que el juego usa hoy: el arte nuevo las conserva todas (se pueden añadir, no quitar).
const REQUIRED_KEYS: Array[String] = [
	"building/farm", "building/farm_depleted", "building/farm_growing", "building/farm_planted",
	"building/barracks", "building/archery_range", "building/stable", "building/farm_ready", "building/house", "building/house_anim", "building/lumber_camp",
	"building/lumber_camp_anim", "building/mill", "building/mill_anim", "building/mining_camp",
	"building/mining_camp_anim", "building/town_center", "building/town_center_anim",
	"icon/villager", "resource/berry_bush", "resource/gold_mine", "resource/stone_mine",
	"resource/tree_0", "resource/tree_1", "resource/tree_2",
	"terrain/dirt", "terrain/grass_0", "terrain/grass_1", "terrain/grass_2", "terrain/water",
	"ui/barracks", "ui/portrait_barracks", "ui/archery_range", "ui/portrait_archery_range", "ui/stable", "ui/portrait_stable", "ui/cancel", "ui/explore", "ui/farm", "ui/food", "ui/gold", "ui/house", "ui/lumber_camp", "ui/mill",
	"ui/mining_camp", "ui/panel_stone", "ui/panel_wood", "ui/population", "ui/portrait_farm",
	"ui/portrait_house", "ui/portrait_lumber_camp", "ui/portrait_mill", "ui/portrait_mining_camp",
	"ui/portrait_town_center", "ui/portrait_villager", "ui/rally", "ui/stone", "ui/town_center",
	"ui/villager", "ui/wood",
	"unit/villager_berries", "unit/villager_build", "unit/villager_chop", "unit/villager_farm",
	"unit/villager_idle", "unit/villager_mine", "unit/villager_walk", "unit/villager_walk_food",
	"unit/villager_walk_gold", "unit/villager_walk_stone", "unit/villager_walk_wood",
	"icon/archer", "ui/archer", "ui/portrait_archer", "unit/archer_idle", "unit/archer_walk",
	"icon/horseman", "ui/horseman", "ui/portrait_horseman", "unit/horseman_idle", "unit/horseman_walk", "unit/horseman_attack", "unit/horseman_die", "unit/archer_attack", "unit/archer_die",
	"icon/spearman", "ui/spearman", "ui/portrait_spearman", "unit/spearman_idle", "unit/spearman_walk", "unit/spearman_attack", "unit/spearman_die",
]


func test_required_catalog_keys_still_exist() -> void:
	var c := ArtCatalog.load_default()
	for key in REQUIRED_KEYS:
		assert_true(c.has_entry(key), "falta la clave de arte %s (SC-004)" % key)


# ---- 007: niebla y explorador (US5a, US5b) ----

## La hoja de niebla, cuando existe, trae 32 fotogramas de 64×32 (negro 0..15, oscurecido 16..31);
## sin ella la niebla usa tonos planos (FR-016).
func test_fog_sheet_shape_when_present() -> void:
	var c := ArtCatalog.load_default()
	if not c.has_entry(FogLayer.ART_KEY):
		assert_true(not FogLayer.art_usable(c), "sin hoja: tonos planos")
		return
	var e: Dictionary = c.get_entry(FogLayer.ART_KEY)
	assert_eq(int(e["frames"]), 32, "2 niveles × 16 máscaras")
	assert_eq(int(e["frame_size"][0]), 64)
	assert_eq(int(e["frame_size"][1]), 32)
	assert_true(FogLayer.art_usable(c), "hoja utilizable")


func test_fog_layer_uses_sheet_or_flat_fallback() -> void:
	var fog := FogLayer.new()
	var flat: TileSet = fog.tile_set
	assert_true(not fog.use_art(null), "sin catálogo: se conservan los tonos planos")
	assert_eq(fog.tile_set, flat)
	var c := ArtCatalog.load_default()
	assert_eq(fog.use_art(c), FogLayer.art_usable(c), "usa la hoja solo si existe")
	fog.free()


func test_scout_sheets_when_present() -> void:
	var c := ArtCatalog.load_default()
	for anim: String in VisualState.SCOUT_ANIMS:
		var key := "unit/scout_" + anim
		if not c.has_entry(key):
			continue
		var e: Dictionary = c.get_entry(key)
		assert_eq(int(e["directions"]), 8, "%s: 8 direcciones" % key)
		assert_true(e.has("mask"), "%s: máscara de equipo" % key)
		var v: Dictionary = c.get_entry("unit/villager_" + anim)
		assert_eq(e["frame_size"], v["frame_size"], "%s: mismo tamaño que el aldeano" % key)


## El explorador usa su hoja si existe y, si no, la del aldeano; las demás unidades, la del aldeano.
func test_unit_sheet_selection() -> void:
	var c := ArtCatalog.new()
	var entry := {"sheet": "res://assets/art/unit/villager_idle.png", "frame_size": [64, 72], "frames": 2,
		"directions": 8, "fps": 2.0, "loop": true, "anchor": [32, 56]}
	assert_true(c.load_entries({"unit/villager_idle": entry, "unit/villager_walk": entry}))
	assert_eq(VisualState.unit_sheet("scout", "walk", c), "unit/villager_walk", "sin hoja de explorador")
	assert_eq(VisualState.unit_sheet("villager", "walk", c), "unit/villager_walk")
	assert_true(c.load_entries({"unit/villager_idle": entry, "unit/villager_walk": entry,
		"unit/scout_idle": entry, "unit/scout_walk": entry, "unit/spearman_idle": entry, "unit/spearman_walk": entry}))
	assert_eq(VisualState.unit_sheet("scout", "walk", c), "unit/scout_walk")
	assert_eq(VisualState.unit_sheet("spearman", "walk", c), "unit/spearman_walk")
	assert_eq(VisualState.unit_sheet("spearman", "idle", c), "unit/spearman_idle")
	assert_eq(VisualState.unit_sheet("spearman", "chop", c), "unit/spearman_idle", "no trabaja: quieto")
	assert_eq(VisualState.unit_sheet("scout", "chop", c), "unit/scout_idle", "sin animaciones de trabajo")
	assert_eq(VisualState.unit_sheet("villager", "idle", c), "unit/villager_idle")


func test_building_sheet_selects_latest_available_age_and_animation() -> void:
	var c := ArtCatalog.new()
	var entry: Dictionary = _entry()
	entry["frames"] = 3
	assert_true(c.load_entries({
		"building/town_center": _entry(),
		"building/town_center_anim": entry,
		"building/town_center_age2": _entry(),
		"building/town_center_age2_anim": entry,
		"building/town_center_age4": _entry(),
	}))
	assert_eq(VisualState.building_sheet("town_center", 1, false, c), "building/town_center")
	assert_eq(VisualState.building_sheet("town_center", 3, false, c), "building/town_center_age2")
	assert_eq(VisualState.building_sheet("town_center", 6, false, c), "building/town_center_age4")
	assert_eq(VisualState.building_sheet("town_center", 6, true, c), "building/town_center_age2_anim")
	assert_eq(VisualState.building_sheet("barracks", 6, true, c), "building/barracks")


func test_town_center_has_age_art_through_the_modern_era() -> void:
	var c := ArtCatalog.load_default()
	for age in range(2, 7):
		var key: String = "building/town_center_age%d" % age
		assert_true(c.has_entry(key), "%s: falta centro urbano de la edad" % key)
		assert_true(c.has_entry(key + "_anim"), "%s: falta animacion del centro urbano" % key)
		assert_eq(VisualState.building_sheet("town_center", age, false, c), key)
		assert_eq(VisualState.building_sheet("town_center", age, true, c), key + "_anim")


func test_centro_urbano_espanol_tiene_variante_en_cada_edad() -> void:
	var c := ArtCatalog.load_default()
	for age in range(1, 7):
		var key := "building/town_center_espana" + ("_age%d" % age if age > 1 else "")
		assert_true(c.has_entry(key), "%s: falta centro urbano español" % key)
		assert_true(c.has_entry(key + "_anim"), "%s: falta animación" % key)
		assert_eq(VisualState.building_sheet("town_center", age, false, c, "espana"), key)
		assert_eq(VisualState.building_sheet("town_center", age, true, c, "espana"), key + "_anim")
		assert_true(VisualState.building_sheet("town_center", age, false, c, "rus") != key)


func test_centro_urbano_ingles_tiene_modelos_propios_y_fases_en_seis_edades() -> void:
	var c := ArtCatalog.load_default()
	var huellas: Array[String] = []
	for age in range(1, 7):
		var sufijo := "_age%d" % age if age > 1 else ""
		var key := "building/town_center_inglaterra" + sufijo
		assert_eq(VisualState.building_sheet("town_center", age, false, c, "inglaterra"), key)
		assert_eq(VisualState.building_sheet("town_center", age, true, c, "inglaterra"), key + "_anim")
		assert_eq(VisualState.building_sheet("town_center", age, false, c, "espana"),
			"building/town_center_espana" + sufijo, "España conserva sus variantes")
		assert_true(c.has_entry(key) and c.has_entry(key + "_anim"), "hojas inglesas presentes")
		if not c.has_entry(key) or not c.has_entry(key + "_anim"):
			continue
		var e := c.get_entry(key)
		var a := c.get_entry(key + "_anim")
		assert_eq(e["frames"], 4, "tres fases de obra y terminado")
		assert_eq(int(e["frame_size"][0]), 192, "ancho de la huella de 3×3 casillas")
		assert_eq(int(e["frame_size"][1]), 192)
		assert_eq(int(e["anchor"][0]), 96)
		assert_eq(int(e["anchor"][1]), 144)
		assert_eq(a["frame_size"], e["frame_size"])
		assert_eq(a["anchor"], e["anchor"])
		assert_true(bool(a["loop"]) and int(a["frames"]) > 1)
		assert_true(e.has("mask") and a.has("mask"))
		var imagen := c.get_texture(key).get_image()
		var terminado := imagen.get_region(Rect2i(576, 0, 192, 192)).get_data()
		var huella := terminado.hex_encode().sha256_text()
		assert_true(huella not in huellas, "cada edad tiene un edificio diferente")
		huellas.append(huella)
		for fase in 3:
			assert_true(imagen.get_region(Rect2i(fase * 192, 0, 192, 192)).get_data() != terminado,
				"la fase de obra no muestra el edificio terminado")
		var espanol := c.get_texture("building/town_center_espana" + sufijo).get_image()
		assert_true(terminado != espanol.get_region(Rect2i(576, 0, 192, 192)).get_data(),
			"no se reutiliza el modelo español")


func test_centros_urbanos_propios_de_todas_las_civilizaciones_y_edades() -> void:
	var c := ArtCatalog.load_default()
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/civilizations.json"))
	var modelos: Dictionary = {}
	for civ: String in datos:
		if not datos[civ] is Dictionary or datos[civ].has("alias") or not datos[civ].get("selectable", true):
			continue
		for edad in range(1, 7):
			var clave := "building/town_center_" + civ + ("_age%d" % edad if edad > 1 else "")
			assert_true(c.has_entry(clave) and c.has_entry(clave + "_anim"), clave + ": hojas propias")
			if not c.has_entry(clave) or not c.has_entry(clave + "_anim"):
				continue
			assert_eq(VisualState.building_sheet("town_center", edad, false, c, civ), clave)
			assert_eq(VisualState.building_sheet("town_center", edad, true, c, civ), clave + "_anim")
			var e := c.get_entry(clave)
			var a := c.get_entry(clave + "_anim")
			assert_eq(int(e["frames"]), 4, clave + ": tres fases de obra y terminado")
			assert_eq(int(e["frame_size"][0]), 192)
			assert_eq(int(e["frame_size"][1]), 192)
			assert_eq(int(e["anchor"][0]), 96)
			assert_eq(int(e["anchor"][1]), 144)
			assert_eq(a["frame_size"], e["frame_size"])
			assert_eq(a["anchor"], e["anchor"])
			assert_true(int(a["frames"]) == 3 and bool(a["loop"]))
			assert_true(e.has("mask") and a.has("mask"), clave + ": máscara de propietario")
			var imagen := c.get_texture(clave).get_image()
			var final := imagen.get_region(Rect2i(576, 0, 192, 192)).get_data()
			var firma := final.hex_encode().sha256_text()
			assert_true(not modelos.has(firma), clave + ": modelo no repetido entre culturas ni edades")
			modelos[firma] = clave
			for fase in 3:
				assert_true(imagen.get_region(Rect2i(fase * 192, 0, 192, 192)).get_data() != final,
					clave + ": fase de obra propia")
			var anim := c.get_texture(clave + "_anim").get_image()
			assert_eq(anim.get_region(Rect2i(0, 0, 192, 192)).get_data(), final,
				clave + ": animación parte del edificio terminado")
			assert_true(anim.get_region(Rect2i(192, 0, 192, 192)).get_data() != final,
				clave + ": actividad visible en el conjunto")
	assert_eq(modelos.size(), 48, "ocho civilizaciones por seis edades")


func test_cada_centro_contiene_tres_volumenes_y_terreno_visible() -> void:
	var datos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/civilizations.json"))
	for civ: String in datos:
		if not datos[civ] is Dictionary or datos[civ].has("alias") or not datos[civ].get("selectable", true):
			continue
		for edad in range(1, 7):
			var sufijo := "_edad%d" % edad if edad > 1 else ""
			var modelo: RefCounted = load("res://art/codigo/edificios/centro_urbano_" + civ + sufijo + ".gd").new()
			var clave := "building/town_center_" + civ + ("_age%d" % edad if edad > 1 else "")
			var lienzo: RefCounted = modelo.call("fotograma", clave, 0, 3)
			var imagen: Image = lienzo.call("resolver")[0]
			var visibles: Dictionary = lienzo.get("visibles")
			for prefijo: String in ["principal_", "dependencia_", "pabellon_"]:
				var pixeles: int = 0
				for grupo: String in visibles:
					if grupo.begins_with(prefijo):
						pixeles += int(visibles[grupo])
				assert_true(pixeles >= 35, clave + ": volumen independiente legible " + prefijo)
			assert_true(not visibles.has("parcela") and not visibles.has("patio"),
				clave + ": sin suelo propio en la parcela")
			var transparentes: int = 0
			for y in range(120, 160):
				for x in range(40, 152):
					if imagen.get_pixel(x, y).a == 0.0:
						transparentes += 1
			assert_true(transparentes >= 500, clave + ": terreno visible entre los edificios")
