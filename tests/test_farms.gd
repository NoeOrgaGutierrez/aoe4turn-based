extends "res://tests/base_test.gd"
## Tests de 005 (granjas). Centro urbano en (2,2) (3×3); molino terminado en (8,2).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	s.state.stocks["wood"] = 500
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.kind = "town_center"
	tc.size = Vector2i(3, 3)
	tc.origin = Vector2i(2, 2)
	s.state.buildings[tc.id] = tc
	return s


func _mill(s: GameSession, origin: Vector2i = Vector2i(8, 2), complete: bool = true) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "mill"
	b.size = Vector2i(2, 2)
	b.origin = origin
	b.complete = complete
	if not complete:
		b.effort = 4
	s.state.buildings[b.id] = b
	return b


func test_setup_session() -> void:
	var s := _session()
	var m := _mill(s)
	assert_eq(s.state.buildings.size(), 2)
	assert_true(m.complete, "molino terminado")
	assert_eq(Order.TYPE_FARM, "granja")


func test_farm_order_roundtrip() -> void:
	var o := Order.new()
	o.type = Order.TYPE_FARM
	o.target_building_id = 7
	var r := Order.from_dict(o.to_dict())
	assert_eq(r.type, Order.TYPE_FARM)
	assert_eq(r.target_building_id, 7)
