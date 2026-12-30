extends "res://tests/base_test.gd"
## Mecánicas propias de franceses, rus, chinos y mongoles (docs/diseño/civilizaciones.md).


func _session(civ: String) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), str(s.data.errors))
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	s.state.civs = {"player": civ, "rival": "inglaterra"}
	s.state.stocks = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	return s


func _building(s: GameSession, kind: String, origin: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.origin = origin
	b.size = s.data.building_size(kind)
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _unit(s: GameSession, kind: String, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, pos, s.data)
	s.state.units[u.id] = u
	return u


func _resource(s: GameSession, type: String, pos: Vector2i, amount: int) -> ResourceNode:
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = type
	r.pos = pos
	r.remaining = amount
	s.state.resources[r.id] = r
	return r


func test_franceses_el_centro_urbano_produce_mas_rapido_en_cada_edad() -> void:
	var made: Array[int] = []
	for age in [1, 6]:
		var s := _session("francia")
		s.state.ages["player"] = age
		s.state.stocks["food"] = 5000
		for x in [0, 4, 8, 12]:
			_building(s, "house", Vector2i(x, 30))
		var tc := _building(s, "town_center", Vector2i(10, 10))
		for i in 12:
			while tc.queue.size() < 3:
				assert_true(s.queue_unit(tc.id, "villager"))
			TurnResolver.resolve(s.state, s.data)
		made.append(s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == "player").size())
	assert_eq(made, [3, 4] as Array[int], "12 turnos, a 4 por grupo: 14 pasos en Piedra y 18 en Moderna")


func test_rus_la_recompensa_de_caza_sube_la_comida_y_se_guarda() -> void:
	var s := _session("rus")
	assert_eq(s.state.mods_of("player", s.data).gather_permille("food"), 1100)
	s.state.hunt_points["player"] = 90
	assert_eq(s.state.mods_of("player", s.data).gather_permille("food"), 1210, "nivel 2: +10 %")
	var restored: GameState = GameState.from_dict(s.state.to_dict(), s.data)
	assert_eq(restored.mods_of("player", s.data).gather_permille("food"), 1210)


func test_rus_un_arbol_solo_cuenta_para_una_cabana() -> void:
	var s := _session("rus")
	for i in 10:
		_resource(s, "wood", Vector2i(10 + i % 5, 11 + i / 5), 100)
	var near := _building(s, "hunting_lodge", Vector2i(12, 15))
	var second := _building(s, "hunting_lodge", Vector2i(14, 15))
	assert_eq(CivIncome.tree_gold(s.state, s.data, "player"), {near.id: 3, second.id: 0}, "10 árboles: 3 de oro")
	TurnResolver.resolve(s.state, s.data)
	assert_eq(s.state.stocks["gold"], 1003)


func test_chinos_cada_edificio_paga_a_un_solo_funcionario() -> void:
	var s := _session("china")
	for x in 6:
		_building(s, "house", Vector2i(2 + x * 2, 10))
	var a := _unit(s, "official", Vector2i(7, 13))
	var b := _unit(s, "official", Vector2i(8, 13))
	assert_eq(CivIncome.tax_gold(s.state, s.data, "player"), {a.id: 3, b.id: 3}, "tope de 3 y sin cobrar dos veces")
	var tc := _building(s, "town_center", Vector2i(20, 20))
	_building(s, "house", Vector2i(30, 30))
	assert_true(s.queue_unit(tc.id, "official"))
	assert_true(s.queue_unit(tc.id, "official"))
	assert_eq(s.can_queue(tc.id, "official")["reason"], "max_owned")
	s.state.civs["player"] = "rus"
	assert_eq(s.can_queue(tc.id, "official")["reason"], "not_producible", "solo los chinos")


func test_mongoles_ovoo_y_produccion_doble() -> void:
	var s := _session("mongolia")
	var worker := _unit(s, "villager", Vector2i(20, 24))
	var vein := _resource(s, "stone", Vector2i(24, 20), 8)
	s.state.rebuild_occupancy()
	assert_eq(s.can_build(worker.id, "ovoo", Vector2i(10, 20))["reason"], "no_vein")
	assert_true(s.can_build(worker.id, "ovoo", Vector2i(21, 20))["ok"])
	var barracks := _building(s, "barracks", Vector2i(10, 10))
	_building(s, "town_center", Vector2i(30, 30))
	assert_true(not s.toggle_double(barracks.id), "sin ovoo no hay producción doble")
	_building(s, "ovoo", Vector2i(21, 20))
	assert_eq(s.can_build(worker.id, "ovoo", Vector2i(21, 22))["reason"], "max_owned")

	assert_true(s.toggle_double(barracks.id))
	assert_true(s.queue_unit(barracks.id, "clubman"))
	assert_eq(s.state.stocks, {"food": 680, "wood": 880, "gold": 1000, "stone": 880})
	assert_eq(s.population()["current"], 3, "un aldeano y dos escuadras")
	s.state = GameState.from_dict(s.state.to_dict(), s.data)
	TurnResolver.resolve(s.state, s.data)
	assert_eq(s.state.stocks["stone"], 886)
	TurnResolver.resolve(s.state, s.data)
	assert_eq(s.state.stocks["stone"], 888, "la veta se agota")
	assert_true(not s.state.resources.has(vein.id))
	for i in s.data.train_turns("clubman") - 2:
		TurnResolver.resolve(s.state, s.data)
	assert_eq(s.state.units.values().filter(func(u: Unit) -> bool: return u.kind == "clubman").size(), 2)
	assert_true(s.state.buildings[barracks.id].queue.is_empty())


func test_mongoles_mueven_el_centro_urbano_y_apartan_a_quien_este_debajo() -> void:
	var s := _session("mongolia")
	var tc := _building(s, "town_center", Vector2i(10, 10))
	var u := _unit(s, "villager", Vector2i(21, 21))
	for t in ["wood", "stone"]:
		s.state.stocks_of("player")[t] = 100
	assert_true(s.relocate_building(tc.id, Vector2i(20, 20)))
	assert_eq([s.state.stocks_of("player")["wood"], s.state.stocks_of("player")["stone"]], [25, 50], "paga el 25 %")
	TurnResolver.resolve(s.state, s.data)
	assert_eq(s.state.buildings[tc.id].origin, Vector2i(20, 20))
	assert_true(not s.state.buildings[tc.id].occupies(s.state.units[u.id].pos))
	assert_eq(s.state.mods_of("player", s.data).relocation_turns("wall"), 0, "las murallas no se mueven")
