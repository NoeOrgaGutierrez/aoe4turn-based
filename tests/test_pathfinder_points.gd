extends "res://tests/base_test.gd"
## Spec 165, US1: rutas y puntos continuos sobre obstáculos de casilla completa.


func _map(w: int = 8, h: int = 8, blocked: Array[Vector2i] = []) -> GameMap:
	var m := GameMap.create(w, h)
	for p in blocked:
		m.blocked[p] = true
	return m


func test_point_path_straight_when_clear() -> void:
	var m := _map(16, 16)
	var p := Pathfinder.find_path_points(m, Vector2(1.5, 1.5), Vector2(10.37, 5.81), 0.2)
	assert_eq(p.size(), 1, "línea recta")
	assert_eq(p[0], Vector2(10.37, 5.81))
	assert_eq(Pathfinder.find_path_points(m, Vector2(2, 2), Vector2(2, 2), 0.2).size(), 0, "ya está en el punto")


func test_point_path_smooths_around_wall() -> void:
	var wall: Array[Vector2i] = []
	for y in range(0, 8):
		wall.append(Vector2i(4, y))
	var m := _map(8, 9, wall)
	var p := Pathfinder.find_path_points(m, Vector2(0.5, 0.5), Vector2(7.5, 0.5), 0.2)
	assert_true(p.size() >= 2, "rodea el muro")
	assert_true(p.size() <= 6, "suavizada: pocos waypoints, no uno por casilla")
	assert_eq(p[p.size() - 1], Vector2(7.5, 0.5))
	var cur := Vector2(0.5, 0.5)
	for q in p:
		assert_true(Pathfinder.line_clear(m, cur, q, 0.2), "cada tramo libre de obstáculos")
		cur = q


func test_point_clear_and_nearest_free_point() -> void:
	var m := _map(8, 8, [Vector2i(5, 5)])
	assert_true(Pathfinder.point_clear(m, Vector2(2.5, 2.5), 0.2))
	assert_true(not Pathfinder.point_clear(m, Vector2(4.9, 5.5), 0.2), "pegado al obstáculo")
	assert_true(not Pathfinder.point_clear(m, Vector2(-0.1, 2.0), 0.2), "fuera del mapa")
	var others: Array[Vector2] = []
	assert_eq(Pathfinder.nearest_free_point(m, Vector2(2.37, 2.81), others, 0.2), Vector2(2.37, 2.81), "libre = él mismo")
	var q: Vector2 = Pathfinder.nearest_free_point(m, Vector2(5.5, 5.5), others, 0.2)
	assert_true(Pathfinder.point_clear(m, q, 0.2) and q.distance_to(Vector2(5.5, 5.5)) <= 0.9, "punto libre cercano")
	var busy: Array[Vector2] = [Vector2(2.5, 2.5)]
	var r: Vector2 = Pathfinder.nearest_free_point(m, Vector2(2.5, 2.5), busy, 0.2)
	assert_true(r.distance_to(Vector2(2.5, 2.5)) >= 0.4 - 0.001, "no solapa a otra unidad")
	assert_eq(r, Pathfinder.nearest_free_point(m, Vector2(2.5, 2.5), busy, 0.2), "determinista")
