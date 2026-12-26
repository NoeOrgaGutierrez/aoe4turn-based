extends "res://tests/base_test.gd"
## Antes de terminar el turno, todas las tropas y los aldeanos tienen que tener algo que hacer.


func _session() -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.new_game(7, "normal", "inglaterra", "francia")
	return s


func _all_idle(s: GameSession) -> Array[int]:
	var out: Array[int] = []
	for g in PendingOrders.groups(s.state, s.data, "player"):
		out.append_array(g)
	return out


func test_guard_lasts_until_another_order_and_rest_only_one_turn() -> void:
	var s := _session()
	var ids := _all_idle(s)
	assert_eq(ids.size(), 9, "aldeanos, explorador y garroteros empiezan sin órdenes")
	var guard: Array[int] = [ids[0]]
	var rest: Array[int] = [ids[1]]
	assert_true(s.set_guard(guard, Unit.GUARD))
	assert_true(s.set_guard(rest, Unit.REST))
	assert_eq(_all_idle(s).size(), 7)
	s.end_turn()
	assert_true(not _all_idle(s).has(ids[0]), "la guardia sigue")
	assert_true(_all_idle(s).has(ids[1]), "el descanso se acaba")
	var u: Unit = s.state.units[ids[0]]
	s.order_move(guard, u.pos + Vector2i(1, 1))
	s.end_turn()
	assert_eq(u.guard, "", "otra orden acaba con la guardia")
	assert_true(_all_idle(s).has(ids[0]), "al llegar vuelve a pedir órdenes")


func test_next_visits_every_group_and_then_reminds_the_idle_town_center_once() -> void:
	var s := _session()
	var p := PendingOrders.new()
	var groups: Array[Array] = PendingOrders.groups(s.state, s.data, "player")
	assert_eq(groups.size(), 2, "los aldeanos, juntos; el explorador, aparte")
	var first: Dictionary = p.next(s.state, s.data, "player", [] as Array[int])
	var second: Dictionary = p.next(s.state, s.data, "player", first["units"])
	assert_true(first["units"] != second["units"])
	s.set_guard(_all_idle(s), Unit.GUARD)
	assert_eq(p.text(s.state, s.data, "player"), "Centro urbano parado")
	assert_true(p.next(s.state, s.data, "player", [] as Array[int]).has("building"))
	assert_eq(p.next(s.state, s.data, "player", [] as Array[int]), {}, "solo se recuerda una vez por turno")
	p.new_turn()
	assert_true(p.next(s.state, s.data, "player", [] as Array[int]).has("building"))


func test_guard_is_saved_and_travels_over_the_network() -> void:
	var s := _session()
	var ids := _all_idle(s)
	s.log_owner = "player"
	s._begin_turn_log()
	s.set_guard(ids, Unit.GUARD)
	var copy: GameState = GameState.from_dict(s.state.to_dict(), s.data)
	assert_eq((copy.units[ids[0]] as Unit).guard, Unit.GUARD)
	var other := _session()
	OrderLog.from_variant(s.order_log.to_text()).apply(other, "player")
	assert_eq(other.checksum(), s.checksum())
