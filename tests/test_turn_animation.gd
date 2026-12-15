extends "res://tests/base_test.gd"
## Tests de 006 (animación de turno, US3): cola pura de `TurnAnimator`, sin escena ni sesión.

const STEP := 0.01


## Proyección isométrica propia de la prueba (casilla 64×32), igual que `TileMapLayer`.
## Acepta casillas (`Vector2i`) y puntos continuos (`Vector2`), como la vista real.
func _w(c: Variant) -> Vector2:
	return Vector2((c.x - c.y) * 32.0, (c.x + c.y) * 16.0)


## Spec 165 (FR-013): rutas continuas, velocidad constante por longitud de arco, sin saltos de casilla.
func test_continuous_path_constant_speed() -> void:
	var pts: Array[Vector2] = [Vector2(2.5, 2.5), Vector2(3.25, 2.5), Vector2(4.7, 3.9)]
	var ev: Dictionary = {"type": "moved", "unit_id": 1, "from": pts[0], "to": pts[2], "path": [pts[1], pts[2]] as Array[Vector2]}
	var a := _anim([ev] as Array[Dictionary])
	var st: Dictionary = a.step_of(1)
	assert_eq((st["path_points"] as Array).size(), 3, "un punto por waypoint continuo")
	var mt: float = float(st["move_time"])
	var prev: Vector2 = a.position_of(1)
	var step_len: float = -1.0
	var t: float = 0.0
	while t + 0.05 < mt:
		a.advance(0.05)
		t += 0.05
		var p: Vector2 = a.position_of(1)
		var d: float = p.distance_to(prev)
		if step_len < 0.0:
			step_len = d
		assert_true(d <= step_len + 0.01 and d >= step_len * 0.7, "avanza lo mismo en cada fotograma (la cuerda solo se acorta al girar)")
		prev = p
	a.skip()
	assert_eq(a.position_of(1), _w(pts[2]), "termina en el punto exacto, no en el centro de casilla")


func test_continuous_facing_eight_directions() -> void:
	var east: Dictionary = {"type": "moved", "unit_id": 1, "from": Vector2(1.5, 1.5), "to": Vector2(5.3, 1.5), "path": [Vector2(5.3, 1.5)] as Array[Vector2]}
	var diag: Dictionary = {"type": "moved", "unit_id": 2, "from": Vector2(1.5, 1.5), "to": Vector2(4.4, 4.5), "path": [Vector2(4.4, 4.5)] as Array[Vector2]}
	var a := _anim([east, diag] as Array[Dictionary])
	assert_eq(a.facing_of(1), Vector2i(1, 0))
	assert_eq(a.facing_of(2), Vector2i(1, 1), "casi diagonal se asigna a la diagonal")


func _moved(uid: int, from: Vector2i, cells: Array[Vector2i]) -> Dictionary:
	return {"type": "moved", "unit_id": uid, "from": from, "to": cells[cells.size() - 1], "path": cells}


## Spec 165 T034: al acabar la animación la posición interpolada coincide con la de la simulación,
## así que la niebla en vivo (misma función pura de visión) queda igual que el estado.
func test_live_fog_matches_simulation_at_end() -> void:
	var d := GameData.new()
	assert_true(d.load_all())
	var s := GameState.new()
	s.map = GameMap.create(40, 40)
	var u := Unit.create(s.new_id(), "villager", Vector2i(5, 5), d)
	s.units[u.id] = u
	s.vision = Vision.create(40, 40)
	var prev: Vision = s.vision.duplicate_visual()
	var start: Vector2 = u.pos
	u.pos = Vector2(9.25, 6.75)
	var path: Array[Vector2] = [u.pos]
	var ev: Dictionary = {"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": path}
	var a := _anim([ev] as Array[Dictionary])
	var guard: int = 0
	while not a.is_finished() and guard < 1000:
		a.advance(0.05)
		guard += 1
	var w: Vector2 = a.position_of(u.id)
	# Inversa de `_w`: x - y = w.x / 32, x + y = w.y / 16.
	var sum: float = w.y / 16.0
	var diff: float = w.x / 32.0
	var p := Vector2((sum + diff) / 2.0, (sum - diff) / 2.0)
	assert_true(p.distance_to(u.pos) < 0.01, "la animación acaba en la posición de la simulación")
	var live: Vision = prev.duplicate_visual()
	live.live_update(s, d, {u.id: p})
	s.vision.update(s, d)
	assert_eq(live.visible, s.vision.visible, "visibles iguales al terminar")
	assert_eq(live.explored, s.vision.explored, "exploradas iguales al terminar")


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


func test_constant_speed_between_routes() -> void:
	var a := _anim(_events_mixed())
	a.advance(0.2)
	var d1: float = a.position_of(1).distance_to(_w(Vector2i(2, 2)))
	var d2: float = a.position_of(2).distance_to(_w(Vector2i(10, 10)))
	assert_true(absf(d1 - d2) < 0.01 or d2 >= float(a.step_of(2)["length"]) - 0.01, "misma velocidad en px/s")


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
	assert_eq(a.active_popups().size(), 2, "textos de depósito y de nacimiento")
	assert_eq(a.position_of(5), _w(Vector2i(4, 4)))


func test_deposit_popup_has_amount_name_and_icon() -> void:
	var path: Array[Vector2i] = [Vector2i(1, 0)]
	var a := _anim([_moved(1, Vector2i(0, 0), path),
		{"type": "deposited", "unit_id": 1, "resource_type": "gold", "amount": 30, "pos": Vector2i(1, 0)}])
	a.skip()
	var p: Dictionary = a.active_popups()[0]
	assert_eq(p["text"], "30 Oro", "cantidad y nombre del recurso")
	assert_eq(p["icon"], "icon/gold", "icono del recurso")
	assert_eq(p["resource_type"], "gold")


func test_built_popup_names_the_building() -> void:
	var data := GameData.new()
	assert_true(data.load_all(), "datos cargados")
	for kind: String in Hud.BUILD_NAMES:
		var a := _anim([{"type": "built", "building_id": 1, "kind": kind, "pos": Vector2i(2, 2)}])
		a.skip()
		var text: String = a.active_popups()[0]["text"]
		assert_true(text.to_lower().contains(String(Hud.BUILD_NAMES[kind])), "%s: %s" % [kind, text])
	for kind in data.buildable_kinds():
		assert_true(TurnAnimator.BUILT_TEXTS.has(kind), "%s tiene texto al terminar" % kind)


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


func test_speed_preference_is_user_setting() -> void:
	var path := "user://test_settings_%d.cfg" % Time.get_ticks_usec()
	assert_eq(UserSettings.load_speed(path), "normal", "sin archivo, normal")
	assert_true(UserSettings.save_speed("fast", path))
	assert_eq(UserSettings.load_speed(path), "fast")
	assert_true(not UserSettings.save_speed("turbo", path), "velocidad inválida rechazada")
	assert_eq(UserSettings.load_speed(path), "fast")
	DirAccess.remove_absolute(path)
	var s := GameSession.new()
	s.new_game(1)
	assert_true(not JSON.stringify(s.state.to_dict()).contains("speed"), "la partida no guarda la velocidad")
