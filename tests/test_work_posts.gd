extends "res://tests/base_test.gd"
## Bosques y minas que no se acaban y puestos de cada depósito (`WorkPosts`).


## Mapa vacío con un centro urbano en (2,2), `count` aldeanos y los `goals` que se piden.
func _field(count: int, goals: Dictionary) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	plain_ground(s.data)
	s.state = GameState.new()
	s.state.map = GameMap.create(60, 40)
	_depot(s, "town_center", Vector2i(2, 2))
	for i in count:
		var id: int = s.state.new_id()
		s.state.units[id] = Unit.create(id, "villager", Vector2i(1 + i % 8, 8 + i / 8), s.data)
	s.state.work_split["player"] = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	s.state.work_split["player"].merge(goals, true)
	s.state.rebuild_occupancy()
	return s


func _depot(s: GameSession, kind: String, origin: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.owner = "player"
	b.origin = origin
	b.size = s.data.building_size(kind)
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	return b


func _node(s: GameSession, type: String, cell: Vector2i, kind: String = "") -> ResourceNode:
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = type
	r.kind = kind
	r.pos = cell
	r.remaining = 20
	s.state.resources[r.id] = r
	return r


## `count` árboles en columnas de 5 desde `cell`.
func _forest(s: GameSession, count: int, cell: Vector2i) -> void:
	for i in count:
		_node(s, "wood", cell + Vector2i(i / 5, i % 5))
	s.state.rebuild_occupancy()


func _at(s: GameSession, type: String) -> int:
	return WorkSplit.villagers(s.state, "player").filter(func(u: Unit) -> bool: return WorkSplit.work_of(u) == type).size()


func _posts(s: GameSession, extra: Dictionary = {}) -> WorkPosts:
	return WorkPosts.new(s.state, s.data, "player", extra)


func test_trees_and_mines_never_run_out_but_berries_and_finds_do() -> void:
	var s := _field(3, {"wood": 1, "gold": 1, "food": 1})
	var tree: ResourceNode = _node(s, "wood", Vector2i(7, 3))
	var mine: ResourceNode = _node(s, "gold", Vector2i(3, 7))
	var berry: ResourceNode = _node(s, "food", Vector2i(7, 7))
	s.state.rebuild_occupancy()
	WorkSplit.assign(s.state, s.data, "player")
	for _i in 25:
		s.end_turn()
	assert_eq([tree.remaining, mine.remaining], [20, 20])
	assert_true(int(s.state.stocks["wood"]) > 20 and int(s.state.stocks["gold"]) > 20, "sale más de lo que «tenían»")
	assert_true(not s.state.resources.has(berry.id), "las bayas se acaban")
	assert_true(not s.data.is_endless("gold", "ruins") and s.data.is_endless("gold", "iron_vein"))


func test_posts_depend_on_what_the_camp_covers() -> void:
	var s := _field(0, {})
	_forest(s, 7, Vector2i(30, 10))
	_node(s, "gold", Vector2i(45, 10))
	assert_eq([_posts(s).total("wood"), _posts(s).total("gold"), _posts(s).total("food")], [0, 0, -1], "sin depósito al lado no hay puestos")
	var camp: Building = _depot(s, "lumber_camp", Vector2i(27, 11))
	assert_eq(_posts(s).at("wood", camp.id), 4, "uno por cada dos árboles")
	_forest(s, 25, Vector2i(22, 5))
	assert_eq(_posts(s).at("wood", camp.id), 10, "con un tope")
	var mines: Building = _depot(s, "mining_camp", Vector2i(46, 11))
	assert_eq([_posts(s).at("gold", mines.id), _posts(s).at("stone", mines.id)], [4, 0])
	camp.complete = false
	assert_eq(_posts(s).total("wood"), 0, "en obras no da puestos")


func test_two_camps_together_do_not_double_the_posts() -> void:
	var s := _field(0, {})
	_forest(s, 10, Vector2i(30, 10))
	_depot(s, "lumber_camp", Vector2i(27, 11))
	assert_eq(_posts(s).total("wood"), 5)
	assert_eq(_posts(s, {"kind": "lumber_camp", "origin": Vector2i(33, 11)}).total("wood"), 6, "cada árbol, para el más cercano (se redondea)")


func test_nobody_works_beyond_the_posts_and_the_plus_stops() -> void:
	var s := _field(8, {"wood": 8, "food": 0})
	_forest(s, 6, Vector2i(8, 3))
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(_at(s, "wood"), 3)
	assert_eq(WorkSplit.without_place(s.state, s.data, "player"), "wood")
	assert_true(WorkSplit.is_full(s.state, s.data, "player", "wood"))
	s.shift_work("wood", 1)
	assert_eq(int(s.state.work_split["player"]["wood"]), 8, "no se piden más de los que caben")
	_depot(s, "lumber_camp", Vector2i(30, 12))
	_forest(s, 10, Vector2i(33, 10))
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(_at(s, "wood"), 8, "con otro campamento caben todos")


func test_losing_a_camp_sends_them_elsewhere_and_back() -> void:
	var s := _field(6, {"wood": 6})
	_forest(s, 4, Vector2i(8, 3))
	_forest(s, 8, Vector2i(33, 10))
	_node(s, "gold", Vector2i(3, 8))
	_node(s, "stone", Vector2i(6, 8))
	var camp: Building = _depot(s, "lumber_camp", Vector2i(30, 12))
	s.state.rebuild_occupancy()
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(_at(s, "wood"), 6)
	camp.hp = 0
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(_at(s, "wood"), 2, "los que caben junto al centro urbano")
	assert_eq(_at(s, "gold") + _at(s, "stone"), 4, "los demás ayudan en otra cosa")
	assert_eq(int(s.state.work_split["player"]["wood"]), 6, "lo que se pidió no cambia")
	camp.hp = camp.max_hp
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(_at(s, "wood"), 6, "y vuelven")


func test_too_many_in_a_camp_leave_only_the_ones_that_do_not_fit() -> void:
	var s := _field(5, {"wood": 5})
	_forest(s, 10, Vector2i(8, 3))
	WorkSplit.assign(s.state, s.data, "player")
	assert_eq(_at(s, "wood"), 5)
	for id: int in s.state.resources.keys().slice(0, 4):
		s.state.resources.erase(id)
	s.state.rebuild_occupancy()
	s.end_turn()
	assert_eq(_at(s, "wood"), 3)


func test_abundance_changes_the_posts() -> void:
	var s := _field(0, {})
	_forest(s, 8, Vector2i(8, 3))
	assert_eq(_posts(s).total("wood"), 4)
	s.data._amount_pct = 200
	assert_eq(_posts(s).total("wood"), 8)


func test_the_player_only_counts_what_it_knows() -> void:
	var s := _field(0, {})
	_forest(s, 8, Vector2i(8, 3))
	s.state.visions["player"] = Vision.create(60, 40, "player")
	assert_eq(_posts(s).total("wood"), 0)
