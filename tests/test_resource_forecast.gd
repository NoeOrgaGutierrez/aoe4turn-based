extends "res://tests/base_test.gd"
## Estimación de la variación neta de reservas del turno siguiente.


func test_forecast_includes_a_deposit_without_mutating_the_live_state() -> void:
	var session := GameSession.new()
	session.data = GameData.new()
	assert_true(session.data.load_all(), "datos cargados")
	session.state = GameState.new()
	session.state.map = GameMap.create(32, 32)
	session.state.vision = Vision.create(32, 32)
	session.state.stocks["wood"] = 25

	var town_center := Building.new()
	town_center.id = session.state.new_id()
	town_center.kind = "town_center"
	town_center.size = session.data.building_size(town_center.kind)
	town_center.origin = Vector2i(10, 10)
	town_center.init_hp(session.data)
	session.state.buildings[town_center.id] = town_center

	var wood := ResourceNode.new()
	wood.id = session.state.new_id()
	wood.type = "wood"
	wood.pos = Vector2i(15, 11)
	wood.remaining = 100
	session.state.resources[wood.id] = wood

	var villager := Unit.create(session.state.new_id(), "villager", Vector2i(14, 11), session.data)
	villager.carry_type = "wood"
	villager.carry_amount = villager.carry_capacity
	var order := Order.new()
	order.type = Order.TYPE_GATHER
	order.target_resource_id = wood.id
	order.target_pos = wood.pos
	order.resource_type = wood.type
	villager.order = order
	session.state.units[villager.id] = villager
	session.state.rebuild_occupancy()

	var delta: Dictionary = session.forecast_stock_delta()

	assert_eq(delta["wood"], 10, "estima el depósito durante la resolución siguiente")
	assert_eq(session.state.stocks["wood"], 25, "no modifica las reservas reales")
	assert_eq(villager.carry_amount, villager.carry_capacity, "no modifica la carga real")
	assert_eq(session.state.resources[wood.id].remaining, 100, "no consume el recurso real")
