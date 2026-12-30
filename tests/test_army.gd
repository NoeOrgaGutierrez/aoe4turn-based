extends "res://tests/base_test.gd"
## Ejércitos (`GameSession.set_army`): tropas que se seleccionan juntas y avanzan al paso de la más lenta.


func _game() -> GameSession:
	var s := GameSession.new()
	listen(s)
	s.new_game(7)
	s.rival_ai_enabled = false
	return s


func _troop(s: GameSession, kind: String, shift: int) -> Unit:
	var tc: Building = ScoutExplorer.town_center(s.state, "player")
	var u := Unit.create(s.state.new_id(), kind, Pathfinder.nearest_free(s.state.map, tc.origin + Vector2i(shift, 5)), s.data)
	s.state.units[u.id] = u
	return u


func test_an_army_moves_at_the_pace_of_its_slowest_and_arrives_together() -> void:
	var s := _game()
	var spear := _troop(s, "spearman", 0)
	var horse := _troop(s, "horseman", 1)
	var ids: Array[int] = [spear.id, horse.id]
	assert_true(s.set_army(ids, 1))
	later(s, func() -> void: s.order_move(ids, spear.pos + Vector2i(0, 12)))
	assert_eq(horse.pace(), spear.move_per_turn, "el jinete espera al lancero")
	var copy: Unit = Unit.from_dict(JSON.parse_string(JSON.stringify(horse.to_dict())))
	assert_eq([copy.army, copy.pace()], [horse.army, spear.move_per_turn], "se guarda")
	later(s, func() -> void: s.order_move([horse.id] as Array[int], spear.pos + Vector2i(0, 12)))
	assert_eq(horse.pace(), horse.move_per_turn, "él solo va a lo suyo")
	assert_true(s.set_army(ids, 0))
	later(s, func() -> void: s.order_move(ids, spear.pos + Vector2i(0, 12)))
	assert_eq(horse.pace(), horse.move_per_turn, "sin ejército, también")


func test_a_click_selects_the_army_and_it_asks_for_orders_as_one() -> void:
	var s := _game()
	var a := _troop(s, "spearman", 0)
	var b := _troop(s, "archer", 1)
	var far := _troop(s, "archer", 12)
	var villager: Unit = s.state.units.values().filter(func(u: Unit) -> bool: return u.kind == "villager" and u.owner == "player")[0]
	assert_true(not s.set_army([a.id, villager.id] as Array[int], 1), "con una sola tropa no hay ejército")
	assert_true(s.set_army([a.id, far.id, villager.id] as Array[int], 1))
	assert_eq(villager.army, 0, "los aldeanos no entran")
	assert_eq(SelectionRules.with_army(s.state, a.id, "player"), [a.id, far.id] as Array[int])
	assert_eq(SelectionRules.with_army(s.state, b.id, "player"), [b.id] as Array[int])
	assert_true(PendingOrders.groups(s.state, s.data, "player").has([a.id, far.id]), "aunque estén lejos")
	var ids: Array = OrderList.for_selection(s.state, s.data, [a.id, far.id] as Array[int], -1, false).map(func(e: Dictionary) -> String: return e["id"])
	assert_true(ids.has("army:split") and not ids.has("army:form"))
	ids = OrderList.for_selection(s.state, s.data, [a.id, b.id] as Array[int], -1, false).map(func(e: Dictionary) -> String: return e["id"])
	assert_true(ids.has("army:form") and not ids.has("army:split"), "para sumar tropas se vuelve a formar")
