extends "res://tests/base_test.gd"
## Antes de terminar el turno, todas las tropas y los aldeanos tienen que tener algo que hacer.


func _session() -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.new_game(7, "normal", "inglaterra", "francia")
	s.state.options = TroopTurns.TOGETHER.duplicate()
	return s


func _all_idle(s: GameSession) -> Array[int]:
	var out: Array[int] = []
	for g in PendingOrders.groups(s.state, s.data, "player"):
		out.append_array(g)
	return out


func test_guard_lasts_until_another_order_and_rest_only_one_turn() -> void:
	var s := _session()
	var ids := _all_idle(s)
	assert_eq(ids.size(), 4, "aldeanos, explorador y la escuadra de garroteros empiezan sin órdenes")
	var guard: Array[int] = [ids[0]]
	var rest: Array[int] = [ids[1]]
	assert_true(s.set_guard(guard, Unit.GUARD))
	assert_true(s.set_guard(rest, Unit.REST))
	assert_eq(_all_idle(s).size(), 2)
	s.end_turn()
	assert_true(not _all_idle(s).has(ids[0]), "la guardia sigue")
	assert_true(_all_idle(s).has(ids[1]), "el descanso se acaba")
	var u: Unit = s.state.units[ids[0]]
	s.order_move(guard, u.pos + Vector2i(1, 1))
	s.end_turn()
	assert_eq(u.guard, "", "otra orden acaba con la guardia")
	assert_true(_all_idle(s).has(ids[0]), "al llegar vuelve a pedir órdenes")


func test_next_goes_one_by_one_through_all_without_repeating() -> void:
	var s := _session()
	var p := PendingOrders.new()
	var ids := _all_idle(s)
	var seen: Array[int] = []
	var current: Array[int] = []
	for i in ids.size():
		current = p.next(s.state, s.data, "player", current)["units"]
		assert_eq(current.size(), 1, "de una en una")
		assert_true(not seen.has(current[0]), "sin repetir hasta verlas todas")
		seen.append(current[0])
	var again: Array[int] = p.next(s.state, s.data, "player", current)["units"]
	assert_true(again != current and ids.has(again[0]), "vistas todas, otra vuelta")


func test_next_goes_to_the_nearest_and_does_not_go_back_after_an_order() -> void:
	var s := _session()
	var p := PendingOrders.new()
	var ids := _all_idle(s)
	s.set_guard(ids.slice(4), Unit.GUARD)
	var base: Vector2i = (s.state.units[ids[0]] as Unit).pos
	for i in 4:
		(s.state.units[ids[i]] as Unit).pos = base + Vector2i([0, 9, 2, 5][i], 0)
	var current: Array[int] = p.next(s.state, s.data, "player", [] as Array[int])["units"]
	assert_eq(current, [ids[0]] as Array[int])
	current = p.next(s.state, s.data, "player", current)["units"]
	assert_eq(current, [ids[2]] as Array[int], "la más cercana, no la de id siguiente")
	s.set_guard(current, Unit.GUARD)
	current = p.next(s.state, s.data, "player", current)["units"]
	assert_eq(current, [ids[3]] as Array[int], "tras ordenar una, sigue; no vuelve a la primera")
	s.set_guard([ids[0], ids[1]] as Array[int], Unit.GUARD)
	assert_eq(p.next(s.state, s.data, "player", current)["units"], current, "si solo queda esa, se queda en ella")


func test_idle_town_center_is_reminded_once_per_turn() -> void:
	var s := _session()
	var p := PendingOrders.new()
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
