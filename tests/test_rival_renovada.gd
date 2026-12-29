extends "res://tests/base_test.gd"
## Lo nuevo de la IA del rival: centros urbanos, Mercado, ruinas, envíos a aliados, reparto de golpes, a salvo y lo que hace en apuros.


func _game(level: String = "normal", people: int = 24) -> GameSession:
	var s := GameSession.new()
	s.new_game(7)
	s.rival_ai_enabled = false
	s.state.ai["rival"] = level
	s.state.turn = 45
	s.state.ages["rival"] = 2
	var tc: Building = _tc(s, "rival")
	for id: int in s.state.units.keys():
		if s.state.units[id].kind != "villager":
			s.state.units.erase(id)
	for i in people:
		_unit(s, "villager", "rival", tc.origin + Vector2i(-2 - i % 4, 4 + i / 4))
	_building(s, "barracks", "rival", tc.origin + Vector2i(-8, 0))
	for i in 12:
		_building(s, "house", "rival", tc.origin + Vector2i(-12 - 3 * (i % 2), -6 + i / 2 * 3))
	s.state.stocks_of("rival").merge({"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}, true)
	s.state.update_visions(s.data)
	return s


func _tc(s: GameSession, owner: String) -> Building:
	for b: Building in s.state.buildings.values():
		if b.owner == owner and b.kind == "town_center":
			return b
	return null


func _unit(s: GameSession, kind: String, owner: String, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, pos, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _building(s: GameSession, kind: String, owner: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.owner = owner
	b.origin = at
	b.size = s.data.building_size(kind)
	b.walkable = s.data.is_walkable_building(kind)
	b.init_hp(s.data, s.state.mods_of(owner, s.data))
	b.hp = b.max_hp
	b.complete = true
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _count(s: GameSession, kind: String) -> int:
	return s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == "rival" and b.kind == kind and not b.is_ruined()).size()


func _know(s: GameSession, b: Building) -> void:
	s.state.vision_of("rival").seen_buildings[b.id] = {"kind": b.kind, "owner": b.owner, "origin": b.origin, "size": b.size,
		"complete": b.complete, "progress": 0, "effort": 0, "ruined": b.is_ruined()}


func test_construye_otro_centro_urbano_tambien_en_facil() -> void:
	for level: String in ["normal", "easy"]:
		var s := _game(level)
		for _i in 3:
			RivalAI.play(s)
			s.state.stocks_of("rival").merge({"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}, true)
		assert_eq(_count(s, "town_center"), 2, "centros urbanos en %s" % level)


## Con las minas de su base agotadas pone un campamento junto a las vetas del mapa (`MineGenerator`).
func test_va_a_las_vetas_del_mapa_cuando_se_le_acaban_las_suyas() -> void:
	var s := _game()
	s.state.ai.erase("player")
	var veins: Array[ResourceNode] = []
	var cells: Array[Vector2i] = []
	for r: ResourceNode in s.state.resources.values():
		if r.type in MineGenerator.TYPES:
			if MapGenerator._far_from(r.pos, s.data.start_positions(), s.data.start_radius() + 3):
				veins.append(r)
				cells.append(r.pos)
			else:
				s.state.resources.erase(r.id)
	s.state.vision_of("rival").discover(cells, s.state, 2)
	s.state.stocks_of("rival").merge({"gold": 0, "stone": 0}, true)
	s.state.rebuild_occupancy()
	s.rival_ai_enabled = true
	for _i in 30:
		s.state.stocks_of("rival").merge({"food": 1000, "wood": 1000}, true) # solo le falta lo de las minas
		s.end_turn()
	assert_true(s.state.buildings.values().any(func(b: Building) -> bool: return b.owner == "rival" and b.kind == "mining_camp" \
		and veins.any(func(r: ResourceNode) -> bool: return RivalAI._dist_to(b, r.pos) <= 2)), "pone un campamento minero al lado")
	assert_true(veins.any(func(r: ResourceNode) -> bool: return WorkSites.workers_at(s.state, "rival", r.id) > 0), "saca de una veta")


func test_mercado_con_ruta_y_comerciantes() -> void:
	var s := _game()
	var tc: Building = _tc(s, "rival")
	var post: Building = _building(s, "trading_post", Unit.OWNER_NEUTRAL, tc.origin - Vector2i(30, 0))
	_know(s, post)
	for _i in 3:
		s.state.stocks_of("rival").merge({"food": 3000, "wood": 3000, "gold": 3000, "stone": 3000}, true)
		RivalAI.play(s)
	assert_eq(_count(s, "market"), 1, "conoce un destino: levanta el Mercado")
	for b: Building in s.state.buildings.values():
		if b.kind == "market":
			b.complete = true
			b.hp = b.max_hp
	for i in 5: # sin prisa por tener ejército
		_unit(s, "spearman", "rival", tc.origin + Vector2i(-4 - i % 4, -4))
	s.state.stocks_of("rival").merge({"food": 3000, "wood": 3000, "gold": 3000, "stone": 3000}, true)
	RivalAI.play(s)
	for b: Building in s.state.buildings.values():
		if b.kind == "market":
			assert_true(b.trade_route >= 0, "con ruta")
			assert_true(b.queue.any(func(e: Dictionary) -> bool: return e.get("unit_kind", "") == "trader"), "y encarga comerciantes")


func test_instala_comerciantes_en_los_recursos_raros() -> void:
	var s := _game()
	var tc: Building = _tc(s, "rival")
	for id in s.state.buildings.keys():
		if Rares.is_rare(s.data, s.state.buildings[id]):
			s.state.buildings.erase(id)
	var market: Building = _building(s, "market", "rival", tc.origin + Vector2i(-6, -6))
	var near: Building = _building(s, "rare_horses", Unit.OWNER_NEUTRAL, tc.origin - Vector2i(20, 0))
	var twin: Building = _building(s, "rare_horses", Unit.OWNER_NEUTRAL, tc.origin - Vector2i(26, 0))
	_know(s, near)
	_know(s, twin)
	var ids: Array[int] = []
	for i in 2:
		var u: Unit = _unit(s, "trader", "rival", market.origin + Vector2i(-1, i))
		u.market = market.id
		ids.append(u.id)
	RivalAI.play(s)
	var routes: Array = ids.map(func(id: int) -> int: return s.state.units[id].route)
	assert_true(routes.has(near.id), "manda uno al más cercano")
	assert_true(not routes.has(twin.id), "y no otro a uno igual")
	s.state.rares_held[near.id] = "player"
	s.state.vision_of("rival").discover(near.cells(), s.state, 2)
	RivalAI.play(s)
	assert_true(not ids.any(func(id: int) -> bool: return s.state.units[id].route == near.id), "si lo tiene un enemigo, no insiste")
	assert_true(s.state.ai_memories["rival"].get("rares_taken", {}).has(str(near.id)), "y lo apunta para sus incursiones")


func test_repara_sus_ruinas() -> void:
	var s := _game()
	var ruin: Building = _building(s, "archery_range", "rival", _tc(s, "rival").origin + Vector2i(-8, -6))
	ruin.hp = 0
	RivalAI.play(s)
	assert_true(ruin.repairing, "manda reparar el edificio caído")


func test_manda_a_su_aliado_lo_que_le_sobra() -> void:
	var s := _game()
	s.state.players.append("p3")
	s.state.teams = {"rival": 2, "p3": 2, "player": 1}
	s.state.stocks_of("p3")
	var tc: Building = _tc(s, "rival")
	_building(s, "town_center", "p3", tc.origin - Vector2i(0, 25))
	_building(s, "market", "rival", tc.origin + Vector2i(-8, 6))
	_unit(s, "trader", "rival", tc.origin + Vector2i(-9, 5))
	s.state.stocks_of("rival").merge({"food": 4000, "wood": 4000, "gold": 4000, "stone": 4000}, true)
	RivalAI.play(s)
	assert_eq(s.state.shipments.size(), 1, "un envío")
	assert_eq(String(s.state.shipments[0]["to"]), "p3", "a su aliado")


func test_reparte_los_golpes_para_tumbar_a_uno() -> void:
	var s := _game()
	var at: Vector2i = _tc(s, "rival").origin + Vector2i(-3, -3)
	var men: Array[Unit] = []
	for i in 4:
		men.append(_unit(s, "spearman", "rival", at + Vector2i(i - 2, 0)))
	var hurt: Unit = _unit(s, "spearman", "player", at + Vector2i(1, -3))
	var whole: Unit = _unit(s, "spearman", "player", at + Vector2i(-1, -3))
	hurt.hp = 6
	s.state.update_visions(s.data)
	RivalAI.play(s)
	var on_hurt: int = men.filter(func(u: Unit) -> bool: return u.order.target_unit_id == hurt.id).size()
	assert_eq(on_hurt, 1, "al herido, solo el que hace falta")
	assert_eq(men.filter(func(u: Unit) -> bool: return u.order.target_unit_id == whole.id).size(), 3, "los demás, al otro")


func test_retira_la_oleada_si_el_enemigo_es_mucho_mayor() -> void:
	for level: String in ["normal", "easy"]:
		var s := _game(level)
		var at := Vector2i(s.state.map.width / 2, s.state.map.height / 2)
		var men: Array[Unit] = []
		for i in 4:
			men.append(_unit(s, "spearman", "rival", at + Vector2i(i, 0)))
		for i in 14:
			_unit(s, "swordsman", "player", at + Vector2i(i % 7 - 3, -3 - i / 7))
		s.state.memory_of("rival").merge({"wave_active": true, "wave_ids": men.map(func(u: Unit) -> int: return u.id), "wave_start": 4,
			"wave_number": 0}, true)
		s.state.update_visions(s.data)
		RivalAI.play(s)
		assert_eq(bool(s.state.memory_of("rival")["wave_active"]), level == "easy", "en %s" % level)


func test_unas_ruinas_ya_no_son_un_objetivo() -> void:
	var s := _game()
	var foe: Building = _tc(s, "player")
	_know(s, foe)
	var ai := RivalAI.new()
	ai.who = "rival"
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai._vision = s.state.vision_of("rival")
	assert_eq(int(RivalAIGuerra._objective(ai, foe.origin).get("id", -1)), foe.id, "en pie, el centro urbano es lo primero")
	ai._vision.seen_buildings[foe.id]["ruined"] = true
	assert_true(RivalAIGuerra._objective(ai, foe.origin).is_empty(), "en ruinas, se va a otra cosa")


func test_pone_a_salvo_a_los_aldeanos_y_los_devuelve() -> void:
	var s := _game()
	var tc: Building = _tc(s, "rival")
	var foes: Array[Unit] = []
	for i in 8:
		foes.append(_unit(s, "swordsman", "player", tc.origin + Vector2i(-6 + i % 4, 4 + i / 4)))
	s.state.update_visions(s.data)
	for u: Unit in s.state.units.values(): # huyendo todos
		if u.owner == "rival":
			u.order = Order.new()
			u.order.type = Order.TYPE_MOVE
			u.order.auto = true
			u.order.target_pos = u.pos + Vector2i(3, 0)
	assert_true(s.state.units.values().any(Flee.running), "la prueba los hace huir")
	RivalAI.play(s)
	assert_true(s.state.sheltering.has("rival"), "todos dentro")
	var copy: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	assert_eq(copy.memory_of("rival"), s.state.memory_of("rival"), "la memoria se guarda entera")
	for f in foes:
		s.state.units.erase(f.id)
	s.state.update_visions(s.data)
	RivalAI.play(s)
	assert_true(not s.state.sheltering.has("rival"), "sin peligro, a trabajar")


func test_olvida_a_quien_ya_no_esta_donde_lo_vio() -> void:
	var s := _game()
	var foe: Unit = _unit(s, "horseman", "player", _tc(s, "rival").origin + Vector2i(-5, -5))
	s.state.update_visions(s.data)
	RivalAI.play(s)
	assert_true((s.state.memory_of("rival").get("seen", {}) as Dictionary).has(str(foe.id)), "lo apunta")
	s.state.units.erase(foe.id)
	RivalAI.play(s)
	assert_true(not s.state.memory_of("rival").has("seen"), "ve la casilla vacía: lo olvida")


func test_cancela_la_obra_sin_empezar_que_va_a_perder() -> void:
	var s := _game()
	var tc: Building = _tc(s, "rival")
	var site: Building = _building(s, "stable", "rival", tc.origin + Vector2i(-6, -9))
	site.complete = false
	site.progress = 0
	for i in 5:
		_unit(s, "swordsman", "player", site.origin + Vector2i(i, -2))
	s.state.update_visions(s.data)
	RivalAI.play(s)
	assert_true(not s.state.buildings.has(site.id), "recupera lo pagado")
	for b: Building in s.state.buildings.values():
		if b.kind == "stable":
			assert_true(RivalAI._cheb(b.origin, site.origin) > 4, "y no la vuelve a poner junto al enemigo")


func test_se_cura_antes_de_salir() -> void:
	for hurt: bool in [true, false]:
		var s := _game()
		var tc: Building = _tc(s, "rival")
		for i in 12:
			var u: Unit = _unit(s, "spearman", "rival", tc.origin + Vector2i(-4 - i % 4, -4))
			if hurt:
				u.hp = u.max_hp / 2
		s.state.update_visions(s.data)
		RivalAI.play(s)
		assert_eq(bool(s.state.memory_of("rival").get("wave_active", false)), not hurt, "heridos: %s" % hurt)


## Rival con Mercado y las reservas dadas, con la parte de intercambiar a solas.
func _exchanging(level: String, stocks: Dictionary, reserved: Dictionary = {}) -> GameSession:
	var s := _game(level)
	_building(s, "market", "rival", _tc(s, "rival").origin + Vector2i(-8, 6))
	s.state.stocks_of("rival").merge(stocks, true)
	var ai := RivalAI.new()
	ai.who = "rival"
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai._vision = s.state.vision_of("rival")
	ai._reserved = reserved
	RivalAIExpansion._exchange(ai)
	return s


func test_compra_lo_que_le_falta_con_el_oro_que_sobra() -> void:
	var stocks: Dictionary = {"food": 300, "wood": 0, "gold": 700, "stone": 0}
	assert_eq(_exchanging("normal", stocks).state.stocks_of("rival"), {"food": 300, "wood": 100, "gold": 580, "stone": 0})
	assert_eq(_exchanging("easy", stocks).state.stocks_of("rival")["wood"], 100, "en fácil también")
	var saving: GameSession = _exchanging("normal", stocks, {"gold": 650})
	assert_eq(saving.state.stocks_of("rival")["gold"], 700, "no toca el oro que ahorra para la edad")


func test_vende_lo_que_le_sobra_si_le_falta_oro() -> void:
	var s := _exchanging("normal", {"food": 900, "wood": 350, "gold": 0, "stone": 0}, {"food": 100, "gold": 300})
	assert_eq(s.state.stocks_of("rival"), {"food": 700, "wood": 350, "gold": 156, "stone": 0})
	s = _exchanging("normal", {"food": 380, "wood": 350, "gold": 0, "stone": 0})
	assert_eq(s.state.stocks_of("rival")["gold"], 0, "se queda con lo que necesita")


func test_evita_las_rutas_con_enemigos_y_para_si_no_hay_otra() -> void:
	var s := _game("hard")
	var tc: Building = _tc(s, "rival")
	var m: Building = _building(s, "market", "rival", tc.origin + Vector2i(-8, 6))
	var far: Building = _building(s, "trading_post", Unit.OWNER_NEUTRAL, m.origin - Vector2i(32, 0))
	var other: Building = _building(s, "trading_post", Unit.OWNER_NEUTRAL, m.origin - Vector2i(0, 30))
	_know(s, far)
	_know(s, other)
	var a: Unit = _unit(s, "trader", "rival", m.origin + Vector2i(-1, 0))
	var b: Unit = _unit(s, "trader", "rival", m.origin + Vector2i(-1, 1))
	var foe: Unit = _unit(s, "spearman", "player", m.origin - Vector2i(12, 0))
	var run := func(at: Vector2i) -> void:
		foe.pos = at
		s.state.update_visions(s.data)
		s.state.vision_of("rival").visible.fill(1)
		RivalAI.play(s)
	run.call(Vector2i(1, 1))
	assert_eq([m.trade_route, a.route, b.route], [far.id, -1, other.id], "sin peligro, repartidos y el mejor de base")
	run.call(m.origin - Vector2i(12, 0))
	assert_eq([m.trade_route, b.route, m.trade_paused], [other.id, -1, false], "todos por la segura")
	run.call(m.origin - Vector2i(1, 1))
	assert_true(m.trade_paused, "sin ruta segura, esperan en el mercado")
	run.call(Vector2i(1, 1))
	assert_true(not m.trade_paused, "y siguen cuando se van")
