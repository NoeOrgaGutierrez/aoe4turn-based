extends "res://tests/base_test.gd"
## #201: al terminar la obra, los constructores se ponen a trabajar según `auto_work`.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.kind = "town_center"
	tc.size = Vector2i(3, 3)
	tc.origin = Vector2i(2, 2)
	s.state.buildings[tc.id] = tc
	s.state.rebuild_occupancy()
	return s


## Obra a un punto de terminar (progreso effort-1) con constructores junto a ella.
func _site(s: GameSession, kind: String, origin: Vector2i, n: int) -> Array:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.size = s.data.building_size(kind)
	b.origin = origin
	b.effort = s.data.build_effort(kind)
	b.progress = b.effort - 1
	b.complete = false
	b.walkable = s.data.is_walkable_building(kind)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	var us: Array = []
	for i in n:
		var u := Unit.create(s.state.new_id(), "villager", Vector2i(origin.x - 1, origin.y + i), s.data)
		var o := Order.new()
		o.type = Order.TYPE_BUILD
		o.target_building_id = b.id
		u.order = o
		s.state.units[u.id] = u
		us.append(u)
	return [b, us]


func _tree(s: GameSession, type: String, pos: Vector2i) -> ResourceNode:
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = type
	r.pos = pos
	r.remaining = 100
	s.state.resources[r.id] = r
	s.state.rebuild_occupancy()
	return r


func test_farm_one_builder_farms() -> void:
	var s := _session()
	var r := _site(s, "farm", Vector2i(20, 20), 1)
	var u: Unit = r[1][0]
	s.end_turn()
	assert_true((r[0] as Building).complete, "granja terminada")
	assert_eq(u.order.type, Order.TYPE_FARM)
	assert_eq(u.order.target_building_id, (r[0] as Building).id)
	s.end_turn()
	s.end_turn()
	assert_true(u.carry_amount > 0 or int(s.state.stocks.get("food", 0)) > 0, "cultiva")


func test_farm_two_builders_only_lowest_id() -> void:
	var s := _session()
	var r := _site(s, "farm", Vector2i(20, 20), 2)
	s.end_turn()
	var a: Unit = r[1][0]
	var b: Unit = r[1][1]
	assert_eq(a.order.type, Order.TYPE_FARM)
	assert_eq(b.order.status, Order.STATUS_COMPLETED)
	assert_eq(b.state, Unit.State.IDLE)


func test_lumber_camp_gathers_nearest_wood() -> void:
	var s := _session()
	_tree(s, "wood", Vector2i(30, 30))
	var near := _tree(s, "wood", Vector2i(25, 20))
	var r := _site(s, "lumber_camp", Vector2i(20, 20), 1)
	s.end_turn()
	var u: Unit = r[1][0]
	assert_eq(u.order.type, Order.TYPE_GATHER)
	assert_eq(u.order.target_resource_id, near.id)
	assert_eq(u.order.resource_type, "wood")


func test_mining_camp_gathers_gold_or_stone_not_wood() -> void:
	var s := _session()
	_tree(s, "wood", Vector2i(22, 20))
	var g := _tree(s, "gold", Vector2i(26, 20))
	var r := _site(s, "mining_camp", Vector2i(20, 20), 1)
	s.end_turn()
	var u: Unit = r[1][0]
	assert_eq(u.order.target_resource_id, g.id)
	assert_eq(u.order.resource_type, "gold")


func test_camp_without_resource_in_range_stays_idle() -> void:
	var s := _session()
	_tree(s, "wood", Vector2i(38, 38))
	var r := _site(s, "lumber_camp", Vector2i(20, 20), 1)
	s.end_turn()
	var u: Unit = r[1][0]
	assert_eq(u.order.type, Order.TYPE_BUILD)
	assert_eq(u.order.status, Order.STATUS_COMPLETED)
	assert_eq(u.state, Unit.State.IDLE)


func test_mill_gathers_berries() -> void:
	var s := _session()
	var f := _tree(s, "food", Vector2i(24, 20))
	var r := _site(s, "mill", Vector2i(20, 20), 1)
	s.end_turn()
	assert_eq((r[1][0] as Unit).order.target_resource_id, f.id)


func test_house_builders_idle() -> void:
	var s := _session()
	_tree(s, "wood", Vector2i(24, 20))
	var r := _site(s, "house", Vector2i(20, 20), 2)
	s.end_turn()
	for u: Unit in r[1]:
		assert_eq(u.order.type, Order.TYPE_BUILD)
		assert_eq(u.order.status, Order.STATUS_COMPLETED)


func test_unit_with_other_order_not_reassigned() -> void:
	var s := _session()
	var r := _site(s, "farm", Vector2i(20, 20), 2)
	var a: Unit = r[1][0]
	var o := Order.new()
	o.type = Order.TYPE_MOVE
	o.target_pos = Vector2i(10, 10)
	a.order = o
	s.end_turn()
	var b: Unit = r[1][1]
	assert_eq(a.order.type, Order.TYPE_MOVE)
	assert_eq(b.order.type, Order.TYPE_FARM)
