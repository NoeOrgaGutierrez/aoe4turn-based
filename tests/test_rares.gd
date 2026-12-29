extends "res://tests/base_test.gd"
## Recursos raros: un comerciante instalado da la ventaja y algo de oro mientras siga en su sitio.


## Mapa vacío con el mercado de `player` a la izquierda, su aliado `p3` y su enemigo `rival`.
func _world() -> GameSession:
	var s := GameSession.new()
	s._load_data()
	plain_ground(s.data)
	s.rival_ai_enabled = false
	s.state = GameState.new()
	s.state.set_player_count(3)
	s.state.map = GameMap.create(60, 30)
	s.state.teams = {"player": 1, "rival": 2, "p3": 1}
	for who in s.state.players:
		s.state.stocks_by[who] = {"food": 500, "wood": 500, "gold": 500, "stone": 500}
	_add(s, "market", "player", Vector2i(2, 10))
	return s


func _add(s: GameSession, kind: String, who: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.owner = who
	b.origin = at
	b.size = s.data.building_size(kind)
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _market(s: GameSession) -> Building:
	return Trade.markets(s.state, s.data, "player")[0]


func _trader(s: GameSession) -> Unit:
	var occupied: Dictionary = {}
	return s.state.units[TurnResolver.spawn(s.state, s.data, _market(s), "trader", occupied)["unit_id"]]


func add_unit(s: GameSession, kind: String, who: String, at: Vector2i) -> Unit:
	var u := Unit.new()
	u.id = s.state.new_id()
	u.kind = kind
	u.owner = who
	u.pos = at
	u.max_hp = s.data.max_hp(kind)
	u.hp = u.max_hp
	s.state.units[u.id] = u
	s.state.refresh_units(who, s.data)
	return u


func _rare(s: GameSession, kind: String = "rare_horses", at: Vector2i = Vector2i(20, 10)) -> Building:
	return _add(s, kind, Unit.OWNER_NEUTRAL, at)


func _send(s: GameSession, u: Unit, b: Building) -> void:
	assert_true(s.set_trader_route([u.id] as Array[int], b.id, u.owner))


## Pasa turnos y devuelve sus eventos.
func _pass(s: GameSession, turns: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for _i in turns:
		out.append_array(TurnResolver.resolve(s.state, s.data))
	return out


func _enemy_trader(s: GameSession, b: Building, at: Vector2i) -> Unit:
	var u: Unit = add_unit(s, "trader", "rival", at)
	Trade.start(u)
	u.route = b.id
	return u


func test_settled_trader_gives_the_bonus_and_gold() -> void:
	var s := _world()
	var b := _rare(s)
	var u := _trader(s)
	var cost: int = int(s.state.mods_of("player", s.data).unit_cost("horseman")["food"])
	_send(s, u, b)
	var ev: Array = _pass(s, 6).filter(func(e: Dictionary) -> bool: return e["type"] == "rare")
	assert_eq(ev.size(), 1)
	assert_eq(ev[0]["owner"], "player")
	assert_eq(s.state.rares_held, {b.id: "player"})
	assert_true(b.is_adjacent(u.pos))
	assert_eq(Trade.trip_of(s.state, s.data, u)["doing"], "settled")
	assert_eq(int(s.state.mods_of("player", s.data).unit_cost("horseman")["food"]), int(round(cost * 0.85)))
	var gold: int = s.state.stocks_of("player")["gold"]
	var at: Vector2i = u.pos
	_pass(s, 3)
	assert_eq(s.state.stocks_of("player")["gold"], gold + 9)
	assert_eq(u.pos, at, "no se mueve de allí")


func test_leaving_or_dying_loses_it() -> void:
	var s := _world()
	var b := _rare(s)
	var u := _trader(s)
	_send(s, u, b)
	_pass(s, 6)
	assert_true(s.set_trader_route([u.id] as Array[int], -1))
	_pass(s, 1)
	assert_true(s.state.rares_held.is_empty(), "al llamarlo, se pierde")
	_send(s, u, b)
	_pass(s, 6)
	assert_eq(s.state.rares_held.get(b.id), "player")
	var ev: Array[Dictionary] = []
	add_unit(s, "horseman", "rival", u.pos + Vector2i(0, 1))
	s.order_attack([s.state.units.keys()[-1]] as Array[int], u.id, "rival")
	ev = _pass(s, 6)
	assert_true(u.dead or not s.state.units.has(u.id))
	assert_true(s.state.rares_held.is_empty())
	assert_true(ev.any(func(e: Dictionary) -> bool: return e["type"] == "rare" and e["before"] == "player" and e["owner"] == ""))


func test_first_to_arrive_keeps_it() -> void:
	var s := _world()
	var b := _rare(s)
	var u := _trader(s)
	_send(s, u, b)
	_pass(s, 6)
	_enemy_trader(s, b, b.origin + Vector2i(-1, -1) if u.pos != b.origin + Vector2i(-1, -1) else b.origin + Vector2i(2, 2))
	_pass(s, 2)
	assert_eq(s.state.rares_held[b.id], "player")
	s.set_trader_route([u.id] as Array[int], -1)
	_pass(s, 1)
	assert_eq(s.state.rares_held[b.id], "rival", "el que esperaba se lo queda")


func test_same_kind_does_not_stack() -> void:
	var s := _world()
	for at in [Vector2i(15, 6), Vector2i(15, 18)]:
		_send(s, _trader(s), _rare(s, "rare_horses", at))
	var base: int = int(s.state.mods_of("player", s.data).unit_cost("horseman")["food"])
	_pass(s, 6)
	assert_eq(s.state.rares_held.size(), 2)
	assert_eq(Rares.held_kinds(s.state, "player"), ["rare_horses"] as Array[String])
	assert_eq(int(s.state.mods_of("player", s.data).unit_cost("horseman")["food"]), int(round(base * 0.85)))


func test_gold_goes_home_before_settling() -> void:
	var s := _world()
	_add(s, "trading_post", Unit.OWNER_NEUTRAL, Vector2i(35, 10))
	var b := _rare(s, "rare_silk", Vector2i(20, 18))
	var u := _trader(s)
	while u.carry_amount == 0:
		_pass(s, 1)
	var gold: int = s.state.stocks_of("player")["gold"]
	var load: int = u.carry_amount
	_send(s, u, b)
	while s.state.rares_held.is_empty():
		_pass(s, 1)
	assert_eq(s.state.stocks_of("player")["gold"], gold + load + 8)


func test_pause_and_routes_leave_them_there() -> void:
	var s := _world()
	var post: Building = _add(s, "trading_post", Unit.OWNER_NEUTRAL, Vector2i(35, 10))
	var b := _rare(s)
	assert_true(not s.set_trade_route(_market(s).id, b.id), "no es una ruta de todo el mercado")
	assert_eq(Trade.route_of(s.state, s.data, _market(s)).id, post.id)
	_send(s, _trader(s), b)
	_pass(s, 6)
	s.set_trade_paused(_market(s).id, 1)
	_pass(s, 3)
	assert_eq(s.state.rares_held.get(b.id), "player")


func test_saved_and_copied() -> void:
	var s := _world()
	var b := _rare(s)
	s.state.rares_held[b.id] = "p3"
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())))
	assert_eq(back.rares_held, {b.id: "p3"})


func test_every_map_has_rares_on_both_sides() -> void:
	var s := GameSession.new()
	for type in ["", "rios", "montanas"]:
		for seed_value in [1, 7, 42]:
			for count in [2, 4]:
				var list: Array = []
				for i in count:
					list.append({"ai": "normal"})
				s.new_match(seed_value, list, type, 56)
				var found: Dictionary = {}
				for b: Building in s.state.buildings.values():
					if Rares.is_rare(s.data, b):
						found[b.origin] = b.kind
				assert_eq(found.size(), count * 2, "%s, semilla %d" % [type, seed_value])


func test_market_window_lists_them_apart() -> void:
	var s := _world()
	var m := _market(s)
	var post: Building = _add(s, "trading_post", Unit.OWNER_NEUTRAL, Vector2i(35, 10))
	var b := _rare(s)
	assert_eq(MarketPanel.rare_rows(s.state, s.data, m).size(), 1)
	assert_eq(SelectionController.settle(s, m.id, b.id), "No queda ningún comerciante libre en este mercado: entrena otro.")
	var u := _trader(s)
	var other := _trader(s)
	SelectionController.settle(s, m.id, b.id)
	var sent: Unit = u if u.route == b.id else other
	assert_eq(sent.route, b.id)
	assert_eq(MarketPanel.rare_rows(s.state, s.data, m)[0]["mine"], sent.id)
	assert_eq(MarketPanel.destination_rows(s.state, s.data, m).map(func(r: Dictionary) -> int: return r["id"]), [post.id])
	assert_eq(int(MarketPanel.destination_rows(s.state, s.data, m)[0]["count"]), 1, "el instalado no cuenta en la ruta")
	assert_true(not MarketPanel.spread(s.state, s.data, m).get(post.id, []).has(sent.id), "ni se reparte")


func test_market_panel_counts_the_settled_apart() -> void:
	var s := _world()
	var m := _market(s)
	var b := _rare(s)
	var none: String = "sin destino: descubre un puesto comercial"
	assert_eq(SelectionSummary._market_text(s.state, m, s.data), "{trader} 0 · " + none)
	_send(s, _trader(s), b)
	assert_eq(SelectionSummary._market_text(s.state, m, s.data), "{trader} 1 · 1 en recursos raros", "el instalado tiene destino")
	_trader(s)
	assert_eq(SelectionSummary._market_text(s.state, m, s.data), "{trader} 2 · 1 en recursos raros · " + none, "al otro sí le falta")
