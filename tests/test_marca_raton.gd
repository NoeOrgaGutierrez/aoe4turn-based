extends "res://tests/base_test.gd"
## La marca del ratón sobre un edificio sigue las casillas que ocupa.


func test_la_huella_abarca_justo_sus_casillas() -> void:
	var v := IsoMapView.new()
	v._ready()
	for size: Vector2i in [Vector2i.ONE, Vector2i(2, 2), Vector2i(3, 3), Vector2i(4, 2)]:
		var origin := Vector2i(10, 12)
		var edge: PackedVector2Array = v.footprint(origin, size)
		for x in range(origin.x - 1, origin.x + size.x + 1):
			for y in range(origin.y - 1, origin.y + size.y + 1):
				var c := Vector2i(x, y)
				assert_eq(Geometry2D.is_point_in_polygon(v.cell_to_world(c), edge), Rect2i(origin, size).has_point(c),
						"casilla %s con tamaño %s" % [c, size])
	v.free()
