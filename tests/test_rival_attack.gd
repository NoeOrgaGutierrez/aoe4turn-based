extends "res://tests/base_test.gd"
## IA atacante del rival (#222, parte 4): ataque a edificios, oleadas, retirada y memoria guardada.


func _game() -> GameSession:
	var s := GameSession.new()
	s.new_game(7)
	s.rival_ai_enabled = false
	for id: int in s.state.units.keys(): # solo cuentan los lanceros que pone cada prueba
		if s.state.units[id].kind == "clubman":
			s.state.units.erase(id)
	return s


func _tc(s: GameSession, owner: String) -> Building:
	for b: Building in s.state.buildings.values():
		if b.owner == owner and b.kind == "town_center":
			return b
	return null


func _spear(s: GameSession, owner: String, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), "spearman", pos, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


## Una oleada del rival junto a su centro urbano y el centro urbano del jugador en su memoria de niebla.
func _wave_setup(s: GameSession, know_player_base: bool, unit_count: int = -1) -> Array[Unit]:
	var tc: Building = _tc(s, "rival")
	var out: Array[Unit] = []
	var count: int = unit_count if unit_count > 0 else s.data.ai_param("wave_size")
	for i in count:
		out.append(_spear(s, "rival", tc.origin + Vector2i(-2 + i % 3, -3 - i / 3)))
	s.state.turn = 45
	s.state.update_visions(s.data)
	if know_player_base:
		var p: Building = _tc(s, "player")
		s.state.rival_vision.seen_buildings[p.id] = {"kind": p.kind, "owner": p.owner, "origin": p.origin,
			"size": p.size, "complete": true, "progress": 0, "effort": 0, "ruined": false}
	return out


func test_atacar_un_centro_urbano_le_quita_vida_y_lo_arruina() -> void:
	var s := _game()
	var target: Building = _tc(s, "player")
	var u := _spear(s, "rival", target.origin + Vector2i(-1, -1))
	s.state.rival_vision.seen_buildings[target.id] = {"kind": target.kind, "owner": target.owner,
		"origin": target.origin, "size": target.size, "complete": true, "progress": 0, "effort": 0, "ruined": false}
	var r: Dictionary = s.order_attack_building([u.id] as Array[int], target.id, "rival")
	assert_true(r["ok"], "la orden vale contra un edificio enemigo conocido")
	s.end_turn()
	assert_true(target.hp < target.max_hp, "el edificio recibe daño")
	target.hp = 1
	s.end_turn()
	assert_true(target.is_ruined() and target.owner == "player", "queda en ruinas")
	assert_eq(u.order.status, Order.STATUS_COMPLETED, "la orden se completa")


func test_atacar_edificio_se_rechaza_si_es_propio_o_desconocido() -> void:
	var s := _game()
	var mine: Building = _tc(s, "rival")
	var theirs: Building = _tc(s, "player")
	var u := _spear(s, "rival", mine.origin + Vector2i(-2, -2))
	assert_true(not (s.order_attack_building([u.id] as Array[int], mine.id, "rival")["ok"]), "no ataca lo propio")
	assert_eq(s.order_attack_building([u.id] as Array[int], theirs.id, "rival")["reason"], "unexplored",
		"no ataca lo que no ha visto")
	assert_true(u.order == null, "sin cambios")
	var v := _spear(s, "player", theirs.origin + Vector2i(-1, -1))
	assert_true(not (s.order_attack_building([v.id] as Array[int], theirs.id)["ok"]), "tampoco el jugador sus propios edificios")


func test_la_oleada_no_sale_antes_de_tiempo_ni_sin_tropas() -> void:
	var s := _game()
	var units := _wave_setup(s, true)
	s.state.turn = 10
	s.rival_ai_enabled = true
	RivalAI.play(s)
	for u in units:
		assert_true(u.order == null or u.order.type != Order.TYPE_ATTACK, "antes de first_attack_turn nadie sale a atacar")
	assert_true(s.state.ai_memory.is_empty(), "sin oleada")
	s.state.turn = 45
	units[0].dead = true
	units.remove_at(0)
	for i in units.size(): # queda una escuadra, y a menos de la mitad: menos hombres que `wave_size`
		units[i].dead = i > 0
	units[0].hp = units[0].max_hp / 4
	RivalAI.play(s)
	assert_true(not (bool(s.state.ai_memory.get("wave_active", false))), "con menos de wave_size no sale")


func test_la_oleada_ataca_la_base_vista() -> void:
	var s := _game()
	var units := _wave_setup(s, true)
	s.rival_ai_enabled = true
	RivalAI.play(s)
	var p: Building = _tc(s, "player")
	assert_true(bool(s.state.ai_memory["wave_active"]), "la oleada sale")
	assert_eq((s.state.ai_memory["wave_ids"] as Array).size(), s.data.ai_param("wave_size"), "con todos los soldados")
	for u in units:
		assert_true(u.order != null and u.order.type == Order.TYPE_MOVE and RivalAI._dist_to(p, u.order.target_pos) <= 3,
			"marchan juntos, en filas, hacia el centro urbano del jugador")
	for u in units: # ya encima, lo atacan
		u.pos = p.origin + Vector2i(-2, -2)
		u.order = null
	s.state.update_visions(s.data)
	RivalAI.play(s)
	for u in units: # o a un aldeano que tenga al lado
		var foe: Unit = s.state.units.get(u.order.target_unit_id) if u.order != null else null
		assert_true(u.order != null and u.order.type == Order.TYPE_ATTACK
			and (u.order.target_building_id == p.id or (foe != null and RivalAI._cheb(foe.pos, u.pos) <= 4)),
			"cada soldado ataca el centro urbano del jugador")


func _mind(s: GameSession) -> RivalAI:
	var ai := RivalAI.new()
	ai.who = "rival"
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai._vision = s.state.vision_of("rival")
	ai._tc = ai._find_tc()
	return ai


func test_sin_base_vista_marcha_a_explorar_sin_atacar_lo_que_no_conoce() -> void:
	var s := _game()
	var units := _wave_setup(s, false)
	s.rival_ai_enabled = true
	var from: Array = units.map(func(u: Unit) -> Vector2i: return u.pos)
	RivalAI.play(s)
	var ai := _mind(s)
	assert_true(not ai._vision.is_explored(ai._enemy_start()), "a buscar donde no ha mirado")
	for i in units.size():
		var o: Order = units[i].order
		assert_true(o != null and o.type == Order.TYPE_MOVE and o.look != Vector2i.ZERO, "marcha en formación")
		var d: Vector2i = ai._enemy_start() - from[i]
		assert_true(o.look.x * d.x + o.look.y * d.y > 0, "hacia allí")


## No sabe dónde está el jugador hasta que ve su zona o algo suyo.
func test_no_sabe_donde_esta_el_enemigo_hasta_que_lo_ve() -> void:
	var s := _game()
	var ai := _mind(s)
	var home: Vector2i = s.data.start_positions()[0]
	assert_eq(ai._known_enemy(), Pathfinder.NO_CELL)
	assert_true(ai._enemy_start() != home and not ai._vision.is_explored(ai._enemy_start()), "busca en un sitio sin explorar")
	ai._vision.discover([home] as Array[Vector2i], s.state, 1)
	assert_eq(ai._enemy_start(), home, "ya lo ha visto")


func test_la_oleada_ataca_a_las_unidades_que_encuentra() -> void:
	var s := _game()
	var units := _wave_setup(s, true)
	var foe := _spear(s, "player", units[0].pos + Vector2i(3, 0))
	s.state.update_visions(s.data)
	s.rival_ai_enabled = true
	RivalAI.play(s)
	assert_true(units[0].order.type == Order.TYPE_ATTACK and units[0].order.target_unit_id == foe.id,
		"se ocupa de la unidad visible antes que del edificio")


func test_retirada_con_menos_de_la_mitad() -> void:
	var s := _game()
	var units := _wave_setup(s, true, 4)
	s.rival_ai_enabled = true
	RivalAI.play(s)
	var casualties: int = units.size() / 2 + 1
	for i in casualties:
		units[i].dead = true
	RivalAI.play(s)
	assert_true(not (bool(s.state.ai_memory["wave_active"])), "la oleada termina")
	assert_eq(int(s.state.ai_memory["wave_number"]), 1, "cuenta una oleada lanzada")
	for i in range(casualties, units.size()):
		assert_eq(units[i].order.type, Order.TYPE_MOVE, "los supervivientes vuelven")
	# La siguiente necesita wave_size + wave_growth soldados.
	for k in s.data.ai_param("wave_size") + s.data.ai_param("wave_growth") - (units.size() - casualties):
		_spear(s, "rival", _tc(s, "rival").origin + Vector2i(-2, -3 - k))
	RivalAI.play(s)
	assert_true(bool(s.state.ai_memory["wave_active"]), "sale al reunir wave_size + wave_growth soldados")


func test_la_oleada_no_se_ve_alterada_por_lo_oculto() -> void:
	# Mismo rival, el jugador tiene un edificio extra que el rival no ha visto: mismas órdenes.
	var a := _game()
	var b := _game()
	var ua := _wave_setup(a, true)
	var ub := _wave_setup(b, true)
	var hidden := Building.new()
	hidden.id = b.state.new_id()
	hidden.kind = "house"
	hidden.origin = Vector2i(3, 3)
	hidden.size = Vector2i(2, 2)
	hidden.owner = "player"
	hidden.init_hp(b.data)
	b.state.buildings[hidden.id] = hidden
	a.rival_ai_enabled = true
	b.rival_ai_enabled = true
	RivalAI.play(a)
	RivalAI.play(b)
	for i in ua.size():
		assert_eq(ua[i].order.to_dict(), ub[i].order.to_dict(), "misma orden")


func test_la_memoria_de_la_oleada_se_guarda() -> void:
	var s := _game()
	_wave_setup(s, true)
	s.rival_ai_enabled = true
	RivalAI.play(s)
	var loaded: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	assert_eq(loaded.ai_memory, s.state.ai_memory, "la oleada sobrevive a guardar y cargar")


func test_sin_jugador_el_rival_crece_y_llega_a_atacar() -> void:
	var s := GameSession.new()
	s.new_game(7, "normal", "", "", "", 72)
	for i in 118:
		s.end_turn()
	assert_true(int(s.state.ai_memory.get("wave_number", 0)) >= 1 or bool(s.state.ai_memory.get("wave_active", false)),
		"ha lanzado una oleada")
	var p: Building = _tc(s, "player")
	assert_true(p == null or p.hp < p.max_hp, "su oleada ha dañado el centro urbano del jugador")
