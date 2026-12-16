extends "res://tests/base_test.gd"
## Orden de capas del mapa (bug #160): terreno → niebla → entidades.


func test_fog_is_between_terrain_and_entities() -> void:
	var v := IsoMapView.new()
	v._ready()
	for lv in v.levels:
		assert_true(lv.get_index() < v.fog.get_index(), "la niebla va sobre el terreno de cada altura")
	for i in range(1, v.levels.size()):
		assert_true(v.levels[i - 1].get_index() < v.levels[i].get_index(), "cada altura se dibuja sobre la anterior")
	assert_true(v.fog.get_index() < v.drawer.get_index(), "las entidades van sobre la niebla")
	assert_eq(v.fog.z_index, v.drawer.z_index, "sin z_index que invierta el orden")
	v.free()
