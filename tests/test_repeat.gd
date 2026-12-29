extends "res://tests/base_test.gd"
## «Repetir» en un edificio y tropas nuevas que se unen a un ejército.


func _game() -> GameSession:
	var s := GameSession.new()
	s.new_game(7)
	s.rival_ai_enabled = false
	return s


func _barracks(s: GameSession) -> Building:
	var tc: Building = ScoutExplorer.town_center(s.state, "player")
	var b: Building = Building.from_dict(tc.to_dict())
	b.id = s.state.new_id()
	b.kind = "barracks"
	b.queue.clear()
	s.state.buildings[b.id] = b
	s.state.ages["player"] = 2
	s.state.techs["player"] = ["evolve_spearman"]
	return b


func _troops(s: GameSession, kind: String) -> Array:
	return s.state.units.values().filter(func(u: Unit) -> bool: return u.kind == kind and u.owner == "player")


func test_repeat_pays_again_waits_for_resources_and_stops() -> void:
	var s := _game()
	var b := _barracks(s)
	for u: Unit in _troops(s, "villager") + _troops(s, "clubman"): # sitio en la población
		s.state.units.erase(u.id)
	var stocks: Dictionary = s.state.stocks_of("player")
	var cost: Dictionary = Building.queue_cost(s.state, s.data, b, "spearman")
	stocks["food"] = 2 * int(cost["food"])
	stocks["wood"] = 1000
	assert_true(s.toggle_repeat(b.id))
	assert_true(s.queue_unit(b.id, "spearman"))
	var turns: int = int(b.queue[0]["remaining"])
	for i in turns:
		TurnResolver._produce(s.state, s.data, {})
	assert_eq(_troops(s, "spearman").size(), 1)
	assert_eq([b.queue.size(), int(b.queue[0]["remaining"]), stocks["food"]], [1, turns, 0], "se encarga otra y se paga")
	for i in turns:
		TurnResolver._produce(s.state, s.data, {})
	assert_eq([_troops(s, "spearman").size(), b.queue.size(), b.waiting], [2, 0, ["spearman"] as Array[String]], "sin comida, espera")
	var copy: Building = Building.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq([copy.repeat, copy.waiting], [true, b.waiting], "se guarda")
	stocks["food"] = int(cost["food"])
	TurnResolver._produce(s.state, s.data, {})
	assert_eq([b.queue.size(), b.waiting.size()], [1, 0], "sigue al haber comida")
	assert_true(s.cancel_queued(b.id, 0))
	TurnResolver._produce(s.state, s.data, {})
	assert_true(b.queue.is_empty(), "al cancelar no vuelve")


func test_new_troops_join_the_army_where_it_is_now() -> void:
	var s := _game()
	var b := _barracks(s)
	var tc: Building = ScoutExplorer.town_center(s.state, "player")
	var ids: Array[int] = []
	for i in 2:
		var u := Unit.create(s.state.new_id(), "spearman", Pathfinder.nearest_free(s.state.map, tc.origin + Vector2i(i, 6)), s.data)
		s.state.units[u.id] = u
		ids.append(u.id)
	assert_true(not s.set_rally_army(b.id, ids[0]), "sin ejército no vale")
	assert_true(s.set_army(ids, 1) and s.set_rally_army(b.id, ids[0]))
	assert_true(s.set_army(ids, 1), "volver a formarlo no rompe el destino")
	var lead: Unit = s.state.units[ids[0]]
	lead.pos = Pathfinder.nearest_free(s.state.map, tc.origin + Vector2i(8, 8))
	assert_eq(Building.rally_cell(s.state, b), lead.pos)
	var troop: Unit = s.state.units[int(TurnResolver.spawn(s.state, s.data, b, "archer", {})["unit_id"])]
	assert_eq(troop.army, lead.army)
	assert_eq(troop.order.type, Order.TYPE_MOVE)
	var villager: Unit = s.state.units[int(TurnResolver.spawn(s.state, s.data, b, "villager", {})["unit_id"])]
	assert_eq([villager.army, villager.order], [0, null], "los aldeanos no van")
	s.set_army([ids[0], ids[1], troop.id] as Array[int], 0)
	assert_eq(int(s.state.units[int(TurnResolver.spawn(s.state, s.data, b, "archer", {})["unit_id"])].army), 0, "ya no hay ejército")
