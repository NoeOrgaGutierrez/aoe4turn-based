extends "res://tests/base_test.gd"
## Órdenes encoladas con Mayús: se hacen una tras otra, sin pararse entre destinos.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.options = TroopTurns.TOGETHER.duplicate()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	s.state.vision.update(s.state, s.data)
	return u


func _tick(s: GameSession, turns: int = 1) -> void:
	for i in turns:
		TurnResolver.resolve(s.state, s.data)


func test_queued_moves_run_in_order_without_stopping() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(10, 10))
	assert_true(s.order_next([u.id], "move", Vector2i(12, 10))["ok"], "la primera se da ya")
	assert_true(u.queue.is_empty())
	assert_true(s.order_next([u.id], "move", Vector2i(12, 14))["ok"])
	assert_eq(u.order.target_pos, Vector2i(12, 10), "la que tenía no cambia")
	assert_eq(u.queue.size(), 1)
	var plan: Dictionary = TurnResolver.preview_unit(s.state, s.data, u.id)
	var events: Array[Dictionary] = TurnResolver.resolve(s.state, s.data)
	assert_eq(u.pos, Vector2i(12, 12), "gasta en el segundo destino lo que le queda de movimiento")
	assert_eq(plan["turn"].back(), u.pos, "el plan enseña lo mismo")
	var moved: Array = events.filter(func(e: Dictionary) -> bool: return e["type"] == "moved")
	assert_eq(moved.size(), 1)
	assert_eq(moved[0]["path"].size(), 4)
	_tick(s)
	assert_eq(u.pos, Vector2i(12, 14))
	assert_true(u.is_idle())


func test_arriving_with_the_last_step_starts_the_next_one() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(10, 10))
	s.order_move([u.id], Vector2i(14, 10))
	s.order_next([u.id], "move", Vector2i(10, 10))
	_tick(s)
	assert_eq(u.pos, Vector2i(14, 10))
	assert_true(not u.is_idle(), "no pide órdenes: ya tiene la siguiente")
	_tick(s)
	assert_eq(u.pos, Vector2i(10, 10))


func test_direct_order_and_cancel_clear_the_queue() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(10, 10))
	for i in 2:
		s.order_move([u.id], Vector2i(20, 10))
		s.order_next([u.id], "move", Vector2i(20, 20))
		if i == 0:
			s.order_move([u.id], Vector2i(5, 5))
			assert_eq(u.order.target_pos, Vector2i(5, 5))
		else:
			s.cancel_orders([u.id])
			assert_true(u.is_idle())
		assert_true(u.queue.is_empty())


func test_queued_attacks_follow_and_skip_the_fallen() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(10, 10))
	var a := _add(s, "clubman", Vector2i(11, 10), "rival")
	var b := _add(s, "clubman", Vector2i(14, 10), "rival")
	var c := _add(s, "clubman", Vector2i(10, 14), "rival")
	for foe in [a, b, c]:
		foe.attack = 0
		foe.hp = 1
		assert_true(s.order_next([u.id], "attack", foe.pos, foe.id)["ok"])
	assert_eq(u.queue.size(), 2)
	b.hp = 0
	b.dead = true
	_tick(s)
	assert_true(a.dead, "cae el primero")
	assert_eq(u.order.target_unit_id, c.id, "el que ya había caído se salta")
	_tick(s, 2)
	assert_true(c.dead)
	assert_true(u.is_idle())


func test_rejected_order_changes_nothing() -> void:
	var s := _session()
	var sc := _add(s, "scout", Vector2i(10, 10))
	var foe := _add(s, "clubman", Vector2i(12, 10), "rival")
	s.order_move([sc.id], Vector2i(30, 10))
	var before: Dictionary = s.state.to_dict()
	assert_eq(s.order_next([sc.id], "attack", foe.pos, foe.id)["reason"], "cannot_attack")
	assert_true(not s.order_next([sc.id], "gather", foe.pos)["ok"], "solo se encolan las de la lista")
	assert_eq(s.state.to_dict(), before)


func test_mixed_group_and_limit() -> void:
	var s := _session()
	var busy := _add(s, "spearman", Vector2i(10, 10))
	var free := _add(s, "spearman", Vector2i(10, 12))
	s.order_move([busy.id], Vector2i(20, 10))
	s.order_next([busy.id, free.id], "move", Vector2i(20, 20))
	assert_eq(busy.queue.size(), 1)
	assert_true(free.queue.is_empty() and not free.is_idle(), "la que no hacía nada va ya")
	for i in Unit.QUEUE_MAX - 1:
		assert_true(s.order_next([busy.id], "move", Vector2i(20 + i, 21))["ok"])
	assert_eq(s.order_next([busy.id], "move", Vector2i(5, 5))["reason"], "queue_full")


func test_nothing_waits_behind_exploring() -> void:
	var s := _session()
	var sc := _add(s, "scout", Vector2i(10, 10))
	s.order_move([sc.id], Vector2i(30, 10))
	s.order_next([sc.id], "explore", Vector2i.ZERO)
	assert_eq(sc.queue[0].type, Order.TYPE_EXPLORE)
	s.order_next([sc.id], "move", Vector2i(30, 30))
	assert_eq(sc.queue.size(), 1)
	assert_eq(sc.queue[0].type, Order.TYPE_MOVE, "sustituye a explorar")


func test_save_and_network() -> void:
	var s := _session()
	s.log_owner = "player"
	s._begin_turn_log()
	var u := _add(s, "spearman", Vector2i(10, 10))
	var before: Dictionary = s.state.to_dict()
	s.order_next([u.id], "move", Vector2i(12, 10))
	s.order_next([u.id], "move", Vector2i(12, 20))
	assert_eq(s.order_log.entries.size(), 2, "solo se apunta la orden de fuera")
	var other := GameSession.new()
	other.data = s.data
	other.state = GameState.from_dict(before, s.data)
	OrderLog.from_variant(s.order_log.to_text()).apply(other, "player")
	assert_eq(other.checksum(), s.checksum(), "en el otro navegador, lo mismo")
	var loaded := GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	for i in 3:
		TurnResolver.resolve(loaded, s.data)
		_tick(s)
	assert_eq(OrderLog.checksum(loaded), s.checksum(), "guardar y cargar no cambia el resultado")
