extends "res://tests/base_test.gd"


func _run(seed_value: int, order_seed: int) -> Array[Dictionary]:
	var s := GameSession.new()
	s.new_game(seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = order_seed
	var ids: Array[int] = []
	for id: int in s.state.units.keys():
		ids.append(id)
	ids.sort()
	var snapshots: Array[Dictionary] = []
	for turn in 30:
		var group: Array[int] = []
		for id in ids:
			if rng.randi_range(0, 1) == 1:
				group.append(id)
		s.order_move(group, Vector2i(rng.randi_range(0, 63), rng.randi_range(0, 63)))
		s.end_turn()
		snapshots.append(s.state.to_dict())
	return snapshots


func test_same_seed_same_orders_same_state() -> void:
	for sd in [1, 42, 2026]:
		var a := _run(sd, 5)
		var b := _run(sd, 5)
		for i in a.size():
			assert_eq(a[i], b[i], "seed %d turno %d" % [sd, i + 1])
