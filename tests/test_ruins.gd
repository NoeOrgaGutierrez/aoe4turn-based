extends "res://tests/base_test.gd"
## Ruinas propias (`Ruins`): se reparan con aldeanos por parte del coste, o se quitan para construir otra cosa.


func assert_false(value: bool, message: String = "") -> void:
	assert_true(not value, message)


func _session() -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.new_game(7, "normal")
	s.set_work_split(1)
	s.state.stocks_by["player"] = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	return s


## Edificio propio terminado en el primer hueco cerca del centro urbano, con `hp` de vida.
func _building(s: GameSession, kind: String, hp: int = 0) -> Building:
	var b: Building = s.state.buildings[s.order_site(kind, _spot(s, kind), 1)["building_id"]]
	for u in WorkSplit.builders(s.state, "player", b.id):
		u.order = null
	b.complete = true
	b.progress = b.effort
	b.crew = -1
	b.hp = hp
	s.state.stocks_by["player"] = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	return b


func _spot(s: GameSession, kind: String) -> Vector2i:
	var c: Vector2i = _center(s).origin
	for r in range(4, 12):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if s.can_place(kind, c + Vector2i(x, y)) == "":
					return c + Vector2i(x, y)
	return Vector2i(-1, -1)


func _center(s: GameSession, who: String = "player") -> Building:
	return s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == who and b.kind == "town_center")[0]


func _wood(s: GameSession) -> int:
	return int(s.state.stocks_of("player")["wood"])


func test_repairing_pays_half_and_brings_the_building_back() -> void:
	var s := _session()
	var house: Building = _building(s, "house")
	var id: int = house.id
	var population: int = s.population()["max"]
	var full: int = int(s.state.mods_of("player", s.data).building_cost("house")["wood"])
	var done: Dictionary = s.repair_building(id)
	assert_true(done["ok"], done["reason"])
	assert_eq(1000 - _wood(s), ceili(full / 2.0), "la mitad del coste")
	assert_eq(done["ids"].size(), 1, "va un aldeano")
	assert_false(house.complete, "es una obra")
	assert_eq(house.effort, ceili(s.data.build_effort("house") / 2.0), "la mitad del trabajo")
	assert_eq(s.population()["max"], population, "aún no aporta población")
	s.shift_crew(id, 1)
	assert_eq(WorkSplit.builders(s.state, "player", id).size(), 2, "se pueden mandar más")
	for _i in 9:
		s.shift_crew(id, 1)
	assert_eq(house.crew, mini(house.effort, WorkSplit.villagers(s.state, "player").size()), "nunca más que turnos de trabajo")
	for _i in 12:
		s.end_turn()
	assert_true(house.complete and not house.is_ruined() and not house.repairing)
	assert_eq(house.hp, house.max_hp)
	assert_eq(s.population()["max"], population + s.data.building_population("house"))


func test_a_repaired_town_center_works_again() -> void:
	var s := _session()
	var center: Building = _center(s)
	center.hp = 0
	assert_true(s.repair_building(center.id)["ok"])
	assert_true(TurnResolver.is_eliminated(s.state, "player") == false, "le quedan aldeanos")
	for _i in 30:
		s.end_turn()
	assert_true(center.complete and center.hp > 0)
	assert_eq(Building.can_queue(s.state, s.data, center, "scout"), "")


func test_when_it_cannot_be_repaired() -> void:
	var s := _session()
	var house: Building = _building(s, "house", 5)
	assert_eq(s.repair_building(house.id)["reason"], "not_ruined")
	assert_false(s.clear_ruins(house.id), "lo que está en pie no se quita")
	house.hp = 0
	s.state.stocks_of("player")["wood"] = 0
	assert_eq(s.repair_building(house.id)["reason"], "no_resources")
	s.state.stocks_of("player")["wood"] = 1000
	assert_false(s.repair_building(house.id, "rival")["ok"], "solo las propias")
	assert_false(s.clear_ruins(house.id, "rival"))
	s.set_shelter(1)
	assert_eq(s.repair_building(house.id)["reason"], "sheltering")
	s.set_shelter(0)
	var monument: Building = _building(s, "house")
	monument.kind = "monument"
	monument.monument_age = 2
	assert_eq(s.repair_building(monument.id)["reason"], "monument")
	assert_true(s.clear_ruins(monument.id), "un monumento en ruinas sí se quita")


func test_it_cannot_be_repaired_with_enemy_troops_around() -> void:
	var s := _session()
	var house: Building = _building(s, "house")
	var foe := Unit.create(s.state.new_id(), "spearman", house.origin + Vector2i(-s.data.repair_enemy_radius(), 0), s.data)
	foe.owner = "rival"
	s.state.units[foe.id] = foe
	assert_eq(s.repair_building(house.id)["reason"], "enemies_near")
	assert_true(house.is_ruined())
	foe.pos.x -= 1
	assert_eq(Ruins.can_repair(s.state, s.data, house), "", "ya están lejos")
	foe.pos.x += 1
	foe.owner = "player"
	assert_eq(Ruins.can_repair(s.state, s.data, house), "", "las propias no molestan")
	foe.owner = "rival"
	foe.kind = "villager"
	assert_true(s.repair_building(house.id)["ok"], "ni un aldeano enemigo")


func test_cancelling_leaves_the_ruins() -> void:
	var s := _session()
	var house: Building = _building(s, "house")
	s.repair_building(house.id)
	assert_true(s.cancel_construction(house.id))
	assert_true(house.is_ruined() and s.state.buildings.has(house.id))
	assert_eq(_wood(s), 1000, "sin empezar se devuelve todo")
	assert_true(WorkSplit.builders(s.state, "player", house.id).is_empty())
	assert_false(s.cancel_construction(house.id), "unas ruinas no son una obra")
	assert_eq(_wood(s), 1000)
	assert_true(s.repair_building(house.id)["ok"], "se puede volver a empezar")


func test_a_repair_destroyed_again_frees_its_builders() -> void:
	var s := _session()
	var house: Building = _building(s, "house")
	s.repair_building(house.id)
	house.hp = 0
	TurnResolver._ruin(s.state, house)
	assert_true(WorkSplit.builders(s.state, "player", house.id).is_empty())
	assert_false(house.repairing)


func test_clearing_leaves_the_ground_free() -> void:
	var s := _session()
	var house: Building = _building(s, "house")
	var at: Vector2i = house.origin
	s.end_turn()
	assert_eq(s.can_place("house", at), "blocked")
	assert_true(s.clear_ruins(house.id))
	assert_false(s.state.buildings.has(house.id))
	assert_true(s.state.map.is_walkable(at))
	assert_false(s.state.vision_of("player").seen_buildings.has(house.id), "ni en la memoria de la niebla")
	assert_eq(s.can_place("house", at), "", "se puede construir otra cosa")


func test_clearing_the_town_center_does_not_avoid_defeat() -> void:
	var s := _session()
	var center: Building = _center(s)
	center.hp = 0
	assert_true(s.clear_ruins(center.id))
	s.state = GameState.from_dict(s.state.to_dict(), s.data)
	for u in WorkSplit.villagers(s.state, "player"):
		s.state.units.erase(u.id)
	s.end_turn()
	assert_eq(s.state.winner, "rival")


func test_a_repair_is_saved_and_travels_by_network() -> void:
	var s := _session()
	var a: Building = _building(s, "house")
	var b: Building = _building(s, "house")
	var start: Dictionary = s.state.to_dict()
	s.state = GameState.from_dict(start, s.data)
	s.repair_building(a.id)
	s.clear_ruins(b.id)
	var again: GameState = GameState.from_dict(s.state.to_dict(), s.data)
	assert_true(again.buildings[a.id].repairing)
	var other := GameSession.new()
	other.rival_ai_enabled = false
	other.new_game(7, "normal")
	other.state = GameState.from_dict(start, other.data)
	OrderLog._call(other, "repair_building", [a.id], "player")
	OrderLog._call(other, "clear_ruins", [b.id], "player")
	assert_eq(OrderLog.checksum(other.state), OrderLog.checksum(s.state))


func test_the_panel_offers_repairing_and_clearing() -> void:
	var s := _session()
	var house: Building = _building(s, "house")
	var none: Array[int] = []
	var ids := func() -> Array: return OrderList.for_selection(s.state, s.data, none, house.id, false, "player").map(
		func(e: Dictionary) -> String: return e["id"])
	assert_eq(ids.call(), ["repair", "clear_ruins"])
	s.state.stocks_of("player")["wood"] = 0
	var fix: Dictionary = OrderList.for_selection(s.state, s.data, none, house.id, false, "player")[0]
	assert_false(fix["enabled"])
	assert_eq(fix["reason"], "Faltan recursos")
	s.state.stocks_of("player")["wood"] = 1000
	s.repair_building(house.id)
	assert_eq(ids.call(), ["cancel_site"])
	house.owner = "rival"
	house.hp = 0
	assert_eq(ids.call(), [], "las del rival solo se miran")
