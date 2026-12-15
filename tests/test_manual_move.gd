extends "res://tests/base_test.gd"
## Movimiento manual inmediato (#205, parte 3).


func _session(positions: Array[Vector2i], kind: String = "villager") -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	for p in positions:
		var id: int = s.state.new_id()
		s.state.units[id] = Unit.create(id, kind, p, s.data)
	return s


func test_move_applies_at_once_and_keeps_full_path() -> void:
	var s := _session([Vector2i(2, 2)])
	s.order_move([1], Vector2i(20, 2))
	var u: Unit = s.state.units[1]
	assert_eq(u.pos, Vector2i(6, 2), "ya está en la casilla de este turno")
	assert_eq(u.turn_start_pos, Vector2i(2, 2), "recuerda la casilla de inicio")
	assert_true(u.moved, "marcada como movida")
	assert_eq(u.path.size(), 14, "ruta completa pendiente guardada")


func test_end_turn_does_not_move_twice_and_sets_new_start() -> void:
	var s := _session([Vector2i(2, 2)])
	s.order_move([1], Vector2i(20, 2))
	s.end_turn()
	var u: Unit = s.state.units[1]
	assert_eq(u.pos, Vector2i(6, 2), "no avanza más ese turno")
	assert_eq(u.turn_start_pos, u.pos, "inicio del siguiente turno = donde acabó")
	assert_true(not u.moved, "marca limpia")
	s.end_turn()
	assert_eq(u.pos, Vector2i(10, 2), "el turno siguiente sigue la ruta")


func test_order_then_resolve_equals_old_model() -> void:
	# El mismo recorrido que resolver sin previsualizar: casilla tras N turnos.
	var a := _session([Vector2i(2, 2)])
	var b := _session([Vector2i(2, 2)])
	a.order_move([1], Vector2i(25, 9))
	var o := Order.new()
	o.type = Order.TYPE_MOVE
	o.target_pos = Vector2i(25, 9)
	b.state.units[1].order = o
	for i in 6:
		a.end_turn()
		b.end_turn()
		assert_eq(a.state.units[1].pos, b.state.units[1].pos, "turno %d igual" % (i + 1))


func test_group_split_matches_resolution() -> void:
	var pos: Array[Vector2i] = []
	for i in 6:
		pos.append(Vector2i(2, 2))
	var s := _session(pos)
	var ids: Array[int] = [1, 2, 3, 4, 5, 6]
	s.order_move(ids, Vector2i(4, 2))
	var counts: Dictionary = {}
	for u: Unit in s.state.units.values():
		counts[u.pos] = int(counts.get(u.pos, 0)) + 1
	assert_eq(int(counts[Vector2i(4, 2)]), 4, "4 en el destino")
	assert_eq(counts.size(), 2, "el resto en otra casilla")
	for c in counts.values():
		assert_true(int(c) <= 4, "capacidad")


func test_new_order_restarts_from_turn_start() -> void:
	var s := _session([Vector2i(2, 2)])
	s.order_move([1], Vector2i(20, 2))
	s.order_move([1], Vector2i(2, 12))
	var u: Unit = s.state.units[1]
	assert_eq(u.turn_start_pos, Vector2i(2, 2))
	assert_eq(u.pos, Vector2i(2, 6), "la orden nueva parte de la casilla de inicio")


func test_save_load_midturn_resolves_identically() -> void:
	var s := _session([Vector2i(2, 2)])
	reveal_all(s.state)
	s.order_move([1], Vector2i(20, 2))
	var copy: GameState = GameState.from_dict(s.state.to_dict(), s.data)
	assert_true(copy.units[1].moved, "la marca se guarda")
	assert_eq(copy.units[1].turn_start_pos, Vector2i(2, 2))
	TurnResolver.resolve(s.state, s.data)
	TurnResolver.resolve(copy, s.data)
	assert_eq(copy.units[1].pos, s.state.units[1].pos, "mismo resultado tras guardar y cargar")
	assert_eq(copy.units[1].path, s.state.units[1].path)


func test_vision_uses_turn_start_position() -> void:
	var s := _session([Vector2i(5, 5)], "scout")
	s.state.vision = Vision.create(40, 40)
	s.state.vision.update(s.state, s.data)
	s.order_move([1], Vector2i(30, 5))
	assert_true(not s.state.vision.is_explored(Vector2i(17, 5)), "la niebla no se toca al mover")
	s.state.vision.update(s.state, s.data)
	assert_true(not s.state.vision.is_explored(Vector2i(17, 5)), "ni recalculando: usa la casilla de inicio")
	s.end_turn()
	assert_true(s.state.vision.is_explored(Vector2i(17, 5)), "al terminar el turno sí")


func test_explore_does_not_move_on_order() -> void:
	var s := _session([Vector2i(5, 5)], "scout")
	s.order_explore([1])
	assert_eq(s.state.units[1].pos, Vector2i(5, 5))
	assert_true(not s.state.units[1].moved)


func test_build_order_puts_builders_next_to_site() -> void:
	var s := _session([Vector2i(2, 2)])
	reveal_all(s.state)
	s.state.stocks["wood"] = 500
	var r: Dictionary = s.order_build([1], "house", Vector2i(6, 2))
	assert_true(r["ok"], "se puede construir: %s" % r["reason"])
	var site: Building = s.state.buildings[r["building_id"]]
	assert_true(site.is_adjacent(s.state.units[1].pos), "el constructor ya está junto a la obra")
	s.end_turn()
	assert_true(site.progress >= 1, "aporta su progreso ese mismo turno")


func test_gather_order_moves_toward_resource() -> void:
	var s := _session([Vector2i(2, 2)])
	var res := ResourceNode.new()
	res.id = s.state.new_id()
	res.type = "wood"
	res.pos = Vector2i(20, 2)
	res.remaining = 100
	s.state.resources[res.id] = res
	s.state.rebuild_occupancy()
	reveal_all(s.state)
	s.order_gather([1], res.id)
	assert_eq(s.state.units[1].pos.x, 6, "avanza ya hacia el recurso")
	assert_eq(s.state.units[1].carry_amount, 0, "no recolecta hasta resolver")


func test_manual_move_emits_event_to_animate_walk() -> void:
	var s := _session([Vector2i(2, 2)])
	var got: Array = []
	s.manual_moved.connect(func(ev: Array[Dictionary]) -> void: got.append_array(ev))
	s.order_move([1], Vector2i(20, 2))
	assert_eq(got.size(), 1, "un evento de movimiento")
	assert_eq(got[0]["from"], Vector2i(2, 2), "sale de la casilla de inicio")
	assert_eq(got[0]["to"], Vector2i(6, 2), "llega a la casilla de este turno")
	assert_eq((got[0]["path"] as Array).size(), 4, "con la ruta casilla a casilla")


func test_site_is_remembered_at_once_so_it_is_drawn() -> void:
	var s := _session([Vector2i(2, 2)])
	s.state.vision = Vision.create(40, 40)
	s.state.vision.update(s.state, s.data)
	s.state.stocks["wood"] = 500
	var r: Dictionary = s.order_build([1], "house", Vector2i(4, 2))
	assert_true(r["ok"], "se puede construir: %s" % r["reason"])
	assert_true(s.state.vision.knows_building(r["building_id"]), "la obra se conoce ya, sin esperar al fin de turno")
