extends "res://tests/base_test.gd"
## #190 parte 3: acciones con alcance por casilla adyacente (8 vecinas), capacidad de 4 y nacimiento.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.data.buildings["town_center"]["frontier"] = 40 # aquí no se prueba la frontera
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.origin = Vector2i(2, 2)
	s.state.buildings[tc.id] = tc
	s.state.rebuild_occupancy()
	s.state.stocks["wood"] = 100
	s.state.stocks["food"] = 200
	add_finished_houses(s.state, 2)
	return s


func _villager(s: GameSession, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), "villager", pos, s.data)
	s.state.units[u.id] = u
	return u


func test_gather_goes_to_other_adjacent_when_nearest_is_full() -> void:
	var s := _session()
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "wood"
	r.pos = Vector2i(20, 20)
	r.remaining = 100
	s.state.resources[r.id] = r
	s.state.rebuild_occupancy()
	for i in 4:
		_villager(s, Vector2i(19, 20))
	var u := _villager(s, Vector2i(15, 20))
	s.order_gather([u.id], r.id)
	s.end_turn()
	assert_true(maxi(absi(u.pos.x - 20), absi(u.pos.y - 20)) == 1, "acaba adyacente al árbol")
	assert_true(u.pos != Vector2i(19, 20), "no entra en la casilla llena")
	assert_eq(u.carry_amount, 5, "recolecta ese turno")


func test_build_counts_diagonal_neighbour() -> void:
	var s := _session()
	var u := _villager(s, Vector2i(9, 9))
	var res: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	var b: Building = s.state.buildings[int(res["building_id"])]
	assert_true(b.is_adjacent(Vector2i(9, 9)), "la esquina diagonal es adyacente")
	assert_eq(b.effort, s.data.build_effort("house"), "la obra usa el esfuerzo de sus datos")
	s.end_turn()
	assert_eq(u.pos, Vector2i(9, 9), "no se mueve: ya está en alcance")
	assert_eq(b.progress, 1, "aporta esfuerzo desde la diagonal")


func test_spawn_uses_nearest_tile_with_room_when_adjacent_are_full() -> void:
	var s := _session()
	var tc: Building = s.state.buildings.values()[0]
	# Solo (1,1) queda libre entre las adyacentes y se llena con 4 unidades; el resto, bloqueadas.
	for p in tc.adjacent_cells():
		if p != Vector2i(1, 1):
			s.state.map.blocked[p] = true
	for i in 4:
		_villager(s, Vector2i(1, 1))
	s.queue_unit(tc.id, "villager")
	tc.queue[0]["remaining"] = 1
	s.end_turn()
	assert_eq(s.state.units.size(), 5, "nace la unidad")
	var born: Unit = s.state.units[s.state.units.keys().max()]
	assert_eq(born.pos, Vector2i(0, 0), "casilla con hueco más cercana por ruta (menor y, menor x)")
	var counts: Dictionary = {}
	for u: Unit in s.state.units.values():
		counts[u.pos] = int(counts.get(u.pos, 0)) + 1
		assert_true(counts[u.pos] <= s.data.tile_capacity(), "nunca más de 4 por casilla")


func test_spawn_fills_adjacent_tile_up_to_four() -> void:
	var s := _session()
	var tc: Building = s.state.buildings.values()[0]
	for p in tc.adjacent_cells():
		if p != Vector2i(1, 1):
			s.state.map.blocked[p] = true
	for i in 3:
		_villager(s, Vector2i(1, 1))
	s.queue_unit(tc.id, "villager")
	tc.queue[0]["remaining"] = 1
	s.end_turn()
	var born: Unit = s.state.units[s.state.units.keys().max()]
	assert_eq(born.pos, Vector2i(1, 1), "la 4.ª cabe en la casilla adyacente")
