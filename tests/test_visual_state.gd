extends "res://tests/base_test.gd"
## Tests de 006 (etapas visuales). Umbrales leídos de data/visual_states.json.


func _vs() -> VisualState:
	var v := VisualState.load_default()
	assert_eq(v.error, "", "datos de estados visuales válidos")
	return v


func test_resource_stages() -> void:
	var v := _vs()
	assert_eq(v.resource_stage("gold", 100, 100), "full")
	assert_eq(v.resource_stage("gold", 60, 100), "half")
	assert_eq(v.resource_stage("gold", 20, 100), "low")
	assert_eq(v.resource_stage("gold", 0, 100), "depleted")
	assert_eq(v.resource_stage("tree", 0, 100), "stump")
	assert_eq(v.resource_stage("tree", 100, 100), "full")


func test_resource_threshold_edge() -> void:
	var v := _vs()
	# justo en el umbral -> etapa de mayor vaciado
	assert_eq(v.resource_stage("gold", 67, 100), "half")
	assert_eq(v.resource_stage("gold", 68, 100), "full")
	assert_eq(v.resource_stage("gold", 34, 100), "low")
	assert_eq(v.resource_stage("gold", 35, 100), "half")


func test_build_stages() -> void:
	var v := _vs()
	assert_eq(v.build_stage("house", 0, 10, false), 0)
	assert_eq(v.build_stage("house", 5, 10, false), 1)
	assert_eq(v.build_stage("house", 9, 10, false), 2)
	assert_eq(v.build_stage("house", 10, 10, true), 3, "terminado")
	assert_eq(v.build_stage("house", 0, 0, false), 0, "esfuerzo 0 no divide")


func test_build_threshold_edge() -> void:
	var v := _vs()
	# 0.34 y 0.67 exactos pertenecen a la etapa de menor progreso
	assert_eq(v.build_stage("house", 34, 100, false), 0)
	assert_eq(v.build_stage("house", 35, 100, false), 1)
	assert_eq(v.build_stage("house", 67, 100, false), 1)
	assert_eq(v.build_stage("house", 68, 100, false), 2)


func test_damage_level() -> void:
	var v := VisualState.load_default()
	assert_eq(v.damage_level(100, 100), 0, "entero")
	assert_eq(v.damage_level(68, 100), 0, "por encima del primer umbral")
	assert_eq(v.damage_level(60, 100), 1, "tocado")
	assert_eq(v.damage_level(20, 100), 2, "ardiendo")
	assert_eq(v.damage_level(0, 100), 3, "ruinas")
	assert_eq(v.damage_level(0, 0), 0, "sin vida conocida no hay daño")


func test_barrier_pieces() -> void:
	assert_eq(VisualState.barrier_pieces(0), [6, 8, 2] as Array[int], "suelta: a lo largo de x")
	assert_eq(VisualState.barrier_pieces((1 << 0) | (1 << 4)), [0, 9, 4] as Array[int], "a lo largo de y")
	assert_eq(VisualState.barrier_pieces((1 << 2) | (1 << 4) | (1 << 7)), [7, 8, 2, 4] as Array[int], "de atrás adelante")


func test_farm_stages() -> void:
	var v := _vs()
	assert_eq(v.farm_stage(0.0), "planted")
	assert_eq(v.farm_stage(0.5), "growing")
	assert_eq(v.farm_stage(1.0), "ready")
	assert_eq(v.farm_stage(0.34), "planted", "borde en la etapa baja")
	assert_eq(v.farm_stage(0.67), "growing")
	assert_eq(v.farm_stage(1.0, true), "depleted")


func test_thresholds_come_from_data() -> void:
	var v := VisualState.new()
	var ok := v.load_rules({
		"resource_stages": {"default": {"half": 0.8, "low": 0.2}},
		"build_stages": {"default": [0.5]},
		"farm_stages": {"thresholds": [0.1, 0.9]},
		"damage_stages": [0.5],
		"rest_sequence": [0, 1],
		"turn_animation": {"normal": 2.0, "fast": 1.0, "skip": 0.0},
	})
	assert_true(ok, "reglas personalizadas válidas: %s" % v.error)
	assert_eq(v.resource_stage("gold", 75, 100), "half")
	assert_eq(v.build_stage("house", 6, 10, false), 1)
	assert_eq(v.build_stage("house", 5, 10, false), 0, "borde 0.5")
	assert_eq(v.turn_duration("normal"), 2.0)


func test_invalid_rules_rejected() -> void:
	var v := VisualState.new()
	assert_true(not v.load_rules({}), "vacío rechazado")
	assert_true(not v.load_rules({
		"resource_stages": {"default": {"half": 0.2, "low": 0.8}},
		"build_stages": {"default": [0.34]},
		"farm_stages": {"thresholds": [0.3, 0.6]},
		"damage_stages": [0.5],
		"turn_animation": {"normal": 1.5, "fast": 0.5, "skip": 0.0},
	}), "half <= low rechazado")
	assert_true(not v.load_rules({
		"resource_stages": {"default": {"half": 0.67, "low": 0.34}},
		"build_stages": {"default": [0.7, 0.3]},
		"farm_stages": {"thresholds": [0.3, 0.6]},
		"damage_stages": [0.5],
		"turn_animation": {"normal": 1.5, "fast": 0.5, "skip": 0.0},
	}), "umbrales no crecientes rechazados")


func test_turn_durations() -> void:
	var v := _vs()
	assert_eq(v.turn_duration("normal"), 1.5)
	assert_eq(v.turn_duration("fast"), 0.5)
	assert_eq(v.turn_duration("skip"), 0.0)
