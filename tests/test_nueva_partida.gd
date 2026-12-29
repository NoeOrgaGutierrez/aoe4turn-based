extends "res://tests/base_test.gd"


func test_panel_emite_jugadores_tipo_y_tamano_elegidos() -> void:
	NewGamePanel._last = {}
	var panel := NewGamePanel.new()
	panel.seed_edit.text = "123"
	panel._select_map_type(panel._map_types.find("rios"))
	panel._select_map_size(0)
	panel._select_civ(0, panel._civ_ids.find("otomanos"))
	panel._add_player()
	var emitted: Array = []
	panel.start_requested.connect(func(seed_value: int, players: Array, map_type: String, map_size: int, _options: Dictionary) -> void:
		emitted.assign([seed_value, players.size(), players[0]["civ"], players[2]["ai"], map_type, map_size]))

	panel._start()

	assert_eq(emitted, [123, 3, "otomanos", "normal", "rios", 56])
	panel.free()
	var again := NewGamePanel.new()
	assert_eq(again.players.size(), 3, "recuerda la última lista")
	again.free()
	NewGamePanel._last = {}


func test_lista_de_hasta_ocho_con_colores_distintos() -> void:
	NewGamePanel._last = {}
	var panel := NewGamePanel.new()
	for i in 10:
		panel._add_player()
	assert_eq(panel.players.size(), 8)
	panel._pick_color(0, panel.players[4]["color"])
	var colors: Dictionary = {}
	for p in panel.players:
		colors[p["color"]] = true
	assert_eq(colors.size(), 8, "al coger el color de otro, se lo cambian")
	panel.free()


func test_cada_jugador_tiene_equipo_del_1_al_8() -> void:
	NewGamePanel._last = {}
	var panel := NewGamePanel.new()
	panel._add_player()
	assert_eq(panel.players.map(func(p: Dictionary) -> int: return p["team"]), [1, 2, 3], "de serie, cada uno el suyo")
	var select: OptionButton = panel._rows.get_node("Team2")
	assert_eq(select.item_count, 8)
	select.item_selected.emit(0)
	assert_eq(panel.players[1]["team"], 1)
	assert_true(not panel._go.disabled)
	(panel._rows.get_node("Team3") as OptionButton).item_selected.emit(0)
	assert_true(panel._go.disabled, "todos en el mismo equipo: no hay contra quien jugar")
	panel._add_player()
	assert_eq(panel.players[3]["team"], 2, "el primer equipo libre")
	assert_true(not panel._go.disabled)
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
