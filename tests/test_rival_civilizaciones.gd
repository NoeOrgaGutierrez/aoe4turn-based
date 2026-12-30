extends "res://tests/base_test.gd"
## El rival usa lo propio de su civilización (docs/diseño/ia.md). Empieza con reservas de sobra para no esperar turnos.


func _play(civ: String, turns: int) -> GameSession:
	var s := GameSession.new()
	s.new_game(7, "normal", "inglaterra", civ)
	for t in s.state.rival_stocks:
		s.state.rival_stocks[t] = 1500
	for i in turns:
		s.end_turn()
	return s


func _buildings(s: GameSession, kind: String) -> Array:
	return s.state.buildings.values().filter(func(b: Building) -> bool:
		return b.owner == "rival" and b.kind == kind and b.complete)


func _units(s: GameSession, kind: String) -> Array:
	return s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == "rival" and u.kind == kind)


func test_rus_pone_la_cabana_donde_da_oro() -> void:
	var s := _play("rus", 0)
	var best: int = 0 # luego los leñadores talan los árboles de alrededor: cuenta lo que da al ponerla
	for i in 40:
		s.end_turn()
		var gold: int = 0
		for g in CivIncome.tree_gold(s.state, s.data, "rival").values():
			gold += g
		best = maxi(best, gold)
	assert_true(not _buildings(s, "hunting_lodge").is_empty(), "tiene cabaña de caza")
	assert_true(best >= 2, "la cabaña da oro: %d" % best)


func test_mongoles_levantan_el_ovoo_y_producen_doble() -> void:
	var s := _play("mongolia", 0)
	var doubled: bool = false # se apaga cuando no sobra para pagarla: basta con que la use
	for i in 70: # hasta que sale el kan: el turno exacto depende de cómo le vaya la partida
		s.end_turn()
		doubled = doubled or _buildings(s, "barracks").any(func(b: Building) -> bool: return b.double)
		if not _units(s, "khan").is_empty():
			break
	assert_eq(_buildings(s, "ovoo").size(), 1, "un ovoo")
	assert_eq(_units(s, "khan").size(), 1, "un kan")
	assert_true(doubled, "producción doble encendida")


func test_otomanos_usan_la_escuela_militar() -> void:
	var s := _play("otomanos", 40)
	assert_eq(_buildings(s, "military_school").size(), 1, "una escuela")
	assert_true(not s.state.viziers.get("rival", []).is_empty(), "ha nombrado un visir")


func test_chinos_reparten_a_los_funcionarios() -> void:
	var s := _play("china", 40)
	assert_true(_units(s, "official").size() >= 2, "varios funcionarios")
	var paid: Array = CivIncome.tax_gold(s.state, s.data, "rival").values()
	assert_true(paid.filter(func(g: int) -> bool: return g > 0).size() >= 2, "cobran por separado: %s" % [paid])


func test_alemanes_recogen_una_reliquia_con_escolta() -> void:
	var s := _play("alemania", 45)
	assert_true(not _units(s, "prelate").is_empty(), "tiene prelado")
	# Una reliquia a la vista, cerca de su reunión, con tropas de sobra.
	var ai := RivalAI.new()
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai._vision = s.state.vision_of("rival")
	ai._tc = ai._find_tc()
	s.state.ai_memory = {}
	s.state.relics.assign([ai._rally_pos()])
	for i in 4:
		var u := Unit.create(s.state.new_id(), "clubman", ai._rally_pos(), s.data)
		u.owner = "rival"
		s.state.units[u.id] = u
	for i in 20:
		if s.state.relics_held["rival"] == 0:
			s.end_turn()
	assert_eq(s.state.relics_held["rival"], 1, "la ha guardado")


func test_la_reliquia_no_retiene_a_todo_el_ejercito() -> void:
	var s := _play("alemania", 45)
	var ai := RivalAI.new()
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai._vision = s.state.vision_of("rival")
	ai._tc = ai._find_tc()
	s.state.ai_memory = {}
	s.state.relics.assign([ai._rally_pos()])
	for i in 6:
		var u := Unit.create(s.state.new_id(), "clubman", ai._rally_pos(), s.data)
		u.owner = "rival"
		s.state.units[u.id] = u
	assert_true(RivalAICivs.relic_target(ai).x >= 0, "va a por la reliquia")
	assert_eq(RivalAICivs.escort_relic(ai, ai._soldiers()).size(), 1, "con una escuadra basta")
