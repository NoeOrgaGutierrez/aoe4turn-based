extends "res://tests/base_test.gd"
## Parte 3 de #182: resumen de la selección (nombre, retrato, estado, cantidad) y datos de nombre y retrato.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	return s


func _unit(s: GameSession, kind: String) -> Unit:
	var u: Unit = Unit.create(s.state.new_id(), kind, Vector2i(5, 5), s.data)
	s.state.units[u.id] = u
	return u


func _building(s: GameSession, kind: String) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	s.state.buildings[b.id] = b
	return b


func _sum(s: GameSession, ids: Array[int], building: int = -1) -> Dictionary:
	return SelectionSummary.summarize(s.state, s.data, ids, building)


func test_empty_selection_is_neutral() -> void:
	var s := _session()
	var r: Dictionary = _sum(s, [] as Array[int])
	assert_eq(r["mode"], "empty")
	assert_eq(r["title"], "")
	assert_eq(int(r["count"]), 0)
	assert_eq(SelectionSummary.summarize(null, s.data, [] as Array[int], -1)["mode"], "empty", "sin estado")
	assert_eq(_sum(s, [99] as Array[int])["mode"], "empty", "id desconocido")
	assert_eq(_sum(s, [] as Array[int], 99)["mode"], "empty", "edificio desconocido")


func test_single_villager() -> void:
	var s := _session()
	var u: Unit = _unit(s, "villager")
	var r: Dictionary = _sum(s, [u.id] as Array[int])
	assert_eq(r["mode"], "unit")
	assert_eq(r["title"], "Aldeanos")
	assert_eq(r["portrait"], "ui/portrait_villager")
	assert_eq(int(r["count"]), 1)
	assert_eq(r["detail"], "{alert}")
	u.carry_type = "wood"
	u.carry_amount = 4
	u.carry_capacity = 10
	u.state = Unit.State.RETURNING
	assert_eq(_sum(s, [u.id] as Array[int])["detail"], "{move}  {wood} 4/10")


func test_single_scout_only_moves() -> void:
	var s := _session()
	var u: Unit = _unit(s, "scout")
	var r: Dictionary = _sum(s, [u.id] as Array[int])
	assert_eq(r["title"], "Explorador")
	assert_eq(r["portrait"], "ui/portrait_scout")
	assert_true(not String(r["life"]).contains("{attack}"), "el explorador no ataca")


func test_several_units_of_one_kind() -> void:
	var s := _session()
	var ids: Array[int] = [_unit(s, "villager").id, _unit(s, "villager").id, _unit(s, "villager").id]
	var r: Dictionary = _sum(s, ids)
	assert_eq(r["mode"], "units")
	assert_eq(r["title"], "3 grupos de aldeanos")
	assert_eq(int(r["count"]), 3)
	assert_eq(r["groups"].size(), 1)
	assert_eq(int(r["groups"][0]["count"]), 3)


func test_mixed_units_group_by_kind() -> void:
	var s := _session()
	var ids: Array[int] = [_unit(s, "villager").id, _unit(s, "scout").id, _unit(s, "villager").id]
	var r: Dictionary = _sum(s, ids)
	assert_eq(r["title"], "3 unidades")
	assert_eq(int(r["count"]), 3)
	assert_eq(r["groups"].size(), 2)
	assert_eq(r["groups"][0]["kind"], "scout", "orden alfabético")
	assert_eq(int(r["groups"][0]["count"]), 1)
	assert_eq(r["groups"][1]["kind"], "villager")
	assert_eq(int(r["groups"][1]["count"]), 2)


func test_dead_ids_are_ignored() -> void:
	var s := _session()
	var u: Unit = _unit(s, "villager")
	var r: Dictionary = _sum(s, [u.id, 999] as Array[int])
	assert_eq(r["mode"], "unit", "solo queda uno vivo")


func test_building_idle_and_queue_progress() -> void:
	var s := _session()
	var b: Building = _building(s, "town_center")
	var r: Dictionary = _sum(s, [] as Array[int], b.id)
	assert_eq(r["mode"], "building")
	assert_eq(r["title"], "Centro urbano")
	assert_eq(r["portrait"], "ui/portrait_town_center")
	assert_eq(r["detail"], "")
	assert_true(r["progress"].is_empty(), "sin cola no hay avance")
	b.queue.append({"unit_kind": "villager", "cost": {}, "remaining": 1})
	r = _sum(s, [] as Array[int], b.id)
	assert_eq(int(r["progress"]["current"]), 3)
	assert_eq(int(r["progress"]["max"]), 4)


func test_monument_shows_its_name_and_advantage() -> void:
	var s := _session()
	s.state.civs["player"] = "francia"
	var b: Building = _building(s, "monument")
	b.monument_age = 4
	b.advantage = "mercados"
	var r: Dictionary = _sum(s, [] as Array[int], b.id)
	assert_eq(r["title"], "Palacio de Versalles")
	assert_true(String(r["detail"]).contains("+6 % de todos los recursos"))


func test_building_under_construction_shows_progress() -> void:
	var s := _session()
	var b: Building = _building(s, "house")
	b.complete = false
	b.effort = 6
	b.progress = 2
	var r: Dictionary = _sum(s, [] as Array[int], b.id)
	assert_eq(r["title"], "Casa")
	assert_eq(r["detail"], "{repair} {turn} 1", "le queda un turno de un grupo")
	assert_eq(int(r["progress"]["current"]), 2)
	assert_eq(int(r["progress"]["max"]), 6)


func test_building_wins_over_units() -> void:
	var s := _session()
	var u: Unit = _unit(s, "villager")
	var b: Building = _building(s, "farm")
	assert_eq(_sum(s, [u.id] as Array[int], b.id)["mode"], "building")


func test_every_kind_has_name_and_portrait_in_catalog() -> void:
	var s := _session()
	var c := ArtCatalog.load_default()
	for kind in s.data.units.keys() + s.data.buildings.keys():
		var k: String = String(kind)
		assert_true(s.data.display_name(k) != k, "nombre de %s" % k)
		assert_true(c.has_entry(s.data.portrait_key(k)), "retrato de %s en el catálogo" % k)
