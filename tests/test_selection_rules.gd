extends "res://tests/base_test.gd"
## Reglas puras de selección: alternar ids y limitar el doble clic a unidades visibles del mismo dueño y tipo.


func test_toggle_adds_and_removes_ids() -> void:
	assert_eq(SelectionRules.toggle([1, 2] as Array[int], [2, 3] as Array[int]), [1, 3] as Array[int])


func test_same_kind_uses_only_visible_living_owned_units() -> void:
	var data := GameData.new()
	data.load_all()
	var state := GameState.new()
	for values in [[1, "villager", "player"], [2, "villager", "player"],
			[3, "scout", "player"], [4, "villager", "rival"]]:
		var unit: Unit = Unit.create(int(values[0]), String(values[1]), Vector2i.ZERO, data)
		unit.owner = String(values[2])
		state.units[unit.id] = unit
	state.units[2].dead = true
	assert_eq(SelectionRules.same_kind(state, [1, 2, 3, 4] as Array[int], 1, Unit.OWNER_PLAYER),
		[1] as Array[int])
	assert_eq(SelectionRules.same_kind(state, [1, 2, 3, 4] as Array[int], 4, Unit.OWNER_PLAYER),
		[] as Array[int])
