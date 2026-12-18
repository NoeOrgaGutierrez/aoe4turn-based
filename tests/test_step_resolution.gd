extends "res://tests/base_test.gd"
## Resolución por pasos simultáneos (#243, parte 1): persecución sin ventaja de id, golpe al primer alcance
## (huir cuesta), sin «golpea solo si le sobra movimiento», empate de casilla llena alterno y plan del turno.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _tick(s: GameSession) -> Array[Dictionary]:
	return TurnResolver.resolve(s.state, s.data)


## Dos lanceros de bandos distintos que se persiguen; `swap` intercambia qué bando tiene el id menor.
func _chase_duel(swap: bool) -> Array:
	var s := _session()
	var a: Unit
	var b: Unit
	if swap:
		b = _add(s, "spearman", Vector2i(22, 10), "rival")
		a = _add(s, "spearman", Vector2i(10, 10))
	else:
		a = _add(s, "spearman", Vector2i(10, 10))
		b = _add(s, "spearman", Vector2i(22, 10), "rival")
	s.state.vision.update(s.state, s.data)
	s.state.vision.visible.fill(1)
	s.state.vision.explored.fill(1)
	s.order_attack([a.id], b.id)
	s.state.units[b.id].order = _attack_order(a.id)
	return [s, a, b]


func _attack_order(target_id: int) -> Order:
	var o := Order.new()
	o.type = Order.TYPE_ATTACK
	o.target_unit_id = target_id
	return o


func test_chase_result_does_not_depend_on_ids() -> void:
	var r1: Array = _chase_duel(false)
	var r2: Array = _chase_duel(true)
	for i in 3:
		_tick(r1[0])
		_tick(r2[0])
		assert_eq((r1[1] as Unit).pos, (r2[1] as Unit).pos, "turno %d: mismo sitio del bando player" % i)
		assert_eq((r1[2] as Unit).pos, (r2[2] as Unit).pos, "turno %d: mismo sitio del bando rival" % i)
		assert_eq((r1[1] as Unit).hp, (r2[1] as Unit).hp, "turno %d: misma vida player" % i)
		assert_eq((r1[2] as Unit).hp, (r2[2] as Unit).hp, "turno %d: misma vida rival" % i)


func test_simultaneous_chasers_meet_in_the_middle() -> void:
	var d: Array = _chase_duel(false)
	_tick(d[0])
	# Distancia 12, 4 casillas cada uno a la vez: se quedan a 4 el uno del otro, ninguno ha ido «hasta donde estaba».
	assert_eq((d[1] as Unit).pos.x, 14)
	assert_eq((d[2] as Unit).pos.x, 18)


func test_faster_chaser_strikes_fleeing_target_on_entering_reach() -> void:
	var s := _session()
	var h := _add(s, "horseman", Vector2i(10, 10))
	var v := _add(s, "villager", Vector2i(14, 10), "rival")
	s.state.vision.update(s.state, s.data)
	s.state.vision.visible.fill(1)
	s.state.vision.explored.fill(1)
	assert_true(s.order_attack([h.id], v.id)["ok"])
	v.order = Order.new()
	v.order.type = Order.TYPE_MOVE
	v.order.target_pos = Vector2i(30, 10)
	var before: int = v.hp
	_tick(s)
	assert_eq(h.pos.x, 17, "gasta sus 7 casillas")
	assert_eq(v.pos.x, 18, "y el aldeano ha huido 4")
	assert_true(v.hp < before, "le golpea en el turno en que entra a alcance, aunque gaste todo su movimiento")


func test_fleeing_from_an_adjacent_enemy_costs_the_hit() -> void:
	var s := _session()
	var sp := _add(s, "spearman", Vector2i(10, 10))
	var v := _add(s, "villager", Vector2i(11, 10), "rival")
	s.state.vision.update(s.state, s.data)
	assert_true(s.order_attack([sp.id], v.id)["ok"])
	v.order = Order.new()
	v.order.type = Order.TYPE_MOVE
	v.order.target_pos = Vector2i(11, 20)
	var before: int = v.hp
	var ev: Array[Dictionary] = _tick(s)
	assert_eq(v.pos, Vector2i(11, 14), "el aldeano huye")
	assert_eq(sp.pos, Vector2i(10, 10), "el lancero ya tenía alcance (paso 0): no se mueve")
	assert_true(v.hp < before, "recibe el golpe del paso 0")
	var hit: Dictionary = {}
	for e in ev:
		if e["type"] == "attacked":
			hit = e
	assert_eq(hit["from"], Vector2i(10, 10), "el golpe sale de donde se apuntó")


func test_arriving_with_all_movement_spent_hits_like_with_movement_left() -> void:
	for dist in [4, 5]: # 4 de 4 casillas y 3 de 4
		var s := _session()
		var sp := _add(s, "spearman", Vector2i(10, 10))
		var r := _add(s, "villager", Vector2i(10 + dist, 10), "rival")
		s.state.vision.update(s.state, s.data)
		s.order_attack([sp.id], r.id)
		var before: int = r.hp
		_tick(s)
		assert_true(r.hp < before, "distancia %d: golpea el mismo turno" % dist)


func test_full_tile_tie_alternates_between_sides() -> void:
	var winners: Array[String] = []
	for turn in [0, 1, 2]:
		var s := _session()
		s.state.turn = turn
		var target := Vector2i(20, 20)
		for i in 3:
			_add(s, "villager", target) # la casilla se queda con 3 de 4
		var p := _add(s, "villager", Vector2i(18, 20))
		var r := _add(s, "villager", Vector2i(22, 20), "rival")
		s.order_move([p.id] as Array[int], target)
		s.order_move([r.id] as Array[int], target, "rival")
		_tick(s)
		var in_cell: Array[String] = []
		for u: Unit in [p, r]:
			if u.pos == target:
				in_cell.append(u.owner)
		assert_eq(in_cell.size(), 1, "turno %d: solo cabe uno más" % turn)
		winners.append(in_cell[0])
	assert_true(winners[0] != winners[1], "la plaza cambia de bando con el turno")
	assert_eq(winners[0], winners[2], "y rota con periodo 2 (dos bandos)")


func test_preview_matches_resolution_for_a_chaser() -> void:
	var s := _session()
	var sp := _add(s, "spearman", Vector2i(10, 10))
	var r := _add(s, "villager", Vector2i(16, 10), "rival")
	s.state.vision.update(s.state, s.data)
	s.state.vision.visible.fill(1)
	s.state.vision.explored.fill(1)
	s.order_attack([sp.id], r.id)
	var plan: Dictionary = TurnResolver.preview_unit(s.state, s.data, sp.id)
	assert_eq((plan["turn"] as Array).size(), 4)
	assert_true(plan["target"]["hits"] == false, "a 6 casillas no llega a golpear este turno")
	var s2 := _session()
	var sp2 := _add(s2, "spearman", Vector2i(10, 10))
	var r2 := _add(s2, "villager", Vector2i(15, 10), "rival")
	s2.state.vision.update(s2.state, s2.data)
	s2.state.vision.visible.fill(1)
	s2.state.vision.explored.fill(1)
	s2.order_attack([sp2.id], r2.id)
	var plan2: Dictionary = TurnResolver.preview_unit(s2.state, s2.data, sp2.id)
	assert_true(plan2["target"]["hits"], "a 5 casillas: llega con 4 de 4 y golpea (como el turno real)")
	assert_eq((plan2["turn"] as Array).back().x, 14)
