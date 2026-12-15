extends "res://tests/base_test.gd"
## Exploración automática del explorador (#187): elección de destino, orden, cancelación y guardado.


func _session(w: int = 48, h: int = 48) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(w, h)
	s.state.vision = Vision.create(w, h)
	return s


func _scout(s: GameSession, at: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), "scout", at, s.data)
	s.state.units[u.id] = u
	return u


func _town_center(s: GameSession, origin: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "town_center"
	b.origin = origin
	b.size = s.data.building_size("town_center")
	b.complete = true
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _explore_all(s: GameSession) -> void:
	s.state.vision.explored.fill(1)


func _turn(s: GameSession) -> void:
	s.end_turn()
	s.finish_resolution()


func test_picks_target_that_reveals_most_new_cells() -> void:
	var s := _session()
	var u := _scout(s, Vector2i(10, 24))
	# Mitad oeste ya vista: mejor ir al este.
	for y in 48:
		for x in range(0, 24):
			s.state.vision.explored[y * 48 + x] = 1
	var pick: Dictionary = ScoutExplorer.choose(s.state, s.data, u)
	assert_eq(pick["kind"], ScoutExplorer.KIND_VISIT)
	var t: Vector2i = pick["target"]
	assert_true(t.x > u.pos.x + 4, "va hacia lo no visto")
	assert_true(maxi(absi(t.x - u.pos.x), absi(t.y - u.pos.y)) <= u.move_per_turn, "a su alcance (pasos)")


func test_nothing_new_in_reach_heads_to_nearest_unseen() -> void:
	var s := _session()
	var u := _scout(s, Vector2i(5, 5))
	_explore_all(s)
	for y in range(40, 48):
		for x in range(40, 48):
			s.state.vision.explored[y * 48 + x] = 0
	var pick: Dictionary = ScoutExplorer.choose(s.state, s.data, u)
	assert_eq(pick["kind"], ScoutExplorer.KIND_VISIT)
	var t: Vector2i = pick["target"]
	assert_true(maxi(absi(t.x - u.pos.x), absi(t.y - u.pos.y)) > u.move_per_turn, "fuera de su alcance: se acerca")
	assert_true(t.x >= 40 and t.y >= 40, "casilla sin ver")


func test_unreachable_unseen_cells_do_not_count() -> void:
	var s := _session()
	var u := _scout(s, Vector2i(5, 5))
	_town_center(s, Vector2i(10, 10))
	_explore_all(s)
	# Casilla sin ver rodeada de agua: inalcanzable.
	for y in range(30, 35):
		for x in range(30, 35):
			s.state.map.terrain[y * 48 + x] = GameMap.TERRAIN_WATER
	s.state.rebuild_occupancy()
	s.state.vision.explored[32 * 48 + 32] = 0
	var pick: Dictionary = ScoutExplorer.choose(s.state, s.data, u)
	assert_eq(pick["kind"], ScoutExplorer.KIND_HOME)


func test_all_explored_returns_home_and_stops() -> void:
	var s := _session()
	var tc := _town_center(s, Vector2i(10, 10))
	var u := _scout(s, Vector2i(40, 40))
	_explore_all(s)
	s.order_explore([u.id])
	var guard: int = 0
	while u.order.is_active() and guard < 20:
		_turn(s)
		guard += 1
	assert_true(guard < 20, "la orden termina")
	assert_true(tc.is_adjacent(u.pos), "junto al centro urbano")
	assert_eq(u.state, Unit.State.IDLE)


func test_auto_explore_keeps_going_and_discovers() -> void:
	var s := _session()
	_town_center(s, Vector2i(2, 2))
	var u := _scout(s, Vector2i(10, 10))
	s.state.vision.update(s.state, s.data)
	var before: int = s.state.vision.explored.count(1)
	s.order_explore([u.id])
	for i in 4:
		_turn(s)
		assert_eq(u.order.type, Order.TYPE_EXPLORE, "sigue explorando")
		assert_true(u.order.is_active(), "orden activa")
	assert_true(s.state.vision.explored.count(1) > before + 200, "descubre casillas")


func test_explore_covers_small_map_and_ends() -> void:
	var s := _session(24, 24)
	_town_center(s, Vector2i(2, 2))
	var u := _scout(s, Vector2i(5, 5))
	s.state.vision.update(s.state, s.data)
	s.order_explore([u.id])
	var guard: int = 0
	while u.order.is_active() and guard < 60:
		_turn(s)
		guard += 1
	assert_true(guard < 60, "termina")
	assert_eq(s.state.vision.explored.count(0), 0, "todo explorado")


func test_other_order_cancels_explore() -> void:
	var s := _session()
	var u := _scout(s, Vector2i(10, 10))
	s.order_explore([u.id])
	assert_eq(u.order.type, Order.TYPE_EXPLORE)
	s.order_move([u.id], Vector2i(20, 20))
	assert_eq(u.order.type, Order.TYPE_MOVE)


func test_villager_cannot_explore() -> void:
	var s := _session()
	var v := Unit.create(s.state.new_id(), "villager", Vector2i(3, 3), s.data)
	s.state.units[v.id] = v
	assert_true(not s.order_explore([v.id]), "rechazada")
	assert_true(v.order == null)


func test_explore_order_survives_save_and_load() -> void:
	var s := _session()
	_town_center(s, Vector2i(2, 2))
	var u := _scout(s, Vector2i(10, 10))
	s.order_explore([u.id])
	_turn(s)
	var loaded: GameState = GameState.from_dict(s.state.to_dict(), s.data)
	var lu: Unit = loaded.units[u.id]
	assert_eq(lu.order.type, Order.TYPE_EXPLORE)
	assert_true(lu.order.is_active())
	var s2 := GameSession.new()
	s2.data = s.data
	s2.state = loaded
	var before: Vector2i = lu.pos
	_turn(s2)
	assert_true(lu.pos != before, "sigue explorando tras cargar")


func _run(seed_value: int) -> Array:
	var s := GameSession.new()
	s.new_game(seed_value)
	var ids: Array[int] = []
	for u: Unit in s.state.units.values():
		if u.kind == "scout":
			ids.append(u.id)
	s.order_explore(ids)
	var trail: Array = []
	for i in 6:
		_turn(s)
		for id in ids:
			trail.append(s.state.units[id].pos)
	return trail


func test_same_seed_same_route() -> void:
	assert_eq(_run(11), _run(11))


func test_reach_is_measured_in_route_steps_around_obstacles() -> void:
	var s := _session()
	var u := _scout(s, Vector2i(10, 24))
	# Muro de agua con un único paso lejos: lo del otro lado queda a más de 8 pasos de ruta.
	for y in range(0, 48):
		if y != 2:
			s.state.map.terrain[y * 48 + 14] = GameMap.TERRAIN_WATER
	s.state.rebuild_occupancy()
	s.state.vision.explored.fill(1)
	for y in 48:
		for x in range(20, 48):
			s.state.vision.explored[y * 48 + x] = 0
	var pick: Dictionary = ScoutExplorer.choose(s.state, s.data, u)
	var field: PackedInt32Array = Pathfinder.distance_field(s.state.map, u.pos)
	var t: Vector2i = pick["target"]
	assert_true(field[t.y * 48 + t.x] >= 0, "alcanzable")
	assert_true(field[t.y * 48 + t.x] <= u.move_per_turn, "a su alcance en pasos de ruta")
	assert_true(t.x < 14, "no atraviesa el muro: se queda de su lado hasta rodearlo")


func test_explorers_never_exceed_four_per_tile() -> void:
	var s := _session()
	_town_center(s, Vector2i(2, 2))
	var ids: Array[int] = []
	for i in 6:
		ids.append(_scout(s, Vector2i(30, 30)).id)
	s.state.vision.update(s.state, s.data)
	s.order_explore(ids)
	for t in 3:
		_turn(s)
		var counts: Dictionary = {}
		for id in ids:
			var p: Vector2i = s.state.units[id].pos
			counts[p] = int(counts.get(p, 0)) + 1
		for p in counts:
			assert_true(int(counts[p]) <= 4, "máx. 4 por casilla")


func test_vision_of_stacked_units_does_not_change() -> void:
	var s := _session()
	_scout(s, Vector2i(20, 20))
	s.state.vision.update(s.state, s.data)
	var n: int = s.state.vision.explored.count(1)
	_scout(s, Vector2i(20, 20))
	s.state.vision.update(s.state, s.data)
	assert_eq(s.state.vision.explored.count(1), n)
