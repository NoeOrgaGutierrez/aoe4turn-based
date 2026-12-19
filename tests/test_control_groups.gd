extends "res://tests/base_test.gd"
## Grupos de control: contienen solo unidades propias vivas y se pueden restaurar del guardado local.


func test_assign_filters_units_and_round_trips() -> void:
	var data := GameData.new()
	data.load_all()
	var state := GameState.new()
	var own := Unit.create(1, "villager", Vector2i.ZERO, data)
	var rival := Unit.create(2, "villager", Vector2i.ZERO, data)
	rival.owner = Unit.OWNER_RIVAL
	state.units[own.id] = own
	state.units[rival.id] = rival
	var groups := ControlGroups.new()
	assert_true(groups.assign(3, [2, 1, 999] as Array[int], state, Unit.OWNER_PLAYER))
	assert_eq(groups.members(3, state, Unit.OWNER_PLAYER), [1] as Array[int])
	var restored := ControlGroups.new()
	restored.from_dict(groups.to_dict(), state, Unit.OWNER_PLAYER)
	assert_eq(restored.members(3, state, Unit.OWNER_PLAYER), [1] as Array[int])


func test_dead_or_missing_units_are_removed() -> void:
	var data := GameData.new()
	data.load_all()
	var state := GameState.new()
	var unit := Unit.create(1, "villager", Vector2i.ZERO, data)
	state.units[unit.id] = unit
	var groups := ControlGroups.new()
	groups.assign(1, [1] as Array[int], state, Unit.OWNER_PLAYER)
	unit.dead = true
	assert_eq(groups.members(1, state, Unit.OWNER_PLAYER), [] as Array[int])
	assert_eq(groups.to_dict(), {})
