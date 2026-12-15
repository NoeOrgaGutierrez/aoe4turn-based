extends "res://tests/base_test.gd"
## Colisión circular entre unidades (spec 165, US3): contacto, rodeo, espera y determinismo.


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


func _unit(s: GameSession, id: int) -> Unit:
	return s.state.units[id]


## Garantía 1: ningún par a distancia < suma de radios; garantía 2: nadie en casilla no transitable.
func _no_overlap(s: GameSession, msg: String) -> void:
	var units: Array = s.state.units.values()
	for i in units.size():
		var a: Unit = units[i]
		assert_true(s.state.map.is_walkable(a.cell()), "%s: unidad %d en casilla no transitable" % [msg, a.id])
		for j in range(i + 1, units.size()):
			var b: Unit = units[j]
			assert_true(a.pos.distance_to(b.pos) >= a.radius + b.radius - 0.001,
				"%s: unidades %d y %d solapadas (%s, %s)" % [msg, a.id, b.id, str(a.pos), str(b.pos)])


func _positions(s: GameSession) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for id in _ids(s):
		out.append(_unit(s, id).pos)
	return out


func test_two_units_same_point_do_not_overlap() -> void:
	var s := _session(32, 32, [Vector2i(4, 10), Vector2i(10, 4)])
	var ids := _ids(s)
	var target := Vector2(10.5, 10.5)
	s.order_move(ids, target)
	for i in 6:
		s.end_turn()
		_no_overlap(s, "turno %d" % (i + 1))
	var a: Unit = _unit(s, ids[0])
	var b: Unit = _unit(s, ids[1])
	assert_true(a.pos.distance_to(target) < 0.01, "el id menor ocupa el punto: %s" % str(a.pos))
	var gap: float = a.pos.distance_to(b.pos)
	assert_true(gap >= a.radius + b.radius - 0.001 and gap < 1.0, "la otra queda pegada: %f" % gap)
	assert_eq(a.order.status, Order.STATUS_COMPLETED)
	assert_eq(b.order.status, Order.STATUS_COMPLETED, "la segunda llega a su punto libre más cercano")


func test_twenty_units_common_target_settle_without_overlap() -> void:
	var cells: Array[Vector2i] = []
	for i in 20:
		cells.append(Vector2i(2 + (i % 10), 2 + (i / 10) * 2))
	var s := _session(32, 32, cells)
	s.order_move(_ids(s), Vector2(16.5, 16.5))
	var quiet_at: int = -1
	for t in 12:
		s.end_turn()
		_no_overlap(s, "turno %d" % (t + 1))
		var all_idle: bool = true
		for u: Unit in s.state.units.values():
			if u.order != null and u.order.is_active():
				all_idle = false
		if all_idle and quiet_at < 0:
			quiet_at = t + 1
	var active: Array[String] = []
	for u: Unit in s.state.units.values():
		if u.order != null and u.order.is_active():
			active.append("%d@%s->%s" % [u.id, str(u.pos), str(u.order.target_pos)])
	assert_true(quiet_at > 0 and quiet_at < 10,
		"todas quietas en < 10 turnos (SC-004): %d, activas %s" % [quiet_at, str(active)])


## Pasillo de una casilla de ancho (y = 10) entre dos muros.
func _corridor() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(0, 24):
		out.append(Vector2i(x, 9))
		out.append(Vector2i(x, 11))
	return out


func _crossing_run() -> Array[Vector2]:
	var s := _session(24, 20, [Vector2i(3, 10), Vector2i(20, 10)], _corridor())
	var ids := _ids(s)
	s.order_move([ids[0]], Vector2(20.5, 10.5))
	s.order_move([ids[1]], Vector2(3.5, 10.5))
	for i in 8:
		s.end_turn()
		_no_overlap(s, "cruce turno %d" % (i + 1))
		# Nunca se atraviesan: el id menor sigue al oeste del mayor.
		assert_true(_unit(s, ids[0]).pos.x < _unit(s, ids[1]).pos.x, "no se atraviesan")
	return _positions(s)


func test_opposite_crossing_in_narrow_gap_is_safe_and_deterministic() -> void:
	var first := _crossing_run()
	var second := _crossing_run()
	assert_eq(first, second, "mismo resultado en dos ejecuciones")


func test_stationary_unit_in_the_way_is_bypassed() -> void:
	var s := _session(32, 32, [Vector2i(4, 10), Vector2i(10, 10)])
	var ids := _ids(s)
	var target := Vector2(18.5, 10.5)
	s.order_move([ids[0]], target)
	for i in 6:
		s.end_turn()
		_no_overlap(s, "turno %d" % (i + 1))
	var a: Unit = _unit(s, ids[0])
	assert_true(a.pos.distance_to(target) < 0.01, "rodea al parado y llega: %s" % str(a.pos))
	assert_eq(_unit(s, ids[1]).pos, Vector2(10.5, 10.5), "el parado no se mueve")


func test_unit_without_exit_waits_without_loops() -> void:
	# Fondo de saco de una casilla (x 3..6, y = 10) cerrado por la unidad parada en la boca.
	var blocked: Array[Vector2i] = []
	for x in range(2, 8):
		blocked.append(Vector2i(x, 9))
		blocked.append(Vector2i(x, 11))
	blocked.append(Vector2i(2, 10))
	var s := _session(24, 20, [Vector2i(3, 10), Vector2i(6, 10)], blocked)
	var ids := _ids(s)
	# La unidad 1 (id menor) está al fondo; la 2 tapa la salida y no se mueve.
	s.order_move([ids[0]], Vector2(14.5, 10.5))
	var before: Vector2 = _unit(s, ids[0]).pos
	for i in 5:
		s.end_turn()
		_no_overlap(s, "espera turno %d" % (i + 1))
	var a: Unit = _unit(s, ids[0])
	assert_true(a.pos.distance_to(before) < 3.0, "no sale del fondo de saco: %s" % str(a.pos))
	assert_true(a.pos.x < _unit(s, ids[1]).pos.x, "no atraviesa a la que tapa la salida")
	assert_true(a.order != null and a.order.is_active(), "la orden sigue activa mientras espera")


## Garantías 1–3 del contrato con varias semillas: distancia mínima, terreno y determinismo.
func _random_run(seed_value: int) -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var blocked: Array[Vector2i] = []
	for i in 25:
		blocked.append(Vector2i(rng.randi_range(0, 23), rng.randi_range(0, 23)))
	var cells: Array[Vector2i] = []
	while cells.size() < 12:
		var c := Vector2i(rng.randi_range(0, 23), rng.randi_range(0, 23))
		if not blocked.has(c) and not cells.has(c):
			cells.append(c)
	var s := _session(24, 24, cells, blocked)
	for id in _ids(s):
		if rng.randi_range(0, 3) > 0:
			s.order_move([id], Vector2(rng.randf_range(0.5, 23.5), rng.randf_range(0.5, 23.5)))
	for t in 8:
		s.end_turn()
		_no_overlap(s, "semilla %d turno %d" % [seed_value, t + 1])
	return _positions(s)


func test_property_min_distance_terrain_and_determinism() -> void:
	for seed_value in [1, 7, 42, 123, 2026]:
		var first := _random_run(seed_value)
		var second := _random_run(seed_value)
		assert_eq(first, second, "determinismo con semilla %d" % seed_value)
