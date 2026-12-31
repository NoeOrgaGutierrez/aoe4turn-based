extends "res://tests/base_test.gd"
## Partidas solo entre máquinas: se eligen en «Nueva partida» y se miran sin jugar.


func _session(list: Array = [{"ai": "normal"}, {"ai": "normal"}]) -> GameSession:
	var s := GameSession.new()
	s.new_match(7, list, "", 56)
	return s


func test_el_panel_deja_poner_una_ia_en_tu_lugar() -> void:
	NewGamePanel._last = {}
	var panel := NewGamePanel.new()
	assert_eq((panel._rows.get_node("Level1") as OptionButton).selected, 0, "de serie juegas tú")
	assert_eq(panel._go.text, "Empezar")
	(panel._rows.get_node("Level1") as OptionButton).item_selected.emit(1)
	assert_true(panel.only_watch())
	assert_eq(panel._go.text, "Ver partida")
	assert_true(not panel._go.disabled)
	(panel._rows.get_node("Remove2") as Button).pressed.emit()
	assert_true(panel._go.disabled, "una IA sola no tiene contra quien jugar")
	(panel._rows.get_node("Level1") as OptionButton).item_selected.emit(0)
	assert_true(not panel._go.disabled)
	panel.free()
	var online := NewGamePanel.new(true)
	assert_true(online._rows.get_node_or_null("Level1") == null, "en línea la primera plaza es de quien crea la sala")
	online.free()
	NewGamePanel._last = {}


func test_solo_se_mira_si_no_juega_ninguna_persona() -> void:
	var s := _session([{}, {"ai": "normal"}])
	assert_true(not s.watching)
	assert_eq(s.me, Unit.OWNER_PLAYER)
	s.new_match(7, [{"ai": "easy"}, {"ai": "hard"}], "", 56)
	assert_true(s.watching)
	assert_true(s.state.vision_of(s.me) == null, "sin niebla: se ve todo")
	s.new_match(7, [{}, {"ai": "normal"}], "", 56)
	assert_eq(s.me, Unit.OWNER_PLAYER, "al volver a jugar, la pantalla es otra vez del jugador")


func test_quien_mira_no_puede_mandar() -> void:
	var s := _session()
	var before: String = s.checksum()
	for u: Unit in s.state.units.values():
		s.order_move([u.id] as Array[int], u.pos + Vector2i(2, 0))
	for b: Building in s.state.buildings.values():
		s.queue_unit(b.id, "villager")
	s.surrender()
	assert_eq(s.checksum(), before)


func test_todas_las_maquinas_juegan() -> void:
	var s := _session()
	for i in 12:
		s.end_turn()
	assert_eq(s.state.turn, 13)
	for row in WatchTable.rows(s.state, s.data):
		assert_true(int(row["villagers"]) > s.data.initial_villagers(), "%s crece" % row["who"])


func test_una_partida_guardada_se_sigue_mirando() -> void:
	var s := _session()
	s.end_turn()
	var other := GameSession.new()
	other.load_game(GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data))
	assert_true(other.watching)


func test_los_mandos_pasan_los_turnos() -> void:
	var s := _session()
	s.hold_resolution = true
	var bar := WatchBar.new(s)
	bar.turn_due.connect(s.end_turn)
	s.turn_started.connect(func(_t: int) -> void: bar.new_turn())
	bar.advance(0.1)
	assert_eq(s.state.turn, 1, "se deja ver el mapa un momento")
	bar.advance(1.0)
	while s.state.turn < 2: # cada bando y, al final, la base de todos
		s.finish_resolution()
	assert_true(s.is_resolving, "el turno pasa solo")
	assert_true(not bar.frozen())
	bar.toggle()
	assert_true(bar.frozen(), "la pausa para también la animación")
	s.finish_resolution()
	bar.advance(5.0)
	assert_eq(s.state.turn, 2, "en pausa no pasan turnos")
	bar.step()
	assert_true(s.is_resolving)
	assert_true(not bar.frozen(), "el turno suelto se ve entero")
	while s.is_resolving:
		s.finish_resolution()
	bar.advance(5.0)
	assert_eq(s.state.turn, 3, "y después para")
	bar.free()


func test_la_pantalla_final_dice_quien_gana() -> void:
	var s := _session([{"ai": "normal", "civ": "francia"}, {"ai": "normal", "civ": "china"}])
	s.state.winner = Unit.OWNER_PLAYER
	assert_eq(EndScreen.watcher_title(s.state, s.data), "Ganan los %s" % s.data.civ_name("francia").to_lower())
	var names: Array = EndBoard.score_rows(s.state, s.data, s.me).map(func(r: Dictionary) -> String: return r["name"])
	assert_true(names.size() == 2 and not names.has("Tú"), "una fila por máquina, sin la tuya")
