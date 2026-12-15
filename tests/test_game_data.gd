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
	assert_eq(d.initial_villagers(), 3)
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
	assert_true(not d.can_produce("farm", "villager"))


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


func test_house_data() -> void:
	var d := _data()
	assert_eq(d.building_size("house"), Vector2i(2, 2))
	assert_eq(d.building_cost("house"), {"wood": 50})
	assert_eq(d.build_effort("house"), 6)
	assert_eq(d.building_population("house"), 5)
	assert_eq(d.building_population("town_center"), 5)
	assert_eq(d.max_builders("house"), 6)
	assert_true(d.is_buildable("house"))
	assert_true(not d.is_buildable("town_center"))
	assert_eq(d.population_cap(), 200)
	assert_eq(d.initial_villagers(), 3)


func test_accepts_data() -> void:
	var d := _data()
	assert_eq(d.accepts("town_center"), ["food", "wood", "gold", "stone"])
	assert_eq(d.accepts("lumber_camp"), ["wood"])
	assert_eq(d.accepts("mill"), ["food"])
	assert_eq(d.accepts("mining_camp"), ["gold", "stone"])
	assert_eq(d.accepts("house"), [])
	assert_eq(d.accepts("no_existe"), [])
	assert_true(d.accepts_type("lumber_camp", "wood"))
	assert_true(not d.accepts_type("lumber_camp", "gold"))
	assert_true(d.accepts_type("mining_camp", "stone"))
	assert_true(not d.accepts_type("house", "wood"))
	assert_true(d.accepts_type("town_center", "food"))


func test_camp_data() -> void:
	var d := _data()
	for k in ["lumber_camp", "mill", "mining_camp"]:
		assert_eq(d.building_size(k), Vector2i(2, 2), k)
		assert_eq(d.building_cost(k), {"wood": 100}, k)
		assert_eq(d.build_effort(k), 4, k)
		assert_eq(d.max_builders(k), 4, k)
		assert_eq(d.building_population(k), 0, k)
		assert_true(d.is_buildable(k), k)


func test_buildable_kinds_sorted() -> void:
	var d := _data()
	assert_eq(d.buildable_kinds(), ["farm", "house", "lumber_camp", "mill", "mining_camp"])
	var s := GameSession.new()
	assert_eq(s.buildable_kinds(), [] as Array[String], "sin datos")
	s.data = d
	assert_eq(s.buildable_kinds(), d.buildable_kinds(), "contrato de sesión")


func test_accepts_validation() -> void:
	_invalid(func(d: GameData) -> void: d.buildings["mill"]["accepts"] = "food", "no es array")
	_invalid(func(d: GameData) -> void: d.buildings["mill"]["accepts"] = ["oro_raro"], "recurso desconocido")
	_invalid(func(d: GameData) -> void: d.buildings["mill"]["accepts"] = ["food", "food"], "repetidos")
	_invalid(func(d: GameData) -> void: d.buildings["mill"]["accepts"] = [3], "no es string")


func test_house_validation() -> void:
	_invalid(func(d: GameData) -> void: d.buildings["house"]["size"] = [0, 2], "size 0")
	_invalid(func(d: GameData) -> void: d.buildings["house"]["cost"] = {}, "coste vacío")
	_invalid(func(d: GameData) -> void: d.buildings["house"].erase("cost"), "buildable sin cost")
	_invalid(func(d: GameData) -> void: d.buildings["house"]["cost"] = {"oro_raro": 5}, "recurso desconocido")
	_invalid(func(d: GameData) -> void: d.buildings["house"]["cost"] = {"wood": 0}, "cantidad 0")
	_invalid(func(d: GameData) -> void: d.buildings["house"]["effort"] = 0, "effort 0")
	_invalid(func(d: GameData) -> void: d.buildings["house"]["effort"] = 0, "effort 0 (max_builders)")
	_invalid(func(d: GameData) -> void: d.buildings["house"]["population"] = -1, "population negativa")
	_invalid(func(d: GameData) -> void: d.config["population_cap"] = 0, "population_cap 0")
	_invalid(func(d: GameData) -> void: d.config["initial_villagers"] = 6, "aldeanos > población máxima")


func test_farm_data() -> void:
	var d := _data()
	assert_eq(d.building_size("farm"), Vector2i(3, 3))
	assert_eq(d.building_cost("farm"), {"wood": 60})
	assert_eq(d.build_effort("farm"), 3)
	assert_eq(d.max_builders("farm"), 3)
	assert_eq(d.building_population("farm"), 0)
	assert_true(d.is_buildable("farm"))
	assert_eq(d.place_near("farm"), [] as Array[String])
	assert_true(d.is_walkable_building("farm"))
	assert_true(not d.is_walkable_building("mill"))
	assert_eq(d.food_rate("farm"), 2)
	assert_eq(d.workers("farm"), 1)
	assert_true(d.is_farm("farm"))
	assert_true(not d.is_farm("mill"))
	assert_eq(d.place_near("mill"), [] as Array[String])
	assert_eq(d.food_rate("mill"), 0)
	assert_eq(d.workers("no_existe"), 0)


func test_vision_data() -> void:
	var d := _data()
	assert_eq(d.vision_radius("villager"), 4)
	assert_eq(d.vision_radius("scout"), 8)
	assert_eq(d.vision_radius("town_center"), 8)
	for k in ["house", "lumber_camp", "mill", "mining_camp", "farm"]:
		assert_eq(d.vision_radius(k), 3, k)
	assert_eq(d.site_vision(), 2)
	assert_eq(d.initial_scouts(), 1)
	assert_true(d.can_work("villager"))
	assert_true(not d.can_work("scout"))
	assert_true(d.move_per_turn("scout") >= 2 * d.move_per_turn("villager"), "SC-003")
	assert_eq(d.carry_capacity("scout"), 0)
	for b in d.buildings:
		assert_true(not d.can_produce(String(b), "scout"), String(b))


func test_vision_validation() -> void:
	_invalid(func(d: GameData) -> void: d.units["villager"]["vision"] = 0, "vision 0")
	_invalid(func(d: GameData) -> void: d.buildings["house"]["vision"] = 1.5, "vision no entera")
	_invalid(func(d: GameData) -> void: d.buildings["farm"].erase("vision"), "edificio sin vision")
	_invalid(func(d: GameData) -> void: d.units["scout"]["can_work"] = "si", "can_work no booleano")
	_invalid(func(d: GameData) -> void: d.units["scout"]["can_work"] = true, "scout trabaja")
	_invalid(func(d: GameData) -> void: d.units["scout"]["move_per_turn"] = 7, "scout < 2x aldeano")
	_invalid(func(d: GameData) -> void: d.units["scout"]["carry_capacity"] = 5, "scout carga")
	_invalid(func(d: GameData) -> void: d.buildings["town_center"]["produces"].append("scout"), "edificio produce scout")


func test_movement_data() -> void:
	var d := _data()
	assert_eq(d.move_per_turn("villager"), 4.0)
	assert_eq(d.move_per_turn("scout"), 8.0)
	for k in ["villager", "scout"]:
		assert_eq(d.radius(k), 0.2, k)
		assert_eq(d.reach(k), 0.6, k)
	assert_eq(d.nav_subdivision(), 4)
	assert_eq(d.obstacle_inset(), 0.25)
	assert_eq(d.resource_radius(), 0.3)
	assert_true(d.obstacle_inset() >= d.radius("villager"), "invariante obstacle_inset >= radius")


func test_movement_validation() -> void:
	_invalid(func(d: GameData) -> void: d.units["villager"]["radius"] = 0, "radius 0")
	_invalid(func(d: GameData) -> void: d.units["villager"]["radius"] = 0.5, "radius >= 0.5")
	_invalid(func(d: GameData) -> void: d.units["villager"].erase("radius"), "sin radius")
	_invalid(func(d: GameData) -> void: d.units["villager"]["reach"] = 0.1, "reach < radius")
	_invalid(func(d: GameData) -> void: d.units["scout"]["move_per_turn"] = 0, "move_per_turn 0")
	_invalid(func(d: GameData) -> void: d.config["obstacle_inset"] = 0.1, "obstacle_inset < radius")
	_invalid(func(d: GameData) -> void: d.config["nav_subdivision"] = 0, "nav_subdivision 0")
	_invalid(func(d: GameData) -> void: d.config.erase("resource_radius"), "sin resource_radius")


func test_farm_validation() -> void:
	_invalid(func(d: GameData) -> void: d.buildings["farm"]["place_near"] = "mill", "no es array")
	_invalid(func(d: GameData) -> void: d.buildings["farm"]["place_near"] = ["no_existe"], "tipo inexistente")
	_invalid(func(d: GameData) -> void: d.buildings["farm"]["place_near"] = ["mill", "mill"], "repetidos")
	_invalid(func(d: GameData) -> void: d.buildings["farm"]["food_rate"] = 0, "food_rate 0")
	_invalid(func(d: GameData) -> void: d.buildings["farm"]["workers"] = 0, "workers 0")
	_invalid(func(d: GameData) -> void: d.buildings["farm"].erase("workers"), "food_rate sin workers")
	_invalid(func(d: GameData) -> void: d.buildings["farm"].erase("food_rate"), "workers sin food_rate")
