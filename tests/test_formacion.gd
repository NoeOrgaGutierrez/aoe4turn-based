extends "res://tests/base_test.gd"
## Orientar a las tropas y ponerlas en formación (`Ranks`, `docs/diseño/unidades.md`, «Formación»).


func _session(size: int = 48) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.rival_ai_enabled = false
	s.state = GameState.new()
	s.state.map = GameMap.create(size, size)
	s.state.vision = Vision.create(size, size)
	s.state.ai.clear()
	reveal_all(s.state)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _troops(s: GameSession, kinds: Array, cells: Array, owner: String = "player") -> Array[Unit]:
	var out: Array[Unit] = []
	for i in kinds.size():
		out.append(_add(s, kinds[i], cells[i], owner))
	return out


func _ids(men: Array[Unit]) -> Array[int]:
	var out: Array[int] = []
	for u in men:
		out.append(u.id)
	return out


func _alone(s: GameSession) -> void:
	var seen: Dictionary = {}
	for u: Unit in s.state.units.values():
		if not u.dead:
			assert_true(not seen.has(u.pos), "una por casilla: %s" % u.pos)
			seen[u.pos] = true


## Lo que se separan entre sí las que más lejos están.
func _spread(men: Array[Unit]) -> int:
	var out: int = 0
	for a in men:
		for b in men:
			out = maxi(out, TurnResolver._cheb(a.pos, b.pos))
	return out


const MIXED := ["archer", "spearman", "archer", "spearman", "horseman", "archer"]
const LINE := [Vector2i(12, 18), Vector2i(8, 19), Vector2i(12, 20), Vector2i(8, 21), Vector2i(8, 22), Vector2i(12, 22)]


func _faces(s: GameSession, men: Array[Unit], look: Vector2i) -> void:
	var front: int = 1 << 20
	var back: int = -(1 << 20)
	for u in men:
		var along: int = u.pos.x * look.x + u.pos.y * look.y
		if Ranks.is_back(s.data, u):
			back = maxi(back, along)
		else:
			front = mini(front, along)
		assert_eq(u.order.look, look, "se queda mirando hacia allí")
	assert_true(front > back, "delante, los de cuerpo a cuerpo: %s" % [men.map(func(u: Unit) -> Vector2i: return u.pos)])


func test_miran_hacia_donde_se_apunta() -> void:
	for look: Vector2i in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var s := _session()
		var men := _troops(s, MIXED, LINE)
		s.order_move(_ids(men), Vector2i(24, 20), "", look)
		for i in 9:
			s.end_turn()
		_faces(s, men, look)
		_alone(s)


func test_giran_sin_irse_de_su_sitio() -> void:
	var s := _session()
	var men := _troops(s, MIXED, LINE)
	s.order_move(_ids(men), Vector2i(20, 20), "", Vector2i(1, 0))
	for i in 5:
		s.end_turn()
	s.order_move(_ids(men), Vector2i(20, 20), "", Vector2i(-1, 0))
	for i in 3:
		s.end_turn()
	_faces(s, men, Vector2i(-1, 0))
	assert_true(_spread(men) <= 5)


func test_sin_apuntar_no_se_forman_y_cada_una_va_a_su_paso() -> void:
	var s := _session()
	var men := _troops(s, ["spearman", "horseman"], [Vector2i(10, 10), Vector2i(10, 11)])
	assert_eq(s.preview_group(_ids(men), Vector2i(30, 10))["places"], {})
	s.order_move(_ids(men), Vector2i(30, 10))
	assert_eq([men[0].steps_left(), men[1].steps_left()], [0, 0])
	assert_true(men[1].pos.x - men[0].pos.x >= men[1].move_per_turn - men[0].move_per_turn, "el jinete no espera")


func test_la_vista_previa_es_donde_acaban() -> void:
	var s := _session()
	var men := _troops(s, MIXED, LINE)
	var spots: Dictionary = s.preview_group(_ids(men), Vector2i(14, 20), Vector2i(1, 0))["places"]
	assert_eq(spots.size(), men.size())
	s.order_move(_ids(men), Vector2i(14, 20), "", Vector2i(1, 0))
	for i in 5:
		s.end_turn()
	for u in men:
		assert_eq(u.pos, spots[u.id])


func test_los_aldeanos_van_pero_no_forman() -> void:
	var s := _session()
	var men := _troops(s, ["spearman", "archer", "villager"], [Vector2i(10, 10), Vector2i(10, 11), Vector2i(10, 12)])
	assert_eq(s.preview_group(_ids(men), Vector2i(14, 10), Vector2i(1, 0))["places"].size(), 2)
	s.order_move(_ids(men), Vector2i(14, 10), "", Vector2i(1, 0))
	for i in 3:
		s.end_turn()
	_alone(s)


func test_la_direccion_va_en_la_partida_en_red_y_en_la_guardada() -> void:
	var a := _session()
	var b := _session()
	var log := OrderLog.new()
	var men := _troops(a, MIXED, LINE)
	b.state = GameState.from_dict(a.state.to_dict(), b.data)
	a.net = true
	a.ordered.connect(func(f: String, args: Array) -> void: log.add(f, args))
	a.order_move(_ids(men), Vector2i(24, 20), "", Vector2i(0, 1))
	a.order_next(_ids(men), Order.TYPE_MOVE, Vector2i(24, 30), -1, "", Vector2i(1, 0))
	assert_eq(log.entries.size(), 2)
	assert_eq(OrderLog.from_variant(log.to_text()).apply(b, "player"), 2)
	for id in _ids(men):
		assert_eq(b.state.units[id].order.look, Vector2i(0, 1))
		assert_eq(b.state.units[id].queue[0].look, Vector2i(1, 0))
		assert_eq(Order.from_dict(b.state.units[id].order.to_dict()).look, Vector2i(0, 1))
	var old := OrderLog.new() # sin dirección, como antes
	old.add("order_move", [_ids(men), Vector2i(30, 20)])
	assert_eq(old.apply(b, "player"), 1)
	assert_eq(b.state.units[men[0].id].order.look, Vector2i.ZERO)


func test_con_mayus_la_caja_suma_sin_quitar() -> void:
	assert_eq(SelectionRules.added([5, 2] as Array[int], [2, 7] as Array[int]), [2, 5, 7] as Array[int])
