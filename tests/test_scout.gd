extends "res://tests/base_test.gd"
## Explorador (spec 007, US3): movimiento, descubrimiento y rechazo de tareas económicas.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	return s


func _add(s: GameSession, kind: String, at: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	s.state.units[u.id] = u
	return u


func _tree(s: GameSession, at: Vector2i) -> ResourceNode:
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "wood"
	r.pos = at
	r.remaining = 100
	s.state.resources[r.id] = r
	return r


func test_initial_scout_in_new_game() -> void:
	var s := GameSession.new()
	s.new_game(7)
	var scouts: int = 0
	for u: Unit in s.state.units.values():
		if u.kind == "scout" and u.is_player():
			scouts += 1
	assert_eq(scouts, s.data.initial_scouts())
	assert_true(scouts >= 1, "hay un explorador inicial")


func test_scout_moves_twice_as_far() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(2, 2))
	var sc := _add(s, "scout", Vector2i(2, 10))
	s.order_move([v.id], Vector2i(40, 2))
	s.order_move([sc.id], Vector2i(40, 10))
	s.end_turn()
	var dv: int = v.pos.x - 2
	var ds: int = sc.pos.x - 2
	assert_true(ds >= 2 * dv, "explorador %d >= 2 x aldeano %d" % [ds, dv])


func test_scout_discovers_radius_at_final_position() -> void:
	var s := _session()
	var sc := _add(s, "scout", Vector2i(5, 20))
	s.state.vision.update(s.state, s.data)
	s.order_move([sc.id], Vector2i(40, 20))
	s.end_turn()
	assert_true(sc.pos.x > 5, "se ha movido")
	assert_true(s.state.vision.is_visible(sc.pos + Vector2i(8, 0)), "ve a 8 casillas")
	assert_true(s.state.vision.is_explored(sc.pos + Vector2i(0, 8)))


func test_scout_rejects_economic_orders() -> void:
	var s := _session()
	var sc := _add(s, "scout", Vector2i(10, 10))
	var tree := _tree(s, Vector2i(12, 10))
	s.state.stocks["wood"] = 500
	s.state.vision.update(s.state, s.data)
	var before: Dictionary = s.state.to_dict()
	var g: Dictionary = s.order_gather([sc.id], tree.id)
	assert_true(not g["ok"])
	assert_eq(g["reason"], "cannot_work")
	var b: Dictionary = s.order_build([sc.id], "house", Vector2i(20, 20))
	assert_true(not b["ok"])
	assert_eq(b["reason"], "cannot_work")
	assert_eq(s.can_build(sc.id, "house", Vector2i(13, 13))["reason"], "not_a_builder")
	assert_eq(s.order_help_build([sc.id], 999)["reason"], "not_a_site")
	assert_eq(s.state.to_dict(), before, "sin cambiar el estado")
	assert_true(sc.order == null)


func test_mixed_selection_only_workers_get_order() -> void:
	var s := _session()
	var sc := _add(s, "scout", Vector2i(10, 10))
	var v := _add(s, "villager", Vector2i(10, 12))
	var tree := _tree(s, Vector2i(14, 10))
	s.state.vision.update(s.state, s.data)
	var r: Dictionary = s.order_gather([sc.id, v.id], tree.id)
	assert_true(r["ok"])
	assert_true(sc.order == null)
	assert_true(v.order != null)


func test_scout_counts_as_population() -> void:
	var s := _session()
	_add(s, "scout", Vector2i(10, 10))
	_add(s, "villager", Vector2i(12, 10))
	assert_eq(Population.current(s.state), 2)


## US4: las órdenes respetan lo que se sabe del mapa (SC-004).
func test_build_in_unseen_zone_rejected_without_spending() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(10, 10))
	s.state.stocks["wood"] = 500
	s.state.vision.update(s.state, s.data)
	var before: Dictionary = s.state.to_dict()
	assert_eq(s.can_build(v.id, "house", Vector2i(40, 40))["reason"], "unexplored")
	var r: Dictionary = s.order_build([v.id], "house", Vector2i(40, 40))
	assert_true(not r["ok"])
	assert_eq(r["reason"], "unexplored")
	assert_eq(s.state.to_dict(), before, "sin gasto ni cambios")


func test_move_to_unseen_accepted_without_revealing_path() -> void:
	var s := _session()
	var sc := _add(s, "scout", Vector2i(5, 20))
	s.state.vision.update(s.state, s.data)
	var far := Vector2i(40, 20)
	assert_true(not s.state.vision.is_explored(far))
	s.order_move([sc.id], far)
	assert_true(sc.order != null, "orden aceptada")
	assert_true(not s.state.vision.is_explored(far), "el camino no se revela al ordenar")
	assert_true(not s.state.vision.is_explored(Vector2i(25, 20)))


func test_gather_unknown_resource_rejected() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(5, 5))
	var tree := _tree(s, Vector2i(40, 40))
	s.state.vision.update(s.state, s.data)
	var r: Dictionary = s.order_gather([v.id], tree.id)
	assert_true(not r["ok"])
	assert_eq(r["reason"], "unexplored")
	assert_true(v.order == null)


func test_explored_resource_without_vision_accepted() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(5, 5))
	var tree := _tree(s, Vector2i(8, 5))
	s.state.vision.update(s.state, s.data)
	assert_true(s.state.vision.knows_resource(tree.id))
	v.pos = Vector2i(30, 30)
	s.state.vision.update(s.state, s.data)
	assert_true(not s.state.vision.is_visible(tree.pos), "sin visión")
	assert_true(s.order_gather([v.id], tree.id)["ok"])


func test_next_resource_skips_unseen() -> void:
	var s := _session()
	_add(s, "villager", Vector2i(5, 5))
	var seen := _tree(s, Vector2i(8, 5))
	var unseen := _tree(s, Vector2i(41, 41))
	s.state.vision.update(s.state, s.data)
	var o := Order.new()
	o.type = Order.TYPE_GATHER
	o.resource_type = "wood"
	o.target_pos = Vector2i(40, 40)
	var next: ResourceNode = TurnResolver._next_resource(s.state, s.data, o)
	assert_true(next != null and next.id == seen.id, "elige el conocido aunque el otro esté más cerca")
	assert_true(next.id != unseen.id)


# --- Crear exploradores en el centro urbano ---

func _town_center(s: GameSession) -> Building:
	for b: Building in s.state.buildings.values():
		if b.kind == "town_center" and b.owner == "player":
			return b
	return null


func _scouts(s: GameSession) -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in s.state.units.values():
		if u.kind == "scout" and u.is_player() and not u.dead:
			out.append(u)
	return out


## Todas las civilizaciones lo ofrecen desde la primera edad; cuesta y tarda lo que dicen los datos y nace listo para explorar.
func test_town_center_trains_scouts() -> void:
	var s := GameSession.new()
	s.new_game(7)
	for civ in s.data.civ_ids():
		assert_true("scout" in s.data.producible_kinds("town_center", 1, civ), civ)
	var tc := _town_center(s)
	s.state.work_split.erase("player") # sin encargos de aldeanos por medio
	tc.queue.clear()
	s.state.stocks["food"] = 1000
	var cost: int = int(s.data.units["scout"]["cost"]["food"])
	var before: int = _scouts(s).size()
	assert_true(s.queue_unit(tc.id, "scout"))
	assert_eq(int(s.state.stocks["food"]), 1000 - cost, "se paga al encargar")
	var turns: int = int(tc.queue[0]["remaining"])
	assert_eq(turns, s.state.mods_of("player", s.data).train_turns("scout"))
	for _i in turns:
		assert_eq(_scouts(s).size(), before, "aún no ha salido")
		s.end_turn()
	var all := _scouts(s)
	assert_eq(all.size(), before + 1, "sale el explorador")
	var born: Unit = all[-1] if all[-1].id > all[0].id else all[0]
	assert_true(s.order_explore([born.id]), "puede explorar solo")


func test_train_scout_needs_food() -> void:
	var s := GameSession.new()
	s.new_game(7)
	var tc := _town_center(s)
	s.state.stocks["food"] = int(s.data.units["scout"]["cost"]["food"]) - 1
	assert_eq(s.can_queue(tc.id, "scout")["reason"], "no_resources")
	assert_true(not s.queue_unit(tc.id, "scout"))
