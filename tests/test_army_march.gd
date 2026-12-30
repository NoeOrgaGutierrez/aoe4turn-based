extends "res://tests/base_test.gd"
## Ejércitos en formación (`ArmyMarch`, `docs/diseño/unidades.md`, «Ejércitos»).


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


func _army(s: GameSession, kinds: Array, cells: Array, owner: String = "player") -> Array[Unit]:
	var out: Array[Unit] = []
	for i in kinds.size():
		out.append(_add(s, kinds[i], cells[i], owner))
	assert_true(s.set_army(_ids(out), 1, owner))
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


func test_marchan_juntos_con_los_arqueros_detras() -> void:
	for target: Vector2i in [Vector2i(36, 20), Vector2i(10, 42), Vector2i(34, 42), Vector2i(10, 4)]:
		var s := _session()
		var men := _army(s, MIXED, LINE)
		var way: Vector2i = ArmyMarch.toward(target - Vector2i(10, 20))
		s.order_move(_ids(men), target)
		for turn in 12:
			_alone(s)
			s.end_turn()
			_alone(s)
			assert_true(_spread(men) <= 6, "hacia %s, turno %d: separadas %d" % [target, turn, _spread(men)])
			if turn >= 2:
				for a in men:
					for b in men:
						if ArmyMarch.is_back(s.data, a) and not ArmyMarch.is_back(s.data, b):
							var d: Vector2i = b.pos - a.pos
							assert_true(d.x * way.x + d.y * way.y > 0, "hacia %s, turno %d: %s %s detrás de %s %s" % [target, turn, a.kind, a.pos, b.kind, b.pos])
			if men.all(func(u: Unit) -> bool: return u.is_idle()):
				break
		assert_true(men.all(func(u: Unit) -> bool: return u.is_idle()), "llegan todas a %s" % target)
		assert_true(men.any(func(u: Unit) -> bool: return u.pos == target and not ArmyMarch.is_back(s.data, u)), "la primera fila, donde se pulsó")


func test_ya_formados_no_tardan_mas_que_la_mas_lenta() -> void:
	var s := _session()
	var men := _army(s, ["spearman", "horseman", "archer", "archer"], [Vector2i(10, 10), Vector2i(10, 11), Vector2i(9, 10), Vector2i(9, 11)])
	s.order_move(_ids(men), Vector2i(22, 10))
	for i in 2:
		s.end_turn()
	assert_eq(men[0].move_per_turn, 4)
	for i in 1:
		s.end_turn()
	assert_true(men.all(func(u: Unit) -> bool: return u.is_idle()), "12 casillas a 4 por turno, en 3 turnos")


func test_esperan_a_la_que_va_atras_pero_no_a_la_que_esta_muy_lejos() -> void:
	var s := _session()
	var men := _army(s, ["spearman", "spearman", "spearman"], [Vector2i(20, 10), Vector2i(20, 11), Vector2i(12, 10)])
	s.order_move(_ids(men), Vector2i(40, 10))
	assert_true(men[0].pos.x <= 21, "la esperan: %s" % men[0].pos)
	for i in 3:
		s.end_turn()
	assert_true(_spread(men) <= 2, "ya van juntas")
	s = _session()
	men = _army(s, ["spearman", "spearman", "spearman"], [Vector2i(24, 10), Vector2i(24, 11), Vector2i(2, 10)])
	s.order_move(_ids(men), Vector2i(40, 10))
	assert_eq(men[0].pos.x, 28, "a la que está a más de tres turnos no la esperan")
	assert_eq(men[2].pos.x, 6)


func test_por_un_paso_estrecho_pasan_y_se_vuelven_a_formar() -> void:
	var s := _session()
	for y in 48:
		if y != 20:
			s.state.map.blocked[Vector2i(20, y)] = true
	var men := _army(s, MIXED, LINE)
	s.order_move(_ids(men), Vector2i(34, 20))
	for i in 16:
		s.end_turn()
		_alone(s)
	assert_true(men.all(func(u: Unit) -> bool: return u.is_idle() and u.pos.x > 28), "%s" % [men.map(func(u: Unit) -> Vector2i: return u.pos)])


func test_miran_al_enemigo_que_tienen_cerca() -> void:
	var s := _session()
	_add(s, "spearman", Vector2i(30, 16), "rival")
	var men := _army(s, ["spearman", "spearman", "archer", "archer"], [Vector2i(20, 20), Vector2i(20, 21), Vector2i(19, 20), Vector2i(19, 21)])
	s.order_move(_ids(men), Vector2i(30, 20))
	for i in 5:
		s.end_turn()
	assert_eq([men[0].pos.y, men[1].pos.y, men[2].pos.y, men[3].pos.y], [20, 20, 21, 21], "la primera fila, hacia el enemigo del norte")


func test_atacar_a_quien_no_alcanzan_los_acerca_en_formacion() -> void:
	var s := _session()
	var foe := _add(s, "spearman", Vector2i(30, 20), "rival")
	_add(s, "scout", Vector2i(30, 24)) # para no perderlo de vista
	var men := _army(s, ["spearman", "horseman", "archer"], [Vector2i(10, 20), Vector2i(10, 21), Vector2i(10, 22)])
	s.order_attack(_ids(men), foe.id)
	assert_eq(foe.hp, foe.max_hp)
	assert_true(men[1].pos.x <= 14, "el jinete no se adelanta: %s" % men[1].pos)
	assert_true(men[2].pos.x < men[0].pos.x, "el arquero, detrás")
	assert_true(men.all(func(u: Unit) -> bool: return u.order.type == Order.TYPE_ATTACK and u.order.is_active()), "siguen con la orden de atacar")
	for i in 5:
		s.end_turn()
	assert_true(foe.dead or foe.hp < foe.max_hp, "y al llegar pegan")


func test_defenderse_vale_para_todo_el_ejercito_y_cierra_filas() -> void:
	var s := _session()
	var men := _army(s, ["archer", "spearman", "archer", "spearman"], [Vector2i(20, 20), Vector2i(18, 20), Vector2i(20, 21), Vector2i(18, 21)])
	var foe := _add(s, "spearman", Vector2i(26, 20), "rival")
	s.defend([men[0].id] as Array[int])
	assert_true(men.all(func(u: Unit) -> bool: return u.guard), "con elegir una basta")
	for a in [men[0], men[2]]:
		for b in [men[1], men[3]]:
			assert_true(b.pos.x > a.pos.x, "los lanceros, delante: %s %s" % [a.pos, b.pos])
	_alone(s)
	assert_eq(PendingOrders.groups(s.state, s.data, "player").size(), 0)
	var copy: Unit = Unit.from_dict(JSON.parse_string(JSON.stringify(men[0].to_dict())))
	assert_eq(copy.closed, men[0].closed, "se guarda")
	s.end_turn()
	assert_true(men.all(func(u: Unit) -> bool: return u.defending), "cerrar filas no quita la defensa")
	var before: Array = men.map(func(u: Unit) -> Vector2i: return u.pos)
	s.end_turn()
	assert_eq(men.map(func(u: Unit) -> Vector2i: return u.pos), before, "y no se vuelven a mover")
	assert_true(not foe.dead)


func test_cerrar_filas_no_sirve_para_andar_y_defenderse() -> void:
	var s := _session()
	_add(s, "spearman", Vector2i(26, 20), "rival")
	var men := _army(s, ["archer", "spearman"], [Vector2i(20, 20), Vector2i(18, 20)])
	s.order_move(_ids(men), Vector2i(20, 24))
	var at: Array = men.map(func(u: Unit) -> Vector2i: return u.pos)
	s.defend(_ids(men))
	assert_eq(men.map(func(u: Unit) -> Vector2i: return u.pos), at)
	s.end_turn()
	assert_true(not men.any(func(u: Unit) -> bool: return u.defending), "quien ya ha andado no se defiende")
	s = _session()
	men = _army(s, ["archer", "spearman"], [Vector2i(20, 20), Vector2i(18, 20)])
	s.defend(_ids(men))
	assert_eq([men[0].pos, men[1].pos], [Vector2i(20, 20), Vector2i(18, 20)], "sin enemigo cerca no se mueven")


func test_la_maquina_tambien_cierra_filas() -> void:
	var s := _session()
	s.state.ai["rival"] = "normal"
	_add(s, "spearman", Vector2i(28, 20))
	var men := _army(s, ["archer", "spearman"], [Vector2i(21, 20), Vector2i(20, 20)], "rival")
	for u in men:
		u.attack = 0 # que no salgan a por él
	TroopTurns.finish(s.state, s.data, "rival")
	assert_true(men[1].pos.x > men[0].pos.x and men[0].defending and men[1].defending, "%s %s" % [men[0].pos, men[1].pos])


func test_se_guarda_a_media_marcha_y_sigue_igual() -> void:
	var a := _session()
	var men := _army(a, MIXED, LINE)
	a.order_move(_ids(men), Vector2i(36, 24))
	a.end_turn()
	var b := _session()
	b.state = GameState.from_dict(JSON.parse_string(JSON.stringify(a.state.to_dict())), b.data)
	for i in 4:
		a.end_turn()
		b.end_turn()
	assert_eq(OrderLog.checksum(a.state), OrderLog.checksum(b.state))


# --- Orientar el ejército ---

func _faces(s: GameSession, men: Array[Unit], look: Vector2i) -> void:
	var front: int = 1 << 20
	var back: int = -(1 << 20)
	for u in men:
		var along: int = u.pos.x * look.x + u.pos.y * look.y
		if ArmyMarch.is_back(s.data, u):
			back = maxi(back, along)
		else:
			front = mini(front, along)
		assert_eq(u.order.look, look, "se queda mirando hacia allí")
	assert_true(front > back, "delante, los de cuerpo a cuerpo: %s" % [men.map(func(u: Unit) -> Vector2i: return u.pos)])


func test_miran_hacia_donde_se_apunta() -> void:
	for look: Vector2i in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var s := _session()
		var men := _army(s, MIXED, LINE)
		s.order_move(_ids(men), Vector2i(24, 20), "", look)
		for i in 9:
			s.end_turn()
		_faces(s, men, look)
		_alone(s)


func test_giran_sin_irse_de_su_sitio() -> void:
	var s := _session()
	var men := _army(s, MIXED, LINE)
	s.order_move(_ids(men), Vector2i(20, 20), "", Vector2i(1, 0))
	for i in 5:
		s.end_turn()
	s.order_move(_ids(men), Vector2i(20, 20), "", Vector2i(-1, 0))
	for i in 3:
		s.end_turn()
	_faces(s, men, Vector2i(-1, 0))
	assert_true(_spread(men) <= 5)


func test_lo_que_dice_el_jugador_manda_sobre_el_enemigo() -> void:
	var s := _session()
	_add(s, "spearman", Vector2i(26, 20), "rival")
	var men := _army(s, MIXED, LINE)
	s.order_move(_ids(men), Vector2i(20, 20), "", Vector2i(0, -1))
	for i in 5:
		s.end_turn()
	s.defend(_ids(men))
	_faces(s, men, Vector2i(0, -1))


func test_la_direccion_va_en_la_partida_en_red_y_en_la_guardada() -> void:
	var a := _session()
	var b := _session()
	var log := OrderLog.new()
	var men := _army(a, MIXED, LINE)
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
