extends "res://tests/base_test.gd"
## Con el centro urbano se conquistan los edificios de su ciudad (docs/diseño/fronteras.md).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	plain_ground(s.data)
	s.state = GameState.new()
	s.state.map = GameMap.create(90, 40)
	_building(s, "town_center", "player", Vector2i(3, 13))
	return s


func _building(s: GameSession, kind: String, who: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.owner = who
	b.origin = at
	b.size = s.data.building_size(kind)
	b.walkable = s.data.is_walkable_building(kind)
	b.barrier = s.data.barrier(kind)
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _unit(s: GameSession, kind: String, who: String, at: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = who
	s.state.units[u.id] = u
	return u


## Centro urbano del rival en ruinas, con una tropa del jugador pegada: cae al resolver.
func _fallen(s: GameSession, at: Vector2i = Vector2i(40, 13)) -> Building:
	var b := _building(s, "town_center", "rival", at)
	b.hp = 0
	_unit(s, "spearman", "player", at + Vector2i(-1, 1))
	_unit(s, "villager", "rival", Vector2i(85, 35))
	return b


func test_los_edificios_de_la_ciudad_pasan_con_el_centro() -> void:
	var s := _session()
	var center := _fallen(s)
	var house := _building(s, "house", "rival", Vector2i(46, 13))
	var barracks := _building(s, "barracks", "rival", Vector2i(40, 20))
	barracks.hp = barracks.max_hp / 4
	barracks.queue.append({"unit_kind": "clubman", "cost": {"food": 60}, "remaining": 2})
	var ruins := _building(s, "mill", "rival", Vector2i(33, 20))
	ruins.hp = 0
	var far := _building(s, "house", "rival", Vector2i(75, 13))
	var mine := _building(s, "house", "player", Vector2i(46, 17))
	var events := TurnResolver.resolve(s.state, s.data)
	assert_eq([center.owner, house.owner, barracks.owner, ruins.owner], ["player", "player", "player", "player"])
	assert_eq(house.hp, house.max_hp, "con la vida que tenía")
	assert_eq(barracks.hp, barracks.max_hp / 4)
	assert_true(barracks.queue.is_empty(), "sin lo que estaba entrenando")
	assert_true(ruins.is_ruined(), "las ruinas siguen en ruinas")
	assert_eq(far.owner, "rival", "fuera del alcance del centro no es de su ciudad")
	var taken: Array = events.filter(func(e: Dictionary) -> bool: return e["type"] == "captured")
	assert_eq(taken.size(), 1, "un solo suceso")
	assert_eq(taken[0]["city"], [house.id, barracks.id, ruins.id] as Array[int])
	assert_eq(Conquest.owners_before(events), {center.id: "rival", house.id: "rival", barracks.id: "rival", ruins.id: "rival"})
	assert_eq(mine.owner, "player")
	s.state.stocks_by["player"] = {"food": 5000, "wood": 5000, "gold": 5000, "stone": 5000}
	assert_eq(Building.can_queue(s.state, s.data, barracks, "clubman"), "", "y entrena para el nuevo dueño")


func test_cada_edificio_es_del_centro_urbano_mas_cercano() -> void:
	var s := _session()
	var center := _fallen(s)
	var other := _building(s, "town_center", "rival", Vector2i(58, 13))
	var near := _building(s, "house", "rival", Vector2i(46, 13))
	var far := _building(s, "house", "rival", Vector2i(53, 13))
	TurnResolver.resolve(s.state, s.data)
	assert_eq([center.owner, near.owner], ["player", "player"])
	assert_eq([other.owner, far.owner], ["rival", "rival"], "la otra ciudad sigue en pie")


func test_los_edificios_de_un_aliado_del_perdedor_no_cambian() -> void:
	var s := _session()
	_fallen(s)
	var ally := _building(s, "house", "p3", Vector2i(46, 13))
	TurnResolver.resolve(s.state, s.data)
	assert_eq(ally.owner, "p3")


func test_las_obras_se_cancelan_y_un_monumento_no_da_la_edad() -> void:
	var s := _session()
	_fallen(s)
	var site := _building(s, "house", "rival", Vector2i(46, 13))
	site.complete = false
	site.effort = 10
	site.progress = 3
	var repair := _building(s, "house", "rival", Vector2i(46, 17))
	repair.complete = false
	repair.repairing = true
	repair.effort = 10
	var monument := _building(s, "monument", "rival", Vector2i(40, 20))
	monument.monument_age = 2
	s.state.ages["rival"] = 2
	TurnResolver.resolve(s.state, s.data)
	assert_true(not s.state.buildings.has(site.id), "la obra desaparece")
	assert_eq([repair.owner, repair.is_ruined(), repair.repairing], ["player", true, false], "la que se reparaba pasa en ruinas")
	assert_eq(monument.owner, "player")
	assert_eq([s.state.age_of("player"), s.state.age_of("rival")], [1, 2], "cada uno sigue en su edad")


func test_el_granjero_del_perdedor_deja_la_granja() -> void:
	var s := _session()
	_fallen(s)
	var farm := _building(s, "farm", "rival", Vector2i(46, 13))
	var u := _unit(s, "villager", "rival", Vector2i(47, 14))
	var o := Order.new()
	o.type = Order.TYPE_FARM
	o.target_building_id = farm.id
	u.order = o
	TurnResolver.resolve(s.state, s.data)
	assert_eq(farm.owner, "player")
	assert_true(u.is_idle() or u.order.target_building_id != farm.id, "ya no la cultiva")


func test_quien_pierde_la_ciudad_lo_sabe_aunque_no_la_vea() -> void:
	var s := _session()
	s.state.players = ["player", "rival"]
	_fallen(s)
	var house := _building(s, "house", "rival", Vector2i(46, 13))
	s.state.vision = Vision.create(90, 40)
	s.state.rival_vision = Vision.create(90, 40)
	s.state.update_visions(s.data)
	TurnResolver.resolve(s.state, s.data)
	assert_eq(String(s.state.vision_of("rival").seen_buildings[house.id]["owner"]), "player")


func test_los_exclusivos_conservan_su_dibujo() -> void:
	var s := _session()
	assert_eq(s.data.building_look("military_school", "inglaterra"), "otomanos")
	assert_eq(s.data.building_look("house", "inglaterra"), "inglaterra")
