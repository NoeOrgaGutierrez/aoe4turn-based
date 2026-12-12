extends "res://tests/base_test.gd"
## US2: construir una casa (FR-004..FR-006, FR-009..FR-011, FR-014, SC-003..SC-005).


func _session(wood: int = 100) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.origin = Vector2i(2, 2)
	s.state.buildings[tc.id] = tc
	s.state.rebuild_occupancy()
	s.state.stocks["wood"] = wood
	return s


func _villager(s: GameSession, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), "villager", pos, s.data)
	s.state.units[u.id] = u
	return u


func _turns(s: GameSession, n: int) -> void:
	for i in n:
		s.end_turn()


func _build_order(site: Building) -> Order:
	var o := Order.new()
	o.type = Order.TYPE_BUILD
	o.target_building_id = site.id
	return o


func test_can_build_motivos() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(9, 10))
	assert_eq(s.can_build(u.id, "house", Vector2i(10, 10)), {"ok": true, "reason": ""})
	assert_eq(s.can_build(u.id, "town_center", Vector2i(10, 10))["reason"], "not_buildable")
	assert_eq(s.can_build(u.id, "house", Vector2i(39, 39))["reason"], "out_of_bounds")
	assert_eq(s.can_build(u.id, "house", Vector2i(-1, 5))["reason"], "out_of_bounds")
	assert_eq(s.can_build(u.id, "house", Vector2i(3, 3))["reason"], "blocked") # centro urbano
	var rn := ResourceNode.new()
	rn.id = s.state.new_id()
	rn.pos = Vector2i(21, 21)
	s.state.resources[rn.id] = rn
	s.state.rebuild_occupancy()
	assert_eq(s.can_build(u.id, "house", Vector2i(20, 20))["reason"], "blocked") # recurso
	s.state.map.set_terrain(Vector2i(30, 30), GameMap.TERRAIN_WATER)
	assert_eq(s.can_build(u.id, "house", Vector2i(29, 29))["reason"], "blocked") # agua
	_villager(s, Vector2i(15, 15))
	assert_eq(s.can_build(u.id, "house", Vector2i(14, 14))["reason"], "unit_in_the_way")
	s.state.stocks["wood"] = 49
	assert_eq(s.can_build(u.id, "house", Vector2i(10, 10))["reason"], "no_resources")
	s.state.stocks["wood"] = 100
	s.is_resolving = true
	assert_eq(s.can_build(u.id, "house", Vector2i(10, 10))["reason"], "resolving")


func test_unreachable() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(0, 39))
	# Muro de agua que aísla la esquina (0..2, 37..39).
	for x in 4:
		s.state.map.set_terrain(Vector2i(x, 36), GameMap.TERRAIN_WATER)
	for y in [37, 38, 39]:
		s.state.map.set_terrain(Vector2i(3, y), GameMap.TERRAIN_WATER)
	assert_eq(s.can_build(u.id, "house", Vector2i(20, 20))["reason"], "unreachable")


func test_order_build_paga_y_ocupa() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(9, 10))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	assert_true(r["ok"], "ok")
	assert_eq(s.state.stocks["wood"], 50)
	var b: Building = s.state.buildings[int(r["building_id"])]
	assert_true(not b.complete, "es obra")
	assert_eq(b.effort, 6)
	assert_eq(b.progress, 0)
	assert_eq(b.origin, Vector2i(10, 10))
	for c in [Vector2i(10, 10), Vector2i(11, 10), Vector2i(10, 11), Vector2i(11, 11)]:
		assert_true(s.state.map.blocked.has(c), "ocupa %s" % str(c))
	assert_eq(u.order.type, Order.TYPE_BUILD)
	assert_eq(u.order.target_building_id, b.id)


func test_rechazo_no_cambia_estado() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(9, 10))
	var before: Dictionary = s.state.to_dict()
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(39, 39))
	assert_true(not r["ok"])
	assert_eq(r["reason"], "out_of_bounds")
	assert_eq(s.state.to_dict(), before)
	assert_eq(s.state.stocks["wood"], 100)


func test_obras_solapadas() -> void:
	var s := _session(200)
	var u := _villager(s, Vector2i(9, 10))
	assert_true(s.order_build([u.id], "house", Vector2i(10, 10))["ok"])
	assert_eq(s.state.stocks["wood"], 150)
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(11, 11))
	assert_eq(r["reason"], "blocked")
	assert_eq(s.state.stocks["wood"], 150)


func test_progreso_y_fin() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(9, 10))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	var b: Building = s.state.buildings[int(r["building_id"])]
	assert_eq(s.population()["max"], 5)
	_turns(s, 5)
	assert_eq(b.progress, 5, "aporta desde el primer turno")
	assert_true(not b.complete)
	assert_eq(s.population()["max"], 5, "obra no suma")
	_turns(s, 1)
	assert_true(b.complete, "completa tras 6 resoluciones")
	assert_eq(s.population()["max"], 10)
	assert_eq(u.order.status, Order.STATUS_COMPLETED)
	assert_eq(u.state, Unit.State.IDLE)


func test_evento_built() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(9, 10))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	var events: Array[Dictionary] = []
	s.turn_resolved.connect(func(e: Array[Dictionary]) -> void: events.append_array(e))
	_turns(s, 6)
	var built: Array = events.filter(func(e: Dictionary) -> bool: return e["type"] == "built")
	assert_eq(built.size(), 1)
	assert_eq(int(built[0]["building_id"]), int(r["building_id"]))
	assert_eq(built[0]["pos"], Vector2i(10, 10))


func test_camina_hasta_la_obra() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(25, 25))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	var b: Building = s.state.buildings[int(r["building_id"])]
	_turns(s, 1)
	assert_eq(b.progress, 0, "aún camina")
	for i in 60:
		if b.complete:
			break
		s.end_turn()
	assert_true(b.complete, "acaba tras llegar")


func test_tope_200_con_casas() -> void:
	var s := _session(100)
	add_finished_houses(s.state, 60)
	assert_eq(s.population()["max"], 200)


func test_obra_rodeada_espera() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(25, 25))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	var b: Building = s.state.buildings[int(r["building_id"])]
	# Rodea la obra con recursos: todas las casillas adyacentes quedan bloqueadas.
	for c in b.adjacent_cells():
		var rn := ResourceNode.new()
		rn.id = s.state.new_id()
		rn.pos = c
		s.state.resources[rn.id] = rn
	s.state.rebuild_occupancy()
	_turns(s, 3)
	assert_eq(b.progress, 0)
	assert_eq(s.state.stocks["wood"], 50)
	assert_true(not b.complete)
	assert_true(u.order.is_active(), "sigue esperando")


func test_cancelar_sin_progreso_reembolsa() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(25, 25))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	var id: int = int(r["building_id"])
	assert_true(s.cancel_construction(id))
	assert_eq(s.state.stocks["wood"], 100)
	assert_true(not s.state.buildings.has(id))
	assert_true(not s.state.map.blocked.has(Vector2i(10, 10)))
	assert_true(not s.state.map.blocked.has(Vector2i(11, 11)))
	assert_eq(u.order.status, Order.STATUS_CANCELLED)


func test_cancelar_con_progreso_no_reembolsa() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(9, 10))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	_turns(s, 2)
	assert_true(s.cancel_construction(int(r["building_id"])))
	assert_eq(s.state.stocks["wood"], 50)
	assert_true(not s.state.map.blocked.has(Vector2i(10, 10)))


func test_cancelar_edificio_terminado_falla() -> void:
	var s := _session(100)
	var tc: Building = s.state.buildings.values()[0]
	assert_true(not s.cancel_construction(tc.id))
	assert_true(not s.cancel_construction(9999))
	var u := _villager(s, Vector2i(9, 10))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	_turns(s, 6)
	assert_true(not s.cancel_construction(int(r["building_id"])))


func test_continuidad_si_cambia_la_orden() -> void:
	var s := _session(100)
	var a := _villager(s, Vector2i(9, 10))
	var b2 := _villager(s, Vector2i(9, 11))
	var r: Dictionary = s.order_build([a.id], "house", Vector2i(10, 10))
	var site: Building = s.state.buildings[int(r["building_id"])]
	_turns(s, 2)
	assert_eq(site.progress, 2)
	s.order_move([a.id], Vector2i(30, 30))
	_turns(s, 2)
	assert_eq(site.progress, 2, "sin constructor no avanza ni pierde progreso")
	b2.order = _build_order(site)
	_turns(s, 4)
	assert_true(site.complete)


func test_continuidad_si_muere_el_constructor() -> void:
	var s := _session(100)
	var c := _villager(s, Vector2i(9, 10))
	var d := _villager(s, Vector2i(9, 11))
	var r: Dictionary = s.order_build([c.id], "house", Vector2i(10, 10))
	var site: Building = s.state.buildings[int(r["building_id"])]
	_turns(s, 1)
	s.state.units.erase(c.id)
	_turns(s, 1)
	assert_eq(site.progress, 1)
	d.order = _build_order(site)
	_turns(s, 5)
	assert_true(site.complete)


func test_secuencia_cuadra_reservas() -> void:
	var s := _session(200)
	var u := _villager(s, Vector2i(9, 10))
	var r1: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	assert_eq(s.state.stocks["wood"], 150)
	assert_true(s.cancel_construction(int(r1["building_id"])))
	assert_eq(s.state.stocks["wood"], 200)
	var r2: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	_turns(s, 1)
	assert_true(s.cancel_construction(int(r2["building_id"])))
	assert_eq(s.state.stocks["wood"], 150)
	var r3: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	assert_true(r3["ok"])
	assert_eq(s.state.stocks["wood"], 100)
