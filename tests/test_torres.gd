extends "res://tests/base_test.gd"
## #227: torres de piedra. Datos, un disparo por turno al enemigo más cercano a su alcance (con bonus),
## nunca a aliados, sin necesidad de que el enemigo la vea, torre destruida y construida, visión y determinismo.


func _session() -> GameSession:
	var s := GameSession.new()
	listen(s)
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	return s


func _unit(s: GameSession, kind: String, at: Vector2i, owner: String = "rival") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _tower(s: GameSession, at: Vector2i, owner: String = "player", complete: bool = true, kind: String = "tower") -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.owner = owner
	b.origin = at
	b.size = s.data.building_size(kind)
	b.init_hp(s.data)
	b.complete = complete
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _tick(s: GameSession) -> Array[Dictionary]:
	return tick(s)


func _of_type(events: Array[Dictionary], type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		if e["type"] == type:
			out.append(e)
	return out


func _invalid(mutate: Callable, msg: String) -> void:
	var d := GameData.new()
	assert_true(d.load_all(), "datos cargados")
	mutate.call(d)
	assert_true(not d.validate(), msg)


func test_datos_de_la_torre() -> void:
	var d := GameData.new()
	assert_true(d.load_all(), str(d.errors))
	assert_eq(d.building_size("tower"), Vector2i(2, 2))
	assert_eq(d.max_hp("tower"), 500)
	assert_eq(d.vision_radius("tower"), 8)
	assert_eq(d.building_cost("tower"), {"stone": 125, "wood": 50})
	assert_eq(d.build_effort("tower"), 8)
	assert_true(d.is_buildable("tower"))
	assert_true(d.is_defensive("tower"))
	assert_eq(int(d.defense("tower")["range"]), 6)
	assert_eq(int(d.defense("tower")["attack"]), 6)
	assert_true(not d.is_defensive("house"))
	assert_eq(d.defense("house"), {})


func test_dano_de_la_torre_con_bonus() -> void:
	var d := GameData.new()
	assert_true(d.load_all())
	assert_eq(d.defense_damage("tower", "clubman"), 6)
	assert_eq(d.defense_damage("tower", "spearman"), 6)
	d.buildings["tower"]["defense"]["bonus"] = {"cavalry": 2.0}
	assert_true(d.validate(), str(d.errors))
	assert_eq(d.defense_damage("tower", "horseman"), 12, "6 × 2")
	assert_eq(d.defense_damage("tower", "spearman"), 6, "el bonus es solo de su clase")


func test_validacion_de_defensa() -> void:
	_invalid(func(d: GameData) -> void: d.buildings["tower"]["defense"]["range"] = 0, "alcance 0")
	_invalid(func(d: GameData) -> void: d.buildings["tower"]["defense"]["attack"] = 0, "ataque 0")
	_invalid(func(d: GameData) -> void: d.buildings["tower"]["defense"].erase("range"), "sin alcance")
	_invalid(func(d: GameData) -> void: d.buildings["tower"]["defense"] = 5, "defense no es un diccionario")
	_invalid(func(d: GameData) -> void: d.buildings["tower"]["barrier"] = "foso", "barrier desconocida")
	_invalid(func(d: GameData) -> void: d.buildings["wall"]["size"] = [2, 1], "muralla de más de una casilla")
	_invalid(func(d: GameData) -> void: d.buildings["gate"]["walkable"] = true, "puerta transitable")


func test_dispara_al_enemigo_mas_cercano() -> void:
	var s := _session()
	var t := _tower(s, Vector2i(10, 10))
	var near := _unit(s, "spearman", Vector2i(15, 10)) # a 4 casillas de la huella (x 10-11)
	var far := _unit(s, "spearman", Vector2i(16, 10)) # a 5
	s.state.update_visions(s.data)
	var ev: Array[Dictionary] = _tick(s)
	var shots: Array[Dictionary] = _of_type(ev, "defense_shot")
	assert_eq(shots.size(), 1, "una torre dispara una vez por turno")
	assert_eq(shots[0]["building_id"], t.id)
	assert_eq(shots[0]["victim_id"], near.id, "al más cercano")
	assert_eq(shots[0]["damage"], 6, "su ataque")
	assert_eq(shots[0]["from"], Vector2i(11, 10), "sale de la casilla de la huella más cercana")
	assert_eq(shots[0]["to"], near.pos)
	assert_eq(shots[0]["hp"], near.max_hp - 6)
	assert_eq(shots[0]["owner"], "player")
	assert_eq(near.hp, near.max_hp - 6)
	assert_eq(far.hp, far.max_hp)


func test_empate_de_distancia_gana_el_id_menor() -> void:
	var s := _session()
	_tower(s, Vector2i(10, 10))
	var a := _unit(s, "spearman", Vector2i(14, 9))
	var b := _unit(s, "spearman", Vector2i(14, 12))
	var shots: Array[Dictionary] = _of_type(_tick(s), "defense_shot")
	assert_eq(shots.size(), 1)
	assert_eq(shots[0]["victim_id"], a.id)
	assert_eq(b.hp, b.max_hp)


func test_alcance_exacto() -> void:
	var s := _session()
	_tower(s, Vector2i(10, 10))
	var out := _unit(s, "spearman", Vector2i(18, 10)) # a 7 de la huella
	assert_eq(_of_type(_tick(s), "defense_shot").size(), 0, "fuera de alcance")
	assert_eq(out.hp, out.max_hp)
	out.pos = Vector2i(17, 10) # a 6
	out.defending = false
	assert_eq(_of_type(_tick(s), "defense_shot").size(), 1, "justo en el alcance")
	assert_eq(out.hp, out.max_hp - 6)


func test_no_dispara_a_aliados() -> void:
	var s := _session()
	_tower(s, Vector2i(10, 10))
	var mine := _unit(s, "spearman", Vector2i(14, 10), "player")
	assert_eq(_of_type(_tick(s), "defense_shot").size(), 0)
	assert_eq(mine.hp, mine.max_hp)
	var foe := _unit(s, "spearman", Vector2i(10, 15), "rival")
	var shots: Array[Dictionary] = _of_type(_tick(s), "defense_shot")
	assert_eq(shots.size(), 1)
	assert_eq(shots[0]["victim_id"], foe.id, "solo al enemigo aunque el aliado esté más cerca")
	assert_eq(mine.hp, mine.max_hp)


func test_la_torre_del_rival_dispara_al_jugador() -> void:
	var s := _session()
	var t := _tower(s, Vector2i(30, 30), "rival")
	var mine := _unit(s, "archer", Vector2i(33, 30), "player")
	var shots: Array[Dictionary] = _of_type(_tick(s), "defense_shot")
	assert_eq(shots.size(), 1)
	assert_eq(shots[0]["building_id"], t.id)
	assert_eq(shots[0]["owner"], "rival")
	assert_eq(mine.hp, mine.max_hp - 4, "ataque 6, y un 25 % menos por defenderse")


func test_obra_en_construccion_no_dispara() -> void:
	var s := _session()
	_tower(s, Vector2i(10, 10), "player", false)
	var foe := _unit(s, "spearman", Vector2i(14, 10))
	assert_eq(_of_type(_tick(s), "defense_shot").size(), 0)
	assert_eq(foe.hp, foe.max_hp)


func test_dispara_aunque_el_enemigo_no_la_vea() -> void:
	var s := _session()
	s.state.rival_vision = Vision.create(48, 48, Unit.OWNER_RIVAL)
	var t := _tower(s, Vector2i(10, 10))
	var foe := _unit(s, "spearman", Vector2i(17, 10)) # a 6 de la torre; el lancero ve 5
	s.state.update_visions(s.data)
	assert_true(not s.state.rival_vision.knows_building(t.id), "el rival no ve la torre")
	assert_eq(_of_type(_tick(s), "defense_shot").size(), 1)
	assert_eq(foe.hp, foe.max_hp - 6)


func test_mata_y_cuenta_como_baja() -> void:
	var s := _session()
	_tower(s, Vector2i(10, 10))
	var foe := _unit(s, "spearman", Vector2i(14, 10))
	foe.hp = 4
	var ev: Array[Dictionary] = _tick(s)
	assert_eq(_of_type(ev, "defense_shot")[0]["hp"], 0)
	assert_eq(_of_type(ev, "killed").size(), 1)
	assert_eq(_of_type(ev, "killed")[0]["victim_id"], foe.id)
	assert_true(foe.dead)
	assert_eq(s.state.stats["rival"]["lost"], 4)
	assert_eq(s.state.stats["player"]["killed"], 4)
	assert_eq(_of_type(_tick(s), "defense_shot").size(), 0, "ya no queda nadie a quien disparar")


func test_la_torre_se_puede_destruir() -> void:
	var s := _session()
	s.state.vision = null
	var t := _tower(s, Vector2i(10, 10))
	t.hp = 3
	var foe := _unit(s, "spearman", Vector2i(12, 10))
	assert_true(s.order_attack_building([foe.id], t.id, "rival")["ok"])
	var ev: Array[Dictionary] = _tick(s)
	assert_eq(t.hp, 0, "el golpe pasa de 3")
	var ruined: Array[Dictionary] = _of_type(ev, "ruined")
	assert_eq(ruined.size(), 1)
	assert_eq(ruined[0]["kind"], "tower")
	assert_eq(ruined[0]["removed"], false, "una torre caída queda en ruinas")
	assert_true(t.is_ruined())
	assert_true(s.state.buildings.has(t.id))
	assert_eq(_of_type(_tick(s), "defense_shot").size(), 0, "en ruinas no dispara")


func test_la_torre_da_vision_a_su_dueno() -> void:
	var s := _session()
	var t := _tower(s, Vector2i(20, 20))
	s.state.update_visions(s.data)
	assert_true(s.state.vision.is_visible(Vector2i(19, 20)))
	assert_true(s.state.vision.is_visible(Vector2i(20 + 1 + 8, 20)), "radio 8 desde la huella")
	assert_true(not s.state.vision.is_visible(Vector2i(20 + 1 + 9, 20)))
	assert_true(t.complete)


func test_construir_una_torre() -> void:
	var s := _session()
	reveal_all(s.state)
	s.state.ages["player"] = 3
	s.state.stocks = {"food": 0, "wood": 60, "gold": 0, "stone": 130}
	var v := _unit(s, "villager", Vector2i(20, 20), "player")
	var r: Dictionary = s.order_build([v.id], "tower", Vector2i(22, 20))
	assert_true(r["ok"], str(r))
	assert_eq(s.state.stocks["stone"], 5)
	assert_eq(s.state.stocks["wood"], 10)
	var site: Building = s.state.buildings[r["building_id"]]
	assert_true(not site.complete)
	assert_eq(site.size, Vector2i(2, 2))
	assert_eq(s.order_build([v.id], "tower", Vector2i(26, 20))["reason"], "no_resources", "falta piedra")
	for i in 20:
		_tick(s)
		if site.complete:
			break
	assert_true(site.complete, "una torre se construye con esfuerzo 8")


func test_determinismo_y_guardado() -> void:
	var sums: Array[String] = []
	var logs: Array[String] = []
	for i in 2:
		var s := _session()
		_tower(s, Vector2i(10, 10))
		_tower(s, Vector2i(30, 30), "rival")
		_unit(s, "spearman", Vector2i(14, 10))
		_unit(s, "archer", Vector2i(14, 12))
		_unit(s, "horseman", Vector2i(28, 30), "player")
		s.state.update_visions(s.data)
		var all: Array = []
		for k in 4:
			all.append(_tick(s))
		logs.append(var_to_str(all))
		sums.append(OrderLog.checksum(s.state))
	assert_eq(logs[0], logs[1])
	assert_eq(sums[0], sums[1])
	var s2 := _session()
	var t := _tower(s2, Vector2i(10, 10))
	t.hp = 123
	var back: GameState = GameState.from_dict(s2.state.to_dict(), s2.data)
	assert_true(back != null)
	var tb: Building = back.buildings[t.id]
	assert_eq(tb.kind, "tower")
	assert_eq(tb.hp, 123)
	assert_eq(tb.barrier, "")


func test_el_centro_urbano_dispara_como_la_torre() -> void:
	var s := _session()
	for k in ["range", "attack"]:
		assert_eq(s.data.defense("town_center")[k], s.data.defense("tower")[k], "mismo alcance y ataque que la torre")
	var tc := _tower(s, Vector2i(10, 10), "player", true, "town_center") # x 10-12
	var foe := _unit(s, "spearman", Vector2i(19, 10)) # a 7 de la huella
	foe.attack = 0 # quieto
	_unit(s, "scout", Vector2i(14, 10), "player")
	assert_eq(_of_type(_tick(s), "defense_shot").size(), 0, "fuera de alcance, y a los suyos no les dispara")
	foe.pos = Vector2i(18, 10)
	foe.defending = false
	var shots: Array[Dictionary] = _of_type(_tick(s), "defense_shot")
	assert_eq(shots.size(), 1)
	assert_eq(shots[0]["building_id"], tc.id)
	assert_eq(foe.hp, foe.max_hp - 6)
	tc.relocate_remaining = 5
	assert_eq(Defensas.shot_of(s.state, s.data, tc), {}, "mudándose no enseña alcance")
	assert_eq(_of_type(_tick(s), "defense_shot").size(), 0, "mudándose no dispara")
	tc.relocate_remaining = 0
	tc.complete = false
	assert_eq(_of_type(_tick(s), "defense_shot").size(), 0, "en obra (o reparándose) no dispara")
	tc.complete = true
	tc.hp = 0
	assert_eq(_of_type(_tick(s), "defense_shot").size(), 0, "en ruinas no dispara")


func test_la_muralla_no_se_dibuja_unida_al_centro_urbano() -> void:
	var s := _session()
	_tower(s, Vector2i(10, 10), "player", true, "town_center")
	var wall := _tower(s, Vector2i(13, 10), "player", true, "wall")
	assert_eq(Defensas.wall_neighbours(s.state.buildings, s.data, wall), 0)


func test_el_explorador_automatico_no_acaba_a_tiro() -> void:
	var s := _session()
	var tc := _tower(s, Vector2i(24, 24), "rival", true, "town_center")
	var u := _unit(s, "scout", Vector2i(12, 25), "player")
	_tower(s, Vector2i(2, 2), "player", true, "town_center")
	s.state.update_visions(s.data)
	for i in 25:
		s.state.vision.seen_buildings[tc.id] = {"kind": tc.kind, "owner": tc.owner, "origin": tc.origin, "size": tc.size,
			"complete": true, "progress": 0, "effort": 0, "ruined": false}
		var pick: Dictionary = ScoutExplorer.choose(s.state, s.data, u)
		if pick["kind"] != ScoutExplorer.KIND_VISIT:
			break
		assert_true(Defensas.footprint_distance(pick["target"], tc) > 6, "destino a tiro: %s" % pick["target"])
		u.pos = pick["target"]
		s.state.update_visions(s.data)
	assert_true(s.state.vision.is_explored(Vector2i(40, 25)), "rodea el centro urbano y sigue explorando")


func test_se_ve_volar_la_flecha_del_edificio() -> void:
	var ev: Array[Dictionary] = [{"type": "defense_shot", "building_id": 1, "victim_id": 7, "damage": 5, "from": Vector2i(12, 10),
		"to": Vector2i(16, 10), "hp": 10, "owner": "player", "n": 0}]
	for one_by_one in [false, true]:
		var a: TurnAnimator = TurnAnimator.build(ev, func(c: Vector2i) -> Vector2: return Vector2(c) * 32.0, "normal", 2.0, {}, one_by_one)
		assert_true(a.duration > 0.0, "un turno solo con el disparo también se anima")
		var seen: int = 0
		while not a.is_finished():
			a.advance(0.02)
			seen += a.active_shots().size()
		assert_true(seen > 5, "golpe a golpe %s: la flecha vuela" % one_by_one)


func test_lo_que_dispara_cambia_con_la_edad() -> void:
	var want: Dictionary = {"tower": ["flecha", "obus", "obus", "rafaga"], "town_center": ["flecha", "bala", "bala", "rafaga"]}
	for kind: String in want:
		for age in range(3, 7):
			var s := _session()
			_tower(s, Vector2i(20, 20), "player", true, kind)
			s.state.ages["player"] = age
			_unit(s, "spearman", Vector2i(25, 20))
			var shots: Array = Defensas.apply_shots(s.state, s.data, Defensas.plan_shots(s.state, s.data))
			assert_eq(shots.size(), 1)
			assert_eq(shots[0]["shot"], want[kind][age - 3], "%s en la edad %d" % [kind, age])
			for one_by_one in [false, true]:
				var ev: Array[Dictionary] = [shots[0].merged({"n": 0})]
				var a: TurnAnimator = TurnAnimator.build(ev, func(c: Vector2i) -> Vector2: return Vector2(c) * 32.0, "normal", 2.0, {}, one_by_one)
				while a.active_shots().is_empty() and not a.is_finished():
					a.advance(0.02)
				assert_eq(a.active_shots()[0]["kind"], want[kind][age - 3], "lo que se ve volar")


func test_alcance_de_la_torre_seleccionada() -> void:
	var s := _session()
	var t: Building = _tower(s, Vector2i(20, 20))
	var shot: Dictionary = Defensas.shot_of(s.state, s.data, t)
	assert_eq(int(shot["range"]), 6)
	assert_eq(int(shot["attack"]), 6)
	var area: Rect2i = Defensas.reach_rect(t, shot["range"], s.state.map)
	assert_eq(area, Rect2i(14, 14, 14, 14))
	for x in range(10, 32):
		for y in range(10, 32):
			var c := Vector2i(x, y)
			assert_eq(area.has_point(c), Defensas.footprint_distance(c, t) <= 6, "el aro rodea justo lo que alcanza: %s" % c)
	assert_eq(Defensas.reach_rect(_tower(s, Vector2i(1, 46)), 6, s.state.map), Rect2i(0, 40, 9, 8), "sin salirse del mapa")
	for who: String in ["player", "rival"]:
		var life: String = SelectionSummary.summarize(s.state, s.data, [] as Array[int], t.id, who)["life"]
		assert_eq(life, "{life} 500/500  {attack} 6  {range} 6", "propia y enemiga")


func test_sin_alcance_si_no_dispara() -> void:
	var s := _session()
	var site: Building = _tower(s, Vector2i(20, 20), "player", false)
	assert_eq(Defensas.shot_of(s.state, s.data, site), {}, "en obra")
	assert_true(not String(SelectionSummary.summarize(s.state, s.data, [] as Array[int], site.id)["life"]).contains("{range}"))
	var ruin: Building = _tower(s, Vector2i(30, 30))
	ruin.hp = 0
	assert_eq(Defensas.shot_of(s.state, s.data, ruin), {}, "en ruinas")
	var house: Building = _tower(s, Vector2i(10, 10))
	house.kind = "house"
	assert_eq(Defensas.shot_of(s.state, s.data, house), {}, "una casa no dispara")
