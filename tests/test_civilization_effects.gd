extends "res://tests/base_test.gd"


func _data() -> GameData:
	var data := GameData.new()
	assert_true(data.load_all(), "load_all: %s" % str(data.errors))
	return data


func _state(data: GameData, width: int = 32, height: int = 24) -> GameState:
	var state := GameState.new()
	state.options = TroopTurns.TOGETHER.duplicate()
	state.map = GameMap.create(width, height)
	return state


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
	state.mods_of(owner, data).apply_to_unit(unit)
	state.units[unit.id] = unit
	return unit


func test_vision_add_alarga_vision_real_de_caballeria() -> void:
	var data := _data()
	var state := _state(data)
	var horseman := _unit(state, data, "horseman", Vector2i(10, 10))
	var scout := _unit(state, data, "scout", Vector2i(2, 2))
	state.vision = Vision.create(state.map.width, state.map.height)

	data.civs_data["francia"]["effects"] = [{"type": "vision_add", "target": "scout", "value": 1},
		{"type": "vision_add", "target": "cavalry", "value": 1}]
	Progress.assign_civs(state, data, "francia", "")

	assert_eq(horseman.vision_bonus, 1)
	assert_true(state.vision.is_visible(Vector2i(17, 10)), "radio base 6 + 1")
	assert_true(not state.vision.is_visible(Vector2i(18, 10)), "no supera radio 7")
	assert_eq(scout.vision_bonus, 1)
	assert_true(state.vision.is_visible(Vector2i(11, 2)), "explorador con radio 9")
	assert_true(not state.vision.is_visible(Vector2i(12, 2)), "explorador no supera radio 9")


func test_production_slot_se_desbloquea_en_edad_cuatro() -> void:
	var data := _data()
	for age in [3, 4]:
		var state := _state(data)
		state.ages["player"] = age
		state.civs["player"] = "otomanos"
		state.stocks["food"] = 10000
		state.stocks["wood"] = 10000
		var barracks := _building(state, data, "barracks", Vector2i(2, 2))
		for i in 12:
			_add_house(state, data, Vector2i(-10 - i * 3, -10))
		for i in 5:
			barracks.queue.append({"unit_kind": "clubman", "cost": {}, "remaining": 1})
		var capacity: int = state.mods_of("player", data).queue_capacity("barracks", data.queue_capacity("barracks"))
		var reason: String = Building.can_queue(state, data, barracks, "clubman")
		assert_eq(capacity, 5 + (1 if age == 4 else 0), "capacidad en edad %d" % age)
		assert_eq(reason == "", age == 4, "edad %d, motivo %s, población %s" % [age, reason,
			str(Population.current(state, "player"))])


func _add_house(state: GameState, data: GameData, origin: Vector2i) -> void:
	_building(state, data, "house", origin)


func test_charge_multiplica_el_golpe_si_recorrio_cuatro_casillas() -> void:
	var data := _data()
	var state := _state(data)
	state.civs["player"] = "francia"
	var horseman := _unit(state, data, "horseman", Vector2i(5, 5))
	var target := _unit(state, data, "villager", Vector2i(10, 5), Unit.OWNER_RIVAL)
	var order := Order.new()
	order.type = Order.TYPE_ATTACK
	order.target_unit_id = target.id
	order.target_pos = target.pos
	horseman.order = order

	var events: Array[Dictionary] = TurnResolver.resolve(state, data)

	var charge_hit: Dictionary = {}
	for event in events:
		if event.get("type") == "attacked" and int(event.get("attacker_id", -1)) == horseman.id:
			charge_hit = event
	assert_eq(charge_hit.get("damage", 0), 22, "9 de ataque × 1,25 por cada uno de los dos jinetes tras recorrer 4 casillas")
	assert_eq(horseman.steps_moved_this_turn, 4)


func test_hunt_bounty_entrega_oro_al_agotar_un_bisonte() -> void:
	var data := _data()
	var state := _state(data)
	state.civs["player"] = "rus"
	var villager := _unit(state, data, "villager", Vector2i(5, 5))
	var bison := ResourceNode.new()
	bison.id = state.new_id()
	bison.type = "food"
	bison.kind = "bison"
	bison.pos = Vector2i(6, 5)
	bison.remaining = 1
	state.resources[bison.id] = bison
	state.rebuild_occupancy()
	var order := Order.new()
	order.type = Order.TYPE_GATHER
	order.target_resource_id = bison.id
	order.target_pos = bison.pos
	order.resource_type = "food"
	villager.order = order

	var events: Array[Dictionary] = TurnResolver.resolve(state, data)

	assert_eq(state.stocks["gold"], 60)
	assert_eq(state.hunt_points["player"], 60, "suma al contador de recompensa")
	var bounty_found: bool = false
	for event in events:
		bounty_found = bounty_found or event.get("type") == "hunt_bounty"
	assert_true(bounty_found)


func test_trade_route_genera_oro_con_tope_de_diez_aldeanos() -> void:
	var data := _data()
	var state := _state(data, 40, 24)
	data.civs_data["francia"]["effects"] = [{"type": "trade_route", "target": "all", "value": 1, "min_distance": 12,
		"max_villagers": 10}]
	state.civs["player"] = "francia"
	_building(state, data, "town_center", Vector2i(1, 1))
	_building(state, data, "mining_camp", Vector2i(20, 1))
	for i in 12:
		_unit(state, data, "villager", Vector2i(5 + i, 12))
	state.rebuild_occupancy()

	var events: Array[Dictionary] = TurnResolver.resolve(state, data)

	assert_eq(state.stocks["gold"], 10)
	var route_events: Array[Dictionary] = []
	for event in events:
		if event.get("type") == "trade_route_income":
			route_events.append(event)
	assert_eq(route_events.size(), 1)
	assert_eq(route_events[0]["villagers"], 10)


func test_relocate_reubica_campamento_en_un_turno_por_un_cuarto_del_coste() -> void:
	var data := _data()
	var session := GameSession.new()
	session.data = data
	session.state = _state(data)
	session.state.civs["player"] = "mongolia"
	session.state.stocks["wood"] = 200
	var camp := _building(session.state, data, "lumber_camp", Vector2i(2, 2))
	var orders: Array[Dictionary] = OrderList.for_selection(session.state, data, [], camp.id, false)
	var relocate_order: Dictionary = {}
	for item in orders:
		if item["id"] == "relocate":
			relocate_order = item
	assert_true(relocate_order["description"].contains("25 % del coste"))
	session.state.rebuild_occupancy()
	var destination := Vector2i(14, 14)

	assert_true(session.can_relocate(camp.id, destination)["ok"])
	assert_true(session.relocate_building(camp.id, destination))
	assert_eq(session.state.stocks["wood"], 175)
	var events: Array[Dictionary] = TurnResolver.resolve(session.state, data)

	assert_eq(camp.origin, destination)
	var relocation_found: bool = false
	for event in events:
		relocation_found = relocation_found or event.get("type") == "relocated"
	assert_true(relocation_found)
	assert_eq(session.state.map.blocked.has(Vector2i(2, 2)), false)
	assert_true(session.state.map.blocked.has(destination))


func test_dynasty_choice_se_guarda_y_aplica_sus_efectos() -> void:
	var data := _data()
	var state := _state(data)
	state.civs["player"] = "china"
	var town_center := _building(state, data, "town_center", Vector2i(2, 2))

	town_center.monument_age = 2
	var events: Array[Dictionary] = Progress.finish_monument(state, data, town_center)

	assert_eq(events[0]["type"], "age_advanced")
	assert_eq(events[1]["type"], "dynasty_choice_required")
	assert_true(not Progress.select_dynasty(state, data, "player", "invalid"))
	assert_true(Progress.select_dynasty(state, data, "player", "zhou"))
	assert_eq(state.mods_of("player", data).gather_permille("food"), 1188)
	var restored: GameState = GameState.from_dict(state.to_dict(), data)
	assert_eq(restored.dynasty_choices["player"]["2"], "zhou")
	assert_eq(restored.mods_of("player", data).gather_permille("food"), 1188)


func test_validador_rechaza_parametros_invalidos_de_efectos_nuevos() -> void:
	var invalid_effects: Array[Dictionary] = [
		{"type": "vision_add", "target": "unknown", "value": 1},
		{"type": "production_slot", "target": "unknown", "value": 1, "from_age": 4},
		{"type": "charge", "target": "cavalry", "value": 1.25, "min_steps": 0},
		{"type": "hunt_bounty", "target": "unknown", "value": 20},
		{"type": "trade_route", "target": "all", "value": 1, "min_distance": 0, "max_villagers": 10},
		{"type": "relocate", "target": "all", "value": 2, "turns": 1},
		{"type": "dynasty_choice", "target": "all", "value": 1, "choices": []},
	]
	for effect in invalid_effects:
		var data := _data()
		data.civs_data["francia"]["effects"] = [effect]
		assert_true(not ProgressData.validate(data).is_empty(), String(effect["type"]))
