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


func test_prefers_a_depot_with_a_forest_over_a_lone_tree() -> void:
	var s := _session()
	s.state.resources.clear()
	var center: Vector2i = _center(s).origin
	var lone: ResourceNode = _tree(s, center + Vector2i(-2, 0))
	var camp := Building.new()
	camp.id = s.state.new_id()
	camp.kind = "lumber_camp"
	camp.origin = center + Vector2i(8, 0)
	camp.size = s.data.building_size(camp.kind)
	camp.hp = 100
	s.state.buildings[camp.id] = camp
	for i in 8:
		_tree(s, center + Vector2i(12, i - 4))
	s.state.vision = null
	var best: ResourceNode = WorkSplit._target(s.state, s.data, "player", "wood")
	assert_true(best != null and best.id != lone.id, "el campamento con bosque")


func test_without_food_nearby_they_go_far_and_if_none_the_player_is_told() -> void:
	var s := _session()
	s.state.vision = null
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
	for x in range(20, 27): # bayas lejos, más allá de `max_distance`
		if s.state.map.is_walkable(center + Vector2i(x, 0)):
			_tree(s, center + Vector2i(x, 0)).type = "food"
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
	assert_eq(Hud.villagers_text(WorkSplit.status(s.state, s.data, "player")), "Producción parada (faltan 2)")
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
