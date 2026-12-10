extends "res://tests/base_test.gd"


func _data() -> GameData:
	var d := GameData.new()
	assert_true(d.load_all(), "load_all: %s" % str(d.errors))
	return d


func test_unit_params() -> void:
	var d := _data()
	assert_eq(d.move_per_turn("villager"), 4)
	assert_eq(d.carry_capacity("villager"), 10)
	for t in GameData.RESOURCE_TYPES:
		assert_eq(d.gather_rate("villager", t), 5, t)


func test_resource_amounts() -> void:
	var d := _data()
	assert_eq(d.resource_amount("wood"), 100)
	assert_eq(d.resource_amount("food"), 100)
	assert_eq(d.resource_amount("gold"), 800)
	assert_eq(d.resource_amount("stone"), 800)


func test_building_and_config() -> void:
	var d := _data()
	assert_eq(d.building_size("town_center"), Vector2i(3, 3))
	assert_eq(d.map_size(), Vector2i(64, 64))
	assert_eq(d.initial_villagers(), 6)
	for t in GameData.RESOURCE_TYPES:
		assert_eq(d.initial_stocks()[t], 200, t)


func test_missing_dir_reports_errors() -> void:
	var d := GameData.new()
	assert_true(not d.load_all("res://no_existe"))
	assert_true(not d.errors.is_empty())


func test_production_data() -> void:
	var d := _data()
	assert_eq(d.unit_cost("villager"), {"food": 50})
	assert_eq(d.train_turns("villager"), 2)
	assert_eq(d.queue_capacity("town_center"), 5)
	assert_true(d.can_produce("town_center", "villager"))
	assert_true(not d.can_produce("town_center", "arquero"))
	assert_true(not d.can_produce("granja", "villager"))


func _invalid(mutate: Callable, msg: String) -> void:
	var d := _data()
	mutate.call(d)
	assert_true(not d.validate(), msg)


func test_production_validation() -> void:
	_invalid(func(d: GameData) -> void: d.units["villager"]["cost"] = {}, "coste vacío")
	_invalid(func(d: GameData) -> void: d.units["villager"]["cost"] = {"oro_raro": 5}, "recurso desconocido")
	_invalid(func(d: GameData) -> void: d.units["villager"]["cost"] = {"food": 0}, "cantidad 0")
	_invalid(func(d: GameData) -> void: d.units["villager"]["cost"] = {"food": -3}, "cantidad negativa")
	_invalid(func(d: GameData) -> void: d.units["villager"]["train_turns"] = 0, "train_turns 0")
	_invalid(func(d: GameData) -> void: d.buildings["town_center"]["queue_capacity"] = 0, "capacidad 0")
	_invalid(func(d: GameData) -> void: d.buildings["town_center"]["produces"] = ["fantasma"], "unidad inexistente")
