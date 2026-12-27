extends "res://tests/base_test.gd"
## Fronteras y conquista de centros urbanos (docs/diseño/fronteras.md).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(70, 30)
	_building(s, "town_center", "player", Vector2i(5, 13))
	return s


func _building(s: GameSession, kind: String, who: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.owner = who
	b.origin = at
	b.size = s.data.building_size(kind)
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _unit(s: GameSession, kind: String, who: String, at: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = who
	s.state.units[u.id] = u
	return u


func _resource(s: GameSession, type: String, at: Vector2i) -> ResourceNode:
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = type
	r.pos = at
	r.remaining = 500
	s.state.resources[r.id] = r
	s.state.rebuild_occupancy()
	return r


func _of(s: GameSession, who: String = "player") -> Frontier:
	return Frontier.of(s.state, s.data, who)


func test_todos_los_edificios_dan_frontera_y_el_centro_urbano_mas() -> void:
	var s := _session()
	var center: int = s.data.frontier_radius("town_center", 1)
	for kind: String in s.data.buildings:
		assert_true(s.data.frontier_radius(kind, 1) > 0, "%s da frontera" % kind)
		assert_true(kind == "town_center" or s.data.frontier_radius(kind, 6) < center, "%s da menos que el centro" % kind)
	assert_eq(_of(s).owner_at(Vector2i(7 + center, 14)), "player", "justo en el borde")
	assert_eq(_of(s).owner_at(Vector2i(8 + center, 14)), "", "una más allá, de nadie")
	s.state.ages["player"] = 2
	assert_eq(_of(s).owner_at(Vector2i(8 + center, 14)), "player", "crece con la edad")
	var house := _building(s, "house", "player", Vector2i(40, 14))
	assert_eq(_of(s).owner_at(Vector2i(44, 14)), "player", "una casa también da")
	house.complete = false
	assert_eq(_of(s).owner_at(Vector2i(44, 14)), "", "la obra, no")
	house.complete = true
	house.hp = 0
	assert_eq(_of(s).owner_at(Vector2i(44, 14)), "", "las ruinas, tampoco")


func test_entre_dos_gana_el_que_llega_con_mas_fuerza() -> void:
	var s := _session()
	_building(s, "town_center", "rival", Vector2i(27, 13)) # 19 casillas entre los dos
	assert_eq(_of(s).owner_at(Vector2i(16, 14)), "player")
	assert_eq(_of(s).owner_at(Vector2i(18, 14)), "rival")
	_building(s, "house", "player", Vector2i(20, 13))
	assert_eq(_of(s).owner_at(Vector2i(25, 14)), "rival", "una casa no le quita el terreno a un centro urbano")


func test_los_aldeanos_solo_recogen_en_su_frontera() -> void:
	var s := _session()
	s.state.work_split["player"] = {"food": 0, "wood": 1, "gold": 0, "stone": 0}
	var u := _unit(s, "villager", "player", Vector2i(9, 14))
	var far := _resource(s, "wood", Vector2i(30, 14))
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(u.is_idle(), "no sale de la frontera")
	assert_eq(String(WorkSplit.status(s.state, s.data, "player")["no_place"]), "wood", "y se avisa")
	assert_eq(s.order_gather([u.id] as Array[int], far.id)["reason"], "outside_frontier")
	var camp := _building(s, "lumber_camp", "player", Vector2i(27, 14))
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(u.order.target_resource_id, far.id, "con un campamento al lado ya es suyo")
	camp.hp = 0
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(u.is_idle(), "si lo pierde, lo deja")


func test_sin_centro_urbano_recogen_en_tierra_de_nadie() -> void:
	var s := _session()
	s.state.buildings.values()[0].hp = 0
	_building(s, "town_center", "rival", Vector2i(55, 13))
	assert_true(_of(s).can_gather("player", Vector2i(30, 14)))
	assert_true(not _of(s).can_gather("player", Vector2i(52, 14)), "en la del rival, no")


func test_no_se_construye_en_la_frontera_enemiga() -> void:
	var s := _session()
	s.state.stocks_of("player").merge({"wood": 1000}, true)
	_building(s, "town_center", "rival", Vector2i(55, 13))
	var u := _unit(s, "villager", "player", Vector2i(45, 14))
	assert_eq(s.can_build(u.id, "house", Vector2i(46, 14))["reason"], "enemy_frontier")
	assert_eq(s.can_build(u.id, "house", Vector2i(30, 14))["reason"], "", "en tierra de nadie, sí")
	s.state.teams = {"player": 1, "rival": 1}
	assert_eq(s.can_build(u.id, "house", Vector2i(46, 14))["reason"], "", "en la de un aliado, también")


func test_no_delata_lo_que_no_se_ha_visto() -> void:
	var s := _session()
	var rival := _building(s, "town_center", "rival", Vector2i(55, 13))
	s.state.visions["player"] = Vision.create(70, 30)
	s.state.update_visions(s.data)
	assert_eq(_of(s).owner_at(Vector2i(54, 14)), "", "sin verlo, no sale")
	var scout := _unit(s, "scout", "player", Vector2i(52, 14))
	s.state.update_visions(s.data)
	assert_eq(_of(s).owner_at(Vector2i(54, 14)), "rival")
	scout.pos = Vector2i(20, 14)
	rival.hp = 0
	s.state.update_visions(s.data)
	assert_eq(_of(s).owner_at(Vector2i(54, 14)), "rival", "sigue como lo vio")


## Lancero del jugador pegando a un centro urbano del rival al que le queda un golpe.
func _siege(s: GameSession, at: Vector2i) -> Building:
	var b := _building(s, "town_center", "rival", Vector2i(40, 13))
	b.hp = 1
	b.queue.append({"unit_kind": "villager", "cost": {"food": 50}, "remaining": 2})
	_unit(s, "villager", "rival", Vector2i(60, 5))
	var u := _unit(s, "spearman", "player", at)
	assert_true(s.order_attack_building([u.id] as Array[int], b.id)["ok"])
	return b


func test_se_conquista_un_centro_urbano() -> void:
	var s := _session()
	var b := _siege(s, Vector2i(39, 14))
	var events := TurnResolver.resolve(s.state, s.data)
	assert_eq(b.owner, "player")
	assert_eq(b.hp, b.max_hp / 2, "con media vida")
	assert_true(b.queue.is_empty())
	assert_eq(events.filter(func(e: Dictionary) -> bool: return e["type"] == "captured").size(), 1)
	assert_true(not events.any(func(e: Dictionary) -> bool: return e["type"] == "ruined"), "no se derrumba")
	assert_eq(_of(s).owner_at(Vector2i(45, 14)), "player", "y con él, su frontera")
	assert_eq(s.state.winner, "", "le queda un aldeano")
	var copy: GameState = GameState.from_dict(s.state.to_dict())
	for u: Unit in copy.units.values():
		if u.owner == "rival":
			u.hp = 0
			u.dead = true
	TurnResolver.resolve(copy, s.data)
	assert_eq(copy.winner, "player", "sin centro ni aldeanos pierde, también tras guardar y cargar")


func test_con_un_defensor_al_lado_no_se_conquista_hasta_que_cae() -> void:
	var s := _session()
	var b := _siege(s, Vector2i(39, 14))
	var guard := _unit(s, "clubman", "rival", Vector2i(43, 14))
	guard.hp = 1000
	TurnResolver.resolve(s.state, s.data)
	assert_eq([b.owner, b.is_ruined()], ["rival", true], "en ruinas mientras lo defiendan")
	guard.hp = 0
	guard.dead = true
	TurnResolver.resolve(s.state, s.data)
	assert_eq([b.owner, b.is_ruined()], ["player", false])


func test_sin_nadie_al_lado_queda_en_ruinas() -> void:
	var s := _session()
	var b := _building(s, "town_center", "rival", Vector2i(40, 13))
	b.hp = 0
	_unit(s, "villager", "player", Vector2i(39, 14))
	_unit(s, "spearman", "player", Vector2i(30, 14))
	TurnResolver.resolve(s.state, s.data)
	assert_eq(b.owner, "rival", "ni un aldeano ni una tropa lejos lo conquistan")


func test_se_conquista_un_centro_urbano_que_estaban_reparando() -> void:
	var s := _session()
	var b := _building(s, "town_center", "rival", Vector2i(40, 13))
	b.hp = 0
	s.state.stocks_by["rival"] = {"food": 5000, "wood": 5000, "gold": 5000, "stone": 5000}
	_unit(s, "villager", "rival", Vector2i(60, 3))
	assert_true(Ruins.repair(s.state, s.data, b), "el dueño lo repara")
	_unit(s, "spearman", "player", Vector2i(39, 14))
	assert_eq(Conquest.apply(s.state, s.data, []).size(), 0, "en obras y en pie no se conquista")
	Ruins.stop_repair(b)
	assert_eq(Conquest.apply(s.state, s.data, []).size(), 1, "al caer otra vez, sí")
	assert_eq(b.owner, "player")
	assert_true(b.complete and not b.repairing and b.hp > 0, "queda terminado y en pie")
	assert_true(s.state.lost_center.has("rival"), "cuenta como que lo tuvo")
