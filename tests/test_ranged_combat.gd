extends "res://tests/base_test.gd"
## #221 parte 3: ataque a distancia del arquero: alcance, solo lo que ve, colocación a su alcance (también en grupos
## mixtos), daño simultáneo, evento con proyectil, determinismo y guardado.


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


func _attacks(events: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		if e["type"] == "attacked":
			out.append(e)
	return out


## Arquero propio en (10,10) y garrotero a `gap` casillas en x, con la niebla puesta.
func _duel(gap: int) -> Array:
	var s := _session()
	var a := _add(s, "archer", Vector2i(10, 10))
	var r := _add(s, "clubman", Vector2i(10 + gap, 10), "rival")
	s.state.vision.update(s.state, s.data)
	return [s, a, r]


func test_datos_range_y_ranged_needs_sight() -> void:
	var d := GameData.new()
	assert_true(d.load_all())
	assert_eq(d.attack_range("archer"), 4)
	assert_true(d.ranged_needs_sight())


func test_dispara_a_cuatro_casillas_sin_acercarse() -> void:
	var d: Array = _duel(4)
	var s: GameSession = d[0]
	assert_true(s.order_attack([d[1].id], d[2].id)["ok"])
	var ev: Array[Dictionary] = _tick(s)
	assert_eq((d[1] as Unit).pos, Vector2i(10, 10), "no se mueve")
	var at: Array[Dictionary] = _attacks(ev)
	assert_eq(at.filter(func(e: Dictionary) -> bool: return e["attacker_id"] == d[2].id and e["order"] == at[0]["order"]).size(), 0,
		"el garrotero, que no llega, no responde")
	assert_eq(at[0]["attacker_id"], (d[1] as Unit).id)
	assert_eq(at[0]["victim_id"], (d[2] as Unit).id)
	assert_eq(at[0]["damage"], 4 * 5, "ataque 5 − armadura 0")
	assert_true(bool(at[0]["ranged"]), "el evento lleva proyectil")
	assert_eq(at[0]["hp"], (d[2] as Unit).max_hp - 4 * 5)


func test_a_cinco_casillas_se_acerca_lo_justo_y_dispara() -> void:
	var d: Array = _duel(5)
	var s: GameSession = d[0]
	assert_true(s.order_attack([d[1].id], d[2].id)["ok"])
	var ev: Array[Dictionary] = _tick(s)
	var gap: int = maxi(absi((d[1] as Unit).pos.x - 15), absi((d[1] as Unit).pos.y - 10)) # el garrotero se mueve
	assert_eq(gap, 4, "avanza solo hasta tener alcance (una casilla)")
	assert_eq((d[1] as Unit).pos.x, 11)
	assert_eq(_attacks(ev)[0]["hp"], (d[2] as Unit).max_hp - 4 * 5, "y dispara en el mismo turno")


func test_lejos_camina_y_se_para_a_alcance_no_pegado() -> void:
	var d: Array = _duel(15)
	var s: GameSession = d[0]
	_add(s, "scout", Vector2i(25, 14)) # tiene a la vista al garrotero, que se queda quieto
	(d[2] as Unit).attack = 0
	(d[1] as Unit).order = Order.new()
	(d[1] as Unit).order.type = Order.TYPE_ATTACK
	(d[1] as Unit).order.target_unit_id = (d[2] as Unit).id
	(d[1] as Unit).order.target_pos = (d[2] as Unit).pos # como `order_attack`: donde se le vio
	for i in 3:
		_tick(s)
	var dist: int = maxi(absi((d[1] as Unit).pos.x - (d[2] as Unit).pos.x), absi((d[1] as Unit).pos.y - (d[2] as Unit).pos.y))
	assert_true(dist <= 4 and dist >= 2, "se queda a su alcance sin meterse en el cuerpo a cuerpo (dist %d)" % dist)


func test_sin_ver_al_objetivo_no_dispara_y_se_acerca_hasta_verlo() -> void:
	var s := _session()
	s.data.units["archer"]["vision"] = 2 # el arquero apenas ve
	var a := _add(s, "archer", Vector2i(10, 10))
	var r := _add(s, "clubman", Vector2i(13, 10), "rival")
	a.order = Order.new()
	a.order.type = Order.TYPE_ATTACK
	a.order.target_unit_id = r.id
	a.order.target_pos = r.pos # como `order_attack`: donde se le vio
	assert_true(not TurnResolver._can_hit(s.state, s.data, a, r.pos), "a 3 casillas pero en la niebla")
	var ev: Array[Dictionary] = _tick(s)
	assert_true(a.pos.x > 10, "se acerca para verlo")
	assert_true(not _attacks(ev).is_empty(), "y dispara en cuanto lo ve (mismo turno)")


func test_no_dispara_sin_ver_aunque_este_en_alcance() -> void:
	var s := _session()
	s.data.units["archer"]["vision"] = 1
	var a := _add(s, "archer", Vector2i(10, 10))
	var r := _add(s, "clubman", Vector2i(13, 10), "rival")
	assert_true(not TurnResolver._can_hit(s.state, s.data, a, r.pos), "a 3 casillas pero fuera de su visión")
	s.data.units["archer"]["vision"] = 3
	assert_true(TurnResolver._can_hit(s.state, s.data, a, r.pos), "en cuanto la ve, dispara")
	s.data.config["ranged_needs_sight"] = false
	s.data.units["archer"]["vision"] = 1
	assert_true(TurnResolver._can_hit(s.state, s.data, a, r.pos), "con la regla apagada en datos, no hace falta verla")


func test_ve_otra_unidad_aliada() -> void:
	var s := _session()
	s.data.units["archer"]["vision"] = 1
	var a := _add(s, "archer", Vector2i(10, 10))
	var r := _add(s, "clubman", Vector2i(13, 10), "rival")
	_add(s, "scout", Vector2i(12, 10)) # un compañero la ve por él
	assert_true(TurnResolver._can_hit(s.state, s.data, a, r.pos), "la visión es del bando, no solo del arquero")


func test_grupo_mixto_cada_uno_a_su_alcance() -> void:
	var s := _session()
	var sp := _add(s, "spearman", Vector2i(10, 10))
	var ar := _add(s, "archer", Vector2i(10, 11))
	var r := _add(s, "clubman", Vector2i(20, 10), "rival")
	r.attack = 0 # se queda quieto
	_add(s, "scout", Vector2i(20, 14)) # se ve al enemigo a 10 casillas porque lo ve un compañero
	s.state.vision.update(s.state, s.data)
	assert_true(s.order_attack([sp.id, ar.id], r.id)["ok"])
	for i in 4:
		_tick(s)
		if r.dead:
			break
	var d_sp: int = maxi(absi(sp.pos.x - r.pos.x), absi(sp.pos.y - r.pos.y))
	var d_ar: int = maxi(absi(ar.pos.x - r.pos.x), absi(ar.pos.y - r.pos.y))
	assert_eq(d_sp, 1, "el lancero se mete al cuerpo a cuerpo")
	assert_true(d_ar >= 2 and d_ar <= 4, "el arquero se queda detrás, a su alcance (dist %d)" % d_ar)


func test_arquero_pegado_dispara_igual() -> void:
	var d: Array = _duel(1)
	var s: GameSession = d[0]
	assert_true(s.order_attack([d[1].id], d[2].id)["ok"])
	var ev: Array[Dictionary] = _tick(s)
	assert_eq((d[1] as Unit).pos, Vector2i(10, 10))
	assert_true(not _attacks(ev).is_empty())
	assert_eq(_attacks(ev)[0]["damage"], 4 * 5, "sin alcance mínimo")


func test_arquero_ataca_edificio_a_distancia() -> void:
	var s := _session()
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "house"
	b.origin = Vector2i(20, 10)
	b.size = s.data.building_size("house")
	b.complete = true
	b.owner = "rival"
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	var a := _add(s, "archer", Vector2i(10, 10))
	a.order = Order.new()
	a.order.type = Order.TYPE_ATTACK
	a.order.target_building_id = b.id
	a.order.target_pos = b.origin
	_add(s, "scout", Vector2i(20, 14)) # la tiene a la vista
	s.state.vision.update(s.state, s.data)
	for i in 3:
		_tick(s)
	var gap: int = b.origin.x - a.pos.x
	assert_true(gap >= 2 and gap <= 4, "dispara desde su alcance, no pegado (hueco %d)" % gap)
	assert_true(b.hp < b.max_hp, "el edificio recibe daño")


func test_determinismo_y_guardado_a_mitad() -> void:
	var d: Array = _duel(9)
	var s: GameSession = d[0]
	s.order_attack([d[1].id], d[2].id)
	_tick(s)
	var copy: GameState = GameState.from_dict(s.state.to_dict(), s.data)
	_tick(s)
	play(copy, s.data)
	assert_eq(copy.to_dict(), s.state.to_dict(), "guardar y cargar a mitad no cambia el resultado")


func test_plan_del_turno_incluye_el_alcance_y_si_dispara() -> void:
	var d: Array = _duel(6)
	var s: GameSession = d[0]
	later(s, func() -> void: assert_true(s.order_attack([d[1].id], d[2].id)["ok"]))
	var plan: Dictionary = TurnResolver.preview_unit(s.state, s.data, d[1].id)
	assert_eq(plan["target"]["range"], 4)
	assert_true(plan["target"]["hits"], "se coloca a su alcance con movimiento de sobra y dispara este turno")


func test_animacion_flecha_solo_si_es_a_distancia() -> void:
	var evs: Array[Dictionary] = [
		{"type": "attacked", "attacker_id": 1, "victim_id": 2, "damage": 5, "from": Vector2i(0, 0), "to": Vector2i(4, 0), "hp": 35, "ranged": true},
		{"type": "attacked", "attacker_id": 3, "victim_id": 4, "damage": 8, "from": Vector2i(0, 5), "to": Vector2i(1, 5), "hp": 32, "ranged": false},
	]
	var a := TurnAnimator.build(evs, func(c: Vector2i) -> Vector2: return Vector2(c) * 32.0, "normal", 1.0)
	a.time = a.move_phase + a.work_time() * 0.7
	var shots: Array[Dictionary] = a.active_shots()
	assert_eq(shots.size(), 1, "una flecha por disparo a distancia; el golpe cuerpo a cuerpo no lleva")
	assert_true(shots[0]["pos"].x > 0.0 and shots[0]["pos"].x < 128.0, "está en el aire entre los dos")
	a.time = a.move_phase + a.work_time() * 0.2
	assert_eq(a.active_shots().size(), 0, "aún no ha soltado la cuerda")
	a.time = a.duration
	assert_true(a.active_shots().size() <= 1, "al final del turno la flecha llega y desaparece")
