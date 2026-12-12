extends "res://tests/base_test.gd"
## Tests de 006 (US6): efectos de polvo, astillas y chispas, reducidos en web (FR-029).


func _w(c: Vector2i) -> Vector2:
	return Vector2((c.x - c.y) * 32.0, (c.x + c.y) * 16.0)


func _gather(rtype: String) -> Array[Dictionary]:
	return [{"type": "gathered", "unit_id": 1, "resource_id": 3, "resource_type": rtype, "amount": 10,
		"pos": Vector2i(4, 4)}]


func _effect_types(events: Array[Dictionary]) -> Array:
	var a := TurnAnimator.build(events, _w, "normal", 1.0)
	a.advance(a.duration)
	return a.active_effects().map(func(e: Dictionary) -> String: return e["type"])


func test_chop_gives_chips_and_mine_gives_sparks() -> void:
	assert_eq(_effect_types(_gather("wood")), ["chips"])
	assert_eq(_effect_types(_gather("gold")), ["sparks"])
	assert_eq(_effect_types(_gather("stone")), ["sparks"])
	assert_eq(_effect_types(_gather("food")), [], "bayas sin efecto")


func test_built_house_gives_dust() -> void:
	var ev: Array[Dictionary] = [{"type": "built", "unit_id": 1, "pos": Vector2i(2, 2)}]
	assert_eq(_effect_types(ev), ["dust"])


func test_particles_fade_and_are_deterministic() -> void:
	for type in WorldEffects.TYPES:
		var a: Array[Dictionary] = WorldEffects.particles(type, 0.3)
		assert_eq(a.size(), WorldEffects.particle_count(type, false))
		assert_eq(a, WorldEffects.particles(type, 0.3), "mismo progreso, mismas partículas")
		assert_true((a[0]["color"] as Color).a > (WorldEffects.particles(type, 0.9)[0]["color"] as Color).a,
			"se desvanece")


func test_reduced_has_fewer_particles() -> void:
	for type in WorldEffects.TYPES:
		var full: int = WorldEffects.particle_count(type, false)
		var red: int = WorldEffects.particle_count(type, true)
		assert_true(red >= 1 and red < full, "web: menos partículas de %s" % type)
		assert_eq(WorldEffects.particles(type, 0.5, true).size(), red)


func test_unknown_type_is_empty() -> void:
	assert_true(WorldEffects.particles("nada", 0.5).is_empty())
	assert_eq(WorldEffects.type_for_action("berries"), "")
