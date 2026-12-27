extends "res://tests/base_test.gd"
## Dónde recogen los aldeanos cada recurso (`WorkSites`), que se enseña al pulsar el recurso en el panel.

var _state: GameState


func _node(type: String, cell: Vector2i) -> ResourceNode:
	var r := ResourceNode.new()
	r.id = _state.new_id()
	r.type = type
	r.pos = cell
	r.remaining = 100
	_state.resources[r.id] = r
	return r


func _worker(data: GameData, goal: Variant, type: String, who: String = "player") -> Unit:
	var u: Unit = Unit.create(_state.new_id(), "villager", Vector2i(5, 5), data)
	u.owner = who
	_state.units[u.id] = u
	WorkSplit._order(u, type, goal)
	return u


func test_sites_and_zones_by_resource() -> void:
	var data := GameData.new()
	assert_true(data.load_all(), "datos cargados")
	_state = GameState.new()
	_state.map = GameMap.create(60, 60)
	var far: ResourceNode = _node("wood", Vector2i(40, 40))
	var near: ResourceNode = _node("wood", Vector2i(10, 10))
	var beside: ResourceNode = _node("wood", Vector2i(12, 10))
	var gold: ResourceNode = _node("gold", Vector2i(20, 20))
	var farm := Building.new()
	farm.id = _state.new_id()
	farm.kind = "farm"
	farm.origin = Vector2i(8, 20)
	farm.size = Vector2i(2, 2)
	_state.buildings[farm.id] = farm
	var a: Unit = _worker(data, far, "wood")
	var b: Unit = _worker(data, near, "wood")
	var c: Unit = _worker(data, near, "wood")
	var d: Unit = _worker(data, beside, "wood")
	var e: Unit = _worker(data, farm, "food")
	_worker(data, gold, "gold", "rival")

	var wood: Array[Dictionary] = WorkSites.of(_state, "player", "wood")
	assert_eq(wood.map(func(s: Dictionary) -> Array: return [s["cell"], s["units"]]),
		[[far.pos, [a.id]], [near.pos, [b.id, c.id]], [beside.pos, [d.id]]])
	assert_eq(WorkSites.zones(wood), [Vector2i(11, 10), Vector2i(40, 40)] as Array[Vector2i], "la zona con más aldeanos, primero")
	var food: Array[Dictionary] = WorkSites.of(_state, "player", "food")
	assert_eq([food.size(), food[0]["cell"], food[0]["size"], food[0]["units"]], [1, farm.origin, farm.size, [e.id]], "las granjas son comida")
	assert_eq(WorkSites.of(_state, "player", "gold").size(), 0, "los del rival no salen")
	assert_eq(WorkSites.of(_state, "player", "").size(), 0)
	assert_eq(WorkSites.workers_at(_state, "player", near.id), 2)
	assert_eq(WorkSites.workers_at(_state, "player", gold.id), 0)
