extends "res://tests/base_test.gd"
## Mecánicas y unidades propias de alemanes y otomanos (docs/diseño/civilizaciones.md).


func _session(civ: String) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), str(s.data.errors))
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	s.state.civs = {"player": civ, "rival": "rus"}
	s.state.stocks = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	return s


func _unit(s: GameSession, kind: String, pos: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, pos, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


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


func test_prelado_anima_a_los_aldeanos_y_cura_a_las_tropas() -> void:
	var s := _session("alemania")
	var worker := _unit(s, "villager", Vector2i(5, 5))
	var soldier := _unit(s, "clubman", Vector2i(8, 5))
	soldier.hp = 10
	_unit(s, "prelate", Vector2i(7, 5))
	_unit(s, "prelate", Vector2i(7, 6))
	assert_eq(UnitTraits.gather_permille(s.state, s.data, worker), 1250, "dos prelados no suman")
	worker.pos = Vector2i(4, 5)
	assert_eq(UnitTraits.gather_permille(s.state, s.data, worker), 1000, "a 3 casillas ya no")
	TurnResolver.resolve(s.state, s.data)
	assert_eq(soldier.hp, 13, "cura una vez por turno")


func test_prelado_recoge_la_reliquia_de_un_campamento_vencido() -> void:
	var s := _session("alemania")
	_building(s, "town_center", Vector2i(30, 30))
	s.state.relics = [Vector2i(10, 10)] as Array[Vector2i]
	var raider := _unit(s, "raider", Vector2i(10, 11), "neutral")
	raider.home = raider.pos
	raider.attack = 0
	var prelate := _unit(s, "prelate", Vector2i(9, 10))
	TurnResolver.resolve(s.state, s.data)
	assert_eq(s.state.relics.size(), 1, "aún la guarda un saqueador")
	s.state.units.erase(raider.id)
	s.state = GameState.from_dict(s.state.to_dict(), s.data)
	TurnResolver.resolve(s.state, s.data)
	assert_true(s.state.relics.is_empty())
	assert_eq(s.state.stocks["gold"], 1, "la reliquia guardada da oro")
	s.state.units.erase(prelate.id)
	_building(s, "tower", Vector2i(20, 20))
	_unit(s, "raider", Vector2i(23, 20), "neutral")
	s.state = GameState.from_dict(s.state.to_dict(), s.data)
	assert_eq(Defensas.plan_shots(s.state, s.data)[0]["damage"], 8, "6 de la torre y 2 de la reliquia")


func test_escuela_entrega_la_tropa_elegida_cada_cuatro_turnos() -> void:
	var s := _session("otomanos")
	_building(s, "house", Vector2i(30, 30))
	var school := _building(s, "military_school", Vector2i(10, 10))
	assert_true(not s.set_school(school.id, "horseman"), "aún no hay jinetes en la Piedra")
	assert_true(s.set_school(school.id, "slinger"))
	for i in 7:
		TurnResolver.resolve(s.state, s.data)
	assert_eq(s.state.units.size(), 1)
	s.state = GameState.from_dict(s.state.to_dict(), s.data)
	TurnResolver.resolve(s.state, s.data)
	assert_eq(s.state.units.values().map(func(u: Unit) -> String: return u.kind), ["slinger", "slinger"])
	for i in 20:
		TurnResolver.resolve(s.state, s.data)
	assert_eq(s.state.units.size(), 5, "no pasa de la población máxima")


func test_visires_se_nombran_con_tropas_producidas() -> void:
	var s := _session("otomanos")
	s.state.troops_made["player"] = 3
	assert_true(not s.name_vizier("tesorero"))
	s.state.troops_made["player"] = 4
	assert_true(s.name_vizier("tesorero"))
	assert_eq(s.state.mods_of("player", s.data).gather_permille("gold"), 1080)
	assert_true(not s.name_vizier("agronomo"), "el segundo pide 12 tropas")
	s.state.troops_made["player"] = 12
	assert_true(not s.name_vizier("tesorero"), "no se repite")
	s.state = GameState.from_dict(s.state.to_dict(), s.data)
	assert_eq(MilitarySchool.pending_viziers(s.state, s.data, "player"), 1)
	assert_eq(s.state.mods_of("player", s.data).gather_permille("gold"), 1080)
