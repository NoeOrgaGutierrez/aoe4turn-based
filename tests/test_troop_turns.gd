extends "res://tests/base_test.gd"
## Tropas por orden, base a la vez (`docs/diseño/turnos_por_orden.md`).


func _session(by_side: bool = true) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.rival_ai_enabled = false
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	if not by_side:
		s.state.options = TroopTurns.TOGETHER.duplicate()
	reveal_all(s.state)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _blows(events: Array) -> Array:
	return events.filter(func(e: Dictionary) -> bool: return e["type"] == "attacked").map(
		func(e: Dictionary) -> Array: return [e["attacker_id"], e.get("victim_id", -1)])


func test_en_linea_aun_van_todos_a_la_vez() -> void:
	var s := _session(false)
	var a := _add(s, "spearman", Vector2i(10, 10))
	s.order_move([a.id], Vector2i(12, 10))
	assert_eq(a.pos, Vector2i(10, 10), "a la vez: no se mueve hasta acabar el turno")
	assert_true(not s.data.option_ids().has("turns"), "no se elige: contra la IA siempre se juega por orden")


func test_se_mueve_en_cuanto_se_manda() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var seen: Array = []
	s.troops_acted.connect(func(ev: Array[Dictionary]) -> void: seen.append_array(ev))
	s.order_move([a.id], Vector2i(11, 10))
	assert_eq(a.pos, Vector2i(11, 10))
	assert_eq(a.steps_left(), a.move_per_turn - 1, "le quedan los demás pasos")
	assert_eq(seen.size(), 1)
	assert_eq(s.state.turn, 1, "sin acabar el turno")
	s.order_move([a.id], Vector2i(30, 10))
	assert_eq(a.pos.x, 10 + a.move_per_turn, "no anda más de lo suyo")
	assert_eq(a.steps_left(), 0)
	s.end_turn()
	assert_eq(a.pos.x, 10 + a.move_per_turn, "ni al acabar el turno")
	assert_eq(a.steps_left(), a.move_per_turn, "el turno nuevo se lo devuelve")
	s.end_turn()
	assert_eq(a.pos.x, 10 + 2 * a.move_per_turn, "sigue el viaje de varios turnos")


func test_golpe_y_respuesta_a_la_vez() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var b := _add(s, "spearman", Vector2i(12, 10), "rival")
	var full: int = UnitTraits.damage(s.state, s.data, b, a)
	b.hp = 1 # cae con el golpe, pero responde
	full = UnitTraits.damage(s.state, s.data, b, a)
	s.order_attack([a.id], b.id)
	assert_true(b.dead, "cae")
	assert_eq(a.hp, a.max_hp - full, "con las figuras de antes del choque")
	assert_true(full > 0)


func test_pueden_caer_los_dos() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var b := _add(s, "spearman", Vector2i(11, 10), "rival")
	a.hp = 1
	b.hp = 1
	s.order_attack([a.id], b.id)
	assert_true(a.dead and b.dead)


func test_no_responde_si_no_llega() -> void:
	var s := _session()
	var a := _add(s, "archer", Vector2i(10, 10))
	var r: int = s.data.unit_range(a)
	var b := _add(s, "spearman", Vector2i(10 + r, 10), "rival")
	s.order_attack([a.id], b.id)
	assert_true(b.hp < b.max_hp)
	assert_eq(a.hp, a.max_hp)


func test_un_golpe_por_turno_y_ya_no_se_mueve() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var b := _add(s, "spearman", Vector2i(11, 10), "rival")
	s.order_attack([a.id], b.id)
	var hp: int = b.hp
	assert_eq(CombatForecast.fight(s.state, s.data, [a.id], b.id, -1, "player"), {}, "ya no hay ataque que anunciar")
	s.order_attack([a.id], b.id)
	assert_eq(b.hp, hp, "solo pega una vez")
	s.order_move([a.id], Vector2i(8, 10))
	assert_eq(a.pos, Vector2i(10, 10), "quien ha pegado se queda")


func test_paran_cuando_cae() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var c := _add(s, "spearman", Vector2i(10, 12))
	var b := _add(s, "spearman", Vector2i(11, 11), "rival")
	b.hp = 1
	s.order_attack([a.id, c.id], b.id)
	assert_true(b.dead)
	assert_eq(c.acted, Unit.ACT_FREE, "la segunda queda libre")
	assert_eq(c.pos, Vector2i(10, 12))
	assert_true(c.is_idle())


func test_primero_disparan_los_arqueros() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var c := _add(s, "archer", Vector2i(9, 10))
	var b := _add(s, "spearman", Vector2i(12, 10), "rival")
	var seen: Array = []
	s.troops_acted.connect(func(ev: Array[Dictionary]) -> void: seen.append_array(ev))
	s.order_attack([a.id, c.id], b.id)
	assert_eq(_blows(seen), [[c.id, b.id], [a.id, b.id], [b.id, a.id]])


func test_luego_juega_el_otro_bando() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var b := _add(s, "spearman", Vector2i(13, 10), "rival")
	s.state.ai["rival"] = "easy"
	var phases: Array = []
	s.turn_resolved.connect(func(ev: Array[Dictionary]) -> void: phases.append([s.moving.duplicate(), _blows(ev)]))
	s.end_turn()
	assert_eq(phases[-1][0], [], "al final, la base de todos")
	assert_eq(s.state.turn, 2)
	assert_true(not s.is_resolving)
	assert_true(a.hp < a.max_hp and b.hp < b.max_hp, "la de la máquina ataca y la tuya responde")


func test_la_torre_dispara_en_el_turno_de_su_bando() -> void:
	var s := _session()
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "tower"
	b.size = s.data.building_size("tower")
	b.origin = Vector2i(20, 20)
	b.complete = true
	b.owner = "rival"
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	var a := _add(s, "scout", Vector2i(23, 20))
	var shots: Array = []
	s.turn_resolved.connect(func(ev: Array[Dictionary]) -> void:
		for e in ev:
			if e["type"] == "defense_shot":
				shots.append([s.moving.duplicate(), e["victim_id"]]))
	s.end_turn()
	assert_eq(shots, [[["rival"], a.id]], "una vez por ronda")


func test_los_aldeanos_tambien_andan_ya() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(10, 10))
	s.order_move([v.id], Vector2i(12, 10))
	assert_eq(v.pos, Vector2i(12, 10))
	assert_true(v.is_idle())
	s.order_move([v.id], Vector2i(30, 10))
	assert_eq(v.pos, Vector2i(10 + v.move_per_turn, 10), "no anda más de lo suyo")
	s.end_turn()
	assert_eq(v.pos, Vector2i(10 + v.move_per_turn, 10), "ni al cerrar la ronda")


func test_van_ya_al_trabajo_y_recogen_al_cerrar_la_ronda() -> void:
	for far in [1, 3, 9]:
		var ya := _session()
		var al_final := _session()
		for s: GameSession in [ya, al_final]:
			var tree := ResourceNode.new()
			tree.id = s.state.new_id()
			tree.type = "wood"
			tree.pos = Vector2i(20, 10)
			tree.remaining = 1000
			s.state.resources[tree.id] = tree
			s.state.map.blocked[tree.pos] = true
			reveal_all(s.state)
			var v := _add(s, "villager", Vector2i(20 - far, 10))
			s._ai_playing = s == al_final # así su orden espera al cierre, como las de la máquina
			assert_true(s.order_gather([v.id], tree.id)["ok"])
			s._ai_playing = false
			assert_eq(v.pos.x, 20 - far if s == al_final else mini(20 - far + v.move_per_turn, 19))
			assert_eq(v.carry_amount, 0, "aún no recoge")
			for turn in 4:
				s.end_turn()
		assert_eq(ya.checksum(), al_final.checksum(), "a %d casillas: la misma madera en los mismos turnos" % far)


func test_un_soldado_enemigo_para_al_aldeano() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(10, 10))
	_add(s, "spearman", Vector2i(13, 11), "rival")
	s.order_move([v.id], Vector2i(20, 10))
	assert_eq(v.pos, Vector2i(12, 10), "al lado del lancero")
	assert_eq(v.steps_left(), 0)


func test_recien_creada_ya_se_mueve() -> void:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.new_match(5, [{"civ": "francia"}, {"civ": "rus", "ai": "easy"}], "arena", 48, {"resources": "very_high"})
	var center: Building = s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == "player")[0]
	for kind in ["scout", "villager"]:
		var had: Array = s.state.units.keys()
		assert_true(s.queue_unit(center.id, kind))
		var made: Array = []
		while made.is_empty() and s.state.turn < 30:
			s.end_turn()
			made = s.state.units.keys().filter(func(id: int) -> bool: return not had.has(id) and s.state.units[id].owner == "player")
		var u: Unit = s.state.units[made[0]]
		var from: Vector2i = u.pos
		for d: Vector2i in [Vector2i(3, 0), Vector2i(0, 3), Vector2i(-3, 0), Vector2i(0, -3)]:
			if u.pos == from:
				s.order_move([u.id], from + d)
		assert_true(u.pos != from, "%s anda en el turno en que sale" % kind)


func test_se_guarda_lo_gastado() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	s.order_move([a.id], Vector2i(11, 10))
	var back: Unit = Unit.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	assert_eq([back.spent, back.acted], [1, Unit.ACT_FREE])


func test_el_pronostico_acierta() -> void:
	for kinds: Array in [["spearman", "spearman"], ["horseman", "spearman"], ["archer", "spearman"], ["spearman", "archer"]]:
		var s := _session()
		var a := _add(s, kinds[0], Vector2i(10, 10))
		var b := _add(s, kinds[1], Vector2i(12, 10), "rival")
		var f: Dictionary = CombatForecast.fight(s.state, s.data, [a.id], b.id, -1, "player")
		s.order_attack([a.id], b.id)
		assert_eq([b.max_hp - b.hp, a.max_hp - a.hp], [mini(f["damage"], b.max_hp), mini(f["received"], a.max_hp)], str(kinds))


func test_partida_entre_maquinas_identica() -> void:
	var out: Array = []
	for i in 2:
		var s := GameSession.new()
		s.new_match(77, [{"civ": "francia", "ai": "normal"}, {"civ": "rus", "ai": "normal"}], "arena", 48)
		for t in 25:
			s.end_turn()
		assert_eq(s.state.turn, 26)
		out.append(JSON.stringify(s.state.to_dict()))
	assert_true(out[0] == out[1], "determinista")
