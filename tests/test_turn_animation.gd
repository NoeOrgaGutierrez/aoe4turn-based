extends "res://tests/base_test.gd"
## Tests de 006 (animación de turno, US3): cola pura de `TurnAnimator`, sin escena ni sesión.

const STEP := 0.01


## Proyección isométrica propia de la prueba (casilla 64×32), igual que `TileMapLayer`.
func _w(c: Vector2i) -> Vector2:
	return Vector2((c.x - c.y) * 32.0, (c.x + c.y) * 16.0)


func _moved(uid: int, from: Vector2i, cells: Array[Vector2i]) -> Dictionary:
	return {"type": "moved", "unit_id": uid, "from": from, "to": cells[cells.size() - 1], "path": cells}


func _anim(events: Array[Dictionary], speed: String = "normal", hints: Dictionary = {}) -> TurnAnimator:
	var v := VisualState.load_default()
	return TurnAnimator.build(events, _w, speed, v.turn_duration(speed), hints)


func _events_mixed() -> Array[Dictionary]:
	var long_path: Array[Vector2i] = [Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2)]
	var short_path: Array[Vector2i] = [Vector2i(10, 11)]
	var cross: Array[Vector2i] = [Vector2i(5, 3), Vector2i(5, 2), Vector2i(5, 1), Vector2i(5, 0)]
	return [_moved(1, Vector2i(2, 2), long_path), _moved(2, Vector2i(10, 10), short_path),
		_moved(3, Vector2i(5, 4), cross),
		{"type": "gathered", "unit_id": 2, "resource_id": 7, "resource_type": "wood", "amount": 10,
			"pos": Vector2i(10, 11)}]


func test_routes_of_different_length_start_together() -> void:
	var a := _anim(_events_mixed())
	assert_eq(a.steps.size(), 3, "un paso por unidad")
	for uid in [1, 2, 3]:
		assert_eq(a.position_of(uid), (a.step_of(uid)["path_points"] as Array)[0], "unidad %d arranca en su origen a t=0" % uid)
	a.advance(0.1)
	assert_true(a.position_of(1) != _w(Vector2i(2, 2)), "la ruta larga ya se mueve")
	assert_true(a.position_of(2) != _w(Vector2i(10, 10)), "la corta se mueve a la vez")
	assert_true(a.position_of(3) != _w(Vector2i(5, 4)), "la tercera también")


func test_same_step_time_for_every_unit() -> void:
	# #243 parte 2: cada paso dura lo mismo para todas, aunque en pantalla una diagonal sea más larga.
	var a := _anim(_events_mixed())
	assert_true(a.step_time > 0.0)
	assert_true(absf(a.move_phase - a.step_time * 4.0) < 0.0001, "4 pasos de la ruta más larga")
	for k in range(0, 5):
		a.time = a.step_time * float(k)
		for uid in [1, 2, 3]:
			assert_eq(a.position_of(uid), _w(a.cell_at_step(uid, k)), "unidad %d en la casilla del paso %d" % [uid, k])
	assert_eq(a.cell_at_step(2, 3), Vector2i(10, 11), "la ruta corta se queda en su última casilla")


func test_step_cells_match_simulation() -> void:
	# La animación pone a cada unidad, en cada paso, en la casilla que tenía en la resolución por pasos.
	var d := _chase_duel()
	var s: GameSession = d[0]
	var events: Array[Dictionary] = d[1]
	var a := _anim(events)
	for ev in events:
		if String(ev["type"]) != "moved":
			continue
		var uid: int = int(ev["unit_id"])
		var path: Array = ev["path"]
		for k in path.size():
			a.time = a.step_time * float(k + 1)
			assert_eq(a.position_of(uid), _w(path[k]), "unidad %d en la casilla del paso %d" % [uid, k + 1])
	a.skip()
	for u: Unit in s.state.units.values():
		if a.has_unit(u.id) and not u.dead and a.position_of(u.id) != Vector2.INF:
			assert_eq(a.position_of(u.id), _w(u.pos), "acaba donde la simulación")


## Lancero propio que va a por un garrotero a 4 casillas y le pega.
func _chase_duel() -> Array:
	var s := GameSession.new()
	listen(s)
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	var sp := Unit.create(s.state.new_id(), "spearman", Vector2i(10, 10), s.data)
	s.state.units[sp.id] = sp
	var r := Unit.create(s.state.new_id(), "clubman", Vector2i(14, 10), s.data)
	r.owner = "rival"
	s.state.units[r.id] = r
	s.state.vision.update(s.state, s.data)
	assert_true(s.order_attack([sp.id], r.id)["ok"])
	return [s, _seen_of(s), sp, r]


func test_attacked_event_carries_the_step_it_was_aimed() -> void:
	var d := _chase_duel()
	var events: Array[Dictionary] = d[1]
	var walked: Dictionary = {}
	for ev in events:
		if String(ev["type"]) == "moved":
			walked[int(ev["unit_id"])] = (ev["path"] as Array).size()
	var hits: int = 0
	for ev in events:
		if String(ev["type"]) == "attacked" and not ev.has("counter"):
			hits += 1
			assert_eq(int(ev["step"]), int(walked.get(int(ev["attacker_id"]), 0)),
				"golpe apuntado en el paso en que llegó (%d)" % int(ev["attacker_id"]))
			assert_true(int(ev["step"]) > 0 and int(ev["step"]) < 4, "antes de gastar todo el movimiento")
	assert_eq(hits, 1, "llega y golpea")


func test_strike_plays_on_its_step() -> void:
	var walk: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0)]
	var flee: Array[Vector2i] = [Vector2i(6, 0), Vector2i(7, 0), Vector2i(8, 0), Vector2i(9, 0)]
	var events: Array[Dictionary] = [_moved(1, Vector2i(0, 0), walk), _moved(2, Vector2i(5, 0), flee),
		{"type": "attacked", "attacker_id": 1, "victim_id": 9, "damage": 5, "from": Vector2i(2, 0),
			"to": Vector2i(3, 0), "hp": 10, "ranged": false, "step": 2},
		{"type": "attacked", "attacker_id": 3, "victim_id": 2, "damage": 5, "from": Vector2i(4, 0),
			"to": Vector2i(9, 0), "hp": 10, "ranged": false, "step": 0}]
	var a := _anim(events)
	a.time = 0.0
	assert_eq(a.anim_of(3), "attack", "paso 0: golpea desde el principio")
	assert_eq(a.strike_facing_of(3), Vector2i(1, 0), "mira a donde estaba la víctima en el paso 0")
	a.time = a.step_time * 1.5
	assert_eq(a.anim_of(1), "walk", "aún anda hacia su objetivo")
	assert_true(a.action_progress(3) > 0.0, "el golpe del paso 0 ya avanza")
	a.time = a.step_time * 2.0 + 0.001
	assert_eq(a.anim_of(1), "attack", "golpea en el paso 2, no al final del turno")
	assert_true(a.time < a.move_phase, "antes de que acaben de andar los demás")
	assert_eq(a.anim_of(2), "walk", "la víctima del paso 0 sigue huyendo")
	assert_true(a.action_progress(1) < 0.1, "su golpe acaba de empezar")
	a.skip()
	assert_eq(a.action_progress(1), 1.0, "acaba el golpe dentro de la animación")
	assert_eq(a.action_progress(3), 1.0)


func test_shot_flies_on_its_step_to_where_the_victim_was() -> void:
	var flee: Array[Vector2i] = [Vector2i(6, 0), Vector2i(7, 0), Vector2i(8, 0), Vector2i(9, 0)]
	var events: Array[Dictionary] = [_moved(2, Vector2i(5, 0), flee),
		{"type": "attacked", "attacker_id": 1, "victim_id": 2, "damage": 5, "from": Vector2i(2, 0),
			"to": Vector2i(9, 0), "hp": 10, "ranged": true, "step": 0}]
	var a := _anim(events)
	assert_eq((a.step_of(1)["shot"] as Dictionary)["to"], _w(Vector2i(5, 0)), "a la casilla de la víctima en el paso 0")
	a.time = a.action_time * 0.7
	assert_eq(a.active_shots().size(), 1, "la flecha vuela al principio del turno")


func test_the_fallen_do_not_finish_their_walk() -> void:
	# Le pegan en el paso 1 de 4 y muere: no se le ve llegar a su destino, ni golpe a golpe ni con la cámara quitada.
	var path: Array[Vector2i] = [Vector2i(6, 0), Vector2i(7, 0), Vector2i(8, 0), Vector2i(9, 0)]
	var events: Array[Dictionary] = [_moved(2, Vector2i(5, 0), path), _moved(3, Vector2i(5, 5), [Vector2i(6, 5), Vector2i(7, 5)]),
		{"type": "attacked", "attacker_id": 1, "victim_id": 2, "damage": 5, "from": Vector2i(6, 1),
			"to": Vector2i(9, 0), "hp": 0, "ranged": false, "step": 1, "n": 2},
		{"type": "died", "victim_id": 2, "kind": "spearman", "pos": Vector2i(9, 0), "owner": "player", "n": 3}]
	var shown: Array[Dictionary] = TurnAnimator.halt_fallen(events)
	assert_eq(shown[3]["pos"], Vector2i(6, 0), "cae donde le pegan")
	assert_eq(shown[2]["to"], Vector2i(6, 0), "y ahí va el golpe")
	assert_eq(events[3]["pos"], Vector2i(9, 0), "los sucesos de la simulación no cambian")
	assert_eq((events[0]["path"] as Array).size(), 4)
	for one_by_one: bool in [false, true]:
		var a := TurnAnimator.build(shown, _w, "normal", 3.0, {}, one_by_one)
		var seen: Array[String] = []
		while not a.is_finished():
			a.advance(STEP)
			assert_true(a.position_of(2).x <= _w(Vector2i(6, 0)).x, "no pasa de la casilla del golpe")
			if seen.is_empty() or seen[-1] != a.anim_of(2):
				seen.append(a.anim_of(2))
		assert_eq(seen, ["walk", "idle", "die"] as Array[String], "anda, recibe el golpe y cae")
		assert_eq(a.position_of(3), _w(Vector2i(7, 5)), "los demás acaban su paseo")


## Turno resuelto de verdad: cada unidad es `[bando, tipo, casilla, vida, orden]`; la orden es una casilla (mover) o el número de la
## unidad a la que ataca. Devuelve los sucesos de cada parte del turno, que se enseñan por separado.
func _battle(units: Array) -> Array:
	var s := GameSession.new()
	listen(s)
	s.data = GameData.new()
	s.data.load_all()
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	for d: Array in units:
		var u := Unit.create(s.state.new_id(), d[1], d[2], s.data)
		u.owner = d[0]
		u.hp = d[3]
		s.state.units[u.id] = u
	s.state.vision.update(s.state, s.data)
	var parts: Array = []
	var keep := func(ev: Array[Dictionary]) -> void:
		if not ev.is_empty():
			for i in ev.size():
				ev[i]["n"] = i
			parts.append(TurnAnimator.halt_fallen(ev))
	s.troops_acted.connect(keep)
	s.turn_resolved.connect(keep)
	var ids: Array = s.state.units.keys()
	for i in units.size():
		if units[i].size() > 4 and units[i][4] is Vector2i:
			s.order_move([ids[i]] as Array[int], units[i][4])
		elif units[i].size() > 4:
			s.order_attack([ids[i]] as Array[int], ids[units[i][4]])
	s.end_turn()
	return parts


## Todas las mezclas de andar, pegar y morir: cada golpe se ve, dado y recibido en la casilla en que ocurrió, y quien cae no vuelve
## a moverse.
func test_every_mix_of_walking_striking_and_dying_is_shown() -> void:
	var p := Vector2i(10, 10)
	var mixes: Dictionary = {
		"anda, pega y lo mata un arquero que ya lo tenía a tiro": [["player", "spearman", p, 1, 1], ["rival", "spearman", p + Vector2i(2, 0), 40],
			["rival", "archer", p + Vector2i(4, 0), 40]],
		"los dos andan, pegan y mueren": [["player", "spearman", p, 1, 1], ["rival", "clubman", p + Vector2i(4, 0), 1]],
		"ya pegados, mueren los dos": [["player", "spearman", p, 1, 1], ["rival", "clubman", p + Vector2i(1, 0), 1]],
		"anda, pega y muere por la respuesta": [["player", "spearman", p, 1, 1], ["rival", "spearman", p + Vector2i(2, 0), 40]],
		"se aparta y lo matan luego": [["player", "scout", p, 1, p + Vector2i(1, 1)], ["rival", "clubman", p + Vector2i(3, 0), 40]],
		"dos contra uno que se ha movido": [["player", "scout", p, 8, p + Vector2i(1, 1)], ["rival", "clubman", p + Vector2i(4, 0), 40],
			["rival", "clubman", p + Vector2i(4, 2), 40]],
		"varios contra uno que muere": [["player", "spearman", p, 40, 2], ["player", "spearman", p + Vector2i(0, 3), 40, 2],
			["rival", "clubman", p + Vector2i(4, 0), 9]],
		"dispara y muere": [["player", "archer", p, 1, 1], ["rival", "clubman", p + Vector2i(6, 0), 40]],
	}
	for title: String in mixes:
		var parts: Array = _battle(mixes[title])
		assert_true(parts.any(func(part: Array) -> bool: return part.any(func(ev: Dictionary) -> bool: return ev["type"] == "attacked")),
			title + ": hay golpes")
		for events: Array[Dictionary] in parts:
			_shown_whole(title, events)


func _shown_whole(title: String, events: Array[Dictionary]) -> void:
	var blows: Array = events.filter(func(ev: Dictionary) -> bool: return String(ev["type"]) == "attacked")
	for one_by_one: bool in [true, false]:
		var a := TurnAnimator.build(events, _w, "normal", 12.0 if one_by_one else 3.0, {}, one_by_one)
		var seen: Dictionary = {} # unidad -> animaciones, en orden
		var fell_at: Dictionary = {}
		var landed: Dictionary = {}
		while not a.is_finished():
			a.advance(STEP)
			for ev: Dictionary in blows:
				var now: bool = a.landed(IsoMapView._hit_of(ev))
				assert_true(now or not landed.has(ev["n"]), title + ": la vida no vuelve a subir")
				if now:
					landed[ev["n"]] = true
			for st in a.steps:
				var uid: int = st["unit_id"]
				var anim: String = a.anim_of(uid)
				(seen.get_or_add(uid, []) as Array).append(anim)
				if anim == "die":
					assert_eq(a.position_of(uid), fell_at.get_or_add(uid, a.position_of(uid)), title + ": el caído no se mueve")
		assert_eq(landed.size(), blows.size(), title + ": llegan todos los golpes")
		for ev: Dictionary in blows:
			var by: int = ev["attacker_id"]
			if ev.has("counter") and not one_by_one:
				continue
			assert_true((seen[by] as Array).count("attack") >= 30, "%s (%s): se ve el golpe de %d" % [title, one_by_one, by])
			if ev.has("counter") or not one_by_one:
				continue
			a.time = a.blow_start(ev)
			a.advance(0.01)
			assert_eq(a.anim_of(by) if a.step_of(by)["blows"].size() == 1 else "attack", "attack", title)
			if a.position_of(by) != Vector2.INF:
				assert_eq(a.position_of(by), _w(ev["from"]), title + ": pega desde donde pegó")
		for ev in events:
			if String(ev["type"]) == "died":
				assert_eq((seen[int(ev["victim_id"])] as Array)[-1], "die", title + ": cae")
			elif String(ev["type"]) == "moved" and a.is_finished() == false:
				a.skip()
				assert_eq(a.position_of(ev["unit_id"]), _w(ev["to"]), title + ": acaba donde la simulación")


func test_killed_before_leaving_stays_put() -> void:
	var events: Array[Dictionary] = [_moved(2, Vector2i(5, 0), [Vector2i(6, 0), Vector2i(7, 0)]),
		{"type": "attacked", "attacker_id": 1, "victim_id": 2, "damage": 5, "from": Vector2i(4, 0),
			"to": Vector2i(7, 0), "hp": 0, "ranged": false, "step": 0},
		{"type": "died", "victim_id": 2, "kind": "spearman", "pos": Vector2i(7, 0), "owner": "player"}]
	var a := _anim(TurnAnimator.halt_fallen(events))
	a.skip()
	assert_eq(a.position_of(2), _w(Vector2i(5, 0)), "muere sin moverse")


func test_total_duration_within_limit_normal() -> void:
	var a := _anim(_events_mixed())
	assert_true(a.duration > 0.0, "hay animación")
	assert_true(a.duration <= 1.5 + 0.0001, "≤1,5 s en normal: %f" % a.duration)
	var t: float = 0.0
	while not a.is_finished() and t < 5.0:
		a.advance(STEP)
		t += STEP
	assert_true(t <= 1.5 + STEP, "termina en ≤1,5 s: %f" % t)


func test_very_long_route_is_capped() -> void:
	var cells: Array[Vector2i] = []
	for i in 30:
		cells.append(Vector2i(i + 1, 0))
	var a := _anim([_moved(1, Vector2i(0, 0), cells)])
	assert_true(a.duration <= 1.5 + 0.0001, "ruta larga con tope: %f" % a.duration)
	a.advance(a.duration)
	assert_eq(a.position_of(1), _w(Vector2i(30, 0)), "llega al destino")


func test_fast_is_shorter_than_normal() -> void:
	var n := _anim(_events_mixed(), "normal")
	var f := _anim(_events_mixed(), "fast")
	assert_true(f.duration <= 0.5 + 0.0001, "≤0,5 s en rápida: %f" % f.duration)
	assert_true(f.duration < n.duration, "rápida más corta")


func test_skip_finishes_immediately() -> void:
	var a := _anim(_events_mixed(), "skip")
	assert_eq(a.duration, 0.0)
	assert_true(a.is_finished(), "terminada desde el principio")
	assert_eq(a.position_of(1), _w(Vector2i(6, 2)), "unidad en su casilla final")
	# `skip()` en mitad de una animación normal también deja todo en el final.
	var b := _anim(_events_mixed())
	b.advance(0.3)
	b.skip()
	assert_true(b.is_finished())
	assert_eq(b.position_of(3), _w(Vector2i(5, 0)))


func test_crossing_units_keep_valid_positions() -> void:
	# Dos unidades se cruzan en (5,2) y una tercera entra en la misma casilla final.
	var p1: Array[Vector2i] = [Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2)]
	var p2: Array[Vector2i] = [Vector2i(6, 2), Vector2i(5, 2), Vector2i(4, 2)]
	var p3: Array[Vector2i] = [Vector2i(6, 3), Vector2i(6, 2)]
	var a := _anim([_moved(1, Vector2i(3, 2), p1), _moved(2, Vector2i(7, 2), p2), _moved(3, Vector2i(6, 4), p3)])
	var t: float = 0.0
	while t <= a.duration + STEP:
		for uid in [1, 2, 3]:
			var p: Vector2 = a.position_of(uid)
			assert_true(p != Vector2.INF and is_finite(p.x) and is_finite(p.y), "posición válida de %d a %f" % [uid, t])
			var pts: Array = a.step_of(uid)["path_points"]
			var lo := Vector2(1e9, 1e9)
			var hi := Vector2(-1e9, -1e9)
			for q: Vector2 in pts:
				lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
				hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
			assert_true(p.x >= lo.x - 0.01 and p.x <= hi.x + 0.01 and p.y >= lo.y - 0.01 and p.y <= hi.y + 0.01,
				"%d no sale de su ruta a %f" % [uid, t])
		a.advance(STEP)
		t += STEP
	assert_eq(a.position_of(1), _w(Vector2i(6, 2)))
	assert_eq(a.position_of(2), _w(Vector2i(4, 2)))
	assert_eq(a.position_of(3), _w(Vector2i(6, 2)), "la casilla final compartida es la final de cada ruta")


func test_facing_and_actions() -> void:
	var a := _anim(_events_mixed(), "normal", {1: {"carry": "gold"}})
	assert_eq(a.facing_of(1), Vector2i(1, 0), "camina hacia +x")
	assert_eq(a.facing_of(3), Vector2i(0, -1), "camina hacia -y")
	assert_eq(a.anim_of(1), "walk_gold", "carga visible al caminar")
	assert_eq(a.anim_of(3), "walk", "sin carga")
	a.skip()
	assert_eq(a.anim_of(2), "chop", "talar tras llegar")
	assert_eq(a.anim_of(1), "idle", "sin trabajo vuelve a reposo")


func test_gather_actions_by_resource() -> void:
	assert_eq(TurnAnimator.gather_action("wood", 1), "chop")
	assert_eq(TurnAnimator.gather_action("food", 1), "berries")
	assert_eq(TurnAnimator.gather_action("food", -1), "farm")
	assert_eq(TurnAnimator.gather_action("gold", 1), "mine")
	assert_eq(TurnAnimator.gather_action("stone", 1), "mine")


func test_deposit_walks_with_load_and_spawn_has_dust() -> void:
	var path: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0)]
	var a := _anim([_moved(1, Vector2i(0, 0), path),
		{"type": "deposited", "unit_id": 1, "resource_type": "wood", "amount": 10, "pos": Vector2i(2, 0)},
		{"type": "spawned", "unit_id": 5, "building_id": 9, "pos": Vector2i(4, 4)}])
	assert_eq(a.anim_of(1), "walk_wood", "vuelve cargado a depositar")
	a.skip()
	assert_eq(a.active_effects().size(), 1, "polvo del aldeano nuevo")
	assert_eq(a.active_effects()[0]["type"], "dust")
	assert_eq(a.position_of(5), _w(Vector2i(4, 4)))


func test_empty_events_have_no_duration() -> void:
	var a := _anim([] as Array[Dictionary])
	assert_eq(a.duration, 0.0)
	assert_true(a.is_finished())


func test_game_state_identical_after_any_speed() -> void:
	var states: Array[Dictionary] = []
	var all_events: Array[Dictionary] = []
	for speed in TurnAnimator.SPEEDS:
		var s := GameSession.new()
		s.new_game(1234)
		var ids: Array[int] = []
		for id: int in s.state.units.keys():
			ids.append(id)
		ids.sort()
		s.order_move(ids, Vector2i(s.state.map.width / 2, s.state.map.height / 2))
		var events: Array[Dictionary] = []
		s.turn_resolved.connect(func(ev: Array[Dictionary]) -> void: events.assign(ev))
		s.end_turn()
		var before: Dictionary = s.state.to_dict()
		var a := TurnAnimator.build(events, _w, speed, VisualState.load_default().turn_duration(speed))
		match speed:
			"normal":
				while not a.is_finished():
					a.advance(STEP)
			"fast":
				a.advance(0.2)
				a.skip()
			_:
				pass
		assert_eq(s.state.to_dict(), before, "animar (%s) no modifica la partida" % speed)
		states.append(s.state.to_dict())
		all_events.append_array(events)
	assert_eq(states[0], states[1], "normal y rápida dan el mismo estado")
	assert_eq(states[0], states[2], "normal y saltada dan el mismo estado")
