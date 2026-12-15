extends "res://tests/base_test.gd"
## US3: punto de reunión (FR-009, FR-010, FR-014, SC-004).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.origin = Vector2i(10, 10)
	s.state.buildings[tc.id] = tc
	s.state.stocks["food"] = 1000
	return s


func _tc(s: GameSession) -> Building:
	return s.state.buildings.values()[0]


func _add_tree(s: GameSession, pos: Vector2i, amount: int = 500) -> ResourceNode:
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "wood"
	r.pos = pos
	r.remaining = amount
	s.state.resources[r.id] = r
	s.state.map.blocked[pos] = true
	return r


func _spawn(s: GameSession, n: int = 1) -> void:
	for i in n:
		assert_true(s.queue_unit(_tc(s).id, "villager"))
	for i in s.data.train_turns("villager") * n:
		TurnResolver.resolve(s.state, s.data)


func test_fijar_casilla() -> void:
	var s := _session()
	var tc := _tc(s)
	assert_true(s.set_rally_point(tc.id, Vector2i(20, 20)))
	assert_eq(tc.rally["pos"], [20, 20])
	assert_eq(tc.rally["resource_id"], -1)


func test_casilla_no_transitable_se_redirige() -> void:
	var s := _session()
	var tc := _tc(s)
	s.state.map.blocked[Vector2i(20, 20)] = true
	assert_true(s.set_rally_point(tc.id, Vector2i(20, 20)))
	assert_eq(tc.rally["pos"], [19, 19]) # empate: menor y, luego menor x


func test_fijar_sobre_recurso() -> void:
	var s := _session()
	var tree := _add_tree(s, Vector2i(20, 20))
	assert_true(s.set_rally_point(_tc(s).id, tree.pos, tree.id))
	assert_eq(_tc(s).rally["resource_id"], tree.id)
	assert_eq(_tc(s).rally["resource_type"], "wood")


func test_fijar_invalido_y_borrar() -> void:
	var s := _session()
	var tc := _tc(s)
	assert_true(not s.set_rally_point(tc.id, Vector2i(-1, 5)))
	assert_true(not s.set_rally_point(tc.id, Vector2i(100, 5)))
	assert_true(not s.set_rally_point(999, Vector2i(5, 5)))
	s.is_resolving = true
	assert_true(not s.set_rally_point(tc.id, Vector2i(5, 5)))
	s.is_resolving = false
	assert_true(s.set_rally_point(tc.id, Vector2i(5, 5)))
	s.clear_rally_point(tc.id)
	assert_true(tc.rally.is_empty())


func test_nuevo_punto_solo_afecta_a_siguientes() -> void:
	var s := _session()
	s.set_rally_point(_tc(s).id, Vector2i(20, 20))
	_spawn(s)
	var first: Unit = s.state.units.values()[0]
	s.set_rally_point(_tc(s).id, Vector2i(30, 30))
	assert_eq(first.order.target_cell(), Vector2i(20, 20))


func test_nacido_con_casilla_recibe_move() -> void:
	var s := _session()
	s.set_rally_point(_tc(s).id, Vector2i(20, 20))
	_spawn(s)
	var u: Unit = s.state.units.values()[0]
	assert_true(u.order != null and u.order.type == Order.TYPE_MOVE)
	assert_eq(u.order.target_cell(), Vector2i(20, 20))


func test_nacido_con_recurso_recolecta() -> void:
	var s := _session()
	var tree := _add_tree(s, Vector2i(14, 10))
	s.set_rally_point(_tc(s).id, tree.pos, tree.id)
	_spawn(s)
	var u: Unit = s.state.units.values()[0]
	assert_true(u.order != null and u.order.type == Order.TYPE_GATHER)
	for i in 3:
		TurnResolver.resolve(s.state, s.data)
	assert_true(u.carry_amount > 0 or int(s.state.stocks["wood"]) > 0, "recolecta madera sin órdenes")


func test_recurso_agotado_usa_el_mas_cercano() -> void:
	var s := _session()
	var tree := _add_tree(s, Vector2i(14, 10))
	var other := _add_tree(s, Vector2i(14, 12))
	s.set_rally_point(_tc(s).id, tree.pos, tree.id)
	s.state.resources.erase(tree.id)
	_spawn(s)
	var u: Unit = s.state.units.values()[0]
	assert_true(u.order != null and u.order.target_resource_id == other.id)


func test_recurso_agotado_sin_otros_queda_inactivo() -> void:
	var s := _session()
	var tree := _add_tree(s, Vector2i(14, 10))
	s.set_rally_point(_tc(s).id, tree.pos, tree.id)
	s.state.resources.erase(tree.id)
	_spawn(s)
	assert_true((s.state.units.values()[0] as Unit).order == null, "sin recursos queda inactivo")


func test_sin_rally_queda_inactivo() -> void:
	var s := _session()
	_spawn(s)
	assert_true((s.state.units.values()[0] as Unit).order == null)


func test_varios_nacidos_casillas_distintas() -> void:
	var s := _session()
	s.set_rally_point(_tc(s).id, Vector2i(20, 20))
	_spawn(s, 3)
	for _t in 15:
		TurnResolver.resolve(s.state, s.data)
	var units: Array = s.state.units.values()
	for i in units.size():
		for j in range(i + 1, units.size()):
			var a: Unit = units[i]
			var b: Unit = units[j]
			assert_true(a.pos.distance_to(b.pos) >= 2.0 * a.radius - 0.001, "los nacidos no se solapan")
