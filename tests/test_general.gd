extends "res://tests/base_test.gd"
## General y carro de suministros (`docs/diseño/unidades.md`): lo que dan, a quién y cómo los lleva la máquina.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), str(s.data.errors))
	s.state = GameState.new()
	s.state.map = GameMap.create(70, 30)
	s.state.civs = {"player": "inglaterra", "rival": "mongolia"}
	_building(s, "town_center", "player", Vector2i(5, 13))
	_building(s, "town_center", "rival", Vector2i(55, 13))
	return s


func _building(s: GameSession, kind: String, who: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.owner = who
	b.origin = at
	b.size = s.data.building_size(kind)
	b.init_hp(s.data)
	b.hp = b.max_hp
	b.complete = true
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _add(s: GameSession, kind: String, at: Vector2i, who: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = who
	s.state.units[u.id] = u
	return u


func test_general_does_not_run_after_enemies() -> void:
	var s := _session()
	var g := _add(s, "general", Vector2i(30, 15))
	assert_eq(g.stance, Unit.STANCE_DEFENSIVE)
	assert_eq(_add(s, "khan", Vector2i(40, 5)).stance, Unit.STANCE_DEFENSIVE)
	assert_eq(_add(s, "spearman", Vector2i(10, 5)).stance, Unit.STANCE_AGGRESSIVE)
	var prey := _add(s, "scout", Vector2i(33, 15), "rival")
	for i in 5:
		prey.pos = Vector2i(33 + i * 4, 15)
		s.end_turn()
	assert_true(maxi(absi(g.pos.x - 30), absi(g.pos.y - 15)) <= s.data.defensive_leash(), str(g.pos))


func test_general_helps_nearby_troops() -> void:
	var s := _session()
	var near := _add(s, "spearman", Vector2i(30, 14))
	var far := _add(s, "spearman", Vector2i(30, 25))
	var foe := _add(s, "spearman", Vector2i(31, 14), "rival")
	var alone: int = UnitTraits.attack_of(s.state, s.data, near)
	var g := _add(s, "general", Vector2i(34, 14))
	assert_eq(UnitTraits.attack_of(s.state, s.data, near), alone + 1)
	assert_eq(UnitTraits.attack_of(s.state, s.data, far), alone, "lejos, no")
	assert_eq(UnitTraits.attack_of(s.state, s.data, foe), alone, "al enemigo, no")
	assert_eq(UnitTraits.attack_of(s.state, s.data, g), 9, "a sí mismo, no")
	assert_true(String(SelectionSummary.summarize(s.state, s.data, [near.id] as Array[int], -1)["place"]).contains("{general} +1 {attack}"))
	assert_eq(String(SelectionSummary.summarize(s.state, s.data, [g.id] as Array[int], -1)["place"]), "{general} +1 {attack}  {army_form} 1")


## Uno por jugador; los mongoles tienen al kan en su lugar.
func test_who_can_train_them() -> void:
	var s := _session()
	var mine: Array[String] = s.data.producible_kinds("town_center", 2, "inglaterra", [])
	assert_true(mine.has("general") and mine.has("supply_wagon") and not mine.has("khan"), str(mine))
	var mongol: Array[String] = s.data.producible_kinds("town_center", 2, "mongolia", [])
	assert_true(mongol.has("khan") and not mongol.has("general"), str(mongol))
	assert_true(not s.data.producible_kinds("town_center", 1, "inglaterra", []).has("general"), "en la primera edad, no")
	s.state.ages = {"player": 2, "rival": 2}
	s.state.stocks_of("player").merge({"food": 1000, "wood": 1000, "gold": 1000}, true)
	var tc: Building = s.state.buildings.values()[0]
	assert_true(s.queue_unit(tc.id, "general"))
	assert_eq(s.can_queue(tc.id, "general")["reason"], "max_owned")


func test_supply_wagon_stops_attrition() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(46, 7))
	var worn: int = Territory.change(s.state, s.data, u)
	assert_true(worn < 0, "se desgasta")
	var w := _add(s, "supply_wagon", Vector2i(42, 7))
	assert_eq(Territory.change(s.state, s.data, u), 0, "a 4 casillas")
	assert_eq(Territory.change(s.state, s.data, w), 0, "ni el carro")
	assert_true(String(SelectionSummary.summarize(s.state, s.data, [u.id] as Array[int], -1)["place"]).contains("{supply}"))
	w.pos = Vector2i(41, 7)
	assert_eq(Territory.change(s.state, s.data, u), worn, "a 5, no")
	w.pos = Vector2i(42, 7)
	w.owner = "rival"
	assert_eq(Territory.change(s.state, s.data, u), worn, "el del enemigo no sirve")
	s.state.players = ["player", "rival", "p3"] as Array[String]
	w.owner = "p3"
	s.state.teams = {"player": 1, "p3": 1, "rival": 2}
	assert_eq(Territory.change(s.state, s.data, u), 0, "el de un aliado, sí")


## Al avanzar atacando, el carro anda con los demás, a su paso si son un ejército, y no se queda atrás.
func test_wagon_goes_with_the_army() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(20, 14))
	var w := _add(s, "supply_wagon", Vector2i(20, 15))
	var ids: Array[int] = [u.id, w.id]
	s.set_army(ids, 1)
	assert_true(s.order_attack_move(ids, Vector2i(40, 14))["ok"])
	assert_eq([u.order.type, w.order.type, w.order.pace], [Order.TYPE_ATTACK_MOVE, Order.TYPE_MOVE, u.move_per_turn])
	assert_eq(s.order_attack_move([w.id] as Array[int], Vector2i(40, 14))["reason"], "cannot_attack")


## La máquina los entrena cuando tiene ejército, y los lleva con la oleada sin ponerlos los primeros.
func test_ai_uses_them() -> void:
	var s := GameSession.new()
	s.new_game(7)
	s.rival_ai_enabled = false
	s.state.civs["rival"] = "inglaterra"
	s.state.ai["rival"] = "hard"
	s.state.turn = 45
	s.state.ages["rival"] = 2
	var tc: Building = null
	for b: Building in s.state.buildings.values():
		if b.owner == "rival" and b.kind == "town_center":
			tc = b
	for i in 20:
		_add(s, "villager", tc.origin + Vector2i(-2 - i % 4, 4 + i / 4), "rival")
	_building(s, "barracks", "rival", tc.origin + Vector2i(-8, 0))
	for i in 12:
		_building(s, "house", "rival", tc.origin + Vector2i(-12 - 3 * (i % 2), -6 + i / 2 * 3))
	var asked: Dictionary = {}
	var men: Array[Unit] = []
	for turn in 14:
		s.state.stocks_of("rival").merge({"food": 2000, "wood": 2000, "gold": 2000, "stone": 1000}, true)
		s.state.update_visions(s.data)
		RivalAI.play(s)
		for q in tc.queue:
			asked[String(q.get("unit_kind", ""))] = true
		if men.is_empty():
			assert_true(not asked.has("general") and not asked.has("supply_wagon"), "sin tropas, no")
			for i in 4:
				men.append(_add(s, "spearman", tc.origin + Vector2i(-6 + i, -4), "rival"))
		s.end_turn()
	assert_true(asked.has("general") and asked.has("supply_wagon"), str(asked.keys()))


func test_ai_support_follows_the_wave() -> void:
	var s := _session()
	s.state.ai["player"] = "normal"
	s.state.update_visions(s.data)
	var men: Array[int] = []
	for i in 4:
		men.append(_add(s, "spearman", Vector2i(35, 12 + i)).id)
	var g := _add(s, "general", Vector2i(10, 20))
	var ai := RivalAI.new()
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai.who = "player"
	ai._tc = s.state.buildings.values()[0]
	assert_true(not ai._soldiers().has(g), "no cuenta como tropa")
	ai._mem().merge({"wave_active": true, "wave_ids": men}, true)
	RivalAICivs._place_support(ai)
	assert_true(g.order != null and g.order.type == Order.TYPE_MOVE and maxi(absi(g.order.target_pos.x - 35), absi(g.order.target_pos.y - 13)) <= 3,
		str(g.order.target_pos if g.order != null else "sin orden"))
	assert_true(s.state.units[men[0]].order == null, "a las tropas no las toca")
