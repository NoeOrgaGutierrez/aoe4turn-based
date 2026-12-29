extends "res://tests/base_test.gd"


func _map(w: int = 8, h: int = 8, blocked: Array[Vector2i] = []) -> GameMap:
	var m := GameMap.create(w, h)
	for p in blocked:
		m.blocked[p] = true
	return m


func test_free_grid_diagonal_costs_one() -> void:
	var m := _map()
	assert_eq(Pathfinder.find_path(m, Vector2i(0, 0), Vector2i(3, 3)).size(), 3, "diagonal = 3 pasos")
	assert_eq(Pathfinder.find_path(m, Vector2i(0, 0), Vector2i(5, 2)).size(), 5, "Chebyshev")
	var p := Pathfinder.find_path(m, Vector2i(0, 0), Vector2i(5, 2))
	assert_eq(p[p.size() - 1], Vector2i(5, 2), "termina en el destino")


func test_no_corner_cutting() -> void:
	var both := _map(8, 8, [Vector2i(1, 0), Vector2i(0, 1)])
	assert_eq(Pathfinder.find_path(both, Vector2i(0, 0), Vector2i(1, 1)).size(), 0, "esquina entre dos bloqueos")
	var one := _map(8, 8, [Vector2i(1, 0)])
	var p := Pathfinder.find_path(one, Vector2i(0, 1), Vector2i(1, 0))
	assert_true(p.size() == 0 or p.size() >= 2, "la diagonal con un lateral bloqueado no se corta")
	var open := _map(8, 8, [Vector2i(1, 0)])
	assert_eq(Pathfinder.find_path(open, Vector2i(0, 0), Vector2i(1, 1)).size(), 2, "con un lateral bloqueado rodea")
	assert_eq(Pathfinder.find_path(open, Vector2i(4, 4), Vector2i(5, 5)).size(), 1, "diagonal libre: un paso")


func test_distance_field_counts_steps_without_corner_cutting() -> void:
	var m := _map(6, 6, [Vector2i(1, 0)])
	var f := Pathfinder.distance_field(m, Vector2i(0, 0))
	assert_eq(f[0], 0)
	assert_eq(f[1], -1, "bloqueada")
	assert_eq(f[1 * 6 + 1], 2, "no corta la esquina: 2 pasos")
	assert_eq(f[3 * 6 + 3], 4, "un paso más por el bloqueo")


func test_deterministic_tiebreak() -> void:
	var m := _map(16, 16, [Vector2i(5, 5), Vector2i(5, 6), Vector2i(6, 5)])
	var a := Pathfinder.find_path(m, Vector2i(1, 1), Vector2i(12, 9))
	for i in 5:
		assert_eq(Pathfinder.find_path(m, Vector2i(1, 1), Vector2i(12, 9)), a, "mismo camino siempre")
	assert_eq(a.size(), 11)


func test_path_avoids_obstacles() -> void:
	var wall: Array[Vector2i] = []
	for y in range(0, 7):
		wall.append(Vector2i(4, y))
	var m := _map(8, 8, wall)
	var p := Pathfinder.find_path(m, Vector2i(0, 0), Vector2i(7, 0))
	assert_true(not p.is_empty(), "hay rodeo")
	for c in p:
		assert_true(m.is_walkable(c), "solo casillas libres")


func test_no_route() -> void:
	var wall: Array[Vector2i] = []
	for y in range(0, 8):
		wall.append(Vector2i(4, y))
	var m := _map(8, 8, wall)
	assert_eq(Pathfinder.find_path(m, Vector2i(0, 0), Vector2i(7, 0)).size(), 0, "muro completo")
	assert_eq(Pathfinder.find_path(m, Vector2i(0, 0), Vector2i(4, 3)).size(), 0, "destino bloqueado")


func test_connectivity_cache_updates_when_map_changes() -> void:
	var wall: Array[Vector2i] = []
	for y in 8:
		wall.append(Vector2i(4, y))
	var m := _map(8, 8, wall)
	assert_true(Pathfinder.find_path(m, Vector2i(0, 3), Vector2i(7, 3)).is_empty(), "muro completo")
	m.blocked.erase(Vector2i(4, 3))
	assert_true(not Pathfinder.find_path(m, Vector2i(0, 3), Vector2i(7, 3)).is_empty(), "la abertura conecta ambos lados")


func test_connectivity_allows_blocked_start_and_owned_gates() -> void:
	var blocked_start := _map(8, 8, [Vector2i(0, 0)])
	assert_eq(Pathfinder.find_path(blocked_start, Vector2i(0, 0), Vector2i(2, 2)).size(), 2,
			"la unidad puede salir de una casilla bloqueada")
	var wall: Array[Vector2i] = []
	for y in 8:
		wall.append(Vector2i(4, y))
	var gate_map := _map(8, 8, wall)
	var gate := Vector2i(4, 3)
	gate_map.gates[gate] = Unit.OWNER_PLAYER
	assert_true(not Pathfinder.find_path(gate_map, Vector2i(1, 3), Vector2i(6, 3), {},
			Unit.OWNER_PLAYER).is_empty(), "el dueño cruza su puerta")
	assert_true(Pathfinder.find_path(gate_map, Vector2i(1, 3), Vector2i(6, 3), {},
			Unit.OWNER_RIVAL).is_empty(), "el rival no cruza la puerta")


func test_nearest_free() -> void:
	var m := _map(8, 8, [Vector2i(5, 5)])
	assert_eq(Pathfinder.nearest_free(m, Vector2i(2, 2)), Vector2i(2, 2), "libre = ella misma")
	assert_eq(Pathfinder.nearest_free(m, Vector2i(5, 5)), Vector2i(4, 4), "empate: menor y, luego x")
	assert_eq(Pathfinder.nearest_free(m, Vector2i(5, 5), {Vector2i(4, 4): true}), Vector2i(5, 4))
	var c := _map(8, 8, [Vector2i(0, 0)])
	assert_eq(Pathfinder.nearest_free(c, Vector2i(0, 0)), Vector2i(1, 0), "en una esquina")
	var full := _map(2, 2, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)])
	assert_eq(Pathfinder.nearest_free(full, Vector2i(0, 0)), Pathfinder.NO_CELL, "sin casillas libres")


func _turns(p: Array[Vector2i], from: Vector2i) -> int:
	var t: int = 0
	var prev: Vector2i = from
	var last := Vector2i.ZERO
	for c in p:
		var d: Vector2i = c - prev
		if last != Vector2i.ZERO and d != last:
			t += 1
		last = d
		prev = c
	return t


func test_straight_line_when_free() -> void:
	var m := _map(20, 20)
	for goal in [Vector2i(9, 5), Vector2i(5, 12), Vector2i(12, 12), Vector2i(1, 5), Vector2i(5, 0)]:
		var p := Pathfinder.find_path(m, Vector2i(5, 5), goal)
		assert_eq(_turns(p, Vector2i(5, 5)), 0, "recta hacia %s" % goal)
	var r := Pathfinder.find_path(m, Vector2i(2, 5), Vector2i(8, 5))
	for c in r:
		assert_eq(c.y, 5, "sin desviarse de la fila")


func test_fewest_turns_among_equal_cost() -> void:
	var m := _map(20, 20)
	var p := Pathfinder.find_path(m, Vector2i(0, 0), Vector2i(10, 4))
	assert_eq(p.size(), 10, "sigue siendo la más corta")
	assert_eq(_turns(p, Vector2i(0, 0)), 1, "una diagonal y una recta: un solo giro")
