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


func _capacity_ok(s: GameSession, msg: String) -> void:
	var seen: Dictionary = {}
	for u: Unit in s.state.units.values():
		seen[u.pos] = int(seen.get(u.pos, 0)) + 1
		assert_true(seen[u.pos] <= 4, "%s: más de 4 unidades en %s" % [msg, str(u.pos)])
		assert_true(s.state.map.is_walkable(u.pos), "%s: unidad en casilla no transitable" % msg)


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


## #190 parte 2: hasta 4 unidades acaban en la misma casilla; la 5.ª, en la de hueco más cercana.
func test_tile_holds_four_and_fifth_goes_to_nearest_room() -> void:
	var start: Array[Vector2i] = []
	for i in 5:
		start.append(Vector2i(0, 2 + i))
	var s := _session(32, 32, start)
	var ids := _ids(s)
	for id in ids:
		s.state.units[id].order = _move_order(Vector2i(4, 4))
	s.end_turn()
	var at_target: int = 0
	for id in ids:
		if s.state.units[id].pos == Vector2i(4, 4):
			at_target += 1
	assert_eq(at_target, 4, "caben 4")
	assert_true(s.state.units[ids[4]].pos != Vector2i(4, 4), "la 5.ª no entra")
	assert_eq(maxi(absi(s.state.units[ids[4]].pos.x - 4), absi(s.state.units[ids[4]].pos.y - 4)), 1,
			"queda en una casilla vecina con hueco")
	assert_eq(s.state.units[ids[4]].order.status, Order.STATUS_COMPLETED, "se da por llegada")
	_capacity_ok(s, "turno 1")


func _move_order(target: Vector2i) -> Order:
	var o := Order.new()
	o.type = Order.TYPE_MOVE
	o.target_pos = target
	return o


## Las casillas llenas se atraviesan sin bloquearse ni empujar a nadie.
func test_full_tile_can_be_crossed() -> void:
	var s := _session(32, 32, [Vector2i(4, 4), Vector2i(4, 4), Vector2i(4, 4), Vector2i(4, 4), Vector2i(2, 4)])
	var ids := _ids(s)
	s.state.units[ids[4]].order = _move_order(Vector2i(6, 4))
	var before: Array = []
	for i in 4:
		before.append(s.state.units[ids[i]].pos)
	s.end_turn()
	assert_eq(s.state.units[ids[4]].pos, Vector2i(6, 4), "atraviesa la casilla llena sin parar")
	for i in 4:
		assert_eq(s.state.units[ids[i]].pos, before[i], "los demás no se mueven")


## Si el turno acabaría a medio camino en una casilla llena, retrocede a la última con hueco de la ruta.
func test_stops_before_full_tile_mid_route() -> void:
	var corridor: Array[Vector2i] = []
	for x in 32:
		corridor.append(Vector2i(x, 1))
		corridor.append(Vector2i(x, 3))
	var s := _session(32, 32, [Vector2i(4, 2), Vector2i(4, 2), Vector2i(4, 2), Vector2i(4, 2), Vector2i(0, 2)], corridor)
	var ids := _ids(s)
	s.state.units[ids[4]].order = _move_order(Vector2i(12, 2))
	s.end_turn()
	assert_eq(s.state.units[ids[4]].pos, Vector2i(3, 2), "no acaba en la casilla llena")
	s.end_turn()
	assert_eq(s.state.units[ids[4]].pos, Vector2i(7, 2), "sigue su camino")


func test_group_order_shares_target_up_to_four() -> void:
	var start: Array[Vector2i] = []
	for i in 6:
		start.append(Vector2i(i, 0))
	var s := _session(32, 32, start)
	var ids := _ids(s)
	s.order_move(ids, Vector2i(15, 15))
	var targets: Dictionary = {}
	for id in ids:
		var t: Vector2i = s.state.units[id].order.target_pos
		targets[t] = int(targets.get(t, 0)) + 1
	assert_eq(targets[Vector2i(15, 15)], 4, "4 en el destino")
	assert_eq(targets.size(), 2, "el resto, junto en la casilla con hueco más cercana")
	for i in 10:
		s.end_turn()
		_capacity_ok(s, "turno %d" % i)
	for id in ids:
		assert_eq(s.state.units[id].pos, s.state.units[id].order.target_pos, "llegan y quedan quietas")


func test_group_with_same_target_ends_still_in_finite_turns() -> void:
	var start: Array[Vector2i] = []
	for i in 10:
		start.append(Vector2i(i % 5, i / 5))
	var s := _session(32, 32, start)
	var ids := _ids(s)
	# Cada unidad con el mismo destino (sin reparto previo): el reparto lo hace la resolución.
	for id in ids:
		s.state.units[id].order = _move_order(Vector2i(12, 12))
	for i in 8:
		s.end_turn()
		_capacity_ok(s, "turno %d" % i)
	var at_target: int = 0
	var snapshot: Dictionary = {}
	for id in ids:
		snapshot[id] = s.state.units[id].pos
		assert_eq(s.state.units[id].order.status, Order.STATUS_COMPLETED, "sin órdenes pendientes")
		if s.state.units[id].pos == Vector2i(12, 12):
			at_target += 1
	assert_eq(at_target, 4, "4 en el destino")
	s.end_turn()
	for id in ids:
		assert_eq(s.state.units[id].pos, snapshot[id], "quietas")


func test_random_orders_never_exceed_capacity_for_100_turns() -> void:
	var blocked: Array[Vector2i] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 40:
		blocked.append(Vector2i(rng.randi_range(0, 19), rng.randi_range(0, 19)))
	var start: Array[Vector2i] = []
	for i in 12:
		start.append(Vector2i(i % 8, 19))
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
		_capacity_ok(s, "turno %d" % turn)


func test_same_state_same_result_with_crowds() -> void:
	var results: Array = []
	for k in 2:
		var start: Array[Vector2i] = []
		for i in 9:
			start.append(Vector2i(i, 1))
		var s := _session(24, 24, start, [Vector2i(10, 10)])
		s.order_move(_ids(s), Vector2i(10, 10))
		for i in 6:
			s.end_turn()
		results.append(s.state.to_dict())
	assert_eq(results[0], results[1], "determinista")


func test_unit_slots_give_four_distinct_offsets() -> void:
	var s := _session(8, 8, [Vector2i(2, 2), Vector2i(2, 2), Vector2i(2, 2), Vector2i(2, 2), Vector2i(5, 5)])
	var ids := _ids(s)
	var seen: Dictionary = {}
	for i in 4:
		var off: Vector2 = UnitSlots.offset_of(s.state.units, ids[i])
		assert_true(off != Vector2.ZERO and not seen.has(off), "puesto distinto")
		seen[off] = true
	assert_eq(UnitSlots.offset_of(s.state.units, ids[4]), Vector2.ZERO, "sola: centrada")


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
	assert_eq(pv["stops"], [4, 8, 12, 16, 18] as Array[int], "dónde acaba cada turno")
	var foe := Unit.create(s.state.new_id(), "spearman", Vector2i(8, 3), s.data)
	foe.owner = "rival"
	s.state.units[foe.id] = foe
	assert_eq(s.preview_path(id, Vector2i(20, 2))["stops"].slice(0, 3), [4, 5, 6], "junto a un soldado enemigo se para")
	s.state.units.erase(foe.id)
	var horse := Unit.create(s.state.new_id(), "horseman", Vector2i(3, 2), s.data)
	s.state.units[horse.id] = horse
	pv = s.preview_group([id, horse.id] as Array[int], Vector2i(20, 2))
	assert_eq([pv["unit_id"], pv["turns"]], [id, 5], "un grupo tarda lo que su última unidad")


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


func test_dos_jinetes_van_uno_al_lado_del_otro_miren_donde_miren() -> void:
	for row in SpriteAnimator.DIRECTIONS.size():
		var spots: Array[Vector2] = UnitSlots.formation(2, UnitSlots.heading_of(row))
		assert_eq(spots[0], -spots[1], "a los dos lados del centro")
		var gap: Vector2 = spots[0] - spots[1] # de píxeles a casillas
		var cells := Vector2(gap.x / 64.0 + gap.y / 32.0, gap.y / 32.0 - gap.x / 64.0)
		assert_true(absf(cells.normalized().dot(Vector2(SpriteAnimator.DIRECTIONS[row]))) < 0.01, "ninguno va delante, fila %d" % row)
		assert_true(is_equal_approx(maxf(absf(cells.x), absf(cells.y)), UnitSlots.PAIR_GAP * 2.0), "cada uno en su columna")


func test_squads_keep_their_formation_and_leave_villagers_their_slots() -> void:
	var s := _session(8, 8, [Vector2i(2, 2), Vector2i(2, 2)])
	var ids := _ids(s)
	var squad: Unit = Unit.create(999, "spearman", Vector2i(2, 2), s.data)
	s.state.units[999] = squad
	assert_eq(UnitSlots.offset_of(s.state.units, 999), Vector2.ZERO, "la escuadra, en el centro")
	assert_eq(UnitSlots.offset_of(s.state.units, ids[1]), UnitSlots.OFFSETS[1], "los aldeanos, como si no estuviera")
	assert_eq([UnitSlots.formation(4).size(), UnitSlots.formation(2).size(), UnitSlots.formation(1)], [4, 2, [Vector2.ZERO] as Array[Vector2]])
