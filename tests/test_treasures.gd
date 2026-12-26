extends "res://tests/base_test.gd"
## Tesoros del mapa y botín de los campamentos (`Treasures`).


func _session() -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.new_game(7, "normal")
	return s


func _unit(s: GameSession, owner: String, kind: String) -> Unit:
	return s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == owner and u.kind == kind)[0]


func test_both_players_get_the_same_and_camps_hold_loot() -> void:
	var s := _session()
	var rules: Dictionary = s.data.treasure_rules()
	var loose: Array = s.state.treasures.filter(func(t: Dictionary) -> bool: return not s.state.relics.has(t["pos"]))
	assert_eq(loose.size(), int(rules["pairs"]) * 2, "todos los pares caben")
	for t: Dictionary in loose:
		var m: Vector2i = MapGenerator.mirror(t["pos"], s.data.map_size())
		assert_true(loose.any(func(o: Dictionary) -> bool:
			return o["pos"] == m and o["type"] == t["type"] and o["amount"] == t["amount"]), "tiene su espejo")
	assert_eq(s.state.treasures.size() - loose.size(), s.state.relics.size(), "uno por campamento")
	var copy: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	assert_eq(copy.treasures, s.state.treasures, "se guardan")


func test_whoever_ends_the_turn_there_takes_it_unless_guarded() -> void:
	var s := _session()
	var mine: Unit = _unit(s, "player", "scout")
	var theirs: Unit = _unit(s, "rival", "scout")
	var a: Vector2i = mine.pos + Vector2i(1, 0)
	s.state.treasures.assign([{"pos": a, "type": "gold", "amount": 50}])
	var gold: int = s.state.stocks["gold"]
	var guard: Unit = s.state.units.values().filter(func(u: Unit) -> bool: return u.home != Unit.NO_HOME)[0]
	var home: Vector2i = guard.home
	guard.home = a
	Treasures.collect(s.state)
	assert_eq(s.state.stocks["gold"], gold, "lo guarda un saqueador")
	guard.home = home
	Treasures.collect(s.state)
	assert_eq(s.state.stocks["gold"], gold + 50, "")
	assert_true(s.state.treasures.is_empty(), "solo se recoge una vez")
	s.state.treasures.assign([{"pos": a, "type": "gold", "amount": 50}])
	theirs.pos = a
	Treasures.collect(s.state)
	assert_eq(s.state.stocks["gold"], gold + 75, "llegan los dos: a medias")


func test_walking_past_it_takes_it_and_the_turn_pays() -> void:
	var s := _session()
	var scout: Unit = _unit(s, "player", "scout")
	var start: Vector2i = scout.pos
	var cell: Vector2i = Pathfinder.nearest_free(s.state.map, start + Vector2i(4, 0))
	s.state.treasures.assign([{"pos": cell, "type": "gold", "amount": 50}])
	var gold: int = s.state.stocks["gold"]
	for target in [cell, start]:
		s.order_move([scout.id] as Array[int], target)
		s.walk_now([scout.id] as Array[int])
	assert_true(Treasures._dist(scout.pos, cell) > 1, "ya se ha ido de allí")
	assert_eq(s.state.stocks["gold"], gold, "se cobra al acabar el turno")
	s.state = GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	s.end_turn()
	assert_eq(s.state.stocks["gold"], gold + 50, "")
	assert_true(s.state.treasures.is_empty(), "")


func test_an_exploring_scout_goes_for_a_known_treasure() -> void:
	var s := _session()
	var scout: Unit = _unit(s, "player", "scout")
	var tc: Building = ScoutExplorer.town_center(s.state, "player")
	var cell: Vector2i = Pathfinder.nearest_free(s.state.map, tc.origin + Vector2i(1, 7))
	s.state.treasures.assign([{"pos": cell, "type": "food", "amount": 75}])
	s.order_explore([scout.id] as Array[int])
	for _i in 4:
		s.end_turn()
	assert_true(s.state.treasures.is_empty(), "lo ha recogido")
