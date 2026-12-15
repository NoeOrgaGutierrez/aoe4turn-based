extends "res://tests/base_test.gd"


func _session(w: int, h: int, positions: Array[Vector2i], blocked: Array[Vector2i] = []) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(w, h)
	for p in blocked:
		s.state.map.blocked[p] = true
	for p in positions:
		var id: int = s.state.new_id()
		s.state.units[id] = Unit.create(id, "villager", p, s.data)
	return s


func _ids(s: GameSession) -> Array[int]:
	var out: Array[int] = []
	for id: int in s.state.units.keys():
		out.append(id)
	out.sort()
	return out


func _distinct(s: GameSession, msg: String) -> void:
	var seen: Dictionary = {}
	for u: Unit in s.state.units.values():
		assert_true(not seen.has(u.pos), "%s: dos unidades en %s" % [msg, str(u.pos)])
		assert_true(s.state.map.is_walkable(u.pos), "%s: unidad en casilla no transitable" % msg)
		seen[u.pos] = true


func test_max_four_steps_and_continues() -> void:
	var s := _session(32, 32, [Vector2i(2, 2)])
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2i(20, 2))
	var expected: Array[int] = [6, 10, 14, 18, 20]
	for i in expected.size():
		s.end_turn()
		assert_eq(s.state.units[id].pos.x, expected[i], "turno %d" % (i + 1))
		assert_eq(s.state.turn, i + 2, "el turno sube en 1")
	assert_eq(s.state.units[id].pos, Vector2i(20, 2), "llega al destino")
	assert_eq(s.state.units[id].state, Unit.State.IDLE, "queda inactivo")
	assert_eq(s.state.units[id].order.status, Order.STATUS_COMPLETED)


func test_diagonal_steps_cost_one() -> void:
	var s := _session(32, 32, [Vector2i(0, 0)])
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2i(10, 10))
	s.end_turn()
	assert_eq(s.state.units[id].pos, Vector2i(4, 4))
	s.end_turn()
	s.end_turn()
	assert_eq(s.state.units[id].pos, Vector2i(10, 10))


func test_tile_conflict_lower_id_wins() -> void:
	var s := _session(32, 32, [Vector2i(0, 2), Vector2i(8, 2)])
	var ids := _ids(s)
	s.order_move([ids[0]], Vector2i(4, 2))
	s.order_move([ids[1]], Vector2i(4, 2))
	s.end_turn()
	assert_eq(s.state.units[ids[0]].pos, Vector2i(4, 2), "gana el id menor")
	assert_true(s.state.units[ids[1]].pos != Vector2i(4, 2), "el otro no entra")
	_distinct(s, "turno 1")
	s.end_turn()
	assert_eq(s.state.units[ids[1]].pos, Vector2i(3, 1), "se redirige a la casilla libre más cercana")
	_distinct(s, "turno 2")


func test_group_order_distinct_targets() -> void:
	var start: Array[Vector2i] = []
	for i in 6:
		start.append(Vector2i(i, 0))
	var s := _session(32, 32, start)
	var ids := _ids(s)
	s.order_move(ids, Vector2i(15, 15))
	var targets: Dictionary = {}
	for id in ids:
		var t: Vector2i = s.state.units[id].order.target_pos
		assert_true(not targets.has(t), "destinos distintos")
		targets[t] = true
	for i in 10:
		s.end_turn()
		_distinct(s, "turno %d" % i)
	for id in ids:
		assert_eq(s.state.units[id].pos, s.state.units[id].order.target_pos, "llegan a su casilla")


func test_random_orders_never_overlap_for_100_turns() -> void:
	var blocked: Array[Vector2i] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 40:
		blocked.append(Vector2i(rng.randi_range(0, 19), rng.randi_range(0, 19)))
	var start: Array[Vector2i] = []
	for i in 8:
		start.append(Vector2i(i, 19))
	for b in start:
		blocked.erase(b)
	var s := _session(20, 20, start, blocked)
	var ids := _ids(s)
	for turn in 100:
		if rng.randi_range(0, 2) > 0:
			var group: Array[int] = []
			for id in ids:
				if rng.randi_range(0, 1) == 1:
					group.append(id)
			s.order_move(group, Vector2i(rng.randi_range(0, 19), rng.randi_range(0, 19)))
		s.end_turn()
		_distinct(s, "turno %d" % turn)


func test_blocked_target_is_redirected() -> void:
	var s := _session(32, 32, [Vector2i(5, 5)], [Vector2i(10, 10)])
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2i(10, 10))
	assert_eq(s.state.units[id].order.target_pos, Vector2i(9, 9), "casilla libre más cercana")
	s.order_move([id], Vector2i(-3, 4))
	assert_eq(s.state.units[id].order.target_pos, Vector2i(9, 9), "fuera del mapa se ignora")


func test_no_route_cancels_order() -> void:
	var s := _session(32, 32, [Vector2i(0, 0)], [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)])
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2i(10, 10))
	s.end_turn()
	var u: Unit = s.state.units[id]
	assert_eq(u.pos, Vector2i(0, 0), "no se mueve")
	assert_eq(u.state, Unit.State.IDLE)
	assert_eq(u.order.status, Order.STATUS_CANCELLED)


func test_end_turn_without_orders() -> void:
	var s := _session(16, 16, [Vector2i(3, 3), Vector2i(4, 4)])
	var before: Dictionary = s.state.to_dict()
	s.end_turn()
	assert_eq(s.state.turn, 2)
	var after: Dictionary = s.state.to_dict()
	assert_eq(after["units"], before["units"], "las unidades no cambian")


func test_orders_ignored_while_resolving() -> void:
	var s := _session(16, 16, [Vector2i(3, 3)])
	var id: int = _ids(s)[0]
	s.is_resolving = true
	var before: Dictionary = s.state.to_dict()
	s.end_turn()
	s.order_move([id], Vector2i(10, 10))
	assert_eq(s.state.to_dict(), before, "sin cambios")
	assert_true(s.is_resolving, "sigue resolviendo")
	s.is_resolving = false
	s.preview_path(id, Vector2i(10, 10))
	assert_eq(s.state.to_dict(), before, "preview_path no cambia el estado")


func test_preview_path_and_turns() -> void:
	var s := _session(32, 32, [Vector2i(2, 2)])
	var id: int = _ids(s)[0]
	var pv: Dictionary = s.preview_path(id, Vector2i(20, 2))
	assert_eq((pv["path"] as Array).size(), 18)
	assert_eq(pv["turns"], 5)


func test_hold_resolution_until_finished() -> void:
	var s := _session(16, 16, [Vector2i(3, 3)])
	s.hold_resolution = true
	s.end_turn()
	assert_true(s.is_resolving, "espera a la UI")
	s.finish_resolution()
	assert_true(not s.is_resolving)


## #190: la diagonal no corta esquinas: con un lateral bloqueado la ruta rodea (2 pasos, no 1).
func test_diagonal_does_not_cut_corners() -> void:
	var s := _session(16, 16, [Vector2i(5, 5)], [Vector2i(6, 5)])
	var id: int = _ids(s)[0]
	var path: Array[Vector2i] = Pathfinder.find_path(s.state.map, Vector2i(5, 5), Vector2i(6, 6))
	assert_eq(path.size(), 2, "rodea en 2 pasos")
	s.order_move([id], Vector2i(6, 6))
	s.end_turn()
	assert_eq(s.state.units[id].pos, Vector2i(6, 6), "llega rodeando en un turno")


## #190: una pared se rodea por casillas transitables, siempre acabando el turno en una casilla.
func test_walls_are_walked_around() -> void:
	var wall: Array[Vector2i] = [Vector2i(5, 4), Vector2i(5, 5), Vector2i(5, 6)]
	var s := _session(16, 16, [Vector2i(4, 5)], wall)
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2i(6, 5))
	s.end_turn()
	assert_eq(s.state.units[id].pos, Vector2i(6, 3), "4 pasos por el borde de la pared, sin cortar esquinas")
	s.end_turn()
	assert_eq(s.state.units[id].pos, Vector2i(6, 5), "rodea la pared (6 pasos en total)")


## #190: guardar y cargar a mitad de un movimiento no cambia el resultado.
func test_save_and_load_mid_move_is_identical() -> void:
	var s := _session(32, 32, [Vector2i(2, 2)])
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2i(25, 9))
	s.end_turn()
	var copy: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	assert_eq(copy.units[id].pos, s.state.units[id].pos)
	assert_eq(copy.units[id].order.target_pos, Vector2i(25, 9))
	var s2 := GameSession.new()
	s2.data = s.data
	s2.state = copy
	for i in 3:
		s.end_turn()
		s2.end_turn()
		assert_eq(s2.state.units[id].pos, s.state.units[id].pos, "turno %d tras cargar" % (i + 1))


## #190: la posición de la unidad es una casilla entera.
func test_unit_position_is_an_integer_cell() -> void:
	var s := _session(16, 16, [Vector2i(1, 1)])
	assert_true(typeof(s.state.units[_ids(s)[0]].pos) == TYPE_VECTOR2I, "pos es Vector2i")
