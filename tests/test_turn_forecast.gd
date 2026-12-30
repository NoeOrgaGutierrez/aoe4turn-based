extends "res://tests/base_test.gd"
## Las órdenes se ven como previsión y todas salen a la vez al resolver el turno.


func _session() -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.data = GameData.new()
	s.data.load_all()
	s.state = GameState.new()
	s.state.options = TroopTurns.TOGETHER.duplicate()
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


## Al dar la orden nadie se mueve: solo se sabe dónde acabará, y se puede cambiar hasta terminar el turno.
func test_an_order_only_shows_where_it_will_end() -> void:
	var s := _session()
	var u := _unit(s, "spearman", "player", Vector2i(5, 20))
	s.state.update_visions(s.data)
	var ids: Array[int] = [u.id]
	s.order_move(ids, Vector2i(30, 20))
	assert_eq(TurnResolver.preview_side(s.state, s.data, "player")["ends"], {u.id: Vector2i(9, 20)}, "la silueta, a cuatro casillas")
	assert_eq(u.pos, Vector2i(5, 20), "la unidad sigue en su sitio")
	s.order_move(ids, Vector2i(5, 18))
	s.end_turn()
	assert_eq(u.pos, Vector2i(5, 18), "vale la última orden")


## Al atacar, la previsión dice dónde acaba y el daño que hará; el golpe sale al resolver.
func test_attack_forecast_matches_the_turn() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(13, 10))
	s.state.update_visions(s.data)
	s.order_attack([a.id] as Array[int], b.id)
	var plan: Dictionary = TurnResolver.preview_side(s.state, s.data, "player")
	assert_eq(plan["ends"][a.id].x, 12, "llegará a su lado")
	assert_eq((plan["events"][a.id] as Array).map(func(e: Dictionary) -> String: return e["type"]), ["moved", "attacked"],
		"la silueta anda y pega")
	b.stance = Unit.STANCE_HOLD
	s.end_turn()
	assert_eq(b.hp, b.max_hp - int(plan["units"][b.id]), "hace el daño previsto")
	assert_true(a.hp < a.max_hp, "y le contestan")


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
		logs[who] = [g, g.order_log.entries.duplicate(true)]
	var sums: Array = []
	for who: String in logs:
		logs[who][0].resolve_with_orders(logs["player"][1], logs["rival"][1])
		sums.append(logs[who][0].checksum())
		assert_true(logs[who][0].state.units[a.id].dead and logs[who][0].state.units[b.id].dead, "caen los dos")
	assert_eq(sums[0], sums[1])


## Dos que se buscan se encuentran a medio camino y luchan.
func test_two_armies_that_seek_each_other_meet_halfway() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(14, 10))
	s.state.update_visions(s.data)
	s.order_attack([a.id] as Array[int], b.id)
	s.order_attack([b.id] as Array[int], a.id, "rival")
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
	s.order_move([b.id] as Array[int], Vector2i(18, 10), "rival")
	s.end_turn()
	assert_eq(b.pos, Vector2i(18, 10), "")
	assert_eq(b.hp, b.max_hp, "se ha ido antes de que lleguen")


## Dos que solo se mueven y se cruzan por el camino se paran al encontrarse.
func test_walks_that_cross_stop_each_other() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(14, 10))
	s.state.update_visions(s.data)
	s.order_move([a.id] as Array[int], Vector2i(16, 10))
	s.order_move([b.id] as Array[int], Vector2i(8, 10), "rival")
	s.end_turn()
	assert_true(a.pos.x <= b.pos.x, "no se atraviesan: %s %s" % [a.pos, b.pos])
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
	s.end_turn()
	assert_true(b.dead, "cae")
	assert_true(other.hp < other.max_hp, "el golpe que sobra lo recibe su vecino")


## Las tropas sin orden no van a por el enemigo que ya tumban las que sí la tienen: buscan a otro.
func test_free_troops_leave_a_doomed_enemy_to_the_others() -> void:
	var s := _session()
	var sent := _unit(s, "spearman", "player", Vector2i(10, 10))
	var free := _unit(s, "spearman", "player", Vector2i(10, 11))
	var doomed := _unit(s, "spearman", "rival", Vector2i(11, 10))
	var other := _unit(s, "spearman", "rival", Vector2i(13, 13))
	doomed.hp = 1
	for u: Unit in [doomed, other]:
		u.stance = Unit.STANCE_HOLD
	s.state.update_visions(s.data)
	s.order_attack([sent.id] as Array[int], doomed.id)
	s.end_turn()
	assert_true(doomed.dead and other.hp < other.max_hp, "cae uno y el otro recibe el golpe de la libre")
	assert_true(free.pos != Vector2i(10, 11), "que ha ido a por él")
