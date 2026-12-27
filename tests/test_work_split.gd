extends "res://tests/base_test.gd"
## Aldeanos autónomos (`WorkSplit`): el jugador dice cuántos quiere y ellos van, nacen y construyen solos.


## Sin la huella bajo el ratón, que necesita el mapa en pantalla.
class NoGhost extends SelectionController:
	func _update_ghost() -> void:
		pass


func _session() -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.new_game(7, "normal")
	s.set_work_split(1)
	return s


func _villagers(s: GameSession) -> Array[Unit]:
	return WorkSplit.villagers(s.state, "player")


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
	var before: int = _villagers(s).size()
	assert_true(_villagers(s).all(func(u: Unit) -> bool: return not u.is_idle()), "todos trabajan")
	assert_eq(WorkSplit.wanted(s.state, "player"), before)
	assert_true(_center(s).queue.is_empty(), "no falta nadie")
	var food: int = s.state.stocks["food"]
	s.shift_work("wood", 1)
	s.shift_work("wood", 1)
	assert_eq(_center(s).queue.size(), 1, "se encargan de uno en uno")
	assert_true(int(s.state.stocks["food"]) < food, "y se pagan")
	s.shift_work("wood", -1)
	s.shift_work("wood", -1)
	assert_true(_center(s).queue.is_empty(), "si ya no hacen falta, se anula")
	assert_eq(int(s.state.stocks["food"]), food, "y se devuelve")
	s.shift_work("wood", 1)
	var goal: int = s.state.work_split["player"]["wood"]
	for _i in 8:
		s.end_turn()
	assert_eq(_villagers(s).size(), before + 1)
	assert_eq(int(Hud.gatherer_counts(s.state)["wood"]), goal, "nacen y van a lo que falta")
	assert_true(_center(s).queue.is_empty())


func test_taking_one_out_frees_it_for_another_job() -> void:
	var s := _session()
	var food: int = s.state.work_split["player"]["food"]
	s.shift_work("food", -1)
	assert_eq(int(WorkSplit.status(s.state, s.data, "player")["spare"]), 1)
	s.shift_work("wood", 1)
	assert_eq(int(WorkSplit.status(s.state, s.data, "player")["spare"]), 0)
	assert_true(_center(s).queue.is_empty(), "va el que sobraba: no hace falta crear otro")
	assert_eq(int(Hud.gatherer_counts(s.state)["food"]), food - 1)


func test_builders_go_alone_and_come_back() -> void:
	var s := _session()
	var goals: Dictionary = s.state.work_split["player"].duplicate()
	assert_eq(s.order_site("house", _spot(s, "house"), 3)["reason"], "")
	assert_eq(WorkSplit.builders(s.state, "player").size(), 3)
	var site: int = WorkSplit.builders(s.state, "player")[0].order.target_building_id
	s.shift_crew(site, -1)
	assert_eq(WorkSplit.builders(s.state, "player").size(), 2)
	assert_true(_villagers(s).all(func(u: Unit) -> bool: return not u.is_idle()), "el que sale vuelve a lo suyo")
	WorkSplit.builders(s.state, "player")[0].dead = true
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(WorkSplit.builders(s.state, "player").size(), 2, "si cae uno, va otro")
	var copy: GameState = GameState.from_dict(s.state.to_dict())
	assert_eq(copy.buildings[site].crew, 2, "se guarda")
	for _i in 12:
		s.end_turn()
	assert_true(s.state.buildings[site].complete)
	assert_true(WorkSplit.builders(s.state, "player").is_empty())
	assert_eq(s.state.work_split["player"], goals, "el reparto no cambia")
	assert_eq(int(Hud.gatherer_counts(s.state)["wood"]), int(goals["wood"]))


func test_new_site_is_known_to_its_owner_at_once() -> void:
	var s := _session()
	var id: int = s.order_site("house", _spot(s, "house"), 1)["building_id"]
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
	id = s.order_site("house", _spot(s, "house"), 1)["building_id"]
	s.end_turn()
	assert_true(s.cancel_construction(id))
	assert_true(not drawn.call(), "también si ya se había visto un turno")
	view.free()


## Campo abierto con un centro urbano en (2, 2), `n` aldeanos junto a él y el reparto en `goals`.
func _field(n: int, goals: Dictionary) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	s.data.load_all()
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
	assert_eq(_goals(s), [near.id, near.id, near.id])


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


func test_without_food_in_the_frontier_they_help_elsewhere_and_the_player_is_told() -> void:
	var s := _session()
	s.state.vision = null
	for u: Unit in s.state.units.values(): # sin campamentos de saqueadores por el camino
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
	assert_eq(int(Hud.gatherer_counts(s.state)["wood"]), all, "sin comida, ayudan con la madera")
	assert_eq(String(WorkSplit.status(s.state, s.data, "player")["no_place"]), "food", "y se avisa")
	for x in range(20, 27): # bayas lejos
		if s.state.map.is_walkable(center + Vector2i(x, 0)):
			_tree(s, center + Vector2i(x, 0)).type = "food"
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(int(Hud.gatherer_counts(s.state)["food"]), 0, "fuera de la frontera no van")
	s.data.buildings["town_center"]["frontier"] = 30
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(int(Hud.gatherer_counts(s.state)["food"]), all, "dejan la madera y van a las bayas lejanas")
	assert_eq(String(WorkSplit.status(s.state, s.data, "player")["no_place"]), "")


func _tree(s: GameSession, cell: Vector2i) -> ResourceNode:
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "wood"
	r.pos = cell
	r.remaining = 100
	s.state.resources[r.id] = r
	return r


func test_stopping_production_makes_no_more_villagers() -> void:
	var s := _session()
	var before: int = _villagers(s).size()
	var food: int = s.state.stocks["food"]
	s.shift_work("wood", 1)
	s.stop_villagers(1)
	assert_true(_center(s).queue.is_empty(), "se anula el encargado")
	assert_eq(int(s.state.stocks["food"]), food, "y se devuelve")
	s.shift_work("wood", 1)
	for _i in 6:
		s.end_turn()
	assert_eq(_villagers(s).size(), before, "no nace ninguno aunque falten")
	assert_eq(Hud.villagers_text(WorkSplit.status(s.state, s.data, "player")), "{villager_stop} Parados: faltan 2")
	s.shift_work("food", -1)
	assert_eq(int(Hud.gatherer_counts(s.state)["wood"]), int(s.state.work_split["player"]["wood"]) - 1, "el reparto sigue mandando a los que hay")
	assert_true(GameState.from_dict(s.state.to_dict()).villagers_stopped.has("player"), "se guarda")
	s.stop_villagers(0)
	assert_eq(_center(s).queue.size(), 1, "al reanudar se encarga el que falta")
	assert_true(not GameState.from_dict(s.state.to_dict()).villagers_stopped.has("player"))


func test_stopping_production_is_only_for_who_asks() -> void:
	var s := _session()
	s.set_work_split(1, "rival")
	s.stop_villagers(1, "rival")
	s.shift_work("wood", 1)
	s.shift_work("wood", 1, "rival")
	assert_eq(_center(s).queue.size(), 1)
	for b: Building in s.state.buildings.values():
		if b.owner == "rival":
			assert_true(b.queue.is_empty(), "el rival la tiene parada")


func test_each_new_site_starts_with_one_villager() -> void:
	var s := _session()
	var ui := NoGhost.new()
	ui.session = s
	var shown: Array[int] = []
	ui.placing_changed.connect(func(info: Dictionary) -> void: shown.append(int(info.get("crew", 0))))
	ui.start_build("house")
	ui.set_crew(3)
	ui.start_build("house")
	assert_eq(shown, [1, 3, 1] as Array[int], "no se recuerda de una obra a otra")
	ui.free()


func test_idle_villagers_hold_the_turn_until_a_number_goes_up() -> void:
	var s := _session()
	var p := PendingOrders.new()
	for u: Unit in s.state.units.values():
		if u.owner == "player" and u.kind != "villager":
			u.guard = Unit.GUARD
	assert_eq(p.next(s.state, s.data, "player", [] as Array[int]), {}, "todos trabajan: se puede terminar")
	s.shift_work("food", -1)
	var idle: Array[int] = WorkSplit.idle(s.state, s.data, "player")
	assert_eq(idle.size(), 1)
	assert_eq(p.text(s.state, s.data, "player"), "1 aldeano sin hacer nada")
	assert_eq(p.next(s.state, s.data, "player", [] as Array[int]), {"villagers": idle})
	assert_eq(p.next(s.state, s.data, "player", [] as Array[int]), {"villagers": idle}, "no se recuerda una sola vez: sigue parado")
	s.shift_work("wood", 1)
	assert_eq(p.text(s.state, s.data, "player"), "")
	assert_eq(p.next(s.state, s.data, "player", [] as Array[int]), {})


func test_idle_villagers_the_player_cannot_help_do_not_hold_the_turn() -> void:
	var s := _session()
	s.state.vision = null
	for u: Unit in s.state.units.values():
		if u.owner != "player":
			s.state.units.erase(u.id)
	s.shift_work("food", -1)
	var u: Unit = s.state.units[WorkSplit.idle(s.state, s.data, "player")[0]]
	# Un enemigo al lado: no puede trabajar.
	var foe: Unit = s.state.units.values().filter(func(x: Unit) -> bool: return s.data.is_military(x.kind) and x.attack > 0)[0]
	foe.owner = "rival"
	foe.pos = u.pos + Vector2i(1, 0)
	assert_true(WorkSplit.idle(s.state, s.data, "player").is_empty(), "con un enemigo cerca no bloquea")
	s.state.units.erase(foe.id)
	assert_eq(WorkSplit.idle(s.state, s.data, "player").size(), 1, "al irse, sí")
	# Poniéndose a salvo.
	s.state.sheltering["player"] = true
	assert_true(WorkSplit.idle(s.state, s.data, "player").is_empty(), "a salvo no bloquea")
	s.state.sheltering.erase("player")
	# Nada que recoger dentro de la frontera: todos parados y ningún número lo arregla.
	s.state.resources.clear()
	for v in _villagers(s):
		WorkSplit._stop(v)
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(_villagers(s).all(func(v: Unit) -> bool: return v.is_idle()))
	assert_true(WorkSplit.idle(s.state, s.data, "player").is_empty())
	# El turno se para por los recursos sin sitio, y siempre se puede arreglar bajando sus números.
	for x: Unit in s.state.units.values():
		if x.kind != "villager":
			x.guard = Unit.GUARD
	var p := PendingOrders.new()
	for _i in 20:
		var next: Dictionary = p.next(s.state, s.data, "player", [] as Array[int])
		if next.is_empty():
			break
		assert_true(next.has("no_place"))
		s.shift_work(next["no_place"], -1)
	assert_eq(p.text(s.state, s.data, "player"), "", "con los números a cero no bloquea aunque estén parados")


func test_a_resource_without_place_holds_the_turn_until_its_number_goes_down() -> void:
	var s := _session()
	s.state.vision = null
	for u: Unit in s.state.units.values():
		if u.owner != "player":
			s.state.units.erase(u.id)
		elif u.kind != "villager":
			u.guard = Unit.GUARD
	for r: ResourceNode in s.state.resources.values():
		if r.type == "gold":
			s.state.resources.erase(r.id)
	s.shift_work("food", -1)
	s.shift_work("gold", 1)
	var p := PendingOrders.new()
	assert_true(_villagers(s).all(func(u: Unit) -> bool: return not u.is_idle()), "ayuda en otra cosa")
	assert_eq(p.next(s.state, s.data, "player", [] as Array[int]), {"no_place": "gold"})
	assert_eq(p.text(s.state, s.data, "player"), "Sin oro en tu frontera")
	s.shift_work("gold", -1)
	assert_eq(p.text(s.state, s.data, "player"), "1 aldeano sin hacer nada", "queda libre")
	s.shift_work("wood", 1)
	assert_eq(p.next(s.state, s.data, "player", [] as Array[int]), {})
