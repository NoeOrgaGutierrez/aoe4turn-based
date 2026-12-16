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


## 004 SC-007: turno con varios campamentos terminados y todos los aldeanos recolectando.
func test_resolution_time_with_camps() -> void:
	var s := GameSession.new()
	s.new_game(42)
	var kinds: Array[String] = ["lumber_camp", "mill", "mining_camp"]
	for i in 6:
		var b := Building.new()
		b.id = s.state.new_id()
		b.kind = kinds[i % 3]
		b.size = Vector2i(2, 2)
		b.origin = Vector2i(8 + 6 * i, 40)
		s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	var ids: Array[int] = []
	for id: int in s.state.units.keys():
		ids.append(id)
	ids.sort()
	var res_ids: Array[int] = []
	for id: int in s.state.resources.keys():
		res_ids.append(id)
	res_ids.sort()
	var worst_us: int = 0
	for turn in 20:
		s.order_gather(ids, res_ids[turn % res_ids.size()])
		var t0: int = Time.get_ticks_usec()
		s.end_turn()
		worst_us = maxi(worst_us, Time.get_ticks_usec() - t0)
	assert_true(worst_us < 2_000_000, "turno con campamentos < 2 s (%d us)" % worst_us)


## 007 SC-008: turno de ~30 unidades y varios edificios con niebla activa.
func test_resolution_time_with_fog() -> void:
	var s := GameSession.new()
	s.new_game(42)
	# Con los árboles de #210 pueden caer sobre las casillas del guion: se quitan para que las rutas existan.
	for rid: int in s.state.resources.keys():
		var rp: Vector2i = s.state.resources[rid].pos
		if rp.y == 3 or rp.y == 63 or rp.y == 50 or rp.y == 51:
			s.state.resources.erase(rid)
	s.state.rebuild_occupancy()
	for i in 26:
		var u := Unit.create(s.state.new_id(), "villager", Vector2i(2 + i, 3), s.data)
		s.state.units[u.id] = u
	for i in 6:
		var b := Building.new()
		b.id = s.state.new_id()
		b.kind = "house"
		b.size = Vector2i(2, 2)
		b.complete = true
		b.origin = Vector2i(8 + 6 * i, 50)
		s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	var ids: Array[int] = []
	for id: int in s.state.units.keys():
		ids.append(id)
	ids.sort()
	var worst_us: int = 0
	for turn in 10:
		s.order_move(ids, Vector2i(63 - turn, 63))
		var t0: int = Time.get_ticks_usec()
		s.end_turn()
		worst_us = maxi(worst_us, Time.get_ticks_usec() - t0)
	assert_true(worst_us < 2_000_000, "turno con niebla < 2 s (%d us)" % worst_us)
