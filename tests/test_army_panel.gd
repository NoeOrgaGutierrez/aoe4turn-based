extends "res://tests/base_test.gd"
## Recuento del ejército (`ArmyPanel.rows`): qué cuenta, qué espera órdenes y qué se entrena.


func test_counts_own_military_by_kind() -> void:
	var data := GameData.new()
	assert_true(data.load_all(), "datos cargados")
	var state := GameState.new()
	state.map = GameMap.create(40, 40)
	var made: Array[Unit] = []
	for kind: String in ["archer", "spearman", "spearman", "villager", "scout", "spearman"]:
		var u: Unit = Unit.create(state.new_id(), kind, Vector2i(5, 5), data)
		state.units[u.id] = u
		made.append(u)
	made[1].hp = made[1].max_hp / 2
	made[2].guard = "hold"
	made[5].owner = "rival"
	var b := Building.new()
	b.id = state.new_id()
	b.kind = "barracks"
	b.queue = [{"unit_kind": "archer"}, {"unit_kind": "swordsman", "count": 2}, {"unit_kind": "villager"}, {"tech": "x"}]
	state.buildings[b.id] = b
	var rows: Array[Dictionary] = ArmyPanel.rows(state, data, "player")
	assert_eq(rows.map(func(r: Dictionary) -> Array: return [r["kind"], r["count"], r["idle"], r["training"]]),
		[["spearman", 2, 1, 0], ["archer", 1, 1, 1], ["swordsman", 0, 0, 2]])
	assert_true(absf(float(rows[0]["hp"]) - 0.75) < 0.02, "la vida es la de todos juntos")
	assert_eq(rows[0]["ids"], [made[1].id, made[2].id] as Array[int])
	assert_eq(ArmyPanel.rows(state, data, "p3").size(), 0)
