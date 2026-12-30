extends "res://tests/base_test.gd"
## Cuándo se pierde: sin centro urbano ni aldeanos. Y la máquina, que se rinde cuando no puede ganar.


func _no(v: bool, msg: String = "") -> void:
	assert_true(not v, msg)


func _game() -> GameSession:
	var s := GameSession.new()
	s.new_game(7)
	s.rival_ai_enabled = false
	return s


func _center(s: GameSession, who: String) -> Building:
	return s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == who and b.kind == "town_center")[0]


func test_losing_the_first_center_is_not_losing() -> void:
	var s := _game()
	s.end_turn()
	_center(s, "rival").hp = 0
	for i in 15:
		s.end_turn()
	assert_eq(s.state.winner, "", "le quedan aldeanos")
	for u: Unit in s.state.units.values():
		if u.owner == "rival" and u.kind == "villager":
			s.state.units.erase(u.id)
	s.end_turn()
	assert_eq(s.state.winner, "player", "sin centro urbano ni aldeanos, sí")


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
	for i in ai._paced("surrender_crushed_turns") - 1:
		RivalAIApuros.surrender(ai)
	assert_true(not TurnResolver.resigns(s.state, "rival"), "sin tropas pero con sus aldeanos, sigue")
	ai._mem().erase("crushed")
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


func test_the_machine_surrenders_if_it_stays_crushed_with_its_base_intact() -> void:
	var s := _game()
	s.end_turn()
	for u: Unit in s.state.units.values():
		if u.owner == "rival" and s.data.is_military(u.kind):
			s.state.units.erase(u.id)
	var ai := RivalAI.new()
	ai.who = "rival"
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai._vision = s.state.vision_of("rival")
	s.state.turn = ai._paced("surrender_from")
	ai._mem()["seen"] = {"9001": ["swordsman", s.state.turn, 5, 5], "9002": ["swordsman", s.state.turn, 5, 6]}
	for i in ai._paced("surrender_crushed_turns") - 1:
		RivalAIApuros.surrender(ai)
	_no(TurnResolver.resigns(s.state, "rival"), "aún puede rehacer su ejército")
	RivalAIApuros.surrender(ai)
	assert_true(TurnResolver.resigns(s.state, "rival"))
