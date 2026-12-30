extends "res://tests/base_test.gd"
## Movimiento por pasos (#243): las que se mueven a la vez avanzan una casilla cada una, el golpe sale al primer alcance, la zona de
## control para, quien persigue solo sabe lo que ve y los aldeanos recogen al ritmo de siempre.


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


func _attack_order(target_id: int) -> Order:
	var o := Order.new()
	o.type = Order.TYPE_ATTACK
	o.target_unit_id = target_id
	return o


func test_arriving_with_all_movement_spent_hits_like_with_movement_left() -> void:
	for dist in [4, 5]: # 4 de 4 casillas y 3 de 4
		var s := _session()
		var sp := _add(s, "spearman", Vector2i(10, 10))
		var r := _add(s, "villager", Vector2i(10 + dist, 10), "rival")
		s.state.vision.update(s.state, s.data)
		var before: int = r.hp
		s.order_attack([sp.id], r.id)
		_tick(s)
		assert_true(r.hp < before or not s.state.units.has(r.id), "distancia %d: golpea el mismo turno" % dist)


func test_free_tile_tie_alternates_between_sides() -> void:
	var winners: Array[String] = []
	for turn in [0, 1, 2]:
		var s := _session()
		s.state.turn = turn
		var target := Vector2i(20, 20)
		var p := _add(s, "villager", Vector2i(18, 20))
		var r := _add(s, "villager", Vector2i(22, 20), "rival")
		later(s, func() -> void:
			s.order_move([p.id] as Array[int], target)
			s.order_move([r.id] as Array[int], target, "rival"))
		_tick(s)
		var in_cell: Array[String] = []
		for u: Unit in [p, r]:
			if u.pos == target:
				in_cell.append(u.owner)
		assert_eq(in_cell.size(), 1, "turno %d: solo cabe uno" % turn)
		winners.append(in_cell[0])
	assert_true(winners[0] != winners[1], "la plaza cambia de bando con el turno")
	assert_eq(winners[0], winners[2], "y rota con periodo 2 (dos bandos)")


func test_preview_matches_resolution_for_a_chaser() -> void:
	var s := _session()
	var sp := _add(s, "spearman", Vector2i(10, 10))
	var r := _add(s, "villager", Vector2i(16, 10), "rival")
	s.state.vision.update(s.state, s.data)
	s.state.vision.visible.fill(1)
	s.state.vision.explored.fill(1)
	later(s, func() -> void: s.order_attack([sp.id], r.id))
	var plan: Dictionary = TurnResolver.preview_unit(s.state, s.data, sp.id)
	assert_eq((plan["turn"] as Array).size(), 4)
	assert_true(plan["target"]["hits"] == false, "a 6 casillas no llega a golpear este turno")
	var s2 := _session()
	var sp2 := _add(s2, "spearman", Vector2i(10, 10))
	var r2 := _add(s2, "villager", Vector2i(15, 10), "rival")
	s2.state.vision.update(s2.state, s2.data)
	s2.state.vision.visible.fill(1)
	s2.state.vision.explored.fill(1)
	later(s2, func() -> void: s2.order_attack([sp2.id], r2.id))
	var plan2: Dictionary = TurnResolver.preview_unit(s2.state, s2.data, sp2.id)
	assert_true(plan2["target"]["hits"], "a 5 casillas: llega con 4 de 4 y golpea (como el turno real)")
	assert_eq((plan2["turn"] as Array).back().x, 14)


## Partida de verdad (semilla 42): los aldeanos de los dos jugadores recolectan madera y comida
## (el recurso más cercano a su centro urbano).
func _economy_game() -> GameSession:
	var s := GameSession.new()
	listen(s)
	s.new_game(42)
	s.state.treasures.clear() # la referencia solo recolecta
	var ids: Array = s.state.units.keys()
	ids.sort()
	var types: Array[String] = ["wood", "food"]
	var n: int = 0
	for id: int in ids:
		var u: Unit = s.state.units[id]
		if not s.data.can_work(u.kind):
			s.state.units.erase(id) # las tropas van por orden: aquí solo cuenta lo que se cierra con la ronda
			continue
		var o := Order.new()
		u.order = o
		var tc: Building = ScoutExplorer.town_center(s.state, u.owner)
		var best: ResourceNode = null
		var rids: Array = s.state.resources.keys()
		rids.sort()
		for rid: int in rids:
			var r: ResourceNode = s.state.resources[rid]
			if r.type == types[n % 2] and (best == null \
					or TurnResolver._dist2_to_building(r.pos, tc) < TurnResolver._dist2_to_building(best.pos, tc)):
				best = r
		n += 1
		o.type = Order.TYPE_GATHER
		o.target_resource_id = best.id
		o.target_pos = best.pos
		o.resource_type = best.type
		u.state = Unit.State.GATHERING
	return s


## Turno como antes de #243 para las unidades de economía: cada una hace su turno entero, una tras otra.
func _reference_turn(state: GameState, data: GameData) -> void:
	var occupied: Dictionary = {}
	for u: Unit in state.units.values():
		occupied[u.pos] = int(occupied.get(u.pos, 0)) + 1
	for id in TurnResolver._priority_ids(state):
		TurnResolver._process_unit(state, data, state.units[id], occupied)
	TurnResolver._build(state, data)
	TurnResolver._produce(state, data, occupied)
	state.update_visions(data)
	state.turn += 1


func test_gathering_rhythm_does_not_change_with_steps() -> void:
	var a := _economy_game()
	var b := _economy_game()
	var start: Dictionary = a.state.stocks.duplicate()
	for t in 20:
		TurnResolver.resolve(a.state, a.data)
		_reference_turn(b.state, b.data)
		assert_eq(a.state.stocks, b.state.stocks, "turno %d: mismas reservas" % t)
		assert_eq(a.state.rival_stocks, b.state.rival_stocks, "turno %d: mismas reservas del rival" % t)
		for id: int in a.state.units.keys():
			var ua: Unit = a.state.units[id]
			var ub: Unit = b.state.units[id]
			assert_eq(ua.pos, ub.pos, "turno %d: aldeano %d en la misma casilla" % [t, id])
			assert_eq(ua.carry_amount, ub.carry_amount, "turno %d: aldeano %d con la misma carga" % [t, id])
	for type in ["wood", "food"]:
		assert_true(int(a.state.stocks[type]) > int(start[type]), "se ha recolectado %s" % type)


func test_villager_stopped_in_the_steps_only_does_what_it_walked() -> void:
	# Lo que usará la zona de control (parte 3): con menos casillas que su movimiento, el aldeano no llega al recurso
	# y no recolecta.
	var s := _session()
	var tree := ResourceNode.new()
	tree.id = s.state.new_id()
	tree.type = "wood"
	tree.pos = Vector2i(16, 10)
	tree.remaining = 100
	s.state.resources[tree.id] = tree
	s.state.rebuild_occupancy()
	var v := _add(s, "villager", Vector2i(10, 10))
	v.order = Order.new()
	v.order.type = Order.TYPE_GATHER
	v.order.target_resource_id = tree.id
	v.order.target_pos = tree.pos
	v.order.resource_type = "wood"
	var ev: Array[Dictionary] = TurnResolver._process_unit(s.state, s.data, v, {}, 2)
	assert_eq(TurnResolver._cheb(v.pos, Vector2i(10, 10)), 2, "anda solo 2 casillas")
	assert_eq(v.carry_amount, 0, "no llega al árbol: no recolecta")
	assert_eq(ev.size(), 1, "solo el evento moved")
	TurnResolver._process_unit(s.state, s.data, v, {})
	assert_true(v.carry_amount > 0, "al turno siguiente llega y recolecta")


func test_archer_fires_with_the_sight_of_the_previous_step() -> void:
	var s := _session()
	s.data.units["archer"]["vision"] = 4
	var a := _add(s, "archer", Vector2i(10, 10))
	var v := _add(s, "villager", Vector2i(16, 10), "rival")
	a.order = _attack_order(v.id)
	a.order.target_pos = v.pos
	var ev: Array[Dictionary] = _tick(s)
	var hit: Dictionary = {}
	var path: Array[Vector2i] = []
	for e in ev:
		if e["type"] == "attacked":
			hit = e
		elif e["type"] == "moved" and int(e["unit_id"]) == a.id:
			path = e["path"]
	assert_true(not hit.is_empty(), "dispara este turno")
	# Casilla del arquero al final de cada paso (0 = inicio) y si desde ella ve al aldeano (radio 4).
	var cells: Array[Vector2i] = [Vector2i(10, 10)]
	cells.append_array(path)
	var sees := func(c: Vector2i) -> bool: return (c - v.pos).length_squared() <= 16
	var in_range := func(c: Vector2i) -> bool: return maxi(absi(c.x - v.pos.x), absi(c.y - v.pos.y)) <= 4
	var expected: int = -1
	var old_rule: int = -1
	for k in range(1, cells.size()):
		if old_rule < 0 and in_range.call(cells[k]) and sees.call(cells[k]):
			old_rule = k
		if expected < 0 and in_range.call(cells[k]) and sees.call(cells[k - 1]):
			expected = k
	assert_eq(int(hit["step"]), expected, "dispara en el primer paso a alcance en que lo veía al final del anterior")
	assert_eq(hit["from"], cells[expected])
	assert_true(old_rule < expected, "con la visión del mismo paso habría disparado antes (paso %d)" % old_rule)


# --- Zona de control (#243, parte 3) ---

func _move(u: Unit, to: Vector2i) -> void:
	u.order = Order.new()
	u.order.type = Order.TYPE_MOVE
	u.order.target_pos = to


func test_zone_of_control_stops_whoever_enters_next_to_an_enemy_soldier() -> void:
	var s := _session()
	var sp := _add(s, "spearman", Vector2i(14, 9), "rival")
	sp.order = null
	s.data.units["spearman"]["vision"] = 0 # que no ataque solo: solo crea la zona
	var v := _add(s, "villager", Vector2i(10, 10))
	var mine := _add(s, "spearman", Vector2i(10, 11))
	var rv := _add(s, "villager", Vector2i(10, 12), "rival")
	_move(v, Vector2i(20, 10))
	s.state.vision.visible.fill(1) # el jugador ve al lancero
	var p: Dictionary = TurnResolver.preview_unit(s.state, s.data, v.id)
	assert_eq(p.get("zoc_stop"), Vector2i(13, 10), "el plan marca dónde se parará")
	_tick(s)
	assert_eq(v.pos, Vector2i(13, 10), "se para en la primera casilla vecina al lancero enemigo")
	assert_true(v.order.is_active(), "conserva su orden y sigue el turno siguiente")
	# Las propias no paran y los aldeanos enemigos no crean zona: el lancero propio pasa junto al aldeano rival.
	assert_eq(mine.pos, Vector2i(10, 11), "sin orden, quieto")
	rv.pos = Vector2i(10, 12) # se había apartado del lancero
	_move(mine, Vector2i(10, 16))
	_tick(s)
	assert_eq(mine.pos, Vector2i(10, 15), "anda sus 4 casillas junto al aldeano rival sin pararse")


func test_zone_of_control_counts_the_same_tile() -> void:
	var s := _session()
	s.data.units["spearman"]["vision"] = 0
	var sp := _add(s, "spearman", Vector2i(12, 10), "rival")
	var v := _add(s, "villager", Vector2i(12, 10))
	_move(v, Vector2i(12, 20))
	_tick(s)
	assert_eq(v.pos, Vector2i(12, 11), "empezar dentro no impide moverse, pero la vecina también es zona")
	assert_eq(sp.pos, Vector2i(12, 10))


# --- Persecución sin información oculta (#243, parte 4) ---

func test_chaser_goes_to_last_seen_tile_and_gives_up_if_not_there() -> void:
	var s := _session()
	s.data.units["spearman"]["vision"] = 3
	s.data.units["villager"]["vision"] = 0
	var sp := _add(s, "spearman", Vector2i(10, 10))
	var v := _add(s, "villager", Vector2i(13, 10), "rival")
	s.state.vision.update(s.state, s.data)
	assert_true(s.order_attack([sp.id], v.id)["ok"], "lo ve al ordenar")
	# El aldeano se esconde lejos (fuera de la visión del lancero) antes de resolver.
	v.pos = Vector2i(13, 30)
	_tick(s)
	assert_eq(sp.order.target_pos, Vector2i(13, 10), "recuerda la última casilla donde lo vio")
	assert_true(TurnResolver._cheb(sp.pos, Vector2i(13, 10)) <= 1, "va allí, no a la posición real")
	_tick(s)
	assert_true(not sp.order.is_active(), "al llegar y no verlo, lo da por perdido")
	assert_eq(sp.state, Unit.State.IDLE)


func test_preview_does_not_use_or_reveal_hidden_units() -> void:
	var s := _session()
	s.data.units["spearman"]["vision"] = 0
	var v := _add(s, "villager", Vector2i(10, 10))
	var hidden := _add(s, "spearman", Vector2i(13, 11), "rival")
	s.state.vision.update(s.state, s.data)
	s.state.vision.visible.fill(0) # el lancero rival está en la niebla
	_move(v, Vector2i(20, 10))
	var p: Dictionary = TurnResolver.preview_unit(s.state, s.data, v.id)
	assert_true(not p.has("zoc_stop"), "el plan no sabe del lancero oculto")
	assert_eq((p["turn"] as Array).size(), 4, "plan de 4 casillas")
	_tick(s)
	assert_eq(v.pos, Vector2i(12, 10), "pero en la resolución el lancero sí lo para")
	assert_eq(hidden.pos, Vector2i(13, 11))


# --- Tropas de la máquina que guardan su casa ---

func test_a_machine_troop_with_a_post_chases_only_near_it_and_returns() -> void:
	var s := _session()
	s.state.ai = {"player": "normal"}
	var sp := _add(s, "spearman", Vector2i(10, 10))
	sp.post = sp.pos
	var far := _add(s, "villager", Vector2i(15, 10), "rival")
	_tick(s)
	assert_eq(sp.pos, Vector2i(10, 10), "un enemigo a 5 de su puesto: no lo persigue (correa 3)")
	far.pos = Vector2i(12, 10)
	_tick(s)
	assert_true(sp.pos != Vector2i(10, 10), "a 2 de su puesto sí va a por él")
	far.dead = true
	far.hp = 0
	for i in 3:
		_tick(s)
	assert_eq(sp.pos, Vector2i(10, 10), "sin enemigos vuelve a su puesto")

func test_an_old_save_with_attack_move_just_moves() -> void:
	var o := Order.new()
	o.type = "attack_move"
	o.target_pos = Vector2i(20, 10)
	var back: Order = Order.from_dict(o.to_dict())
	assert_eq([back.type, back.target_pos], [Order.TYPE_MOVE, Vector2i(20, 10)])
	var u: Dictionary = _add(_session(), "spearman", Vector2i(10, 10)).to_dict()
	u["stance"] = "ambush"
	u["guard"] = "rest"
	assert_true(not Unit.from_dict(u).guard, "y las posturas y el descanso se olvidan")
