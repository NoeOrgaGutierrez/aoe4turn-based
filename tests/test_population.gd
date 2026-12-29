extends "res://tests/base_test.gd"
## Cálculo de población (FR-002, SC-004).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.origin = Vector2i(2, 2)
	s.state.buildings[tc.id] = tc
	return s


func _add_house(s: GameSession, complete: bool) -> Building:
	var h := Building.new()
	h.id = s.state.new_id()
	h.kind = "house"
	h.size = Vector2i(2, 2)
	h.complete = complete
	s.state.buildings[h.id] = h
	return h


func test_current_cuenta_unidades_y_colas() -> void:
	var s := _session()
	for i in 3:
		var u := Unit.create(s.state.new_id(), "villager", Vector2i(10 + i, 10), s.data)
		s.state.units[u.id] = u
	assert_eq(Population.current(s.state), 3)
	var tc: Building = s.state.buildings.values()[0]
	tc.queue.append({"unit_kind": "villager", "cost": {"food": 50}, "remaining": 2})
	tc.queue.append({"unit_kind": "villager", "cost": {"food": 50}, "remaining": 2})
	assert_eq(Population.current(s.state), 5)


func test_maximum_centro_y_casas() -> void:
	var s := _session()
	assert_eq(Population.maximum(s.state, s.data), 10)
	_add_house(s, true)
	assert_eq(Population.maximum(s.state, s.data), 15)


func test_obra_no_suma() -> void:
	var s := _session()
	_add_house(s, false)
	assert_eq(Population.maximum(s.state, s.data), 10)


func test_tope_200() -> void:
	var s := _session()
	for i in 60:
		_add_house(s, true)
	assert_eq(Population.maximum(s.state, s.data), 200)


func test_escenario_inicial_11_de_15() -> void:
	var s := GameSession.new()
	s.new_game(42)
	assert_eq(s.population(), {"current": 11, "max": 15})
