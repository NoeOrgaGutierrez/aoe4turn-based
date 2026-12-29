extends "res://tests/base_test.gd"
## Marcha rápida (`FastMarch`): el doble de casillas al empezar el turno en frontera propia sin enemigos cerca.


func _no(v: bool, msg: String = "") -> void:
	assert_true(not v, msg)


func _game() -> GameSession:
	var s := GameSession.new()
	s.new_game(7)
	s.rival_ai_enabled = false
	return s


func _troop(s: GameSession, who: String, at: Vector2i) -> Unit:
	var u: Unit = Unit.create(s.state.new_id(), "swordsman", at, s.data)
	u.owner = who
	s.state.units[u.id] = u
	return u


func _home(s: GameSession) -> Vector2i:
	return Capital.of(s.state, "player").origin + Vector2i(4, 4)


func test_double_at_home() -> void:
	var s := _game()
	var u: Unit = _troop(s, "player", _home(s))
	s.end_turn()
	assert_true(u.fast)
	var from: Vector2i = u.pos
	var goal: Vector2i = Pathfinder.nearest_with_room(s.state.map, from + Vector2i(20, 20), {}, 1, "player")
	var plan: Dictionary = s.preview_path(u.id, goal)
	assert_eq(int(plan["stops"][0]), u.move_per_turn * 2, "la ruta lo enseña")
	s.order_move([u.id] as Array[int], goal)
	s.end_turn()
	assert_eq(u.steps_moved_this_turn, u.move_per_turn * 2)


func test_not_with_enemies_near() -> void:
	var s := _game()
	var u: Unit = _troop(s, "player", _home(s))
	var foe: Unit = _troop(s, "rival", _home(s) + Vector2i(3, 0))
	s.state.update_visions(s.data)
	FastMarch.update(s.state, s.data)
	_no(u.fast)
	_no(foe.fast, "ni en frontera enemiga")
	foe.pos = _home(s) + Vector2i(40, 40)
	FastMarch.update(s.state, s.data)
	assert_true(u.fast)


func test_only_when_moving_and_with_its_army() -> void:
	var s := _game()
	var u: Unit = _troop(s, "player", _home(s))
	var far: Unit = _troop(s, "player", Vector2i(60, 60))
	FastMarch.update(s.state, s.data)
	assert_eq(u.pace(), u.move_per_turn, "sin orden de moverse, lo de siempre")
	u.order = Order.new()
	u.order.type = Order.TYPE_ATTACK
	assert_eq(u.pace(), u.move_per_turn)
	u.army = 1
	far.army = 1
	FastMarch.update(s.state, s.data)
	_no(u.fast, "el ejército va junto")


func test_it_is_saved() -> void:
	var s := _game()
	var u: Unit = _troop(s, "player", _home(s))
	s.end_turn()
	var again: GameState = GameState.from_dict(s.state.to_dict(), s.data)
	assert_true((again.units[u.id] as Unit).fast)
	assert_eq(again.to_dict(), s.state.to_dict())
