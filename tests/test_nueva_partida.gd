extends "res://tests/base_test.gd"


func test_panel_emite_tipo_y_tamano_elegidos() -> void:
	var panel := NewGamePanel.new()
	panel.seed_edit.text = "123"
	panel._select_map_type(panel._map_types.find("rios"))
	panel._select_map_size(0)
	var emitted: Array = []
	panel.start_requested.connect(func(seed_value: int, level: String, map_type: String, map_size: int) -> void:
		emitted.assign([seed_value, level, map_type, map_size]))

	panel._start()

	assert_eq(emitted, [123, "normal", "rios", 56])
	panel.free()


func test_game_session_genera_el_tipo_y_tamano_seleccionados() -> void:
	var session := GameSession.new()
	session.new_game(42, "easy", "", "", "arena", 56)

	assert_eq(session.state.map.map_type, "arena")
	assert_eq(session.state.map.width, 56)
	assert_eq(session.state.map.height, 56)
	for start: Vector2i in session.data.start_positions():
		assert_true(session.state.map.in_bounds(start))
