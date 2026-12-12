extends "res://tests/base_test.gd"
## SC-003: la resolución del turno debe ser mucho menor que el presupuesto de 2 s
## (las animaciones usan 1 s como máximo: 4 casillas × 0,25 s).

const RESOLVE_BUDGET_MS: int = 500


func test_resolution_time_worst_case() -> void:
	var s := GameSession.new()
	s.new_game(42)
	var ids: Array[int] = []
	for id: int in s.state.units.keys():
		ids.append(id)
	ids.sort()
	var worst_us: int = 0
	for turn in 20:
		s.order_move(ids, Vector2i(63, 63))
		var t0: int = Time.get_ticks_usec()
		s.end_turn()
		worst_us = maxi(worst_us, Time.get_ticks_usec() - t0)
	print("  SC-003: peor resolución = %.1f ms" % (worst_us / 1000.0))
	assert_true(worst_us < RESOLVE_BUDGET_MS * 1000, "resolución < %d ms" % RESOLVE_BUDGET_MS)


## SC-007: turno con varias obras y todos los aldeanos construyendo.
func test_resolution_time_with_construction() -> void:
	var s := GameSession.new()
	s.new_game(42)
	s.state.stocks["wood"] = 10000
	var ids: Array[int] = []
	for id: int in s.state.units.keys():
		ids.append(id)
	ids.sort()
	var worst_us: int = 0
	for turn in 10:
		for i in 5:
			s.order_build(ids, "house", Vector2i(10 + 4 * i, 10 + 3 * turn))
		var t0: int = Time.get_ticks_usec()
		s.end_turn()
		worst_us = maxi(worst_us, Time.get_ticks_usec() - t0)
	assert_true(worst_us < 2_000_000, "turno con obras < 2 s (%d us)" % worst_us)
