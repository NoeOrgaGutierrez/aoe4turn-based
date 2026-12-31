extends "res://tests/base_test.gd"
## Escuadras (`docs/diseño/unidades.md`): se reclutan, se mueven y luchan como una sola unidad, y cabe una por casilla.


func _session() -> GameSession:
	var s := GameSession.new()
	listen(s)
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _tick(s: GameSession) -> Array[Dictionary]:
	return tick(s)


func _attack(u: Unit, t: Unit) -> void:
	u.order = Order.new()
	u.order.type = Order.TYPE_ATTACK
	u.order.target_unit_id = t.id
	u.order.target_pos = t.pos


## Ninguna casilla con dos unidades vivas, sean del tipo que sean.
func _one_per_cell(s: GameSession, why: String) -> void:
	var seen: Dictionary = {}
	for u: Unit in s.state.units.values():
		if not u.dead:
			seen[u.pos] = int(seen.get(u.pos, 0)) + 1
	assert_true(seen.values().all(func(n: int) -> bool: return n == 1), "%s: una unidad por casilla" % why)


func test_cada_tropa_sale_con_sus_figuras() -> void:
	var d := GameData.new()
	assert_true(d.load_all())
	assert_eq([d.squad("spearman"), d.squad("archer"), d.squad("horseman"), d.squad("tank"), d.squad("fighter"), d.squad("cannon"), d.squad("khan")],
		[4, 4, 2, 1, 1, 1, 1])
	assert_eq([d.squad("villager"), d.squad("scout"), d.squad("trader")], [4, 1, 1], "los aldeanos, de cuatro en cuatro")
	assert_eq([d.display_name("spearman"), d.display_name("horseman"), d.display_name("tank")], ["Lanceros", "Jinetes", "Tanque"])
	var s := _session()
	var u := _add(s, "spearman", Vector2i(5, 5))
	assert_eq([u.max_hp, u.figures(), u.attack], [4 * d.max_hp("spearman"), 4, d.attack("spearman")])
	_add(s, "villager", Vector2i(6, 5))
	assert_eq(Population.current(s.state), 2, "la escuadra entera ocupa 1 de población, como un aldeano")


func test_segun_baja_la_vida_caen_figuras_y_pega_menos() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(5, 5))
	var t := _add(s, "clubman", Vector2i(6, 5), "rival")
	var full: int = UnitTraits.damage(s.state, s.data, u, t)
	u.hp = u.max_hp / 2
	assert_eq(u.figures(), 2)
	assert_eq(UnitTraits.damage(s.state, s.data, u, t) * 2, full, "a media vida, la mitad de daño")
	u.hp = 1
	assert_eq(u.figures(), 1)
	u.hp = u.max_hp
	assert_eq(u.figures(), 4, "al curarse vuelven")
	var back := Unit.from_dict(JSON.parse_string(JSON.stringify(u.to_dict())))
	assert_eq([back.squad, back.figures()], [4, 4])


func test_dos_escuadras_no_acaban_en_la_misma_casilla() -> void:
	var s := _session()
	reveal_all(s.state)
	var ids: Array[int] = []
	for i in 6:
		ids.append(_add(s, "spearman", Vector2i(5 + i, 5)).id)
	s.order_move(ids, Vector2i(20, 20))
	for i in 8:
		_tick(s)
		_one_per_cell(s, "turno %d" % i)
	for id in ids:
		assert_true(TurnResolver._cheb(s.state.units[id].pos, Vector2i(20, 20)) <= 2, "llegan alrededor del destino")


func test_se_puede_pasar_por_encima_de_las_propias() -> void:
	var s := _session()
	reveal_all(s.state)
	for y in 48:
		if y != 10:
			s.state.map.blocked[Vector2i(12, y)] = true # un paso de una casilla
	s.state.map.version += 1
	_add(s, "clubman", Vector2i(12, 10))
	var u := _add(s, "spearman", Vector2i(10, 10))
	s.order_move([u.id] as Array[int], Vector2i(16, 10))
	for i in 3:
		_tick(s)
		_one_per_cell(s, "paso")
	assert_eq(u.pos, Vector2i(16, 10))


func test_en_fila_nadie_se_queda_atras() -> void:
	var s := _session()
	reveal_all(s.state)
	var file: Array[Unit] = []
	for i in 6: # el de id menor, el último de la fila
		file.append(_add(s, "spearman", Vector2i(5 + i, 5)))
	for i in 6:
		s.order_move([file[i].id] as Array[int], Vector2i(25 + i, 5))
	_tick(s)
	for i in 6:
		assert_eq(file[i].pos, Vector2i(5 + i + file[i].steps_left(), 5), "todos andan su turno entero")


func test_nadie_se_queda_en_la_casilla_de_otra_unidad() -> void:
	var s := _session()
	reveal_all(s.state)
	var squad := _add(s, "spearman", Vector2i(10, 10))
	var scout := _add(s, "scout", Vector2i(8, 10))
	s.order_move([scout.id] as Array[int], squad.pos)
	_tick(s)
	assert_true(scout.pos != squad.pos and squad.pos.distance_to(scout.pos) < 2, "al lado")
	var group := _add(s, "villager", Vector2i(12, 10))
	s.order_move([group.id] as Array[int], Vector2i(8, 10))
	for _i in 3:
		_tick(s)
	assert_eq(group.pos, Vector2i(8, 10), "pero atraviesa a las suyas")
	_one_per_cell(s, "mezclados")


func test_rodean_al_enemigo_y_los_que_no_caben_esperan() -> void:
	for kind in ["spearman", "archer"]:
		var s := _session()
		var foe := _add(s, "tank", Vector2i(20, 20), "rival")
		foe.attack = 0
		foe.max_hp = 100000
		foe.hp = 100000
		var men: Array[Unit] = []
		for i in 12:
			men.append(_add(s, kind, Vector2i(12 + i % 3, 18 + i / 3)))
		for i in 8:
			for u in men:
				_attack(u, foe)
			var ev: Array[Dictionary] = _tick(s)
			_one_per_cell(s, "%s turno %d" % [kind, i])
			if i == 7:
				var hits: int = ev.filter(func(e: Dictionary) -> bool: return e["type"] == "attacked").size()
				assert_true(hits >= (6 if kind == "spearman" else 12), "%s: pegan %d" % [kind, hits])


func test_los_golpes_que_sobran_van_a_otro_enemigo_al_alcance() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(10, 10))
	var a := _add(s, "clubman", Vector2i(11, 10), "rival")
	var b := _add(s, "clubman", Vector2i(10, 11), "rival")
	a.hp = 14 # dos lanceros (8 cada uno) lo tumban
	b.hp = 40
	_attack(u, a)
	var hits: Array = _tick(s).filter(func(e: Dictionary) -> bool: return e["type"] == "attacked" and e["attacker_id"] == u.id)
	assert_eq(hits.map(func(e: Dictionary) -> Array: return [e["victim_id"], e["men"], e["damage"]]), [[a.id, 2, 16], [b.id, 2, 16]])
	assert_true(a.dead)
	assert_eq(b.hp, 24)


func test_el_golpe_dice_cuantas_figuras_caen() -> void:
	var s := _session()
	var u := _add(s, "archer", Vector2i(10, 10))
	var t := _add(s, "villager", Vector2i(12, 10), "rival")
	_attack(u, t)
	var hit: Dictionary = _tick(s).filter(func(e: Dictionary) -> bool: return e["type"] == "attacked")[0]
	assert_eq([hit["was"], hit["hp"], hit["fell"]], [t.max_hp, t.max_hp - 20, 1], "cae un aldeano de los cuatro")


func test_la_prevision_cuenta_las_figuras_que_caen() -> void:
	var s := _session()
	reveal_all(s.state)
	var u := _add(s, "spearman", Vector2i(10, 10))
	var t := _add(s, "spearman", Vector2i(11, 10), "rival")
	t.hp = t.max_hp / 2
	var f: Dictionary = CombatForecast.fight(s.state, s.data, [u.id] as Array[int], t.id, -1, "player")
	assert_eq([f["damage"], f["received"], f["lost_turn"], f["losses"]], [4 * 8, 2 * 8, -1, 0], "dos en pie: pegan la mitad")
	t.hp = t.max_hp * 3 / 4
	f = CombatForecast.fight(s.state, s.data, [u.id] as Array[int], t.id, -1, "player")
	assert_eq([f["turns"], f["losses"], f["lost_turn"]], [2, 1, -1], "gana y pierde una figura")


func test_un_combate_grande_respeta_la_casilla() -> void:
	var s := _session()
	var kinds: Array[String] = ["spearman", "archer", "horseman", "slinger", "fighter", "clubman"]
	for i in 24:
		_add(s, kinds[i % 6], Vector2i(14 + i % 6, 14 + i / 6))
		_add(s, kinds[(i + 2) % 6], Vector2i(24 + i % 6, 15 + i / 6), "rival")
	for x in range(18, 26): # con un muro de árboles en medio y un hueco
		if x != 21:
			s.state.map.blocked[Vector2i(x, 21)] = true
	s.state.map.version += 1
	for turn in 14:
		_tick(s)
		_one_per_cell(s, "turno %d" % turn)


func test_un_guardado_antiguo_junta_las_tropas_sueltas() -> void:
	var s := _session()
	for i in 6:
		var u := _add(s, "spearman", Vector2i(10, 10) if i < 4 else Vector2i(30, 30))
		u.squad = 0
		u.max_hp /= 4
		u.hp = u.max_hp
	_add(s, "villager", Vector2i(10, 10))
	var d: Dictionary = s.state.to_dict()
	d["version"] = 8
	var old: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(d)), s.data)
	var men: Array = old.units.values().filter(func(u: Unit) -> bool: return u.kind == "spearman")
	assert_eq(men.map(func(u: Unit) -> Array: return [u.squad, u.figures(), u.pos]), [[4, 4, Vector2i(10, 10)], [4, 2, Vector2i(30, 30)]])


## Una sola barra por casilla y bando: la vida sumada de quienes están en ella, y el daño previsto de todos.
func test_una_barra_de_vida_por_casilla() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(5, 5))
	var v := _add(s, "villager", Vector2i(5, 5))
	var w := _add(s, "villager", Vector2i(5, 5))
	var alone := _add(s, "villager", Vector2i(9, 9))
	s.state.update_visions(s.data)
	var view := IsoMapView.new()
	view._ready()
	view.session = s
	u.hp -= 10
	v.hp -= 3
	var groups: Array[Dictionary] = view.health_groups({u.id: 7, w.id: 2})
	assert_eq(groups.size(), 2, "dos casillas, dos barras")
	assert_eq([groups[0]["hp"], groups[0]["max"], groups[0]["hit"]], [u.hp + v.hp + w.hp, u.max_hp + v.max_hp + w.max_hp, 9])
	assert_eq([groups[1]["hp"], groups[1]["max"]], [alone.hp, alone.max_hp])
	view.free()


func _blows_of(events: Array[Dictionary], u: Unit) -> Array:
	return events.filter(func(e: Dictionary) -> bool: return e["type"] == "attacked" and e["attacker_id"] == u.id) \
		.map(func(e: Dictionary) -> Array: return [e.get("victim_id", e.get("building_id", -1)), e["men"]])


## Un lancero basta para el primero; al alcance quedan otros dos, uno con menos vida.
func _surplus(s: GameSession) -> Array[Unit]:
	reveal_all(s.state)
	var out: Array[Unit] = [_add(s, "spearman", Vector2i(10, 10)), _add(s, "clubman", Vector2i(11, 10), "rival"),
		_add(s, "clubman", Vector2i(10, 11), "rival"), _add(s, "clubman", Vector2i(9, 9), "rival"), _add(s, "clubman", Vector2i(20, 20), "rival")]
	out[1].hp = 5
	out[2].hp = 30
	return out


func test_el_jugador_elige_a_quien_van_los_golpes_que_sobran() -> void:
	var s := _session()
	var u: Array[Unit] = _surplus(s)
	later(s, func() -> void: s.order_attack([u[0].id] as Array[int], u[1].id))
	var plan: Dictionary = TurnResolver.preview_side(s.state, s.data, "player")
	assert_eq([plan["spare"][u[0].id]["need"], plan["spare"][u[0].id]["men"]], [1, 3])
	var able: Array = plan["spare"][u[0].id]["targets"].keys()
	able.sort()
	assert_eq(able, [u[2].id, u[3].id], "solo a los que tiene a su alcance")
	assert_eq(plan["units"], {u[1].id: 8, u[2].id: 24}, "sin elegir van al que menos vida le queda, y la previsión lo dice")
	later(s, func() -> void: assert_true(s.order_spare(u[0].id, u[3].id)["ok"]))
	plan = TurnResolver.preview_side(s.state, s.data, "player")
	assert_eq([plan["spare"][u[0].id]["men"], plan["units"]], [0, {u[1].id: 8, u[3].id: 24}])
	assert_eq(Order.from_dict(u[0].order.to_dict()).spare, [u[3].id] as Array[int], "se guarda con la partida")
	assert_eq(_blows_of(TroopTurns.finish(s.state, s.data, "player"), u[0]), [[u[1].id, 1], [u[3].id, 3]])


func test_los_golpes_se_pueden_repartir_entre_varios_o_dar_todos_al_mismo() -> void:
	var s := _session()
	var u: Array[Unit] = _surplus(s)
	u[3].hp = 6
	later(s, func() -> void: s.order_attack([u[0].id] as Array[int], u[1].id))
	later(s, func() -> void: assert_true(s.order_spare(u[0].id, u[3].id)["ok"]))
	assert_eq(TurnResolver.preview_side(s.state, s.data, "player")["spare"][u[0].id]["men"], 2, "con uno cae: quedan dos por repartir")
	later(s, func() -> void: assert_true(s.order_spare(u[0].id, u[2].id)["ok"]))
	assert_eq(_blows_of(TroopTurns.finish(s.state, s.data, "player"), u[0]), [[u[1].id, 1], [u[3].id, 1], [u[2].id, 2]])
	s = _session()
	u = _surplus(s)
	later(s, func() -> void: s.order_attack([u[0].id] as Array[int], u[1].id))
	later(s, func() -> void: assert_true(s.order_spare(u[0].id, u[1].id)["ok"]))
	assert_eq(_blows_of(TroopTurns.finish(s.state, s.data, "player"), u[0]), [[u[1].id, 4]], "todos al mismo")


func test_solo_se_reparten_golpes_de_un_ataque_y_a_enemigos() -> void:
	var s := _session()
	var u: Array[Unit] = _surplus(s)
	var mate := _add(s, "spearman", Vector2i(10, 9))
	assert_true(not s.order_spare(u[0].id, u[2].id)["ok"], "sin atacar a nadie no sobra nada")
	later(s, func() -> void: s.order_attack([u[0].id] as Array[int], u[1].id))
	assert_true(not s.order_spare(u[0].id, mate.id)["ok"])
	assert_true(not s.order_spare(u[1].id, u[0].id)["ok"], "las del rival no se mandan")
	s.order_spare(u[0].id, u[4].id) # demasiado lejos
	assert_eq(_blows_of(TroopTurns.finish(s.state, s.data, "player"), u[0]), [[u[1].id, 1], [u[2].id, 3]], "a quien no se llega no se le pega: se reparten solos")


func test_la_maquina_reparte_los_golpes_que_sobran_donde_mas_tumban() -> void:
	var s := _session()
	var u: Array[Unit] = _surplus(s)
	var jinetes := _add(s, "horseman", Vector2i(10, 9), "rival")
	jinetes.hp = 21 # tres golpes de 7 acaban con el último jinete
	u[2].hp = 80 # y a los garroteros solo les tumban una figura, que pega menos
	u[3].hp = 79
	var ai := RivalAI.new()
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai.who = "player"
	later(s, func() -> void: s.order_attack([u[0].id] as Array[int], u[1].id))
	RivalAIGuerra.share_spare(ai)
	assert_eq(u[0].order.spare, [jinetes.id] as Array[int])


## Golpe `[quién, a quién, figuras, caen]`.
func _blow(b: Array, extra: Dictionary = {}) -> Dictionary:
	return {"type": "attacked", "attacker_id": b[0], "victim_id": b[1], "men": b[2], "fell": b[3], "damage": 5, "hp": 9, "step": 0,
		"from": Vector2i(b[0], 0), "to": Vector2i(b[1], 0), "ranged": false}.merged(extra, true)


func _told(events: Array[Dictionary]) -> Array:
	return TurnAnimator.blow_groups(events).map(func(g: Array) -> Array:
		return g.map(func(e: Dictionary) -> Array: return [e["attacker_id"], e["victim_id"]]))


func test_ninguna_figura_cae_antes_de_dar_su_golpe() -> void:
	assert_eq(_told([_blow([1, 2, 4, 2]), _blow([2, 1, 4, 1])] as Array[Dictionary]), [[[1, 2], [2, 1]]], "se hacen bajas: chocan a la vez")
	assert_eq(_told([_blow([1, 2, 4, 2]), _blow([2, 3, 4, 0])] as Array[Dictionary]), [[[2, 3]], [[1, 2]]], "antes da lo suyo")
	assert_eq(_told([_blow([1, 3, 4, 1]), _blow([3, 1, 2, 1], {"counter": true}), _blow([2, 3, 4, 1])] as Array[Dictionary]),
		[[[1, 3]], [[2, 3]], [[3, 1]]], "responde con los que quedan tras todos los golpes")


func test_cada_figura_mira_y_se_lanza_hacia_su_enemigo() -> void:
	var events: Array[Dictionary] = [_blow([1, 2, 1, 0], {"from": Vector2i(5, 5), "to": Vector2i(6, 5), "n": 0}),
		_blow([1, 3, 3, 0], {"from": Vector2i(5, 5), "to": Vector2i(5, 6), "n": 1})]
	var iso := func(c: Vector2i) -> Vector2: return Vector2((c.x - c.y) * 32, (c.x + c.y) * 16)
	var a := TurnAnimator.build(events, iso, "normal", 2.0, {1: {"squad": 4}}, true)
	a.time = a.action_time * 0.4
	a.sync_blows()
	var faces: Array = range(4).map(func(i: int) -> Vector2i: return a.strike_facing_of(1, i))
	assert_eq([faces.count(Vector2i(1, 0)), faces.count(Vector2i(0, 1))], [1, 3], "uno a un enemigo y tres al otro")
	for i in 4:
		var to: Vector2 = iso.call(faces[i])
		assert_true(a.nudge_of(1, i).dot(to) > 0.0, "se lanza hacia donde mira")
	assert_true(faces[2] == Vector2i(0, 1), "el de la izquierda va al de la izquierda")
