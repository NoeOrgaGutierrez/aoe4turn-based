extends "res://tests/base_test.gd"
## Aldeanos que huyen solos (`Flee`): se alejan del enemigo sin refugiarse y vuelven al trabajo al pasar el peligro.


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


func _foe(s: GameSession, kind: String, at: Vector2i) -> Unit:
	var u: Unit = Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = "rival"
	u.stance = Unit.STANCE_HOLD # no persigue: las distancias son las de la huida
	s.state.units[u.id] = u
	s.state.update_visions(s.data)
	return u


## Partida en un llano de 40×40 con el centro urbano en (4, 18), `count` aldeanos en `at` y todo a la vista.
func _field(count: int, at: Vector2i, goals: Dictionary) -> GameSession:
	var s := _session()
	s.state.map = GameMap.create(40, 40)
	s.state.resources.clear()
	s.state.vision = null
	var center: Building = _center(s)
	center.origin = Vector2i(4, 18)
	s.state.buildings = {center.id: center}
	var keep: Array[Unit] = _villagers(s).slice(0, count)
	s.state.units.clear()
	for u in keep:
		u.pos = at
		WorkSplit._stop(u)
		s.state.units[u.id] = u
	s.state.work_split["player"] = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	s.state.work_split["player"].merge(goals, true)
	s.state.rebuild_occupancy()
	return s


func _tree(s: GameSession, cell: Vector2i) -> ResourceNode:
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "wood"
	r.pos = cell
	r.remaining = 1000
	s.state.resources[r.id] = r
	s.state.rebuild_occupancy()
	return r


func _apart(a: Unit, b: Unit) -> int:
	return WorkSplit._apart(a.pos, b.pos)


func test_runs_away_towards_home_and_comes_back() -> void:
	var s := _field(2, Vector2i(14, 19), {"wood": 2})
	var tree: ResourceNode = _tree(s, Vector2i(15, 19))
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(_villagers(s).all(func(u: Unit) -> bool: return WorkSplit.work_of(u) == "wood"))
	var foe: Unit = _foe(s, "clubman", Vector2i(18, 19))
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(_villagers(s).all(Flee.running), "los dos dejan el árbol")
	assert_eq(int(WorkSplit.status(s.state, s.data, "player")["fleeing"]), 2)
	s.end_turn()
	for u in _villagers(s):
		assert_true(_apart(u, foe) >= 8, "se alejan a su paso")
		assert_true(u.pos.x < 14, "hacia casa")
		assert_true(u.is_idle(), "y esperan: el árbol no es seguro")
	assert_true(_center(s).inside.is_empty(), "sin refugiarse")
	var st: Dictionary = WorkSplit.status(s.state, s.data, "player")
	assert_eq([st["hiding"], st["spare"], st["no_place"]], [2, 0, ""])
	assert_eq(Hud.villagers_text(st), "Esperan 2 a que se vaya el enemigo")
	s.state.units.erase(foe.id)
	s.end_turn()
	assert_true(_villagers(s).all(func(u: Unit) -> bool:
		return not u.is_idle() and u.order.target_resource_id == tree.id), "vuelven a lo suyo")


func test_another_safe_job_is_taken_instead_of_waiting() -> void:
	var s := _field(1, Vector2i(14, 19), {"wood": 1})
	_tree(s, Vector2i(15, 19))
	var safe: ResourceNode = _tree(s, Vector2i(3, 24))
	_foe(s, "clubman", Vector2i(18, 19))
	WorkSplit.assign(s.state, s.data, "player")
	s.end_turn()
	assert_eq(_villagers(s)[0].order.target_resource_id, safe.id)


func test_never_walks_past_an_enemy_to_work() -> void:
	var s := _field(1, Vector2i(8, 19), {"wood": 1})
	_tree(s, Vector2i(26, 19))
	s.data.buildings["town_center"]["frontier"] = 30
	_foe(s, "clubman", Vector2i(16, 19))
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(_villagers(s)[0].is_idle(), "el árbol es seguro, pero el camino no")


func test_builders_flee_and_the_site_gets_them_back() -> void:
	var s := _field(2, Vector2i(14, 19), {"wood": 2})
	s.state.stocks["wood"] = 1000
	var out: Dictionary = s.order_site("house", Vector2i(15, 19), 2)
	assert_true(out["ok"])
	var foe: Unit = _foe(s, "clubman", Vector2i(19, 19))
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(_villagers(s).all(Flee.running))
	s.end_turn()
	assert_true(WorkSplit.builders(s.state, "player").is_empty(), "nadie vuelve con el enemigo al lado")
	s.state.units.erase(foe.id)
	s.end_turn()
	assert_eq(WorkSplit.builders(s.state, "player", out["building_id"]).size(), 2)


func test_wall_builders_come_back() -> void:
	var s := _field(1, Vector2i(14, 19), {})
	s.state.stocks["stone"] = 1000
	s.data.buildings["wall"]["age"] = 1
	assert_true(s.order_wall(Vector2i(15, 19), Vector2i(15, 22), 1)["ok"])
	var foe: Unit = _foe(s, "clubman", Vector2i(19, 19))
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(Flee.running(_villagers(s)[0]))
	s.end_turn()
	s.state.units.erase(foe.id)
	s.end_turn()
	assert_eq(WorkSplit.builders(s.state, "player").size(), 1)


func test_hit_by_someone_unseen_runs_too() -> void:
	var s := _field(1, Vector2i(20, 19), {"wood": 1})
	_tree(s, Vector2i(21, 19))
	s.data.buildings["town_center"]["frontier"] = 30
	WorkSplit.assign(s.state, s.data, "player")
	s.state.vision = Vision.create(40, 40)
	var foe: Unit = _foe(s, "longbowman", Vector2i(26, 19))
	var u: Unit = _villagers(s)[0]
	u.hp = 100
	assert_true(not s.state.vision.is_visible(foe.pos), "no lo ve")
	foe.order = Order.new()
	foe.order.type = Order.TYPE_ATTACK
	foe.order.target_unit_id = u.id
	s.end_turn()
	assert_true(u.hp < 100, "le pega")
	assert_true(Flee.running(u))
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(Flee.running(u), "tocar un número no le quita el miedo")


func test_raiders_only_scare_as_far_as_they_chase() -> void:
	var s := _field(1, Vector2i(14, 19), {})
	var foe: Unit = _foe(s, "clubman", Vector2i(18, 19))
	foe.home = Vector2i(30, 19)
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(not Flee.running(_villagers(s)[0]))
	foe.home = Vector2i(20, 19)
	WorkSplit.assign(s.state, s.data, "player")
	assert_true(Flee.running(_villagers(s)[0]))


func test_shelter_comes_first_and_soldiers_of_an_ally_do_not_scare() -> void:
	var s := _field(1, Vector2i(14, 19), {})
	var foe: Unit = _foe(s, "clubman", Vector2i(18, 19))
	s.set_shelter(1)
	assert_eq(_villagers(s)[0].order.type, Order.TYPE_SHELTER)
	s.set_shelter(0)
	assert_true(Flee.running(_villagers(s)[0]))
	foe.owner = "player"
	s.end_turn()
	s.end_turn()
	assert_true(not Flee.running(_villagers(s)[0]))


func test_texts() -> void:
	assert_eq(Hud.villagers_text({"fleeing": 3, "hiding": 1, "missing": 0}), "Huyen 3 del enemigo · 1 a la espera")
	assert_eq(Hud.villagers_text({"fleeing": 1, "missing": 0}), "Huye 1 del enemigo")
