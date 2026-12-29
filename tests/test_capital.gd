extends "res://tests/base_test.gd"
## La capital: quien la pierde tiene unos turnos para recuperarla o queda fuera. Y la máquina, que se rinde cuando no puede ganar.


func _no(v: bool, msg: String = "") -> void:
	assert_true(not v, msg)


func _game() -> GameSession:
	var s := GameSession.new()
	s.new_game(7)
	s.rival_ai_enabled = false
	return s


func _center(s: GameSession, who: String) -> Building:
	return Capital.of(s.state, who)


func _another(s: GameSession, who: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "town_center"
	b.owner = who
	b.origin = at
	b.size = _center(s, who).size
	b.init_hp(s.data, s.state.mods_of(who, s.data))
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func test_countdown_and_defeat() -> void:
	var s := _game()
	s.end_turn()
	assert_eq(Capital.turns_left(s.state, s.data, "rival"), -1, "en pie no hay cuenta")
	_center(s, "rival").hp = 0
	s.end_turn()
	assert_eq(Capital.turns_left(s.state, s.data, "rival"), 10)
	for i in 9:
		s.end_turn()
	assert_eq(Capital.turns_left(s.state, s.data, "rival"), 1)
	assert_eq(s.state.winner, "")
	s.end_turn()
	assert_eq(s.state.winner, "player", "se acaba el plazo aunque le queden aldeanos")
	assert_true(EndScreen.reason(s.state, s.data).contains("capital"))


func test_repairing_it_stops_the_countdown() -> void:
	var s := _game()
	s.end_turn()
	var b: Building = _center(s, "player")
	b.hp = 0
	s.end_turn()
	for t in s.state.stocks_of("player"):
		s.state.stocks_of("player")[t] = 2000
	assert_true(s.repair_building(b.id)["ok"])
	var news: Array[Dictionary] = []
	s.turn_resolved.connect(func(ev: Array[Dictionary]) -> void: news.append_array(ev))
	for i in 9:
		s.end_turn()
	assert_true(news.any(func(e: Dictionary) -> bool: return e["type"] == "capital_recovered"), "da tiempo a repararla")
	assert_eq(Capital.turns_left(s.state, s.data, "player"), -1)
	assert_eq(s.state.winner, "")


func test_another_center_does_not_replace_it() -> void:
	var s := _game()
	s.end_turn()
	var b: Building = _center(s, "player")
	var other: Building = _another(s, "player", b.origin + Vector2i(12, 0))
	b.hp = 0
	s.end_turn()
	assert_eq(Capital.of(s.state, "player"), b, "la capital no cambia")
	assert_eq(Capital.turns_left(s.state, s.data, "player"), 10)
	_no(s.clear_ruins(b.id), "sus ruinas no se quitan")
	assert_eq(Demolition.can_demolish(s.state, s.data, other), "last_center")
	other.hp = 0 # perder otro centro no abre otra cuenta
	s.end_turn()
	assert_eq(Capital.turns_left(s.state, s.data, "player"), 9)


func test_it_is_saved() -> void:
	var s := _game()
	s.end_turn()
	_center(s, "player").hp = 0
	s.end_turn()
	s.end_turn()
	var again: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	assert_eq(Capital.turns_left(again, s.data, "player"), 9)
	assert_eq(again.capitals, s.state.capitals)



func test_the_machine_repairs_its_capital_first() -> void:
	var s := _game()
	s.end_turn()
	var b: Building = _center(s, "rival")
	_another(s, "rival", b.origin + Vector2i(-12, 0))
	b.hp = 0
	s.end_turn()
	for t in s.state.stocks_of("rival"):
		s.state.stocks_of("rival")[t] = 1000
	RivalAI.play(s, "rival")
	assert_true(b.repairing, "aunque tenga otro centro urbano")


func test_the_machine_surrenders_when_it_cannot_win() -> void:
	var s := _game()
	s.end_turn()
	for u: Unit in s.state.units.values():
		if u.owner == "rival" and s.data.is_military(u.kind):
			s.state.units.erase(u.id)
	var home: Vector2i = _center(s, "rival").origin
	for i in 6:
		var u: Unit = Unit.create(s.state.new_id(), "swordsman", home + Vector2i(-3, i - 2), s.data)
		s.state.units[u.id] = u
	s.state.update_visions(s.data)
	var ai := RivalAI.new()
	ai.who = "rival"
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai._vision = s.state.vision_of("rival")
	RivalAIGuerra._remember(ai)
	for i in 20:
		RivalAIApuros.surrender(ai)
	_no(TurnResolver.resigns(s.state, "rival"), "al principio de la partida, nunca")
	s.state.turn = ai._paced("surrender_from")
	RivalAIGuerra._remember(ai)
	for i in 20:
		RivalAIApuros.surrender(ai)
	assert_true(not TurnResolver.resigns(s.state, "rival"), "sin tropas pero con sus aldeanos, sigue")
	var workers: Array[Unit] = ai._villagers()
	for i in workers.size() / 2 + 1:
		s.state.units.erase(workers[i].id)
	for i in ai._paced("surrender_turns") - 1:
		RivalAIApuros.surrender(ai)
	_no(TurnResolver.resigns(s.state, "rival"), "aguanta unos turnos")
	RivalAIApuros.surrender(ai)
	assert_true(TurnResolver.resigns(s.state, "rival"))
	s.end_turn()
	assert_eq(s.state.winner, "player")
	assert_true(EndScreen.reason(s.state, s.data).contains("rinde"))
