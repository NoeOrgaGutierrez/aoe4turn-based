extends "res://tests/base_test.gd"
## Reparto automático de aldeanos (`WorkSplit`).


func _session() -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.new_game(7, "normal")
	return s


func _villagers(s: GameSession) -> Array[Unit]:
	return WorkSplit._villagers(s.state, "player")


func _counts(s: GameSession) -> Dictionary:
	var out: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	for u in _villagers(s):
		if WorkSplit.work_of(u) != "":
			out[WorkSplit.work_of(u)] += 1
	return out


func test_idle_villagers_go_to_work_and_newborns_too() -> void:
	var s := _session()
	var tc: Building = s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == "player")[0]
	s.set_work_split(1)
	assert_true(_villagers(s).all(func(u: Unit) -> bool: return not u.is_idle()), "todos trabajan")
	var before: int = _villagers(s).size()
	s.queue_unit(tc.id, "villager")
	for _i in 4:
		s.end_turn()
	assert_eq(_villagers(s).size(), before + 1, "")
	assert_true(_villagers(s).all(func(u: Unit) -> bool: return not u.is_idle()), "el recién nacido también")


func test_plus_moves_one_and_hand_orders_stay() -> void:
	var s := _session()
	s.set_work_split(1)
	var hand: Unit = _villagers(s)[0]
	s.order_move([hand.id] as Array[int], hand.pos + Vector2i(0, 6))
	var before: Dictionary = _counts(s)
	var moved: Array[int] = s.shift_work("wood", 1)
	assert_eq(moved.size(), 1, "se mueve uno")
	assert_eq(_counts(s)["wood"], before["wood"] + 1, "")
	s.shift_work("wood", -1)
	assert_eq(_counts(s)["wood"], before["wood"], "y vuelve con el menos")
	assert_eq(hand.order.type, Order.TYPE_MOVE, "el que manda el jugador no se toca")
	s.set_work_split(0)
	assert_true(not s.state.work_split.has("player"), "")
