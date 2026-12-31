extends "res://tests/base_test.gd"
## Modo diablo (`RivalAITactica`): cada golpe se elige viendo cómo ha salido el anterior, y a quien no le conviene pegar no pega.


func _field(level: String = "devil") -> GameSession:
	var s := GameSession.new()
	s.new_game(7)
	s.rival_ai_enabled = false
	s.state.ai["rival"] = level
	s.state.units.clear()
	s.state.resources.clear()
	s.state.map = GameMap.create(s.state.map.width, s.state.map.height)
	s.state.rebuild_occupancy()
	return s


func _unit(s: GameSession, kind: String, owner: String, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, pos, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _ai(s: GameSession) -> RivalAI:
	s.state.update_visions(s.data)
	var ai := RivalAI.new()
	ai.who = "rival"
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai._vision = s.state.vision_of("rival")
	ai._tc = ai._find_tc()
	return ai


func _side(s: GameSession, owner: String) -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in s.state.units.values():
		if u.owner == owner and not u.dead:
			out.append(u)
	return out


func _fight(s: GameSession) -> void:
	RivalAITactica.fight(_ai(s), _side(s, "rival"), _side(s, "player"))
	TroopTurns.finish(s.state, s.data, "rival")


func _mid(s: GameSession) -> Vector2i:
	return Vector2i(s.state.map.width, s.state.map.height) / 2


func test_se_puede_elegir_y_no_recolecta_mas_que_la_dificil() -> void:
	var s := _field()
	assert_eq(s.data.ai_param("gather_pct", "devil"), s.data.ai_param("gather_pct", "hard"), "la misma ayuda que la difícil")
	for level in s.data.ai_difficulties():
		assert_true(NewGamePanel.NAMES.has(level) and NewGamePanel.HINTS.has(level), "nombre y explicación de %s" % level)


func test_tira_desde_donde_no_le_contestan() -> void:
	var s := _field()
	var at: Vector2i = _mid(s)
	var archer: Unit = _unit(s, "archer", "rival", at)
	var foe: Unit = _unit(s, "spearman", "player", at + Vector2i(1, 0))
	foe.hp = 20
	_fight(s)
	assert_true(foe.hp < 20, "le ha dado")
	assert_eq(archer.hp, archer.max_hp, "sin recibir respuesta")


func test_no_ataca_a_quien_le_gana_y_se_aparta() -> void:
	var s := _field()
	var at: Vector2i = _mid(s)
	var archer: Unit = _unit(s, "archer", "rival", at)
	archer.hp = 15
	for i in 4:
		_unit(s, "swordsman", "player", at + Vector2i(5, i - 1))
	_fight(s)
	assert_eq(archer.hp, 15, "no se ha metido")
	assert_true(_side(s, "player").all(func(f: Unit) -> bool: return RivalAI._cheb(f.pos, archer.pos) > f.move_per_turn + 1), "fuera de su alcance, en %s" % archer.pos)


func test_remata_al_malherido_antes_que_empezar_otro() -> void:
	var s := _field()
	var at: Vector2i = _mid(s)
	_unit(s, "archer", "rival", at)
	_unit(s, "archer", "rival", at + Vector2i(0, 1))
	_unit(s, "archer", "player", at + Vector2i(4, 0))
	var weak: Unit = _unit(s, "archer", "player", at + Vector2i(4, 1))
	weak.hp = 18
	_fight(s)
	assert_true(weak.dead or weak.hp <= 0, "ha caído el malherido, le quedan %d" % weak.hp)


## El ensayo se hace en una copia: ni las tropas ni la memoria de la partida cambian.
func test_ensayar_no_toca_la_partida() -> void:
	var s := _field()
	var at: Vector2i = _mid(s)
	for i in 3:
		_unit(s, "swordsman", "rival", at + Vector2i(0, i))
		_unit(s, "archer", "player", at + Vector2i(4, i))
	var ai: RivalAI = _ai(s)
	var before: String = JSON.stringify(s.state.to_dict())
	RivalAIEnsayo.best(ai, _side(s, "rival"), _side(s, "player"), false)
	assert_eq(JSON.stringify(s.state.to_dict()), before)


func test_los_aldeanos_echan_a_quien_entra_solo_y_no_a_un_ejercito() -> void:
	for enemies in [1, 8]:
		var s := _field()
		s.data.ai["difficulties"]["devil"]["militia_pct"] = 35
		var at: Vector2i = _ai(s)._tc.origin + Vector2i(-6, 0)
		for i in 5:
			_unit(s, "villager", "rival", at + Vector2i(0, i))
		for i in enemies:
			_unit(s, "clubman", "player", at + Vector2i(-2, i))
		var ai: RivalAI = _ai(s)
		RivalAITactica.militia(ai, _side(s, "player"))
		var up: int = _side(s, "rival").filter(func(u: Unit) -> bool: return not u.is_idle() and u.order.type == Order.TYPE_ATTACK).size()
		assert_true(up >= 2 if enemies == 1 else up == 0, "%d grupos contra %d" % [up, enemies])


func test_los_golpes_de_su_turno_van_numerados_sin_repetir() -> void:
	var events: Array[Dictionary] = [{"type": "attacked", "order": 0}, {"type": "attacked", "order": 1}]
	GameSession._add_events(events, [{"type": "attacked", "order": 0}] as Array[Dictionary])
	assert_eq(events.map(func(e: Dictionary) -> int: return e["order"]), [0, 1, 2])


func test_dos_partidas_iguales_salen_iguales() -> void:
	var sums: Array = []
	for _n in 2:
		var s := GameSession.new()
		s.new_match(9, [{"civ": "francia", "ai": "devil"}, {"civ": "rus", "ai": "hard"}], "", 56)
		for _i in 45:
			s.end_turn()
		sums.append(s.checksum())
	assert_eq(sums[0], sums[1])
