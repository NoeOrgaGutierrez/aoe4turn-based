extends "res://tests/base_test.gd"


func _data() -> GameData:
	var data := GameData.new()
	assert_true(data.load_all(), "load_all: %s" % str(data.errors))
	return data


func test_solo_ocho_civilizaciones_se_pueden_elegir_y_las_antiguas_son_alias() -> void:
	var data := _data()

	assert_eq(data.civ_ids(), ["rus", "inglaterra", "alemania", "francia", "china", "japon", "mongolia", "otomanos"])
	assert_eq(data.default_player_civ(), "inglaterra")
	for legacy: String in ["valle", "norte", "dunas", "costa", "espana", "eeuu"]:
		assert_true(not data.civ_ids().has(legacy), "%s no aparece como seleccionable" % legacy)
	assert_eq(data.migrate_civ_id("valle"), "inglaterra")
	assert_eq(data.migrate_civ_id("norte"), "rus")
	assert_eq(data.migrate_civ_id("dunas"), "mongolia")
	assert_eq(data.migrate_civ_id("costa"), "china")
	assert_eq(data.migrate_civ_id("espana"), "francia")
	assert_eq(data.migrate_civ_id("eeuu"), "inglaterra")
	assert_eq(data.migrate_civ_id("id_inexistente"), "inglaterra")


func test_cada_civilizacion_tiene_una_cultura_por_edad_y_sucesion_historica() -> void:
	var data := _data()
	for id: String in data.civ_ids():
		assert_eq(data.civs_data[id]["cultures"].size(), data.age_count(), "%s: seis edades" % id)
		assert_true(data.civ_culture(id, 1) != "")
		assert_true(data.civ_culture(id, 6) != "")
	assert_true(not data.civ_culture("otomanos", 1).contains("Turquía"))
	assert_eq(data.civ_culture("alemania", 3), "Sacro Imperio")


func test_validador_rechaza_culturas_incompletas_y_alias_invalidos() -> void:
	var data := _data()
	data.civs_data["inglaterra"]["cultures"].pop_back()
	data.civs_data["valle"]["alias"] = "id_inexistente"

	var errors: Array[String] = ProgressData.validate(data)
	var missing_culture: bool = false
	var invalid_alias: bool = false
	for error: String in errors:
		missing_culture = missing_culture or error.contains("inglaterra necesita una cultura")
		invalid_alias = invalid_alias or error.contains("valle.alias")

	assert_true(missing_culture)
	assert_true(invalid_alias)


func test_bonos_actuales_de_las_ocho_civilizaciones() -> void:
	var data := _data()
	var germany := Modifiers.build(data, "alemania", 1, [])
	var rus := Modifiers.build(data, "rus", 1, [])
	var england := Modifiers.build(data, "inglaterra", 1, [])
	var ottomans := Modifiers.build(data, "otomanos", 1, [])
	var france := Modifiers.build(data, "francia", 1, [])
	var china := Modifiers.build(data, "china", 1, [])
	var japan := Modifiers.build(data, "japon", 1, [])
	var mongolia := Modifiers.build(data, "mongolia", 1, [])

	assert_eq(germany.building_hp("house", 100), 115)
	assert_eq(germany.gather_permille("food"), 1040)
	assert_eq(germany.gather_permille("gold"), 1050)
	assert_eq(germany.unit_stat("spearman", "hp", 100), 108)
	assert_eq(germany.unit_stat("musketeer", "hp", 100), 110)

	assert_eq(rus.gather_permille("food"), 1000)
	assert_eq(rus.gather_permille("wood"), 1050)
	assert_eq(rus.building_cost("lumber_camp")["wood"], 75)

	assert_eq(england.gather_permille("food"), 1150)
	assert_eq(england.building_hp("farm", 100), 125)
	assert_eq(england.building_cost("farm")["wood"], 160)
	assert_eq(england.building_cost("tower")["wood"],
			int(round(float(data.building_cost("tower")["wood"]) * 0.85)))
	assert_eq(england.building_cost("tower")["stone"],
			int(round(float(data.building_cost("tower")["stone"]) * 0.85)))

	assert_eq(ottomans.train_turns("horseman"), int(round(float(data.train_turns("horseman")) * 0.85)))
	assert_eq(ottomans.gather_permille("food"), 1100)
	assert_eq(ottomans.train_turns("villager"), data.train_turns("villager"))
	assert_eq(ottomans.unit_cost("musketeer"), {"food": 216, "gold": 216})

	assert_eq(france.unit_stat("horseman", "hp", data.max_hp("horseman")),
			int(round(float(data.max_hp("horseman")) * 1.1)))
	assert_eq(france.unit_cost("horseman"), {"food": 144, "gold": 108})
	assert_eq(france.gather_permille("food"), 1160)

	assert_eq(china.gather_permille("food"), 1180)
	assert_eq(china.unit_stat("clubman", "hp", 100), 108)
	assert_eq(china.age_effort(2), int(round(float(data.age_effort(2)) * 0.85)))

	assert_eq(japan.building_hp("house", data.max_hp("house")), int(round(float(data.max_hp("house")) * 1.15)))
	assert_eq(japan.unit_stat("clubman", "hp", 20), 22, "+8 % de vida")

	assert_eq(mongolia.unit_stat("horseman", "move", data.move_per_turn("horseman")),
			data.move_per_turn("horseman") + 1)
	assert_eq(mongolia.gather_permille("food"), 1260)
	assert_eq(mongolia.unit_cost("horseman"), {"food": 128, "gold": 96})


func test_guardado_version_seis_migra_ids_y_recalcula_unidades() -> void:
	var data := _data()
	var session := GameSession.new()
	session.new_game(12, "normal", "inglaterra", "china")
	var saved: Dictionary = session.state.to_dict()
	saved["version"] = 6
	saved["progress"]["player"]["civ"] = "valle"
	saved["progress"]["rival"]["civ"] = "costa"

	var restored: GameState = GameState.from_dict(saved, data)

	assert_true(restored != null, "acepta versión 6 para migrarla")
	assert_eq(restored.civ_of("player"), "inglaterra")
	assert_eq(restored.civ_of("rival"), "china")
	assert_eq(restored.to_dict()["version"], GameState.SAVE_VERSION)
	assert_eq(restored.to_dict()["progress"]["player"]["civ"], "inglaterra")


func test_civilizacion_desconocida_del_guardado_usa_la_predeterminada() -> void:
	var session := GameSession.new()
	session.new_game(17)
	var saved: Dictionary = session.state.to_dict()
	saved["progress"]["player"]["civ"] = "antigua_desconocida"

	var restored: GameState = GameState.from_dict(saved, session.data)

	assert_true(restored != null)
	assert_eq(restored.civ_of("player"), "inglaterra")
