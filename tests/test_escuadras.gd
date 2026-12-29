extends "res://tests/base_test.gd"
## Escuadras (`docs/diseño/unidades.md`): se reclutan, se mueven y luchan como una sola unidad, y cabe una por casilla.


func _session() -> GameSession:
	var s := GameSession.new()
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
	return TurnResolver.resolve(s.state, s.data)


func _attack(u: Unit, t: Unit) -> void:
	u.order = Order.new()
	u.order.type = Order.TYPE_ATTACK
	u.order.target_unit_id = t.id
	u.order.target_pos = t.pos


## Ninguna casilla con dos escuadras vivas ni con más civiles de la cuenta.
func _one_per_cell(s: GameSession, why: String) -> void:
	var squads: Dictionary = {}
	var people: Dictionary = {}
	for u: Unit in s.state.units.values():
		if u.dead:
			continue
		var into: Dictionary = squads if u.squad > 0 else people
		into[u.pos] = int(into.get(u.pos, 0)) + 1
	assert_true(squads.values().all(func(n: int) -> bool: return n == 1), "%s: una escuadra por casilla" % why)
	assert_true(people.values().all(func(n: int) -> bool: return n <= s.data.tile_capacity()), "%s: civiles" % why)


func test_cada_tropa_sale_con_sus_figuras() -> void:
	var d := GameData.new()
	assert_true(d.load_all())
	assert_eq([d.squad("spearman"), d.squad("archer"), d.squad("horseman"), d.squad("tank"), d.squad("fighter"), d.squad("cannon"), d.squad("khan")],
		[4, 4, 2, 1, 1, 1, 1])
	assert_eq([d.squad("villager"), d.squad("scout"), d.squad("trader")], [0, 0, 0], "los civiles van sueltos")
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
	_add(s, "clubman", Vector2i(12, 10)).stance = Unit.STANCE_HOLD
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
		assert_eq(file[i].pos, Vector2i(5 + i + file[i].pace(), 5), "todos andan su turno entero")


func test_los_aldeanos_comparten_casilla_con_una_escuadra() -> void:
	var s := _session()
	reveal_all(s.state)
	var squad := _add(s, "spearman", Vector2i(10, 10))
	var scout := _add(s, "scout", Vector2i(8, 10))
	s.order_move([scout.id] as Array[int], squad.pos)
	_tick(s)
	assert_eq(scout.pos, squad.pos)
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
	assert_eq([hit["was"], hit["hp"], hit["fell"]], [t.max_hp, 0, 1])


func test_la_prevision_cuenta_las_figuras_que_caen() -> void:
	var s := _session()
	reveal_all(s.state)
	var u := _add(s, "spearman", Vector2i(10, 10))
	var t := _add(s, "spearman", Vector2i(11, 10), "rival")
	t.hp = t.max_hp / 2
	var f: Dictionary = CombatForecast.fight(s.state, s.data, [u.id] as Array[int], t.id, -1, "player")
	assert_eq([f["damage"], f["received"], f["lost_turn"], f["losses"]], [4 * 7, 2 * 7, -1, 0], "dos en pie: pegan la mitad")
	t.hp = t.max_hp * 3 / 4
	f = CombatForecast.fight(s.state, s.data, [u.id] as Array[int], t.id, -1, "player")
	assert_eq([f["turns"], f["losses"], f["lost_turn"]], [3, 1, -1], "gana y pierde una figura")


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
