extends "res://tests/base_test.gd"
## Spec 165, US2: navegación fina (NavGrid) con obstáculos reales.

const R := 0.2


func _map(w: int = 16, h: int = 16) -> GameMap:
	return GameMap.create(w, h)


func _building(origin: Vector2i, size: Vector2i, id: int = 1) -> Building:
	var b := Building.new()
	b.id = id
	b.origin = origin
	b.size = size
	return b


## Mapa con edificios y recursos reales (formas del juego).
func _world(w: int, h: int, buildings: Array[Building], resources: Array[ResourceNode] = []) -> GameMap:
	var m := _map(w, h)
	var bd: Dictionary = {}
	for b in buildings:
		bd[b.id] = b
	var rd: Dictionary = {}
	for r in resources:
		rd[r.id] = r
	m.rebuild_occupancy(rd, bd)
	return m


func _grid(m: GameMap) -> NavGrid:
	return m.nav(R)


# --- barrido círculo-rectángulo y círculo-círculo -------------------------------------------

func test_circle_rect_sweep() -> void:
	var m := _world(16, 16, [_building(Vector2i(6, 6), Vector2i(2, 2))])  # rect reducido [6.25, 7.75]²
	var n := _grid(m)
	assert_true(n.sweep_clear(Vector2(2, 2), Vector2(12, 2)), "paso libre lejos del edificio")
	assert_true(not n.sweep_clear(Vector2(2, 7), Vector2(12, 7)), "atraviesa el edificio")
	assert_true(n.sweep_clear(Vector2(2, 6.0), Vector2(12, 6.0)), "roza a 0,25 > radio")
	assert_true(not n.sweep_clear(Vector2(2, 6.1), Vector2(12, 6.1)), "a 0,15 < radio")
	assert_true(not n.sweep_clear(Vector2(-1, 2), Vector2(4, 2)), "fuera del mapa")
	assert_true(n.point_clear(Vector2(6.0, 6.0)), "0,25 del borde del rectángulo")
	assert_true(not n.point_clear(Vector2(6.1, 7.0)), "pegado al edificio")


func test_circle_circle_sweep_resource() -> void:
	var res := ResourceNode.new()
	res.id = 5
	res.pos = Vector2i(5, 5)
	res.type = "wood"
	var m := _world(12, 12, [], [res])  # círculo de 0,3 en (5.5, 5.5)
	var n := _grid(m)
	assert_true(not n.sweep_clear(Vector2(2, 5.5), Vector2(9, 5.5)), "atraviesa el árbol")
	assert_true(n.sweep_clear(Vector2(2, 4.9), Vector2(9, 4.9)), "a 0,6 > 0,5")
	assert_true(not n.sweep_clear(Vector2(2, 5.1), Vector2(9, 5.1)), "a 0,4 < 0,5")
	assert_true(not n.point_clear(Vector2(5.8, 5.5)))
	assert_true(n.point_clear(Vector2(5.5, 4.9)))


func test_extra_circles_block() -> void:
	var n := _grid(_map())
	var others: Array = [Vector3(5.0, 5.0, 0.2)]
	assert_true(not n.point_clear(Vector2(5.3, 5.0), others), "solapa a otra unidad")
	assert_true(n.point_clear(Vector2(5.4, 5.0), others), "justo a 2·radio")
	assert_true(not n.sweep_clear(Vector2(2, 5), Vector2(9, 5), others))
	assert_true(n.sweep_clear(Vector2(2, 5.5), Vector2(9, 5.5), others))


# --- subceldas libres/ocupadas ----------------------------------------------------------------

func test_node_free_and_blocked() -> void:
	var m := _world(16, 16, [_building(Vector2i(6, 6), Vector2i(2, 2))])
	var n := _grid(m)
	var p: Array[Vector2] = n.find_path(Vector2(1.5, 7.0), Vector2(14.5, 7.0))
	assert_true(not p.is_empty(), "hay ruta rodeando")
	var cur := Vector2(1.5, 7.0)
	for q in p:
		assert_true(n.sweep_clear(cur, q), "cada tramo libre")
		cur = q
	assert_eq(p[p.size() - 1], Vector2(14.5, 7.0))
	assert_eq(n.find_path(Vector2(2, 2), Vector2(2, 2)).size(), 0, "ya está en el punto")
	assert_eq(n.find_path(Vector2(1, 1), Vector2(10.37, 5.81)).size(), 1, "línea recta si está libre")


func test_unreachable_target_has_no_path() -> void:
	# Anillo de agua (casilla completa) alrededor de (8, 8): sin ruta.
	var m := _map(20, 20)
	for i in range(5, 12):
		for p in [Vector2i(i, 5), Vector2i(i, 11), Vector2i(5, i), Vector2i(11, i)]:
			m.set_terrain(p, GameMap.TERRAIN_WATER)
	var n := _grid(m)
	assert_eq(n.find_path(Vector2(1.5, 1.5), Vector2(8.5, 8.5)).size(), 0, "encerrado: sin ruta")


# --- nearest_free ----------------------------------------------------------------------------------

func test_nearest_free() -> void:
	var m := _world(12, 12, [_building(Vector2i(5, 5), Vector2i(2, 2))])
	var n := _grid(m)
	assert_eq(n.nearest_free(Vector2(2.37, 2.81)), Vector2(2.37, 2.81), "libre = él mismo")
	var q: Vector2 = n.nearest_free(Vector2(6, 6))
	assert_true(n.point_clear(q) and q.distance_to(Vector2(6, 6)) <= 1.8, "punto libre cercano: %s" % str(q))
	assert_eq(q, n.nearest_free(Vector2(6, 6)), "determinista")
	assert_true(absf(n.nearest_free(Vector2(-3, 4)).x - R) < 0.001, "fuera del mapa se lleva al borde válido")


func test_nearest_free_tie_break_lower_y_then_x() -> void:
	var m := _world(12, 12, [_building(Vector2i(5, 5), Vector2i(2, 2))])
	var n := _grid(m)
	# (6, 6) es el centro del edificio: los cuatro lados equidistan; gana el de menor y.
	var q: Vector2 = n.nearest_free(Vector2(6, 6))
	assert_true(q.y < 6.0, "empate: menor y (%s)" % str(q))
	var busy: Array = [Vector3(2.5, 2.5, R)]
	var r: Vector2 = n.nearest_free(Vector2(2.5, 2.5), busy)
	assert_true(r.distance_to(Vector2(2.5, 2.5)) >= 2.0 * R - 0.001, "no solapa a otra unidad")
	assert_eq(r, n.nearest_free(Vector2(2.5, 2.5), busy), "determinista")


func test_nearest_free_without_room_returns_no_point() -> void:
	var m := GameMap.create(2, 2)
	for y in 2:
		for x in 2:
			m.blocked[Vector2i(x, y)] = true
	assert_eq(m.nav(R).nearest_free(Vector2(1, 1)), NavGrid.NO_POINT)


func test_manual_blocked_cells_are_full_cell_obstacles() -> void:
	var m := _map(8, 8)
	m.blocked[Vector2i(4, 4)] = true
	var n := _grid(m)
	assert_true(not n.point_clear(Vector2(4.5, 4.5)))
	assert_true(not n.sweep_clear(Vector2(1, 4.5), Vector2(7, 4.5)))
	m.blocked.erase(Vector2i(4, 4))
	assert_true(m.nav(R).point_clear(Vector2(4.5, 4.5)), "la rejilla se reconstruye al cambiar los bloqueos")


func test_obstacles_shapes_and_walkable_buildings() -> void:
	var farm := _building(Vector2i(2, 2), Vector2i(2, 2), 2)
	farm.walkable = true
	var res := ResourceNode.new()
	res.id = 9
	res.pos = Vector2i(8, 8)
	res.type = "gold"
	var m := _world(12, 12, [_building(Vector2i(5, 5), Vector2i(2, 2)), farm], [res])
	var shapes: Dictionary = {}
	for o: Dictionary in m.obstacles():
		shapes[o["owner"]] = o["shape"]
	assert_eq(shapes[NavGrid.OWNER_BUILDING], NavGrid.SHAPE_RECT)
	assert_eq(shapes[NavGrid.OWNER_RESOURCE], NavGrid.SHAPE_CIRCLE)
	assert_eq(m.obstacles().size(), 2, "la granja no bloquea")
	assert_true(m.nav(R).point_clear(Vector2(3, 3)), "se puede pisar la granja")
	m.release_resource(res.pos)
	assert_eq(m.obstacles().size(), 1, "recurso agotado: su obstáculo desaparece")
