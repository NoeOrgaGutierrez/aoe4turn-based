extends "res://tests/base_test.gd"
## Fronteras: qué terreno es de cada uno y lo que da (docs/diseño/fronteras.md).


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


func test_se_recoge_en_cualquier_sitio() -> void:
	var s := _session()
	finite(s.data)
	s.state.work_split["player"] = {"food": 0, "wood": 1, "gold": 0, "stone": 0}
	var u := _unit(s, "villager", "player", Vector2i(9, 14))
	var far := _resource(s, "wood", Vector2i(30, 14))
	assert_eq(_of(s).owner_at(far.pos), "", "en tierra de nadie")
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(u.order.target_resource_id, far.id)
	assert_eq(String(WorkSplit.status(s.state, s.data, "player")["no_place"]), "")


func test_en_la_frontera_enemiga_solo_recogen_junto_a_un_deposito_propio() -> void:
	var s := _session()
	finite(s.data)
	s.state.work_split["player"] = {"food": 0, "wood": 1, "gold": 0, "stone": 0}
	var u := _unit(s, "villager", "player", Vector2i(9, 14))
	_building(s, "town_center", "rival", Vector2i(55, 13))
	var tree := _resource(s, "wood", Vector2i(48, 14))
	assert_eq(_of(s).owner_at(tree.pos), "rival")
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
	assert_eq([_of(s).owner_at(Vector2i(30, 14)), _of(s).owner_at(Vector2i(46, 14))], ["", "rival"])
	assert_eq(s.can_build(u.id, "lumber_camp", Vector2i(30, 14))["reason"], "", "en tierra de nadie")
	assert_eq(s.can_build(u.id, "lumber_camp", Vector2i(46, 14))["reason"], "", "y en la de un enemigo")
	var camp := _building(s, "lumber_camp", "player", Vector2i(20, 14))
	assert_true(Building.relocation_target_valid(s.state, s.data, camp, Vector2i(35, 14)))


func test_desgaste_en_la_frontera_enemiga() -> void:
	var s := _session()
	_building(s, "town_center", "rival", Vector2i(55, 13))
	var inside := _unit(s, "spearman", "player", Vector2i(46, 7))
	var worker := _unit(s, "villager", "player", Vector2i(46, 21))
	var scout := _unit(s, "scout", "player", Vector2i(46, 20))
	var outside := _unit(s, "spearman", "player", Vector2i(30, 14))
	var home := _unit(s, "spearman", "rival", Vector2i(58, 20))
	var worn: int = roundi(inside.max_hp * s.data.attrition_pct() / 100.0)
	assert_true(worn > 0)
	var events: Array[Dictionary] = Territory.apply(s.state, s.data)
	assert_eq(inside.max_hp - inside.hp, worn)
	assert_eq(events, [{"type": "attrition", "owner": "player", "units": 1, "damage": worn}] as Array[Dictionary])
	for u: Unit in [worker, scout, outside, home]:
		assert_eq(u.hp, u.max_hp, "%s de %s no se desgasta" % [u.kind, u.owner])
	inside.hp = 1
	assert_eq(Territory.apply(s.state, s.data).size(), 0, "no mata")
	assert_eq(inside.hp, 1)
	inside.hp = inside.max_hp
	s.state.teams = {"player": 1, "rival": 1}
	assert_eq(Territory.change(s.state, s.data, inside), 0, "en la de un aliado, no")


func test_el_desgaste_llega_al_acabar_el_turno_y_se_ve_en_el_panel() -> void:
	var s := _session()
	_building(s, "town_center", "rival", Vector2i(55, 13))
	var u := _unit(s, "spearman", "player", Vector2i(46, 7))
	var worn: int = -Territory.change(s.state, s.data, u)
	assert_true(String(SelectionSummary.summarize(s.state, s.data, [u.id] as Array[int], -1)["life"]).contains("%d/%d (−%d)" % [u.hp, u.max_hp, worn]))
	var events := TurnResolver.resolve(s.state, s.data)
	assert_eq(u.hp, u.max_hp - worn)
	assert_true(events.any(func(e: Dictionary) -> bool: return e["type"] == "attrition"))


func test_las_tropas_se_curan_en_casa() -> void:
	var s := _session()
	var home := _unit(s, "spearman", "player", Vector2i(12, 14))
	var away := _unit(s, "spearman", "player", Vector2i(40, 14))
	var scout := _unit(s, "scout", "player", Vector2i(12, 15))
	for u: Unit in [home, away, scout]:
		u.hp = 5
	var heal: int = roundi(home.max_hp * s.data.home_heal_pct() / 100.0)
	assert_true(heal > 0)
	assert_true(String(SelectionSummary.summarize(s.state, s.data, [home.id] as Array[int], -1)["life"]).contains("5/%d (+%d)" % [home.max_hp, heal]))
	TurnResolver.resolve(s.state, s.data)
	assert_eq([home.hp, away.hp, scout.hp], [5 + heal, 5, 5], "solo las tropas y solo en casa")
	home.hp = home.max_hp
	assert_eq(Territory.change(s.state, s.data, home), 0, "sin pasar del máximo")


func test_el_territorio_da_oro() -> void:
	var s := _session()
	s.data.config["frontier"].merge({"gold_cells": 200, "gold_max": 50}, true)
	var each: int = s.data.territory_gold_cells()
	var gold: int = Territory.gold(s.state, s.data, "player")
	assert_eq(gold, _of(s).size_of("player") / each)
	assert_true(gold > 0, "desde el principio")
	assert_eq(Territory.gold(s.state, s.data, "rival"), 0, "sin edificios, nada")
	var before: int = int(s.state.stocks["gold"])
	TurnResolver.resolve(s.state, s.data)
	assert_eq(int(s.state.stocks["gold"]), before + gold)
	_building(s, "town_center", "player", Vector2i(45, 13))
	assert_true(Territory.gold(s.state, s.data, "player") > gold, "más terreno, más oro")
	s.data.config["frontier"]["gold_max"] = 1
	assert_eq(Territory.gold(s.state, s.data, "player"), 1, "con un tope")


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
	assert_true(id >= 0, "aunque esté fuera de su frontera")
	var camp: Building = s.state.buildings[id]
	assert_true(camp.is_adjacent(far.pos) or RivalAI._dist_to(camp, far.pos) <= 2, "pegado a él")
	camp.complete = true
	ai._posts = null # se cuentan una vez por turno
	assert_true(ai._at_hand("wood"))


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


func test_un_centro_urbano_se_destruye_como_cualquier_edificio() -> void:
	var s := _session()
	var b := _siege(s, Vector2i(39, 14))
	var events := TurnResolver.resolve(s.state, s.data)
	assert_eq([b.owner, b.is_ruined()], ["rival", true], "en ruinas y de quien era, aunque tenga una tropa al lado")
	assert_eq(events.filter(func(e: Dictionary) -> bool: return e["type"] == "ruined").size(), 1)
	assert_eq(_of(s).owner_at(Vector2i(45, 14)), "", "y su frontera desaparece")
	TurnResolver.resolve(s.state, s.data)
	assert_eq(b.owner, "rival", "tampoco cambia de dueño después")
	assert_eq(s.state.winner, "", "le queda un aldeano")
	for u: Unit in s.state.units.values():
		if u.owner == "rival":
			u.hp = 0
			u.dead = true
	TurnResolver.resolve(s.state, s.data)
	assert_eq(s.state.winner, "player", "sin centro ni aldeanos pierde")
