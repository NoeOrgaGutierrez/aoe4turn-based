extends "res://tests/base_test.gd"
## Ver el resultado antes de atacar (`CombatForecast`): lo que dice coincide con lo que pasa al resolver los turnos.


func _game() -> GameSession:
	var s := GameSession.new()
	listen(s)
	s.new_game(7)
	s.data.buildings["town_center"].erase("defense") # las peleas son junto a la base: sin sus flechas
	s.rival_ai_enabled = false
	for id in s.state.units.keys():
		s.state.units.erase(id)
	return s


func _troop(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	s.state.update_visions(s.data)
	return u


## Casilla con 6 de campo libre alrededor, cerca de la base.
func _field(s: GameSession) -> Vector2i:
	var tc: Building = ScoutExplorer.town_center(s.state, "player")
	for r in range(4, 40):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var c: Vector2i = tc.origin + Vector2i(x, y)
				var free: bool = true
				for dy in range(-6, 7):
					for dx in range(-6, 7):
						free = free and s.state.map.in_bounds(c + Vector2i(dx, dy)) and s.state.map.is_walkable(c + Vector2i(dx, dy))
				if free:
					return c
	return Vector2i(-1, -1)


func test_the_forecast_matches_the_fight() -> void:
	for case: Array in [["spearman", "clubman", 1], ["archer", "clubman", 4], ["horseman", "spearman", 6], ["spearman", "horseman", 1],
			["knight", "archer", 1]]:
		var s := _game()
		var at: Vector2i = _field(s)
		var foe := _troop(s, case[1], at, "rival")
		var mine := _troop(s, case[0], at + Vector2i(int(case[2]), 0))
		s.state.ai["rival"] = "easy"
		reckless_ai(s.data) # ataca siempre, como supone el pronóstico
		var ids: Array[int] = [mine.id]
		var f: Dictionary = CombatForecast.fight(s.state, s.data, ids, foe.id, -1, "player")
		var turns: int = 0
		while turns < 30 and s.state.units.has(foe.id) and s.state.units.has(mine.id) and not foe.dead and not mine.dead:
			if mine.order == null or not mine.order.is_active():
				s.order_attack(ids, foe.id)
			tick(s)
			turns += 1
		var name: String = "%s contra %s" % [case[0], case[1]]
		assert_eq(int(f["turns"]) if foe.dead else int(f["lost_turn"]), turns, name)
		assert_eq(int(f["losses"]), mine.men() - (0 if mine.dead else mine.figures()), name + ": bajas de la escuadra")
		assert_true(mine.hp < mine.max_hp or int(f["received"]) == 0, name)


func test_reach_marks_danger_and_targets_without_leaking_the_fog() -> void:
	var s := _game()
	var at: Vector2i = _field(s)
	var mine := _troop(s, "spearman", at)
	var ids: Array[int] = [mine.id]
	assert_true((CombatForecast.reach(s.state, s.data, ids, "player")["danger"] as Array).is_empty(), "sin enemigos no hay peligro")
	var foe := _troop(s, "spearman", at + Vector2i(5, 0), "rival")
	var r: Dictionary = CombatForecast.reach(s.state, s.data, ids, "player")
	assert_true(r["targets"].has(foe.id), "4 pasos y golpe: lo tiene a tiro")
	assert_true(r["danger"].has(at) and r["safe"].has(at + Vector2i(-4, 0)), "llega a 5 casillas, no a 9")
	assert_true(not r["danger"].has(at + Vector2i(5, 0)) and not r["safe"].has(at + Vector2i(5, 0)), "no llega hasta él")
	foe.pos = at + Vector2i(6, 0)
	s.state.vision.visible.fill(0)
	r = CombatForecast.reach(s.state, s.data, ids, "player")
	assert_true(r["targets"].is_empty() and (r["danger"] as Array).is_empty(), "lo que no se ve no se cuenta")
