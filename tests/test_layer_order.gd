extends "res://tests/base_test.gd"
## Orden de capas del mapa (bug #160) y niebla pintada en el suelo (#210): terreno con niebla → entidades.


func test_la_niebla_va_en_el_suelo_y_las_entidades_encima() -> void:
	var v := IsoMapView.new()
	v._ready()
	for i in range(1, v.levels.size()):
		assert_true(v.levels[i - 1].get_index() < v.levels[i].get_index(), "cada altura se dibuja sobre la anterior")
	for lv in v.levels:
		assert_true(lv.get_index() < v.drawer.get_index(), "las entidades van sobre el suelo")
	for h in v.ground_layers:
		var gl: TileMapLayer = v.ground_layers[h]
		assert_true(gl.material is ShaderMaterial, "el suelo de la altura %d lleva el shader de la niebla" % h)
		assert_eq((gl.material as ShaderMaterial).shader, FogLayer.SHADER)
		assert_eq(float((gl.material as ShaderMaterial).get_shader_parameter("lift")), float(h * ReliefShape.LEVEL_PX),
			"y sabe cuánto sube su capa")
		for fl: TileMapLayer in (v.fringe_layers[h] as Dictionary).values():
			assert_true(fl.material is ShaderMaterial, "los bordes de terreno también")
	for h in v.ramp_layers:
		assert_true((v.ramp_layers[h] as TileMapLayer).material is ShaderMaterial, "y las rampas")
	v.free()
