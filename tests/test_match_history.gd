extends "res://tests/base_test.gd"
## Estadísticas de cada turno y tablero final.


func _game() -> GameSession:
	var s := GameSession.new()
	s.new_game(7)
	s.rival_ai_enabled = false
	return s


func test_se_apunta_un_punto_por_turno() -> void:
	var s := _game()
	assert_true(s.state.history.is_empty(), "nada antes de jugar")
	for i in 3:
		s.end_turn()
	for who in s.state.players:
		var rows: Array[Dictionary] = MatchHistory.rows(s.state, s.data, who)
		assert_eq(rows.map(func(r: Dictionary) -> int: return r["turn"]), [0, 1, 2, 3], "la salida y cada turno")
		assert_eq(rows[-1]["score"], Score.of(s.state, s.data, who)["total"], "la misma puntuación que en la partida")
		assert_true(rows[0]["villagers"] > 0, "cuenta los aldeanos")


func test_el_desglose_da_lo_de_cada_turno() -> void:
	var s := _game()
	s.end_turn()
	s.state.stats["player"]["gathered"]["wood"] += 40
	s.state.stats["player"]["killed"] += 2
	s.end_turn()
	s.state.stats["player"]["gathered"]["wood"] += 10
	s.end_turn()
	var all: Array[Dictionary] = MatchHistory.rows(s.state, s.data, "player")
	var turns: Array[Dictionary] = MatchHistory.per_turn(s.state, s.data, "player")
	assert_eq(turns.size(), 3, "una fila por turno jugado")
	for key in MatchHistory.RUNNING:
		var sum: int = 0
		for row in turns:
			sum += int(row[key])
		assert_eq(sum, int(all[-1][key]) - int(all[0][key]), "la suma de los turnos es el total: " + key)
	assert_true(turns[1]["wood"] >= 40 and turns[2]["wood"] >= 10 and turns[1]["killed"] == 2, "cada cosa en su turno")
	assert_eq(turns[2]["villagers"], all[-1]["villagers"], "los aldeanos son los que hay")


func test_lo_hecho_a_mitad_de_turno_cuenta_al_acabar() -> void:
	var s := _game()
	s.end_turn()
	s.state.stats["player"]["killed"] = 5
	s.surrender()
	var rows: Array[Dictionary] = MatchHistory.rows(s.state, s.data, "player")
	assert_eq(rows.size(), 2, "sin repetir el turno")
	assert_eq(rows[-1]["killed"], 5)


func test_se_guarda_y_se_carga() -> void:
	var s := _game()
	s.end_turn()
	s.end_turn()
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.state.to_dict()))
	var loaded: GameState = GameState.from_dict(d, s.data)
	assert_eq(loaded.history, s.state.history)
	assert_eq(OrderLog.checksum(loaded), s.checksum(), "cargar no cambia la partida")
	d.erase("history")
	var old := GameSession.new()
	old.load_game(GameState.from_dict(d, s.data))
	old.rival_ai_enabled = false
	old.end_turn()
	var rows: Array[Dictionary] = MatchHistory.rows(old.state, old.data, "player")
	assert_eq(rows.map(func(r: Dictionary) -> int: return r["turn"]), [2, 3], "un guardado antiguo empieza donde se cargó")


func test_prever_las_reservas_no_apunta_nada() -> void:
	var s := _game()
	s.end_turn()
	var before: String = s.checksum()
	s.forecast_stock_delta()
	assert_eq(s.checksum(), before)


func test_el_marcador_va_por_puntos() -> void:
	var s := _game()
	s.state.stats["rival"]["gathered"]["gold"] = 40000
	var rows: Array[Dictionary] = EndBoard.score_rows(s.state, s.data, s.me)
	assert_eq(rows.map(func(r: Dictionary) -> String: return r["who"]), ["rival", "player"])
	assert_eq(rows[0]["gold"], 40000)
	assert_eq(rows[1]["name"], "Tú")


func test_el_tablero_tiene_sus_tres_pestanas() -> void:
	var s := _game()
	s.end_turn()
	s.end_turn()
	s.surrender()
	var board := EndBoard.new(s.state, s.data, s.me)
	assert_eq(board._turns.get_root().get_child_count(), 2, "una fila por turno")
	for key: String in EndBoard.TABS:
		board.show_tab(key)
		assert_eq(board._pages.values().filter(func(p: Control) -> bool: return p.visible), [board._pages[key]], key)
	board.free()


func test_marcas_del_eje() -> void:
	assert_eq(TurnChart.ticks(0), [0, 1] as Array[int])
	assert_eq(TurnChart.ticks(7), [0, 2, 4, 6, 8] as Array[int])
	assert_eq(TurnChart.ticks(2300), [0, 500, 1000, 1500, 2000, 2500] as Array[int])
