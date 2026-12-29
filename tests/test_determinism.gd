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


## Como `_run` pero encargando y cancelando aldeanos según la misma semilla de órdenes.
func _run_production(seed_value: int, order_seed: int) -> Array[Dictionary]:
	var s := GameSession.new()
	s.new_game(seed_value)
	s.state.stocks["food"] = 1000
	add_finished_houses(s.state, 4)
	var tc_id: int = s.state.buildings.keys()[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = order_seed
	var snapshots: Array[Dictionary] = []
	for turn in 20:
		match rng.randi_range(0, 2):
			0:
				s.queue_unit(tc_id, "villager")
			1:
				s.cancel_queued(tc_id, rng.randi_range(0, 2))
		var ids: Array[int] = []
		for id: int in s.state.units.keys():
			if rng.randi_range(0, 1) == 1:
				ids.append(id)
		ids.sort()
		s.order_move(ids, Vector2i(rng.randi_range(0, 63), rng.randi_range(0, 63)))
		s.end_turn()
		snapshots.append(s.state.to_dict())
	return snapshots


## Como `_run` pero con construcciones y cancelaciones de casas según la misma semilla.
func _run_construction(seed_value: int, order_seed: int) -> Array[Dictionary]:
	var s := GameSession.new()
	s.new_game(seed_value)
	s.state.stocks["wood"] = 1000
	var rng := RandomNumberGenerator.new()
	rng.seed = order_seed
	var snapshots: Array[Dictionary] = []
	for turn in 25:
		var ids: Array[int] = []
		for id: int in s.state.units.keys():
			ids.append(id)
		ids.sort()
		match rng.randi_range(0, 2):
			0:
				var group: Array[int] = []
				for id in ids:
					if rng.randi_range(0, 1) == 1:
						group.append(id)
				s.order_build(group, "house", Vector2i(rng.randi_range(0, 63), rng.randi_range(0, 63)))
			1:
				var sites: Array[int] = []
				for b: Building in s.state.buildings.values():
					if not b.complete:
						sites.append(b.id)
				sites.sort()
				if not sites.is_empty():
					s.cancel_construction(sites[rng.randi_range(0, sites.size() - 1)])
		s.end_turn()
		snapshots.append(s.state.to_dict())
	return snapshots


## Con campamentos: construir y recolectar según la misma semilla de órdenes (004 SC-005).
func _run_camps(seed_value: int, order_seed: int) -> Array[Dictionary]:
	var s := GameSession.new()
	s.new_game(seed_value)
	s.state.stocks["wood"] = 1000
	var rng := RandomNumberGenerator.new()
	rng.seed = order_seed
	var res_ids: Array[int] = []
	for id: int in s.state.resources.keys():
		res_ids.append(id)
	res_ids.sort()
	var kinds: Array[String] = ["lumber_camp", "mill", "mining_camp"]
	var snapshots: Array[Dictionary] = []
	for turn in 25:
		var ids: Array[int] = []
		for id: int in s.state.units.keys():
			ids.append(id)
		ids.sort()
		var group: Array[int] = []
		for id in ids:
			if rng.randi_range(0, 1) == 1:
				group.append(id)
		if rng.randi_range(0, 1) == 0:
			s.order_build(group, kinds[rng.randi_range(0, 2)],
				Vector2i(rng.randi_range(0, 63), rng.randi_range(0, 63)))
		else:
			s.order_gather(group, res_ids[rng.randi_range(0, res_ids.size() - 1)])
		s.end_turn()
		snapshots.append(s.state.to_dict())
	return snapshots


func test_camps_deterministic() -> void:
	for sd in [1, 42, 2026]:
		var a := _run_camps(sd, 13)
		var b := _run_camps(sd, 13)
		for i in a.size():
			assert_eq(a[i], b[i], "seed %d turno %d" % [sd, i + 1])


func test_construction_deterministic() -> void:
	for sd in [1, 42, 2026]:
		var a := _run_construction(sd, 11)
		var b := _run_construction(sd, 11)
		for i in a.size():
			assert_eq(a[i], b[i], "seed %d turno %d" % [sd, i + 1])


func test_production_deterministic() -> void:
	for sd in [1, 42, 2026]:
		var a := _run_production(sd, 9)
		var b := _run_production(sd, 9)
		for i in a.size():
			assert_eq(a[i], b[i], "seed %d turno %d" % [sd, i + 1])


func test_turn_with_full_queue_under_2s() -> void:
	var s := GameSession.new()
	s.new_game(42)
	s.state.stocks["food"] = 10000
	add_finished_houses(s.state, 4)
	var tc_id: int = s.state.buildings.keys()[0]
	var ids: Array[int] = []
	for id: int in s.state.units.keys():
		ids.append(id)
	ids.sort()
	var worst_us: int = 0
	for turn in 10:
		while s.queue_unit(tc_id, "villager"):
			pass
		s.order_move(ids, Vector2i(63, 63))
		var t0: int = Time.get_ticks_usec()
		s.end_turn()
		worst_us = maxi(worst_us, Time.get_ticks_usec() - t0)
	assert_true(worst_us < 2_000_000, "turno con cola llena < 2 s (%d us)" % worst_us)


func test_same_seed_same_orders_same_state() -> void:
	for sd in [1, 42, 2026]:
		var a := _run(sd, 5)
		var b := _run(sd, 5)
		for i in a.size():
			assert_eq(a[i], b[i], "seed %d turno %d" % [sd, i + 1])
