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


## Distancia mínima entre cualquier par de unidades y todas en terreno transitable.
func _no_overlap(s: GameSession, msg: String) -> void:
	var units: Array = s.state.units.values()
	for i in units.size():
		var a: Unit = units[i]
		assert_true(s.state.map.is_walkable(a.cell()), "%s: unidad en casilla no transitable" % msg)
		for j in range(i + 1, units.size()):
			var b: Unit = units[j]
			assert_true(a.pos.distance_to(b.pos) >= a.radius + b.radius - 0.001,
				"%s: unidades %d y %d solapadas" % [msg, a.id, b.id])


func _unit(s: GameSession, id: int) -> Unit:
	return s.state.units[id]


func test_unaligned_target_arrives_exactly() -> void:
	var s := _session(32, 32, [Vector2i(2, 2)])
	var id: int = _ids(s)[0]
	var target := Vector2(10.37, 5.81)
	s.order_move([id], target)
	assert_eq(_unit(s, id).order.target_pos, target, "el destino no se redondea a casilla")
	for i in 3:
		s.end_turn()
	var u: Unit = _unit(s, id)
	assert_true(u.pos.distance_to(target) < 0.1, "llega con error < 0.1 (SC-001): %s" % str(u.pos))
	assert_eq(u.order.status, Order.STATUS_COMPLETED)
	assert_eq(u.state, Unit.State.IDLE)


func test_straight_line_by_arc_length_and_continues() -> void:
	var s := _session(32, 32, [Vector2i(2, 2)])
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2(20.5, 2.5))
	var expected: Array[float] = [6.5, 10.5, 14.5, 18.5, 20.5]
	for i in expected.size():
		s.end_turn()
		assert_eq(_unit(s, id).pos, Vector2(expected[i], 2.5), "turno %d" % (i + 1))
		assert_eq(s.state.turn, i + 2, "el turno sube en 1")
	assert_eq(_unit(s, id).state, Unit.State.IDLE, "queda inactivo")
	assert_eq(_unit(s, id).order.status, Order.STATUS_COMPLETED)


func test_diagonal_and_orthogonal_cost_same_arc_length() -> void:
	var s := _session(32, 32, [Vector2i(2, 2), Vector2i(2, 10)])
	var ids := _ids(s)
	s.order_move([ids[0]], Vector2(2.5, 2.5) + Vector2(10, 10))
	s.order_move([ids[1]], Vector2(2.5, 10.5) + Vector2(20, 0))
	s.end_turn()
	assert_true(absf(_unit(s, ids[0]).pos.distance_to(Vector2(2.5, 2.5)) - 4.0) < 0.002, "diagonal: 4,0 de alcance")
	assert_true(absf(_unit(s, ids[1]).pos.distance_to(Vector2(2.5, 10.5)) - 4.0) < 0.002, "ortogonal: 4,0 de alcance")
	assert_true(_unit(s, ids[0]).pos.x > 5.3 and _unit(s, ids[0]).pos.x < 5.4, "la diagonal avanza 4/√2 por eje")


func test_target_at_exact_reach_arrives_this_turn() -> void:
	var s := _session(32, 32, [Vector2i(2, 2)])
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2(6.5, 2.5))
	s.end_turn()
	assert_eq(_unit(s, id).pos, Vector2(6.5, 2.5))
	assert_eq(_unit(s, id).order.status, Order.STATUS_COMPLETED, "llega en el mismo turno")


func test_new_order_midway_starts_from_real_position() -> void:
	var s := _session(32, 32, [Vector2i(2, 2)])
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2(20.5, 2.5))
	s.end_turn()
	assert_eq(_unit(s, id).pos, Vector2(6.5, 2.5))
	s.order_move([id], Vector2(6.5, 12.5))
	s.end_turn()
	assert_eq(_unit(s, id).pos, Vector2(6.5, 6.5), "sale de (6.5, 2.5), no de la casilla")


func test_same_state_same_result() -> void:
	var results: Array = []
	for _r in 2:
		var s := _session(32, 32, [Vector2i(2, 2), Vector2i(3, 9)], [Vector2i(8, 5), Vector2i(8, 6), Vector2i(8, 7)])
		var ids := _ids(s)
		s.order_move(ids, Vector2(17.37, 6.81))
		for _t in 4:
			s.end_turn()
		results.append(s.state.to_dict())
	assert_eq(results[0], results[1], "mismo estado y órdenes ⇒ mismo resultado (SC-005)")


func test_path_goes_around_obstacle() -> void:
	var wall: Array[Vector2i] = []
	for y in range(0, 8):
		wall.append(Vector2i(6, y))
	var s := _session(16, 16, [Vector2i(2, 2)], wall)
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2(10.5, 2.5))
	for _t in 6:
		s.end_turn()
		assert_true(s.state.map.is_walkable(_unit(s, id).cell()), "nunca dentro de un obstáculo")
	assert_true(_unit(s, id).pos.distance_to(Vector2(10.5, 2.5)) < 0.01, "rodea el muro y llega")


func test_occupied_target_is_redirected_to_free_point() -> void:
	var s := _session(32, 32, [Vector2i(0, 2), Vector2i(8, 2)])
	var ids := _ids(s)
	s.order_move([ids[0]], Vector2(4.5, 2.5))
	s.order_move([ids[1]], Vector2(4.5, 2.5))
	s.end_turn()
	assert_eq(_unit(s, ids[0]).pos, Vector2(4.5, 2.5), "gana el id menor")
	assert_true(_unit(s, ids[1]).order.target_pos.distance_to(Vector2(4.5, 2.5)) >= 0.4 - 0.001, "se redirige a un punto libre")
	s.end_turn()
	_no_overlap(s, "turno 2")


func test_group_order_distinct_targets() -> void:
	var start: Array[Vector2i] = []
	for i in 6:
		start.append(Vector2i(i, 0))
	var s := _session(32, 32, start)
	var ids := _ids(s)
	s.order_move(ids, Vector2(15.5, 15.5))
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var d: float = _unit(s, ids[i]).order.target_pos.distance_to(_unit(s, ids[j]).order.target_pos)
			assert_true(d >= 0.4 - 0.001, "destinos separados")
	for i in 10:
		s.end_turn()
	for id in ids:
		assert_true(_unit(s, id).pos.distance_to(_unit(s, id).order.target_pos) < 0.01, "llegan a su punto")
	_no_overlap(s, "al final")


func test_blocked_target_is_redirected() -> void:
	var s := _session(32, 32, [Vector2i(5, 5)], [Vector2i(10, 10)])
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2(10.5, 10.5))
	var t: Vector2 = _unit(s, id).order.target_pos
	assert_true(s.state.map.is_walkable(Vector2i(floori(t.x), floori(t.y))), "punto libre más cercano")
	assert_true(t.distance_to(Vector2(10.5, 10.5)) <= 1.01, "cerca del pedido: %s" % str(t))
	s.order_move([id], Vector2(-3, 4))
	assert_true(absf(_unit(s, id).order.target_pos.x - 0.2) < 0.001, "fuera del mapa se lleva al borde válido")


func test_no_route_cancels_order() -> void:
	var s := _session(32, 32, [Vector2i(0, 0)], [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)])
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2(10.5, 10.5))
	s.end_turn()
	var u: Unit = _unit(s, id)
	assert_eq(u.cell(), Vector2i(0, 0), "no se mueve")
	assert_eq(u.state, Unit.State.IDLE)
	assert_eq(u.order.status, Order.STATUS_CANCELLED)


func test_random_orders_stay_on_walkable_ground() -> void:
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
			s.order_move(group, Vector2(rng.randf_range(0.0, 20.0), rng.randf_range(0.0, 20.0)))
		s.end_turn()
		for u: Unit in s.state.units.values():
			assert_true(s.state.map.is_walkable(u.cell()), "turno %d: unidad en casilla no transitable" % turn)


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
	s.order_move([id], Vector2(10.5, 10.5))
	assert_eq(s.state.to_dict(), before, "sin cambios")
	assert_true(s.is_resolving, "sigue resolviendo")
	s.is_resolving = false
	s.preview_path(id, Vector2(10.5, 10.5))
	assert_eq(s.state.to_dict(), before, "preview_path no cambia el estado")


func test_preview_path_length_and_turns() -> void:
	var s := _session(32, 32, [Vector2i(2, 2)])
	var id: int = _ids(s)[0]
	var pv: Dictionary = s.preview_path(id, Vector2(20.5, 2.5))
	assert_eq((pv["path"] as Array).size(), 1, "línea recta: un solo tramo")
	assert_true(absf(float(pv["length"]) - 18.0) < 0.001, "longitud real")
	assert_eq(pv["turns"], 5)
	assert_true(bool(pv["reachable"]))
	var enclosed := _session(8, 8, [Vector2i(0, 0)], [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)])
	var pv2: Dictionary = enclosed.preview_path(_ids(enclosed)[0], Vector2(5.5, 5.5))
	assert_true(not bool(pv2["reachable"]), "sin ruta")


func test_hold_resolution_until_finished() -> void:
	var s := _session(16, 16, [Vector2i(3, 3)])
	s.hold_resolution = true
	s.end_turn()
	assert_true(s.is_resolving, "espera a la UI")
	s.finish_resolution()
	assert_true(not s.is_resolving)


# --- Spec 165, US2: huecos entre edificios ---------------------------------------------------------

func _house(s: GameSession, origin: Vector2i, size: Vector2i) -> void:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "house"
	b.origin = origin
	b.size = size
	s.state.buildings[b.id] = b


## Dos edificios contiguos (y 6..12 y 13..19) con un paso de 0,5 entre ellos en y = 13.
func _contiguous_session(water_instead: bool) -> GameSession:
	var s := _session(20, 30, [Vector2i(5, 12)])
	if water_instead:
		for y in range(6, 20):
			for x in range(10, 12):
				s.state.map.set_terrain(Vector2i(x, y), GameMap.TERRAIN_WATER)
	else:
		_house(s, Vector2i(10, 6), Vector2i(2, 7))
		_house(s, Vector2i(10, 13), Vector2i(2, 7))
	s.state.rebuild_occupancy()
	return s


func test_path_goes_through_gap_between_contiguous_buildings() -> void:
	var through := _contiguous_session(false)
	var around := _contiguous_session(true)
	var from := Vector2(5.5, 12.5)
	var target := Vector2(15.5, 14.5)
	var p1: Dictionary = through.preview_path(_ids(through)[0], target)
	var p2: Dictionary = around.preview_path(_ids(around)[0], target)
	assert_true(bool(p1["reachable"]) and bool(p2["reachable"]), "ambas rutas existen")
	assert_true(float(p1["length"]) <= 0.7 * float(p2["length"]),
		"por el hueco ≥ 30 %% más corta (%.2f vs %.2f)" % [float(p1["length"]), float(p2["length"])])
	var nav: NavGrid = through.state.map.nav(0.2)
	var cur: Vector2 = from
	for q: Vector2 in p1["path"]:
		assert_true(nav.sweep_clear(cur, q), "cada tramo libre de obstáculos")
		cur = q


func test_unit_crosses_gap_and_never_enters_obstacle() -> void:
	var s := _contiguous_session(false)
	var id: int = _ids(s)[0]
	var target := Vector2(15.5, 14.5)
	s.order_move([id], target)
	var nav: NavGrid = s.state.map.nav(0.2)
	for t in 8:
		s.end_turn()
		assert_true(nav.point_clear(_unit(s, id).pos), "turno %d: dentro de un obstáculo %s" % [t, str(_unit(s, id).pos)])
	assert_true(_unit(s, id).pos.distance_to(target) < 0.01, "cruza y llega")


func test_enclosed_target_goes_to_nearest_reachable_point() -> void:
	var s := _session(20, 20, [Vector2i(1, 1)])
	for i in range(8, 15):
		for p in [Vector2i(i, 8), Vector2i(i, 14), Vector2i(8, i), Vector2i(14, i)]:
			s.state.map.set_terrain(p, GameMap.TERRAIN_WATER)
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2(11.5, 11.5))  # dentro del anillo de agua: inalcanzable
	for t in 6:
		s.end_turn()
	var u: Unit = _unit(s, id)
	assert_eq(u.order.status, Order.STATUS_COMPLETED, "no se queda bloqueada")
	assert_eq(u.state, Unit.State.IDLE)
	assert_true(u.pos.distance_to(Vector2(11.5, 11.5)) < 6.0, "se acerca al destino: %s" % str(u.pos))
	assert_true(u.pos.x < 8.0 or u.pos.y < 8.0, "se queda fuera del anillo: %s" % str(u.pos))


func test_building_placed_on_idle_unit_pushes_it_out() -> void:
	var s := _session(16, 16, [Vector2i(5, 5)])
	var id: int = _ids(s)[0]
	_house(s, Vector2i(4, 4), Vector2i(3, 3))
	s.state.rebuild_occupancy()
	var u: Unit = _unit(s, id)
	assert_true(s.state.map.nav(u.radius).point_clear(u.pos), "apartada al punto libre más cercano: %s" % str(u.pos))
	assert_true(u.path.is_empty())


func test_stored_path_is_revalidated_when_obstacles_change() -> void:
	var s := _session(24, 12, [Vector2i(2, 5)])
	var id: int = _ids(s)[0]
	s.order_move([id], Vector2(20.5, 5.5))
	s.end_turn()
	_house(s, Vector2i(12, 3), Vector2i(2, 5))
	s.state.rebuild_occupancy()
	var nav: NavGrid = s.state.map.nav(0.2)
	for t in 8:
		s.end_turn()
		assert_true(nav.point_clear(_unit(s, id).pos), "turno %d dentro de un obstáculo" % t)
	assert_true(_unit(s, id).pos.distance_to(Vector2(20.5, 5.5)) < 0.01, "rodea el edificio nuevo y llega")
