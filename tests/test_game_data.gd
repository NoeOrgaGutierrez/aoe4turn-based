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
