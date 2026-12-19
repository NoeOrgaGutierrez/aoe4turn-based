extends "res://tests/base_test.gd"


func test_scratch() -> void:
	var s := GameSession.new()
	s.new_game(7)
	for t in 140:
		s.end_turn()
		if t % 10 == 9:
			var counts: Dictionary = {}
			for b: Building in s.state.buildings.values():
				if b.owner == "rival":
					counts[b.kind] = int(counts.get(b.kind, 0)) + (1 if b.complete else 0)
			print("turno ", s.state.turn, " pop ", Population.current(s.state, "rival"), " piedra ", s.state.rival_stocks["stone"], " madera ", s.state.rival_stocks["wood"], " ", counts)
	assert_true(true)
