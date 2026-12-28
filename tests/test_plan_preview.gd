extends "res://tests/base_test.gd"
## Previsualización de lo que hará una unidad el turno siguiente (#205): no cambia el estado y coincide con la resolución.


func _session(at: Vector2i, kind: String = "villager") -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	s.state.vision = Vision.create(40, 40)
	var id: int = s.state.new_id()
	s.state.units[id] = Unit.create(id, kind, at, s.data)
	return s


func test_move_preview_matches_resolution_and_keeps_state() -> void:
	var s := _session(Vector2i(2, 2))
	s.order_move([1], Vector2i(20, 2))
	var before: Dictionary = s.state.to_dict()
	var plan: Dictionary = TurnResolver.preview_unit(s.state, s.data, 1)
	assert_eq(s.state.to_dict(), before, "la previsualización no toca el estado")
	assert_eq(s.state.units[1].pos, Vector2i(2, 2), "la unidad no se mueve al dar la orden")
	var turn: Array = plan["turn"]
	assert_true(not turn.is_empty(), "hay tramo de este turno")
	assert_true(not (plan["rest"] as Array).is_empty(), "queda ruta para los turnos siguientes")
	s.end_turn()
	s.finish_resolution()
	assert_eq(s.state.units[1].pos, turn[turn.size() - 1], "el resultado coincide con lo mostrado")


func test_build_preview_walks_to_the_site() -> void:
	var s := _session(Vector2i(2, 2))
	s.data.buildings["town_center"]["frontier"] = 60 # todo el mapa es suyo
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.origin = Vector2i(30, 30)
	s.state.buildings[tc.id] = tc
	s.state.rebuild_occupancy()
	s.state.stocks["wood"] = 1000
	s.state.vision.explored.fill(1)
	var r: Dictionary = s.order_build([1], "house", Vector2i(15, 2))
	assert_true(r["ok"], "obra ordenada")
	var plan: Dictionary = TurnResolver.preview_unit(s.state, s.data, 1)
	assert_true(not (plan["turn"] as Array).is_empty(), "se ve su rastro hacia la obra")
	assert_eq(s.state.units[1].pos, Vector2i(2, 2), "sigue donde estaba hasta terminar el turno")


func test_no_order_no_preview() -> void:
	var s := _session(Vector2i(2, 2))
	var plan: Dictionary = TurnResolver.preview_unit(s.state, s.data, 1)
	assert_true((plan["turn"] as Array).is_empty(), "sin orden no hay rastro")
