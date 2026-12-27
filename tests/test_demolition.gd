extends "res://tests/base_test.gd"
## Eliminar edificios propios (`Demolition`): desaparecen en el momento, sin devolver su coste.


func assert_false(value: bool, message: String = "") -> void:
	assert_true(not value, message)


func _session() -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.new_game(7, "normal")
	s.set_work_split(1)
	s.state.stocks_by["player"] = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	return s


## Edificio propio terminado en el primer hueco cerca del centro urbano.
func _building(s: GameSession, kind: String) -> Building:
	s.state.ages["player"] = 3
	var b: Building = s.state.buildings[s.order_site(kind, _spot(s, kind), 1)["building_id"]]
	for u in WorkSplit.builders(s.state, "player", b.id):
		u.order = null
	b.complete = true
	b.progress = b.effort
	b.crew = -1
	s.state.stocks_by["player"] = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	return b


func _spot(s: GameSession, kind: String) -> Vector2i:
	var c: Vector2i = _center(s).origin
	for r in range(4, 14):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if s.can_place(kind, c + Vector2i(x, y)) == "":
					return c + Vector2i(x, y)
	return Vector2i(-1, -1)


func _center(s: GameSession) -> Building:
	return s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == "player" and b.kind == "town_center")[0]


func test_it_disappears_and_frees_the_ground_without_refund() -> void:
	var s := _session()
	var house: Building = _building(s, "house")
	var at: Vector2i = house.origin
	var population: int = s.population()["max"]
	assert_true(s.demolish_building(house.id))
	assert_false(s.state.buildings.has(house.id))
	assert_eq(int(s.state.stocks_of("player")["wood"]), 1000, "no devuelve nada")
	assert_eq(s.population()["max"], population - s.data.building_population("house"))
	assert_false(s.state.vision_of("player").seen_buildings.has(house.id))
	assert_eq(s.can_place("house", at), "", "se puede construir otra cosa")
	assert_false(s.demolish_building(house.id), "ya no está")
	s.end_turn()


func test_the_queue_is_refunded() -> void:
	var s := _session()
	_building(s, "house")
	var barracks: Building = _building(s, "barracks")
	var before: Dictionary = s.state.stocks_of("player").duplicate()
	assert_true(s.queue_unit(barracks.id, "clubman"))
	assert_true(s.queue_unit(barracks.id, "clubman"))
	assert_true(s.demolish_building(barracks.id))
	assert_eq(s.state.stocks_of("player"), before)


func test_farmers_get_another_job() -> void:
	var s := _session()
	var farm: Building = _building(s, "farm")
	var u: Unit = WorkSplit.villagers(s.state, "player")[0]
	s.state.vision_of("player").update(s.state, s.data)
	assert_true(s.order_farm([u.id] as Array[int], farm.id)["ok"])
	assert_true(s.demolish_building(farm.id))
	assert_true(u.order == null or u.order.target_building_id != farm.id)
	s.end_turn()


func test_what_cannot_be_demolished() -> void:
	var s := _session()
	var center: Building = _center(s)
	assert_eq(Demolition.can_demolish(s.state, s.data, center), "last_center")
	assert_false(s.demolish_building(center.id))
	var house: Building = _building(s, "house")
	assert_false(s.demolish_building(house.id, "rival"), "solo los propios")
	assert_eq(Demolition.can_demolish(s.state, s.data, house, true), "resolving")
	house.complete = false
	assert_eq(Demolition.can_demolish(s.state, s.data, house), "in_progress")
	house.complete = true
	house.relocate_remaining = 1
	assert_eq(Demolition.can_demolish(s.state, s.data, house), "relocating")
	house.relocate_remaining = 0
	house.hp = 0
	assert_eq(Demolition.can_demolish(s.state, s.data, house), "ruined")


func test_a_second_town_center_unless_the_enemy_is_near() -> void:
	var s := _session()
	var second: Building = _building(s, "town_center")
	assert_eq(Demolition.can_demolish(s.state, s.data, second), "")
	var foe: Unit = s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == "rival" and s.data.is_military(u.kind))[0]
	var home: Vector2i = foe.pos
	foe.pos = second.origin + Vector2i(-2, 0)
	s.state.vision_of("player").update(s.state, s.data)
	assert_eq(Demolition.can_demolish(s.state, s.data, second), "under_siege")
	assert_eq(Demolition.can_demolish(s.state, s.data, _building(s, "house")), "", "lo demás sí se elimina")
	foe.pos = home
	second.inside.append(WorkSplit.villagers(s.state, "player")[0])
	assert_eq(Demolition.can_demolish(s.state, s.data, second), "occupied")
	second.inside.clear()
	assert_true(s.demolish_building(second.id))
	s.end_turn()
	assert_eq(s.state.winner, "")


func test_an_attacked_building_that_disappears() -> void:
	var s := _session()
	var house: Building = _building(s, "house")
	var foe: Unit = s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == "rival" and s.data.is_military(u.kind))[0]
	foe.pos = house.origin + Vector2i(-1, 0)
	s.state.vision_of("rival").update(s.state, s.data)
	assert_true(s.order_attack_building([foe.id] as Array[int], house.id, "rival")["ok"])
	assert_true(s.demolish_building(house.id))
	s.end_turn()
	assert_true(foe.is_idle(), "su orden se acaba")


func test_it_travels_by_network() -> void:
	var s := _session()
	var a: Building = _building(s, "house")
	var start: Dictionary = s.state.to_dict()
	s.state = GameState.from_dict(start, s.data)
	assert_true(s.demolish_building(a.id))
	var other := GameSession.new()
	other.rival_ai_enabled = false
	other.new_game(7, "normal")
	other.state = GameState.from_dict(start, other.data)
	OrderLog._call(other, "demolish_building", [a.id], "player")
	assert_eq(OrderLog.checksum(other.state), OrderLog.checksum(s.state))


func test_the_panel_offers_it_last() -> void:
	var s := _session()
	var none: Array[int] = []
	var orders := func(b: Building) -> Array: return OrderList.for_selection(s.state, s.data, none, b.id, false, "player")
	var house: Building = _building(s, "house")
	assert_eq(orders.call(house).map(func(e: Dictionary) -> String: return e["id"]), ["demolish"])
	assert_true(orders.call(house)[0]["enabled"])
	var last: Dictionary = orders.call(_center(s))[-1]
	assert_eq(last["id"], "demolish")
	assert_false(last["enabled"])
	assert_eq(last["reason"], "Es tu único centro urbano")
	house.owner = "rival"
	assert_eq(orders.call(house), [])
