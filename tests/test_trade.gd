extends "res://tests/base_test.gd"
## Mercado: los comerciantes traen oro de su ruta y llevan recursos a los aliados, que los reciben cuando llegan.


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


## Pasa turnos hasta que sale un evento de tipo `type` (o `limit`) y lo devuelve con su `turn`.
func _until(s: GameSession, type: String, limit: int = 30) -> Dictionary:
	for i in limit:
		for ev in TurnResolver.resolve(s.state, s.data):
			if ev["type"] == type:
				ev["turn"] = i + 1
				return ev
	return {}


func test_trader_brings_gold_and_goes_again() -> void:
	var s := _world()
	var post: Building = _add(s, "trading_post", Unit.OWNER_NEUTRAL, Vector2i(35, 10))
	var gold: int = Trade.gold_for(s.data, _market(s), post)
	var u := _trader(s)
	var ev: Dictionary = _until(s, "income")
	assert_eq(ev.get("amount"), gold)
	assert_eq(s.state.stocks_of("player")["gold"], 500 + gold)
	assert_true(int(ev["turn"]) >= 2 * Trade.trip_turns(s.data, _market(s), post) - 1, "no es instantáneo")
	assert_true(not u.is_idle(), "sigue comerciando sin más órdenes")
	assert_eq(_until(s, "income").get("amount"), gold)


func test_longer_routes_pay_more_per_step() -> void:
	var s := _world()
	var near: Building = _add(s, "trading_post", Unit.OWNER_NEUTRAL, Vector2i(15, 10))
	var far: Building = _add(s, "trading_post", Unit.OWNER_NEUTRAL, Vector2i(45, 10))
	var m := _market(s)
	assert_true(Trade.gold_for(s.data, m, far) * Building.gap(m, near) > Trade.gold_for(s.data, m, near) * Building.gap(m, far))
	assert_eq(Trade.route_of(s.state, s.data, m).id, near.id, "sin elegir, la más cercana")
	assert_true(s.set_trade_route(m.id, far.id))
	assert_eq(Trade.route_of(s.state, s.data, m).id, far.id)
	assert_true(not s.set_trade_route(m.id, m.id), "no con uno mismo")


func test_shipment_arrives_with_the_trader() -> void:
	var s := _world()
	_add(s, "market", "p3", Vector2i(40, 10))
	var m := _market(s)
	_trader(s)
	assert_eq(s.send_resources(m.id, "p3", "wood", 250), "")
	assert_eq(s.state.stocks_of("player")["wood"], 250, "sale de las reservas al mandarlo")
	assert_eq(s.state.stocks_of("p3")["wood"], 500, "no llega al momento")
	var first: Dictionary = _until(s, "shipment")
	assert_eq([first.get("to"), first.get("amount")], ["p3", 200], "200 por viaje")
	assert_true(int(first["turn"]) >= 5)
	assert_eq(s.state.stocks_of("p3")["wood"], 700)
	var second: Dictionary = _until(s, "shipment")
	assert_eq(second.get("amount"), 50)
	assert_eq(s.state.stocks_of("p3")["wood"], 750)
	assert_true(s.state.stocks_of("player")["gold"] > 500, "y vuelve con el oro de la ruta")


func test_ally_without_market_gets_it_at_the_town_center() -> void:
	var s := _world()
	_add(s, "town_center", "p3", Vector2i(30, 10))
	_trader(s)
	assert_eq(s.send_resources(_market(s).id, "p3", "food", 100), "")
	assert_eq(_until(s, "shipment").get("amount"), 100)
	_until(s, "income", 12)
	assert_eq(s.state.stocks_of("player")["gold"], 500, "sin mercado allí no hay oro")


func test_what_cannot_be_sent() -> void:
	var s := _world()
	var m := _market(s)
	assert_eq(s.send_resources(m.id, "p3", "wood", 100), "no_delivery")
	_add(s, "town_center", "p3", Vector2i(30, 10))
	assert_eq(s.send_resources(m.id, "rival", "wood", 100), "not_ally")
	assert_eq(s.send_resources(m.id, "p3", "wood", 501), "no_resources")
	assert_eq(s.send_resources(m.id, "p3", "wood", -100), "nothing")
	assert_eq(s.send_resources(m.id, "p3", "wood", 100, "p3"), "no_market")


func test_waiting_shipment_comes_back() -> void:
	var s := _world()
	_add(s, "town_center", "p3", Vector2i(30, 10))
	var m := _market(s)
	s.send_resources(m.id, "p3", "wood", 100)
	s.send_resources(m.id, "p3", "stone", 200)
	assert_true(s.cancel_shipment(m.id, "p3", "wood"))
	assert_eq(s.state.stocks_of("player")["wood"], 500)
	m.hp = 0
	TurnResolver._ruin(s.state, m)
	assert_eq(s.state.stocks_of("player")["stone"], 500, "si cae el mercado, vuelve lo que esperaba")
	assert_true(s.state.shipments.is_empty())


func test_cargo_is_lost_with_the_trader() -> void:
	var s := _world()
	_add(s, "market", "p3", Vector2i(40, 10))
	var u := _trader(s)
	s.send_resources(_market(s).id, "p3", "wood", 100)
	TurnResolver.resolve(s.state, s.data)
	assert_eq([u.cargo_to, u.carry_amount], ["p3", 100])
	u.hp = 0
	TurnResolver._bury(s.state, u)
	assert_true(_until(s, "shipment", 10).is_empty())
	assert_eq(s.state.stocks_of("player")["wood"], 400)


func test_cargo_returns_if_the_ally_falls() -> void:
	var s := _world()
	_add(s, "market", "p3", Vector2i(40, 10))
	_trader(s)
	s.send_resources(_market(s).id, "p3", "wood", 100)
	TurnResolver.resolve(s.state, s.data)
	s.state.eliminated.append("p3")
	assert_eq(_until(s, "income").get("resource_type"), "wood")
	assert_eq(s.state.stocks_of("player")["wood"], 500)


func test_posts_must_be_discovered_and_cannot_be_attacked() -> void:
	var s := _world()
	var post: Building = _add(s, "trading_post", Unit.OWNER_NEUTRAL, Vector2i(45, 10))
	s.state.visions["player"] = Vision.create(60, 30, "player")
	s.state.update_visions(s.data)
	assert_eq(Trade.route_of(s.state, s.data, _market(s)), null)
	s.state.vision_of("player").discover([Vector2i(44, 10)] as Array[Vector2i], s.state, 3)
	assert_eq(Trade.route_of(s.state, s.data, _market(s)).id, post.id)
	assert_eq(s.order_attack_building([] as Array[int], post.id)["reason"], "not_enemy")


func test_market_grows_the_frontier_and_traders_cross_any() -> void:
	var s := _world()
	_add(s, "town_center", "rival", Vector2i(24, 10))
	var post: Building = _add(s, "trading_post", Unit.OWNER_NEUTRAL, Vector2i(50, 10))
	var borders: Frontier = Frontier.of(s.state, s.data, "player")
	assert_eq(borders.owner_at(_market(s).origin + Vector2i(0, -s.data.frontier_radius("market", 1))), "player", "el mercado da frontera")
	assert_eq(borders.owner_at(post.origin), "", "el puesto comercial no es de nadie")
	assert_eq(borders.owner_at(Vector2i(20, 10)), "rival", "la ruta pasa por tierra enemiga")
	_trader(s)
	assert_eq(_until(s, "income").get("amount"), Trade.gold_for(s.data, _market(s), post), "y el oro llega igual")


func test_save_keeps_routes_and_shipments() -> void:
	var s := _world()
	_add(s, "market", "p3", Vector2i(40, 10))
	var m := _market(s)
	_trader(s)
	s.send_resources(m.id, "p3", "wood", 250)
	TurnResolver.resolve(s.state, s.data)
	for who in s.state.players:
		s.state.visions[who] = Vision.create(60, 30, who)
	s.state.update_visions(s.data)
	var copy := GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	assert_eq(OrderLog.checksum(copy), OrderLog.checksum(s.state))
	for i in 12:
		TurnResolver.resolve(copy, s.data)
		TurnResolver.resolve(s.state, s.data)
	assert_eq(copy.stocks_by, s.state.stocks_by)


func test_orders_travel_by_network() -> void:
	var s := _world()
	_add(s, "market", "p3", Vector2i(40, 10))
	var m := _market(s)
	var log := OrderLog.new()
	log.add("send_resources", [m.id, "p3", "gold", 100])
	OrderLog.from_variant(log.to_text()).apply(s, "player")
	assert_eq(s.state.shipments, [{"market": m.id, "to": "p3", "type": "gold", "amount": 100}] as Array[Dictionary])


func test_every_map_has_posts_you_can_reach() -> void:
	var s := GameSession.new()
	for type in ["", "rios", "montanas"]:
		for seed_value in [1, 7, 42]:
			for count in [2, 4]:
				var list: Array = []
				for i in count:
					list.append({"ai": "normal"})
				s.new_match(seed_value, list, type, 56)
				var posts: int = 0
				for b: Building in s.state.buildings.values():
					if b.kind == "trading_post":
						posts += 1
						assert_eq(b.owner, Unit.OWNER_NEUTRAL)
				assert_eq(posts, count, "%s, semilla %d" % [type, seed_value])


func test_market_buttons_and_texts() -> void:
	var s := _world()
	var near: Building = _add(s, "market", "p3", Vector2i(30, 10))
	var far: Building = _add(s, "trading_post", Unit.OWNER_NEUTRAL, Vector2i(45, 10))
	var m := _market(s)
	s.state.ages["player"] = 2
	var buttons: Callable = func() -> Dictionary:
		var out: Dictionary = {}
		for e in OrderList.for_selection(s.state, s.data, [] as Array[int], m.id, false):
			out[e["id"]] = e
		return out
	var list: Dictionary = buttons.call()
	assert_true(list.has("train:trader") and list.has("send") and not list.has("rally"), str(list.keys()))
	assert_true(list["route:%d" % near.id]["active"], "sin elegir, el más cercano")
	assert_true(s.set_trade_route(m.id, far.id))
	list = buttons.call()
	assert_true(list["route:%d" % far.id]["active"] and not list["route:%d" % near.id]["active"])
	var u: Unit = _trader(s)
	assert_true(SelectionSummary.summarize(s.state, s.data, [] as Array[int], m.id)["detail"].begins_with("{trader} 1 · {trade} +"))
	s.send_resources(m.id, "p3", "wood", 100)
	TurnResolver.resolve(s.state, s.data)
	assert_true("{wood} 100 → " in SelectionSummary.summarize(s.state, s.data, [u.id] as Array[int], -1)["detail"] \
		or u.cargo_to == "", "dice lo que lleva")
	assert_true(SelectionSummary.summarize(s.state, s.data, [] as Array[int], far.id)["detail"].begins_with("Neutral"))
	for e in OrderList.for_selection(s.state, s.data, [u.id] as Array[int], -1, false):
		if e["id"] == "trade":
			assert_true(e["active"], "ya está comerciando")


func test_send_window() -> void:
	var s := _world()
	_add(s, "market", "p3", Vector2i(30, 10))
	var m := _market(s)
	var had: int = s.state.stocks_of("player")["wood"]
	var p := TradePanel.new(s, m.id, func(_k: String) -> Texture2D: return null)
	p._change("wood", 50)
	p._change("wood", 50)
	p._change("wood", -50)
	p._send()
	assert_eq(s.state.shipments, [{"market": m.id, "to": "p3", "type": "wood", "amount": 50}] as Array[Dictionary])
	assert_eq(s.state.stocks_of("player")["wood"], had - 50)
	p._cancel("p3", "wood")
	assert_eq(s.state.stocks_of("player")["wood"], had)
	p._change("wood", 50)
	p._send()
	_trader(s)
	TurnResolver.resolve(s.state, s.data)
	var labels := func() -> Array: return p._body.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true("Esperando a un comerciante" in labels.call())
	s.turn_resolved.emit([] as Array[Dictionary])
	assert_true(not "Esperando a un comerciante" in labels.call(), "al pasar el turno la ventana se pone al día")
	p.free()
