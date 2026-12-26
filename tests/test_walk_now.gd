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


## El golpe y la respuesta se ven al dar la orden, una vez cada uno; el otro jugador no lo sabe hasta resolver y el resultado
## es el mismo que resolviéndolo todo al final.
func test_attack_lands_now_and_only_once() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(13, 10))
	s.state.update_visions(s.data)
	var late := GameSession.new() # la misma pelea, sin pegar al dar la orden
	late.rival_ai_enabled = false
	late.data = s.data
	late.state = GameState.from_dict(s.state.to_dict(), s.data)
	late.order_attack([a.id] as Array[int], b.id)
	late.end_turn()
	var ids: Array[int] = [a.id]
	s.order_attack(ids, b.id)
	s.walk_now(ids)
	s.walk_now(ids)
	assert_eq(a.pos.x, 12, "llega a su lado")
	var hurt: int = b.hp_for("player")
	assert_true(hurt < b.max_hp and a.hp_for("player") < a.max_hp, "pega y le contestan")
	assert_eq(b.hp_for("rival"), b.max_hp, "su dueño aún no lo sabe")
	assert_eq(a.steps_left(), 0, "atacar gasta el turno")
	s.state = GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	s.end_turn()
	assert_eq(s.state.units[b.id].hp, hurt, "al resolver no pega otra vez")
	for id in [a.id, b.id]:
		assert_eq(s.state.units[id].hp, late.state.units[id].hp, "mismo resultado que al resolver")
	s.end_turn()
	assert_true(s.state.units[b.id].hp < hurt, "el turno siguiente sigue pegando")


func test_who_falls_answers_and_leaves_the_rest_free() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var c := _unit(s, "spearman", "player", Vector2i(10, 11))
	var b := _unit(s, "spearman", "rival", Vector2i(11, 10))
	b.hp = 3
	s.state.update_visions(s.data)
	var ids: Array[int] = [a.id, c.id]
	s.order_attack(ids, b.id)
	s.walk_now(ids)
	assert_true(b.fallen_for("player") and not b.fallen_for("rival"), "cae, y su dueño lo sabrá al resolver")
	assert_true(a.hp_for("player") < a.max_hp, "contesta aunque caiga")
	assert_true(c.is_idle() and not c.struck, "la otra no malgasta su golpe")
	assert_eq(s.order_attack([c.id] as Array[int], b.id)["reason"], "not_enemy")
	s.end_turn()
	assert_true(b.dead and s.state.stats["player"]["killed"] == 1, "")


## En red cada uno pega sin saber lo del otro: valen los dos golpes y los dos navegadores acaban igual.
func test_both_players_strike_the_same_turn() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(12, 10))
	a.hp = 9
	b.hp = 9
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
		assert_true(g.state.units[mine[0]].struck, "pega en su pantalla")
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


## En red los dos andan a la vez: si se buscan, al resolver se persiguen y acaban luchando en vez de cruzarse.
func test_two_armies_that_seek_each_other_meet() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(14, 10))
	s.state.update_visions(s.data)
	s.order_attack([a.id] as Array[int], b.id)
	s.walk_now([a.id] as Array[int])
	s.order_attack([b.id] as Array[int], a.id, "rival")
	s.walk_now([b.id] as Array[int], "rival")
	assert_eq(b.pos.x, 11, "va a donde la vio, no a donde está")
	s.end_turn()
	assert_true(a.hp < a.max_hp and b.hp < b.max_hp, "")


## Un grupo ataca a uno solo: pegan antes los que están al lado y los que sobran no dan ni un paso, vayan en el orden que vayan.
func test_the_closest_strike_and_the_rest_do_not_walk() -> void:
	var s := _session()
	var far := _unit(s, "spearman", "player", Vector2i(8, 10))
	var near := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(11, 10))
	b.hp = 3
	s.state.update_visions(s.data)
	var ids: Array[int] = [far.id, near.id]
	s.order_attack(ids, b.id)
	s.walk_now(ids)
	assert_true(near.struck and b.fallen_for("player"), "basta con el que está al lado")
	assert_true(far.pos == Vector2i(8, 10) and far.is_idle() and far.steps_left() == far.move_per_turn, "el otro sigue libre")
