extends "res://tests/base_test.gd"
## #220 parte 3: el cuartel produce lanceros en cola, igual que el centro urbano produce aldeanos.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.options = TroopTurns.TOGETHER.duplicate()
	s.state.map = GameMap.create(40, 40)
	s.state.ages["player"] = 2
	s.state.techs["player"] = ["evolve_spearman"]
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "barracks"
	b.origin = Vector2i(10, 10)
	b.size = s.data.building_size("barracks")
	b.complete = true
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.stocks["food"] = 500
	s.state.stocks["wood"] = 500
	add_finished_houses(s.state, 2)
	return s


func _barracks(s: GameSession) -> Building:
	return s.state.buildings.values()[0]


func _run(s: GameSession, turns: int) -> void:
	for i in turns:
		TurnResolver.resolve(s.state, s.data)


func test_datos_del_lancero() -> void:
	var d := GameData.new()
	assert_true(d.load_all())
	assert_eq(d.unit_cost("spearman"), {"food": 240, "wood": 80}, "cuatro de golpe")
	assert_eq(d.train_turns("spearman"), 6, "el doble que uno solo")
	assert_true(d.can_produce("barracks", "spearman"))
	assert_true(not d.can_produce("barracks", "villager"), "el cuartel solo entrena lanceros")
	assert_true(not d.can_produce("town_center", "spearman"), "el centro urbano no entrena lanceros")
	assert_true(not d.can_work("spearman"))
	assert_true(d.queue_capacity("barracks") > 0)


func test_encargar_cobra_coste() -> void:
	var s := _session()
	var b := _barracks(s)
	assert_true(s.queue_unit(b.id, "spearman"))
	assert_eq(s.state.stocks["food"], 260)
	assert_eq(s.state.stocks["wood"], 420)
	assert_eq(b.queue.size(), 1)


func test_sin_recursos_o_cola_llena() -> void:
	var s := _session()
	var b := _barracks(s)
	s.state.stocks["wood"] = 10
	assert_eq(s.can_queue(b.id, "spearman")["reason"], "no_resources")
	s.state.stocks["wood"] = 1000
	s.state.stocks["food"] = 5000
	add_finished_houses(s.state, 4)
	for i in s.data.queue_capacity("barracks"):
		assert_true(s.queue_unit(b.id, "spearman"))
	assert_eq(s.can_queue(b.id, "spearman")["reason"], "queue_full")
	assert_eq(s.can_queue(b.id, "villager")["reason"], "not_producible")


func test_cancelar_reembolsa() -> void:
	var s := _session()
	var b := _barracks(s)
	assert_true(s.queue_unit(b.id, "spearman"))
	assert_true(s.cancel_queued(b.id, 0))
	assert_eq(s.state.stocks["food"], 500)
	assert_eq(s.state.stocks["wood"], 500)
	assert_true(b.queue.is_empty())


func test_nace_a_los_6_turnos_con_vida_y_bando() -> void:
	var s := _session()
	var b := _barracks(s)
	assert_true(s.queue_unit(b.id, "spearman"))
	_run(s, 5)
	assert_eq(s.state.units.size(), 0, "aún no ha nacido")
	_run(s, 1)
	assert_eq(s.state.units.size(), 1)
	var u: Unit = s.state.units.values()[0]
	assert_eq(u.kind, "spearman")
	assert_eq(u.hp, u.max_hp)
	assert_eq(u.armor, 1)
	assert_true(u.is_player())
	assert_true(b.is_adjacent(u.pos), "nace junto al cuartel")


func test_la_cola_cuenta_para_la_poblacion() -> void:
	var s := _session()
	var b := _barracks(s)
	var antes: int = Population.current(s.state)
	assert_true(s.queue_unit(b.id, "spearman"))
	assert_eq(Population.current(s.state), antes + 1)
	var max_pop: int = Population.maximum(s.state, s.data)
	var i: int = 0
	while Population.current(s.state) < max_pop:
		var u := Unit.create(s.state.new_id(), "villager", Vector2i(30 + i % 8, 30 + i / 8), s.data)
		s.state.units[u.id] = u
		i += 1
	assert_eq(s.can_queue(b.id, "spearman")["reason"], "population_cap", "con la población llena no se encarga")


func test_punto_de_reunion_en_casilla() -> void:
	var s := _session()
	var b := _barracks(s)
	assert_true(s.set_rally_point(b.id, Vector2i(25, 25)))
	assert_true(s.queue_unit(b.id, "spearman"))
	_run(s, 6)
	var u: Unit = s.state.units.values()[0]
	assert_true(u.order != null and u.order.type == Order.TYPE_MOVE, "va hacia el punto")
	assert_eq(u.order.target_pos, Vector2i(25, 25))
	_run(s, 10)
	assert_eq(u.pos, Vector2i(25, 25))


func test_punto_de_reunion_en_recurso_no_hace_trabajar_al_soldado() -> void:
	var s := _session()
	var b := _barracks(s)
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "wood"
	r.pos = Vector2i(25, 25)
	r.remaining = 100
	s.state.resources[r.id] = r
	s.state.map.blocked[r.pos] = true
	assert_true(s.set_rally_point(b.id, r.pos, r.id))
	assert_true(s.queue_unit(b.id, "spearman"))
	_run(s, 6)
	var u: Unit = s.state.units.values()[0]
	assert_true(u.order == null or u.order.type != Order.TYPE_GATHER, "un lancero no recolecta")


func test_cuartel_en_ruinas_no_produce() -> void:
	var s := _session()
	var b := _barracks(s)
	assert_true(s.queue_unit(b.id, "spearman"))
	b.hp = 0
	_run(s, 5)
	assert_eq(s.state.units.size(), 0)
