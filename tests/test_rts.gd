extends "res://tests/base_test.gd"
## Modo en tiempo real (`docs/diseño/tiempo_real.md`): reglas, que sea siempre igual y que el modo por turnos no se entere.

const P := Unit.OWNER_PLAYER
const R := Unit.OWNER_RIVAL


func _match(ai: Array = ["", ""], seed_value: int = 11) -> RtsSession:
	var s := RtsSession.new()
	s.new_match(seed_value, ai.map(func(level: String) -> Dictionary: return {"ai": level}))
	return s


func _run(s: RtsSession, seconds: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in int(seconds * 10.0):
		s.step()
		out.append_array(s.state.rts.events)
	return out


func _mine(s: RtsSession, kind: String, who: String = P) -> Array[int]:
	var out: Array[int] = []
	for u: Unit in s.state.units.values():
		if u.kind == kind and u.owner == who and not u.dead:
			out.append(u.id)
	return out


## Un sitio llano y vacío de `side` casillas de lado, lejos de las bases.
func _field(s: RtsSession, side: int) -> Vector2i:
	var towns: Array = s.state.buildings.values()
	for y in range(2, s.state.map.height - side - 2):
		for x in range(2, s.state.map.width - side - 2):
			var at := Vector2i(x, y)
			if towns.any(func(b: Building) -> bool: return Vector2(b.origin - at).length() < 16.0):
				continue
			var good: bool = true
			for i in side * side:
				var c := at + Vector2i(i % side, i / side)
				if not s.state.map.is_walkable(c) or not s.state.resources.values().filter(func(r: ResourceNode) -> bool: return r.pos == c).is_empty():
					good = false
					break
			if good:
				return at
	return Vector2i(-1, -1)


func _troop(s: RtsSession, kind: String, who: String, at: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = who
	s.state.units[u.id] = u
	return u


func test_anda_seguido_y_una_tropa_por_casilla() -> void:
	var s := _match()
	var at: Vector2i = _field(s, 9)
	var ids: Array[int] = []
	for i in 6:
		ids.append(_troop(s, "clubman", P, at + Vector2i(i, 0)).id)
	s.order_move(ids, at + Vector2i(4, 8))
	assert_eq(s.state.units[ids[0]].pos, at, "la orden no se hace al darla")
	var between: bool = false
	for i in 200:
		s.step()
		var seen: Dictionary = {}
		for u: Unit in s.state.units.values():
			if not s.state.rts.is_walking(u):
				assert_true(not seen.has(u.pos), "dos tropas paradas en %s" % u.pos)
				seen[u.pos] = true
		var p: Vector2 = s.state.rts.position_of(s.state.units[ids[0]], 0.5)
		between = between or p != p.round()
	assert_true(between, "se ve entre dos casillas")
	for id in ids:
		assert_true(Vector2(s.state.units[id].pos - at - Vector2i(4, 8)).length() < 4.0, "ha llegado")
		assert_true(not s.state.rts.is_walking(s.state.units[id]))


func test_recoge_construye_y_entrena() -> void:
	var s := _match()
	var men: Array[int] = _mine(s, "villager")
	var tree: Array = s.state.resources.values().filter(func(r: ResourceNode) -> bool: return r.type == "wood")
	tree.sort_custom(func(a: ResourceNode, b: ResourceNode) -> bool:
		return Vector2(a.pos - s.state.units[men[0]].pos).length() < Vector2(b.pos - s.state.units[men[0]].pos).length())
	assert_true(s.order_gather([men[0]] as Array[int], tree[0].id)["ok"])
	var wood: int = s.state.stocks_of(P)["wood"]
	var tc: int = s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == P)[0].id
	assert_true(s.queue_unit(tc, "villager"))
	var n: int = men.size()
	_run(s, 60.0)
	assert_true(s.state.stocks_of(P)["wood"] > wood, "ha traído madera")
	assert_eq(_mine(s, "villager").size(), n + 1, "ha salido el grupo encargado")
	assert_true(int(s.forecast_stock_delta()["wood"]) > 0, "lo que entra por minuto")
	var spot := Vector2i(-1, -1)
	var town: Building = s.state.buildings[tc]
	for i in 400:
		var c: Vector2i = town.origin + Vector2i(i % 20 - 10, i / 20 - 10)
		if s.can_place("house", c, "", [men[1]] as Array[int]) == "":
			spot = c
			break
	assert_true(s.order_build([men[1]] as Array[int], "house", spot)["ok"])
	_run(s, 90.0)
	assert_true(s.state.buildings.values().any(func(b: Building) -> bool: return b.kind == "house" and b.complete), "la casa está hecha")


func test_combate_avanzar_y_defender_la_casilla() -> void:
	var s := _match()
	var at: Vector2i = _field(s, 9)
	var mine: Array[int] = []
	for i in 3:
		mine.append(_troop(s, "clubman", P, at + Vector2i(i, 8)).id)
	var foe: Unit = _troop(s, "clubman", R, at + Vector2i(1, 3))
	s.order_advance(mine, at + Vector2i(1, 0))
	var events: Array[Dictionary] = _run(s, 40.0)
	assert_true(not s.state.units.has(foe.id) or foe.dead, "avanzando se pelea con quien se cruza")
	assert_true(events.any(func(e: Dictionary) -> bool: return e["type"] == "killed" or e["type"] == "died" or e["type"] == "unit_killed") or not s.state.units.has(foe.id))
	var alive: Array = mine.filter(func(id: int) -> bool: return s.state.units.has(id))
	assert_true(alive.size() >= 2, "tres contra uno")
	assert_true(Vector2(s.state.units[alive[0]].pos - at - Vector2i(1, 0)).length() < 3.0, "y sigue su camino")


func test_el_centro_urbano_dispara() -> void:
	var s := _match()
	var town: Building = s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == R)[0]
	var u: Unit = null
	for i in 400:
		var c: Vector2i = town.origin + Vector2i(i % 20 - 10, i / 20 - 10)
		if s.state.map.in_bounds(c) and Vector2(c - town.origin).length() < 5.0 and s.state.map.is_walkable(c) and s.state.units.values().all(func(o: Unit) -> bool: return o.pos != c):
			u = _troop(s, "clubman", P, c)
			break
	var hp: int = u.hp
	_run(s, 12.0)
	assert_true(u.hp < hp or u.dead, "le ha dado")


func test_siempre_igual_y_tras_guardar_y_cargar() -> void:
	var a := _match(["hard", "easy"])
	var b := _match(["hard", "easy"])
	var turn: int = a.state.rts.turn_ticks()
	for i in turn * 8:
		a.step()
		b.step()
	assert_eq(a.checksum(), b.checksum(), "mismas órdenes, misma partida")
	var c := RtsSession.new()
	assert_true(c.load_game(GameState.from_dict(JSON.parse_string(JSON.stringify(a.state.to_dict())))))
	assert_eq(c.checksum(), a.checksum(), "cargada igual")
	for i in turn * 8:
		a.step()
		c.step()
		if a.state.rts.checksum(a.state) != c.state.rts.checksum(c.state):
			assert_true(false, "la cargada se separa en el pulso %d" % i)
			return
	assert_eq(c.checksum(), a.checksum(), "y sigue igual")


func test_la_maquina_juega_en_todas_las_dificultades() -> void:
	for level: String in ["easy", "normal", "hard", "devil"]:
		var s := _match([level, "easy"])
		var men: int = _mine(s, "villager").size()
		_run(s, 150.0)
		assert_true(_mine(s, "villager").size() > men, "%s crea aldeanos" % level)
		assert_true(s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == P).size() > 1, "%s construye" % level)
		var busy: int = 0
		for id in _mine(s, "villager"):
			busy += 0 if s.state.units[id].is_idle() else 1
		assert_true(busy * 2 > _mine(s, "villager").size(), "%s tiene a los aldeanos trabajando" % level)


func test_rendirse_acaba_la_partida() -> void:
	var s := _match()
	s.concede(P)
	assert_eq(s.state.winner, R)
	var t: int = s.state.rts.tick
	s.advance(1.0)
	assert_eq(s.state.rts.tick, t, "el tiempo se para")


func test_pausa_y_velocidad() -> void:
	var s := _match()
	s.advance(0.5)
	assert_eq(s.state.rts.tick, 5)
	s.paused = true
	s.advance(0.5)
	assert_eq(s.state.rts.tick, 5)
	s.paused = false
	s.speed = 2.0
	s.advance(0.25)
	assert_eq(s.state.rts.tick, 10)


func test_por_turnos_no_cambia() -> void:
	var s := GameSession.new()
	s.new_match(11, [{"ai": ""}, {"ai": ""}])
	assert_true(s.state.rts == null)
	assert_true(not s.state.to_dict().has("rts"), "los guardados por turnos no llevan nada nuevo")
	assert_eq(IconText.in_time("3 turnos"), "3 turnos", "y los textos siguen en turnos")


func test_los_textos_pasan_a_tiempo() -> void:
	IconText.turn_seconds = 8.0
	assert_true(not IconText.in_time("Tarda 3 turnos").contains("turno"), IconText.in_time("Tarda 3 turnos"))
	assert_eq(IconText.span(40.0), "40 s")
	IconText.turn_seconds = 0.0
