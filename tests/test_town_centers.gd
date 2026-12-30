extends "res://tests/base_test.gd"
## Varios centros urbanos por jugador (docs/diseño/edificios.md, «Varios centros urbanos»).


func _session(age: int = 2) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	s.state.ages["player"] = age
	s.state.stocks_of("player").merge({"food": 1000, "wood": 300, "stone": 200}, true)
	_center(s, "player", Vector2i(2, 2))
	return s


func _center(s: GameSession, who: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.owner = who
	b.origin = at
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _villager(s: GameSession, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), "villager", pos, s.data)
	s.state.units[u.id] = u
	return u


func test_se_construye_otro_desde_la_edad_2_y_funciona() -> void:
	var early := _session(1)
	assert_eq(early.can_build(_villager(early, Vector2i(19, 20)).id, "town_center", Vector2i(20, 20))["reason"], "age")
	var s := _session()
	var u := _villager(s, Vector2i(19, 20))
	var before: int = int(s.population("player")["max"])
	var site: Building = Building.place_site(s.state, s.data, u.id, "town_center", Vector2i(20, 20))
	assert_true(site != null, "se coloca la obra")
	assert_eq([s.state.stocks["wood"], s.state.stocks["stone"]], [0, 0], "cobra 300 de madera y 200 de piedra")
	WorkSplit.build_order(u, site)
	for _i in 3:
		TurnResolver.resolve(s.state, s.data)
	assert_true(not site.complete, "4 turnos de un grupo de cuatro")
	assert_eq(int(s.population("player")["max"]), before, "la obra no da población")
	TurnResolver.resolve(s.state, s.data)
	assert_true(site.complete, "terminado")
	assert_eq(int(s.population("player")["max"]), before + 10)
	assert_true(Building.queue_unit(s.state, s.data, site, "villager"), "produce aldeanos")


func test_los_aldeanos_que_faltan_se_reparten_entre_los_centros() -> void:
	var s := _session()
	var second := _center(s, "player", Vector2i(20, 20))
	s.state.work_split["player"] = {"food": 2, "wood": 0, "gold": 0, "stone": 0}
	WorkSplit.staff(s.state, s.data, "player")
	for b: Building in s.state.buildings.values():
		assert_eq(b.queue.size(), 1, "un aldeano en cada centro")
	second.hp = 0
	assert_true(not Building.queue_unit(s.state, s.data, second, "villager"), "en ruinas no produce")


func test_una_obra_no_salva_de_la_derrota_y_otro_centro_si() -> void:
	var s := _session()
	s.state.buildings.values()[0].hp = 0
	var other := _center(s, "player", Vector2i(20, 20))
	assert_true(not TurnResolver.is_eliminated(s.state, "player"), "queda otro en pie")
	other.complete = false
	assert_true(TurnResolver.is_eliminated(s.state, "player"), "la obra no cuenta")


func test_la_exploracion_vuelve_a_un_centro_en_pie() -> void:
	var s := _session()
	var first: Building = s.state.buildings.values()[0]
	var other := _center(s, "player", Vector2i(20, 20))
	assert_eq(ScoutExplorer.town_center(s.state, "player").id, first.id)
	first.hp = 0
	assert_eq(ScoutExplorer.town_center(s.state, "player").id, other.id)
	other.complete = false
	assert_eq(ScoutExplorer.town_center(s.state, "player").id, first.id, "si no hay ninguno, el primero")
