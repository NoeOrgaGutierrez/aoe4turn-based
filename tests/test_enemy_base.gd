extends "res://tests/base_test.gd"
## Se construye y se recoge donde se quiera, pero nadie se mete solo en la base de un enemigo (`EnemyBase`).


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


func test_se_recoge_en_cualquier_sitio() -> void:
	var s := _session()
	s.state.work_split["player"] = {"food": 0, "wood": 1, "gold": 0, "stone": 0}
	var u := _unit(s, "villager", "player", Vector2i(9, 14))
	var far := _resource(s, "wood", Vector2i(30, 14))
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(u.order.target_resource_id, far.id)
	assert_eq(String(WorkSplit.status(s.state, s.data, "player")["no_place"]), "")


func test_en_la_base_enemiga_solo_recogen_junto_a_un_deposito_propio() -> void:
	var s := _session()
	s.state.work_split["player"] = {"food": 0, "wood": 1, "gold": 0, "stone": 0}
	var u := _unit(s, "villager", "player", Vector2i(9, 14))
	_building(s, "town_center", "rival", Vector2i(55, 13))
	var tree := _resource(s, "wood", Vector2i(48, 14))
	assert_true(EnemyBase.of(s.state, s.data, "player").has(tree.pos))
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(u.is_idle(), "nadie se mete solo en la base del rival")
	assert_eq(String(WorkSplit.status(s.state, s.data, "player")["no_place"]), "wood", "y se avisa")
	var camp := _building(s, "lumber_camp", "player", Vector2i(45, 14))
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(u.order.target_resource_id, tree.id, "con un campamento al lado, sí")
	camp.hp = 0
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(u.is_idle(), "si lo pierde, lo deja")


func test_se_construye_y_se_traslada_a_cualquier_sitio() -> void:
	var s := _session()
	s.state.stocks_of("player").merge({"wood": 1000}, true)
	_building(s, "town_center", "rival", Vector2i(55, 13))
	var u := _unit(s, "villager", "player", Vector2i(45, 14))
	assert_eq(s.can_build(u.id, "lumber_camp", Vector2i(30, 14))["reason"], "", "lejos de casa")
	assert_eq(s.can_build(u.id, "lumber_camp", Vector2i(46, 14))["reason"], "", "y junto a la base de un enemigo")
	var camp := _building(s, "lumber_camp", "player", Vector2i(20, 14))
	assert_true(Building.relocation_target_valid(s.state, s.data, camp, Vector2i(35, 14)))


func test_la_maquina_pone_el_campamento_junto_al_recurso() -> void:
	var s := _session()
	s.state.ai["player"] = "normal"
	s.state.stocks_of("player").merge({"wood": 1000}, true)
	_unit(s, "villager", "player", Vector2i(10, 14))
	var ai := RivalAI.new()
	ai.who = "player"
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	var far := _resource(s, "wood", Vector2i(45, 14))
	assert_true(not ai._at_hand("wood"))
	var id: int = ai._place_camp("lumber_camp", far)
	assert_true(id >= 0, "aunque esté lejos de casa")
	var camp: Building = s.state.buildings[id]
	assert_true(camp.is_adjacent(far.pos) or RivalAI._dist_to(camp, far.pos) <= 2, "pegado a él")
	camp.complete = true
	assert_true(ai._at_hand("wood"))


func _siege(s: GameSession, at: Vector2i) -> Building:
	var b := _building(s, "town_center", "rival", Vector2i(40, 13))
	b.hp = 1
	b.queue.append({"unit_kind": "villager", "cost": {"food": 50}, "remaining": 2})
	_unit(s, "villager", "rival", Vector2i(60, 5))
	var u := _unit(s, "spearman", "player", at)
	assert_true(s.order_attack_building([u.id] as Array[int], b.id)["ok"])
	return b


func test_un_centro_urbano_se_destruye_como_cualquier_edificio() -> void:
	var s := _session()
	var b := _siege(s, Vector2i(39, 14))
	var events := TurnResolver.resolve(s.state, s.data)
	assert_eq([b.owner, b.is_ruined()], ["rival", true], "en ruinas y de quien era, aunque tenga una tropa al lado")
	assert_eq(events.filter(func(e: Dictionary) -> bool: return e["type"] == "ruined").size(), 1)
	TurnResolver.resolve(s.state, s.data)
	assert_eq(b.owner, "rival", "tampoco cambia de dueño después")
	assert_eq(s.state.winner, "", "le queda un aldeano")
	for u: Unit in s.state.units.values():
		if u.owner == "rival":
			u.hp = 0
			u.dead = true
	TurnResolver.resolve(s.state, s.data)
	assert_eq(s.state.winner, "player", "sin centro ni aldeanos pierde")


func test_la_base_enemiga_es_lo_que_tiene_mas_cerca_un_edificio_suyo() -> void:
	var s := _session()
	_building(s, "town_center", "rival", Vector2i(27, 13))
	assert_eq([_enemy(s, Vector2i(16, 14)), _enemy(s, Vector2i(20, 14))], [false, true], "entre los dos centros, la mitad de cada uno")
	assert_true(not _enemy(s, Vector2i(60, 14)), "lejos, no")
	s.state.teams = {"player": 1, "rival": 1}
	assert_true(not _enemy(s, Vector2i(20, 14)), "la de un aliado tampoco")


func test_no_cuenta_lo_que_no_se_ha_visto() -> void:
	var s := _session()
	_building(s, "town_center", "rival", Vector2i(55, 13))
	s.state.visions["player"] = Vision.create(70, 30)
	s.state.update_visions(s.data)
	assert_true(not _enemy(s, Vector2i(54, 14)))
	var scout := _unit(s, "scout", "player", Vector2i(52, 14))
	s.state.update_visions(s.data)
	assert_true(_enemy(s, Vector2i(54, 14)))
	scout.pos = Vector2i(20, 14)
	s.state.update_visions(s.data)
	assert_true(_enemy(s, Vector2i(54, 14)), "lo recuerda")


func _enemy(s: GameSession, at: Vector2i) -> bool:
	return EnemyBase.of(s.state, s.data, "player").has(at)


func test_las_tropas_ni_se_curan_ni_se_desgastan_solas() -> void:
	var s := _session()
	_building(s, "town_center", "rival", Vector2i(55, 13))
	var home := _unit(s, "spearman", "player", Vector2i(12, 14))
	var away := _unit(s, "spearman", "player", Vector2i(46, 4))
	home.hp = 5
	var gold: int = int(s.state.stocks["gold"])
	TurnResolver.resolve(s.state, s.data)
	assert_eq([home.hp, away.hp, int(s.state.stocks["gold"])], [5, away.max_hp, gold])


func test_un_guardado_con_lo_que_ya_no_existe_se_abre() -> void:
	var s := _session()
	var u := _unit(s, "spearman", "player", Vector2i(12, 14))
	var saved: Dictionary = s.state.to_dict()
	var general: Dictionary = u.to_dict()
	general.merge({"id": 900, "kind": "general"}, true)
	saved["units"].append(general)
	var rare: Dictionary = _building(s, "house", "player", Vector2i(30, 5)).to_dict()
	rare.merge({"id": 901, "kind": "rare_copper"}, true)
	saved["buildings"].append(rare)
	var again: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(saved)), s.data)
	assert_eq([again.units.has(900), again.buildings.has(901), again.units.has(u.id)], [false, false, true])
