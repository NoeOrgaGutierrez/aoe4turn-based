extends "res://tests/base_test.gd"
## Parte 2 de #182: conversión minimapa ↔ mapa y rectángulo de la vista.

const SIZE := Vector2i(40, 40)
const RECT := Rect2(0, 0, 160, 80)


func _near(a: Vector2, b: Vector2) -> bool:
	return a.distance_to(b) < 0.001


func test_corners_and_center_map_to_diamond() -> void:
	assert_true(_near(MinimapMath.point_to_minimap(Vector2(0, 0), SIZE, RECT), Vector2(80, 0)), "esquina (0,0) arriba")
	assert_true(_near(MinimapMath.point_to_minimap(Vector2(40, 0), SIZE, RECT), Vector2(160, 40)), "esquina (w,0) derecha")
	assert_true(_near(MinimapMath.point_to_minimap(Vector2(0, 40), SIZE, RECT), Vector2(0, 40)), "esquina (0,h) izquierda")
	assert_true(_near(MinimapMath.point_to_minimap(Vector2(40, 40), SIZE, RECT), Vector2(80, 80)), "esquina (w,h) abajo")
	assert_true(_near(MinimapMath.point_to_minimap(Vector2(20, 20), SIZE, RECT), Vector2(80, 40)), "centro")


func test_roundtrip() -> void:
	for p in [Vector2(3, 7), Vector2(20, 20), Vector2(39.5, 1), Vector2(0, 0)]:
		var back: Vector2 = MinimapMath.minimap_to_point(MinimapMath.point_to_minimap(p, SIZE, RECT), SIZE, RECT)
		assert_true(_near(back, p), "ida y vuelta %s" % str(p))


func test_non_square_map_and_offset_rect() -> void:
	var size := Vector2i(60, 30)
	var rect := Rect2(100, 50, 120, 60)
	var p := Vector2(45, 12)
	assert_true(_near(MinimapMath.minimap_to_point(MinimapMath.point_to_minimap(p, size, rect), size, rect), p), "ida y vuelta")
	assert_true(_near(MinimapMath.point_to_minimap(Vector2(30, 15), size, rect), rect.get_center()), "centro")


func test_click_outside_diamond_is_clamped_to_map() -> void:
	var p: Vector2 = MinimapMath.minimap_to_point(Vector2(0, 0), SIZE, RECT)
	assert_true(p.x >= 0.0 and p.x <= 40.0 and p.y >= 0.0 and p.y <= 40.0, "dentro del mapa: %s" % str(p))
	var far: Vector2 = MinimapMath.minimap_to_point(Vector2(5000, -5000), SIZE, RECT)
	assert_true(far.x <= 40.0 and far.y >= 0.0, "muy lejos se limita")
	assert_true(not MinimapMath.inside_diamond(Vector2(2, 2), RECT), "esquina del rectángulo fuera del rombo")
	assert_true(MinimapMath.inside_diamond(Vector2(80, 40), RECT), "centro dentro")


func test_hud_has_minimap_bottom_right_that_blocks_clicks() -> void:
	var hud: Hud = (load("res://src/ui/hud.tscn") as PackedScene).instantiate()
	var mm: Control = hud.get_node("Minimap")
	assert_eq(mm.anchor_left, 1.0)
	assert_eq(mm.anchor_top, 1.0)
	assert_eq(mm.mouse_filter, Control.MOUSE_FILTER_STOP)
	hud.free()


func test_camera_polygon_is_clamped_when_outside_map() -> void:
	var corners: Array[Vector2] = [Vector2(-10, -10), Vector2(60, -10), Vector2(60, 60), Vector2(-10, 60)]
	var poly: PackedVector2Array = MinimapMath.camera_polygon(corners, SIZE, RECT)
	assert_eq(poly.size(), 4)
	assert_true(_near(poly[0], Vector2(80, 0)), "esquina superior recortada")
	assert_true(_near(poly[2], Vector2(80, 80)), "esquina inferior recortada")
	var inner: Array[Vector2] = [Vector2(10, 10), Vector2(30, 10), Vector2(30, 30), Vector2(10, 30)]
	assert_true(_near(MinimapMath.camera_polygon(inner, SIZE, RECT)[0], MinimapMath.point_to_minimap(Vector2(10, 10), SIZE, RECT)), "dentro no se mueve")
