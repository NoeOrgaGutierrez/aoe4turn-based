extends "res://tests/base_test.gd"


func _data() -> GameData:
	var data := GameData.new()
	assert_true(data.load_all(), "load_all: %s" % str(data.errors))
	return data


func _building(state: GameState, data: GameData, kind: String, origin: Vector2i,
		owner: String = Unit.OWNER_PLAYER) -> Building:
	var building := Building.new()
	building.id = state.new_id()
	building.kind = kind
	building.owner = owner
	building.origin = origin
	building.size = data.building_size(kind)
	building.init_hp(data, state.mods_of(owner, data))
	state.buildings[building.id] = building
	return building


func _unit(state: GameState, data: GameData, kind: String, pos: Vector2i,
		owner: String = Unit.OWNER_PLAYER) -> Unit:
	var unit := Unit.create(state.new_id(), kind, pos, data)
	unit.owner = owner
	state.units[unit.id] = unit
	return unit


func test_unidades_unicas_espanolas_se_desbloquean_y_reemplazan_su_base() -> void:
	var data := _data()

	var spanish: Array[String] = data.producible_kinds("barracks", 4, "espana")
	var russian: Array[String] = data.producible_kinds("barracks", 4, "rus")
	assert_true(spanish.has("conquistador"))
	assert_true(spanish.has("tercio"))
	assert_true(not spanish.has("musketeer"), "el conquistador ocupa su puesto")
	assert_true(not russian.has("conquistador"))
	assert_true(not russian.has("tercio"))
	assert_true(data.producible_kinds("barracks", 3, "espana").has("spearman"))
	assert_true(not data.producible_kinds("barracks", 3, "espana").has("tercio"))


func test_produccion_de_unidades_unicas_esta_restringida_a_espana() -> void:
	var data := _data()
	var state := GameState.new()
	state.map = GameMap.create(32, 32)
	state.ages["player"] = 4
	state.civs["player"] = "espana"
	state.ages["rival"] = 4
	state.civs["rival"] = "rus"
	state.stocks["food"] = 1000
	state.stocks["wood"] = 1000
	state.stocks["gold"] = 1000
	state.rival_stocks["food"] = 1000
	state.rival_stocks["wood"] = 1000
	state.rival_stocks["gold"] = 1000
	_building(state, data, "town_center", Vector2i(1, 1))
	var spanish_barracks := _building(state, data, "barracks", Vector2i(8, 1))
	var russian_barracks := _building(state, data, "barracks", Vector2i(1, 10), Unit.OWNER_RIVAL)

	assert_eq(Building.can_queue(state, data, spanish_barracks, "conquistador"), "")
	assert_eq(Building.can_queue(state, data, spanish_barracks, "tercio"), "")
	assert_eq(Building.can_queue(state, data, russian_barracks, "conquistador"), "not_producible")
	assert_eq(Building.can_queue(state, data, russian_barracks, "tercio"), "not_producible")

	var spanish_orders: Array[Dictionary] = OrderList.for_selection(state, data, [], spanish_barracks.id, false)
	var russian_orders: Array[Dictionary] = OrderList.for_selection(state, data, [], russian_barracks.id, false,
			Unit.OWNER_RIVAL)
	assert_true(_has_order(spanish_orders, "train:conquistador"))
	assert_true(_has_order(spanish_orders, "train:tercio"))
	assert_true(not _has_order(russian_orders, "train:conquistador"))
	assert_true(not _has_order(russian_orders, "train:tercio"))


func test_mision_puerto_espanola_es_un_deposito_unico_de_comida_y_oro() -> void:
	var data := _data()
	assert_true(data.buildable_kinds("espana").has("mission_harbor"))
	assert_true(not data.buildable_kinds("rus").has("mission_harbor"))
	assert_true(data.accepts_type("mission_harbor", "food"))
	assert_true(data.accepts_type("mission_harbor", "gold"))
	assert_true(not data.accepts_type("mission_harbor", "wood"))
	assert_eq(data.kind_age("mission_harbor"), 3)
	assert_eq(data.building_size("mission_harbor"), Vector2i(3, 3))

	var state := GameState.new()
	state.map = GameMap.create(32, 32)
	state.civs["player"] = "rus"
	var worker := _unit(state, data, "villager", Vector2i(5, 5))
	assert_eq(Building.can_build(state, data, worker.id, "mission_harbor", Vector2i(10, 10)), "not_buildable")

	state.civs["player"] = "espana"
	_building(state, data, "mission_harbor", Vector2i(15, 15))
	assert_eq(Building.can_build(state, data, worker.id, "mission_harbor", Vector2i(10, 10)), "unique_limit")


func test_mision_puerto_activa_rutas_espanolas_como_otro_deposito() -> void:
	var data := _data()
	var state := GameState.new()
	state.map = GameMap.create(48, 40)
	state.civs["player"] = "espana"
	state.stocks["gold"] = 0
	_building(state, data, "town_center", Vector2i(1, 1))
	var harbor := _building(state, data, "mission_harbor", Vector2i(20, 1))
	var mine := _building(state, data, "mining_camp", Vector2i(1, 20))
	for i in 12:
		_unit(state, data, "villager", Vector2i(8 + i, 15))
	state.rebuild_occupancy()

	var events: Array[Dictionary] = TurnResolver.resolve(state, data)

	assert_eq(state.stocks["gold"], 20, "dos rutas válidas ingresan 10 de oro cada una")
	var route_depots: Array[int] = []
	for event in events:
		if event.get("type") == "trade_route_income":
			route_depots.append(int(event["depot_id"]))
	assert_true(route_depots.has(harbor.id), "la Misión-puerto cuenta como depósito de ruta")
	assert_true(route_depots.has(mine.id), "el depósito minero conserva las rutas")


func _has_order(entries: Array[Dictionary], id: String) -> bool:
	for entry in entries:
		if String(entry["id"]) == id:
			return true
	return false
