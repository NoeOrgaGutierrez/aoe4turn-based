extends "res://tests/base_test.gd"
## Las unidades andan al recibir la orden (`GameSession.walk_now`) y el otro jugador lo ve al resolver el turno.


func _session() -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.data = GameData.new()
	s.data.load_all()
	s.state = GameState.new()
	s.state.map = GameMap.new()
	s.state.map.width = 40
	s.state.map.height = 40
	s.state.map.terrain.resize(1600)
	s.state.rebuild_occupancy()
	s.state.vision = Vision.create(40, 40)
	s.state.rival_vision = Vision.create(40, 40, Unit.OWNER_RIVAL)
	return s


func _unit(s: GameSession, kind: String, owner: String, at: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func test_walks_at_once_and_spends_its_movement() -> void:
	var s := _session()
	var u := _unit(s, "spearman", "player", Vector2i(5, 20))
	s.state.update_visions(s.data)
	var ids: Array[int] = [u.id]
	s.order_move(ids, Vector2i(8, 20))
	s.walk_now(ids)
	assert_eq(u.pos, Vector2i(8, 20), "anda al dar la orden")
	assert_true(s.state.vision.is_visible(Vector2i(8 + s.data.vision_radius("spearman"), 20)), "y descubre el mapa")
	assert_eq(u.pos_for_others(), Vector2i(5, 20), "los demás la ven donde empezó")
	s.order_move(ids, Vector2i(30, 20))
	s.walk_now(ids)
	assert_eq(u.pos, Vector2i(9, 20), "le quedaba una casilla de cuatro")
	s.end_turn()
	assert_eq(u.pos, Vector2i(9, 20), "al resolver no vuelve a andar")
	s.end_turn()
	assert_eq(u.pos, Vector2i(13, 20), "la orden sigue el turno siguiente")


## Al atacar se anda ya, pero el golpe sale al resolver, a la vez que los de todos; hasta entonces solo hay previsión.
func test_attack_walks_now_and_strikes_at_the_end() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(13, 10))
	s.state.update_visions(s.data)
	var late := GameSession.new() # la misma pelea, sin andar al dar la orden
	late.rival_ai_enabled = false
	late.data = s.data
	late.state = GameState.from_dict(s.state.to_dict(), s.data)
	late.order_attack([a.id] as Array[int], b.id)
	late.end_turn()
	var ids: Array[int] = [a.id]
	s.order_attack(ids, b.id)
	s.walk_now(ids)
	assert_eq(a.pos.x, 12, "llega a su lado")
	assert_true(b.hp == b.max_hp and a.hp == a.max_hp, "aún no hay golpes")
	var plan: int = CombatForecast.planned(s.state, s.data, "player")["units"][b.id]
	s.state = GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	s.end_turn()
	assert_eq(s.state.units[b.id].hp, b.max_hp - plan, "hace el daño previsto")
	assert_true(s.state.units[a.id].hp < a.max_hp, "y le contestan")
	for id in [a.id, b.id]:
		assert_eq(s.state.units[id].hp, late.state.units[id].hp, "da igual andar antes que después")


## Dos que se atacan el mismo turno pegan a la vez y los dos navegadores acaban igual.
func test_both_players_strike_the_same_turn() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(12, 10))
	a.hp = 5
	b.hp = 5
	s.state.update_visions(s.data)
	var start: Dictionary = s.state.to_dict()
	var logs: Dictionary = {}
	for who: String in ["player", "rival"]:
		var g := GameSession.new()
		g.data = s.data
		g.rival_ai_enabled = false
		g.me = who
		g.log_owner = who
		g.load_game(GameState.from_dict(start, s.data))
		var mine: Array[int] = [a.id if who == "player" else b.id]
		g.order_attack(mine, b.id if who == "player" else a.id)
		g.walk_now(mine)
		logs[who] = [g, g.order_log.entries.duplicate(true)]
	var sums: Array = []
	for who: String in logs:
		logs[who][0].resolve_with_orders(logs["player"][1], logs["rival"][1])
		sums.append(logs[who][0].checksum())
		assert_true(logs[who][0].state.units[a.id].dead and logs[who][0].state.units[b.id].dead, "caen los dos")
	assert_eq(sums[0], sums[1])


func test_worker_waits_next_to_its_resource() -> void:
	var s := _session()
	var u := _unit(s, "villager", "player", Vector2i(10, 10))
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "wood"
	r.pos = Vector2i(13, 10)
	r.remaining = 100
	s.state.resources[r.id] = r
	s.state.rebuild_occupancy()
	s.state.update_visions(s.data)
	var ids: Array[int] = [u.id]
	s.order_gather(ids, r.id)
	s.walk_now(ids)
	assert_eq(u.pos.x, 12, "se para junto al árbol")
	s.end_turn()
	assert_eq(u.carry_amount, 5, "recoge al resolver, como siempre")


## Lo andado al dar la orden se cruza al resolver: dos que se buscan se encuentran a medio camino y luchan.
func test_two_armies_that_seek_each_other_meet_halfway() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(14, 10))
	s.state.update_visions(s.data)
	s.order_attack([a.id] as Array[int], b.id)
	s.walk_now([a.id] as Array[int])
	s.order_attack([b.id] as Array[int], a.id, "rival")
	s.walk_now([b.id] as Array[int], "rival")
	assert_true(a.pos.x == 13 and b.pos.x == 11, "cada una va a donde vio a la otra")
	s.end_turn()
	assert_true(a.pos.x <= b.pos.x and b.pos.x - a.pos.x <= 1, "se paran donde se encuentran")
	assert_true(a.hp < a.max_hp and b.hp < b.max_hp, "y luchan")


## Quien se retira a tiempo no recibe el golpe: solo pega quien llega a alcanzarle.
func test_a_target_that_leaves_in_time_is_not_hit() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(14, 10))
	s.state.update_visions(s.data)
	s.order_attack([a.id] as Array[int], b.id)
	s.walk_now([a.id] as Array[int])
	s.order_move([b.id] as Array[int], Vector2i(18, 10), "rival")
	s.walk_now([b.id] as Array[int], "rival")
	s.end_turn()
	assert_eq(b.pos, Vector2i(18, 10), "")
	assert_eq(b.hp, b.max_hp, "se ha ido antes de que lleguen")


## Dos que solo se mueven y se cruzan por el camino se paran al encontrarse, aunque cada una ya viera su paseo acabado.
func test_walks_that_cross_stop_each_other() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(14, 10))
	s.state.update_visions(s.data)
	s.order_move([a.id] as Array[int], Vector2i(14, 10))
	s.walk_now([a.id] as Array[int])
	s.order_move([b.id] as Array[int], Vector2i(10, 10), "rival")
	s.walk_now([b.id] as Array[int], "rival")
	s.end_turn()
	assert_true(a.pos.x <= b.pos.x, "no se atraviesan")
	assert_true(a.pos.x > 10 and b.pos.x < 14, "se encuentran a medio camino")


## Un grupo ataca a uno solo: bastan los de cerca, y si se insiste con todos, el golpe que sobra va a otro que esté a mano.
func test_only_the_needed_attack_and_no_blow_is_wasted() -> void:
	var s := _session()
	var far := _unit(s, "spearman", "player", Vector2i(8, 10))
	var near := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(11, 10))
	var other := _unit(s, "spearman", "rival", Vector2i(11, 11))
	b.hp = 3
	s.state.update_visions(s.data)
	var ids: Array[int] = [far.id, near.id]
	assert_eq(CombatForecast.enough(s.state, s.data, ids, b.id, "player"), [near.id] as Array[int], "basta con la de al lado")
	s.order_attack([near.id] as Array[int], b.id)
	assert_eq(CombatForecast.enough(s.state, s.data, [far.id] as Array[int], b.id, "player"), [far.id] as Array[int], "si insiste, va")
	s.order_attack(ids, b.id)
	s.walk_now(ids)
	s.end_turn()
	assert_true(b.dead, "cae")
	assert_true(other.hp < other.max_hp, "el golpe que sobra lo recibe su vecino")
