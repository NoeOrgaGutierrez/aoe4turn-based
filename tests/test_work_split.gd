extends "res://tests/base_test.gd"
## Reparto automático de los grupos de aldeanos (`WorkSplit`), que solo usa la máquina: aquí se le pone a `player` para probarlo.


func _session() -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	start_with_groups(s, 2)
	s.new_game(7, "normal")
	s.state.work_split["player"] = {"food": 1, "wood": 1, "gold": 0, "stone": 0}
	WorkSplit.assign(s.state, s.data, "player")
	return s


func _villagers(s: GameSession) -> Array[Unit]:
	return WorkSplit.villagers(s.state, "player")


func _at(s: GameSession, type: String) -> int:
	return int(HandWork.count(s.state, "player")[type])


func _center(s: GameSession) -> Building:
	return s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == "player" and b.kind == "town_center")[0]


## Casilla libre para una obra de `kind` cerca del centro urbano.
func _spot(s: GameSession, kind: String) -> Vector2i:
	for r in range(4, 12):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if s.can_place(kind, _center(s).origin + Vector2i(x, y)) == "":
					return _center(s).origin + Vector2i(x, y)
	return Vector2i(-1, -1)


func test_everyone_works_and_missing_ones_are_made() -> void:
	var s := _session()
	var goals: Dictionary = s.state.work_split["player"]
	var before: int = _villagers(s).size()
	assert_true(_villagers(s).all(func(u: Unit) -> bool: return not u.is_idle()), "todos trabajan")
	assert_eq(WorkSplit.wanted(s.state, "player"), before)
	WorkSplit.staff(s.state, s.data, "player")
	assert_true(_center(s).queue.is_empty(), "no falta nadie")
	var food: int = s.state.stocks["food"]
	goals["wood"] = 3
	WorkSplit.staff(s.state, s.data, "player")
	WorkSplit.staff(s.state, s.data, "player")
	assert_eq(_center(s).queue.size(), 1, "se encargan de uno en uno")
	assert_true(int(s.state.stocks["food"]) < food, "y se pagan")
	goals["wood"] = 1
	WorkSplit.staff(s.state, s.data, "player")
	assert_true(_center(s).queue.is_empty(), "si ya no hacen falta, se anula")
	assert_eq(int(s.state.stocks["food"]), food, "y se devuelve")
	goals["wood"] = 2
	for _i in 8:
		s.end_turn()
	assert_eq(_villagers(s).size(), before + 1)
	assert_eq(_at(s, "wood"), 2, "nacen y van a lo que falta")
	assert_true(_center(s).queue.is_empty())


func test_changing_the_goals_moves_them() -> void:
	var s := _session()
	s.state.work_split["player"] = {"food": 0, "wood": 2, "gold": 0, "stone": 0}
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq([_at(s, "food"), _at(s, "wood")], [0, 2])


func test_builders_go_alone_and_come_back() -> void:
	var s := _session()
	assert_eq(s.order_site("barracks", _spot(s, "barracks"), 1)["reason"], "")
	assert_eq(WorkSplit.builders(s.state, "player").size(), 1)
	var site: int = WorkSplit.builders(s.state, "player")[0].order.target_building_id
	s.shift_crew(site, 1)
	assert_eq(WorkSplit.builders(s.state, "player").size(), 2)
	s.shift_crew(site, -1)
	assert_eq(WorkSplit.builders(s.state, "player").size(), 1)
	assert_true(_villagers(s).all(func(u: Unit) -> bool: return not u.is_idle()), "el que sale vuelve a lo suyo")
	WorkSplit.builders(s.state, "player")[0].dead = true
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(WorkSplit.builders(s.state, "player").size(), 1, "si cae uno, va otro")
	var copy: GameState = GameState.from_dict(s.state.to_dict())
	assert_eq(copy.buildings[site].crew, 1, "se guarda")
	for _i in 12:
		s.end_turn()
	assert_true(s.state.buildings[site].complete)
	assert_true(WorkSplit.builders(s.state, "player").is_empty())


func test_new_site_is_known_to_its_owner_at_once() -> void:
	var s := _session()
	var id: int = s.order_site("barracks", _spot(s, "barracks"), 1)["building_id"]
	var view := IsoMapView.new()
	view.session = s
	var drawn := func() -> bool: return view.known_buildings().any(func(b: Building) -> bool: return b.id == id)
	assert_true(drawn.call() and view._knows_building(id), "se ve y se puede seleccionar sin pasar de turno")
	s.me = "rival"
	assert_true(not drawn.call() and not view._knows_building(id), "el rival no se entera")
	s.me = "player"
	assert_eq(WorkSplit.builders(s.state, "player", id).size(), 1)
	s.shift_crew(id, 1)
	assert_eq(WorkSplit.builders(s.state, "player", id).size(), 2, "admite más aldeanos en el mismo turno")
	assert_true(s.cancel_construction(id))
	assert_true(not drawn.call(), "al cancelarla se quita en el momento")
	id = s.order_site("barracks", _spot(s, "barracks"), 1)["building_id"]
	s.end_turn()
	assert_true(s.cancel_construction(id))
	assert_true(not drawn.call(), "también si ya se había visto un turno")
	view.free()


## Campo abierto con un centro urbano en (2, 2), `n` aldeanos junto a él y el reparto en `goals`.
func _field(n: int, goals: Dictionary) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	s.data.load_all()
	single_villagers(s.data)
	s.state = GameState.new()
	s.state.map = GameMap.create(60, 40)
	_built(s, "town_center", Vector2i(2, 2))
	for i in n:
		var u := Unit.create(s.state.new_id(), "villager", Vector2i(6, 2 + i), s.data)
		s.state.units[u.id] = u
	s.state.work_split["player"] = {"food": 0, "wood": 0, "gold": 0, "stone": 0}.merged(goals, true)
	return s


func _built(s: GameSession, kind: String, cell: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.origin = cell
	b.size = s.data.building_size(kind)
	b.walkable = s.data.is_walkable_building(kind)
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _node(s: GameSession, type: String, cell: Vector2i) -> ResourceNode:
	var r: ResourceNode = _tree(s, cell)
	r.type = type
	s.state.rebuild_occupancy()
	return r


func _goals(s: GameSession) -> Array:
	return _villagers(s).map(func(u: Unit) -> int:
		return u.order.target_building_id if u.order.type == Order.TYPE_FARM else u.order.target_resource_id)


func test_goes_to_what_is_next_to_the_depot_in_every_resource() -> void:
	for type in WorkSplit.TYPES:
		var s := _field(1, {type: 1})
		_built(s, {"food": "mill", "wood": "lumber_camp", "gold": "mining_camp", "stone": "mining_camp"}[type], Vector2i(14, 10))
		for i in 12: # muchos juntos, pero lejos del centro urbano
			_node(s, type, Vector2i(9, 2 + i))
		var near: ResourceNode = _node(s, type, Vector2i(17, 10)) # uno solo, pegado al campamento
		WorkSplit.assign(s.state, s.data, "player")
		assert_eq(_goals(s), [near.id], "%s: el que está al lado del depósito" % type)


func test_at_the_same_distance_prefers_the_depot_with_more_around() -> void:
	var s := _field(0, {})
	_built(s, "lumber_camp", Vector2i(20, 10))
	_node(s, "wood", Vector2i(6, 3))
	for i in 5:
		_node(s, "wood", Vector2i(23, 8 + i))
	var best: ResourceNode = WorkSplit.Places.new(s.state, s.data, "player").best("wood")["goal"]
	assert_eq(best.pos.x, 23)


func test_distance_is_walked_and_enclosed_trees_are_left_out() -> void:
	var s := _field(1, {"wood": 1})
	for y in 30: # muro de piedra: al otro lado hay un árbol cerca en línea recta
		_node(s, "stone", Vector2i(7, y))
	_node(s, "wood", Vector2i(8, 3))
	var here: ResourceNode = _node(s, "wood", Vector2i(3, 12))
	for d in Pathfinder.NEIGHBORS: # y otro más cerca, pero rodeado
		_node(s, "stone", Vector2i(3, 8) + d)
	_node(s, "wood", Vector2i(3, 8))
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(_goals(s), [here.id])


func test_when_it_runs_out_the_next_one_is_by_the_depot_and_with_room() -> void:
	var s := _field(4, {"wood": 4})
	_built(s, "lumber_camp", Vector2i(20, 10))
	var gone: ResourceNode = _node(s, "wood", Vector2i(23, 10))
	gone.remaining = 5
	_node(s, "wood", Vector2i(26, 10)) # el más cercano al agotado, más lejos del campamento
	var near: ResourceNode = _node(s, "wood", Vector2i(18, 10))
	for u in _villagers(s):
		u.pos = Vector2i(22, 10)
		WorkSplit._order(u, "wood", gone)
	s.end_turn()
	assert_true(not s.state.resources.has(gone.id), "agotado")
	assert_eq(_goals(s).count(near.id), 4, "al que está pegado al campamento")


func test_a_mine_by_the_town_center_beats_a_far_one_for_everybody() -> void:
	for type: String in WorkSplit.TYPES:
		var s := _field(8, {type: 8})
		var near: ResourceNode = _node(s, type, Vector2i(6, 1))
		_node(s, type, Vector2i(50, 30))
		WorkSplit.assign(s.state, s.data, "player")
		assert_eq(_goals(s).count(near.id), 8, "%s: nadie cruza el mapa" % type)
		WorkSplit.improve(s.state, s.data, "player")
		assert_eq(_goals(s).count(near.id), 8)


func test_they_spread_when_the_next_one_is_as_close() -> void:
	var s := _field(6, {"wood": 6})
	var a: ResourceNode = _node(s, "wood", Vector2i(1, 6))
	var b: ResourceNode = _node(s, "wood", Vector2i(4, 6))
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq([_goals(s).count(a.id), _goals(s).count(b.id)], [3, 3])


func test_moves_to_a_new_camp_when_it_is_worth_it() -> void:
	var s := _field(3, {"wood": 3})
	var far: ResourceNode = _node(s, "wood", Vector2i(16, 3))
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(_goals(s), [far.id, far.id, far.id])
	_built(s, "lumber_camp", Vector2i(10, 8))
	var near: ResourceNode = _node(s, "wood", Vector2i(9, 8))
	WorkSplit.improve(s.state, s.data, "player")
	assert_eq(_goals(s).count(near.id), 2, "dos por turno como mucho")


func test_all_farms_are_used_before_other_food() -> void:
	var s := _field(3, {"food": 3})
	var bush: ResourceNode = _node(s, "food", Vector2i(5, 6))
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(_goals(s), [bush.id, bush.id, bush.id])
	var far: Building = _built(s, "farm", Vector2i(20, 20))
	var near: Building = _built(s, "farm", Vector2i(8, 8))
	WorkSplit.assign(s.state, s.data, "player")
	var at: Array = _goals(s)
	assert_true(at.has(far.id) and at.has(near.id) and at.has(bush.id), "una persona por granja y el que sobra, a las bayas")


func test_builders_of_a_camp_stay_at_what_is_next_to_it() -> void:
	var s := _field(4, {"wood": 4})
	_node(s, "wood", Vector2i(6, 8))
	var camp: Building = _built(s, "lumber_camp", Vector2i(20, 10))
	var a: ResourceNode = _node(s, "wood", Vector2i(19, 10))
	var b: ResourceNode = _node(s, "wood", Vector2i(19, 11))
	for u in _villagers(s):
		u.pos = Vector2i(20, 12)
	TurnResolver._auto_work(s.state, s.data, camp, _villagers(s))
	assert_eq(_goals(s).count(a.id) + _goals(s).count(b.id), 4, "se quedan en los dos de al lado")


func test_without_food_they_help_elsewhere() -> void:
	var s := _session()
	s.state.vision = null
	for u: Unit in s.state.units.values(): # sin enemigos por el camino
		if u.owner != "player":
			s.state.units.erase(u.id)
	s.state.resources.clear()
	var center: Vector2i = _center(s).origin
	_tree(s, center + Vector2i(-2, 0)).remaining = 1000
	_tree(s, center + Vector2i(-2, 1)).remaining = 1000
	_tree(s, center + Vector2i(-2, 2)).remaining = 1000
	var all: int = _villagers(s).size()
	for u in _villagers(s):
		WorkSplit._stop(u)
	s.state.work_split["player"] = {"food": all, "wood": 0, "gold": 0, "stone": 0}
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(_at(s, "wood"), all, "sin comida, ayudan con la madera")
	for x in range(20, 27): # bayas lejos
		if s.state.map.is_walkable(center + Vector2i(x, 0)):
			_tree(s, center + Vector2i(x, 0)).type = "food"
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(_at(s, "food"), all, "dejan la madera y van a las bayas lejanas")


func _tree(s: GameSession, cell: Vector2i) -> ResourceNode:
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "wood"
	r.pos = cell
	r.remaining = 100
	s.state.resources[r.id] = r
	return r
