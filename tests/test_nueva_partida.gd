extends "res://tests/base_test.gd"


func test_panel_emite_tipo_y_tamano_elegidos() -> void:
	var panel := NewGamePanel.new()
	panel.seed_edit.text = "123"
	panel._select_map_type(panel._map_types.find("rios"))
	panel._select_map_size(0)
	var emitted: Array = []
	panel._select_civ(panel._civ_ids.find("otomanos"))
	panel.start_requested.connect(func(seed_value: int, level: String, map_type: String, map_size: int,
			player_civ: String) -> void:
		emitted.assign([seed_value, level, map_type, map_size, player_civ]))

	panel._start()

	assert_eq(emitted, [123, "normal", "rios", 56, "otomanos"])
	panel.free()


func test_selector_muestra_ocho_civilizaciones_y_empieza_con_la_predeterminada() -> void:
	var panel := NewGamePanel.new()
	assert_eq(panel._civ_ids.size(), 8)
	assert_eq(panel.player_civ, "inglaterra")
	assert_eq(panel._civ_select.item_count, 8)
	panel.free()


func test_game_session_genera_el_tipo_y_tamano_seleccionados() -> void:
	var session := GameSession.new()
	session.new_game(42, "easy", "", "", "arena", 56)

	assert_eq(session.state.map.map_type, "arena")
	assert_eq(session.state.map.width, 56)
	assert_eq(session.state.map.height, 56)
	for start: Vector2i in session.data.start_positions():
		assert_true(session.state.map.in_bounds(start))


func test_game_session_guarda_la_civilizacion_elegida_y_asigna_rival_distinto() -> void:
	var session := GameSession.new()
	session.new_game(42, "easy", "japon")

	assert_eq(session.state.civ_of("player"), "japon")
	assert_true(session.data.civ_ids().has(session.state.civ_of("rival")))
	assert_true(session.state.civ_of("rival") != "japon")
