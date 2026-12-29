extends "res://tests/base_test.gd"
## Orden de capas del mapa (bug #160): suelo (con su niebla) → entidades.


func test_ground_is_below_entities() -> void:
	var v := IsoMapView.new()
	v._ready()
	assert_true(v.ground.get_index() < v.drawer.get_index(), "las entidades van sobre el suelo y la niebla")
	assert_eq(v.ground.z_index, v.drawer.z_index, "sin z_index que invierta el orden")
	v.free()
