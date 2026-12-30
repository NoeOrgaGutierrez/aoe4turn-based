extends "res://tests/base_test.gd"
## Órdenes en red y suma de control (#230, parte 3): dos clientes con las mismas órdenes llegan al mismo estado. La partida en red
## entera está en `test_red_partida.gd`.


## Un "navegador" de `who`: partida con la semilla dada, sin IA.
func _client(who: String, seed_value: int = 21) -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.new_game(seed_value, "normal")
	s.me = who
	return s


func _ids(s: GameSession, owner: String, kind: String = "") -> Array[int]:
	var out: Array[int] = []
	for u: Unit in s.state.units.values():
		if u.owner == owner and not u.dead and (kind == "" or u.kind == kind):
			out.append(u.id)
	out.sort()
	return out


func _tc(s: GameSession, owner: String) -> Building:
	for b: Building in s.state.buildings.values():
		if b.kind == "town_center" and b.owner == owner:
			return b
	return null


## Recurso conocido por `owner` más cercano a su centro urbano (desempate por id).
func _near_resource(s: GameSession, owner: String, type: String) -> int:
	var tc: Building = _tc(s, owner)
	var best: int = -1
	var best_d: int = 1 << 30
	var ids: Array = s.state.resources.keys()
	ids.sort()
	for id in ids:
		var r: ResourceNode = s.state.resources[id]
		if r.type != type or not s.state.vision_of(owner).knows_resource(id):
			continue
		var d: int = maxi(absi(r.pos.x - tc.origin.x), absi(r.pos.y - tc.origin.y))
		if d < best_d:
			best_d = d
			best = id
	return best


## Órdenes del turno `turn` de cada jugador (las da cada uno en su navegador).
func _play_player(s: GameSession, turn: int) -> void:
	var vills: Array[int] = _ids(s, "player", "villager")
	var tc: Building = _tc(s, "player")
	if turn == 1:
		s.order_gather(vills.slice(0, 2), _near_resource(s, "player", "wood"), "player")
		s.order_gather(vills.slice(2), _near_resource(s, "player", "food"), "player")
		s.queue_unit(tc.id, "villager", "player")
		s.set_rally_point(tc.id, tc.origin + Vector2i(3, 3), -1, "player")
		s.order_explore(_ids(s, "player", "scout"), "player")
	elif turn == 3:
		s.order_build(vills.slice(0, 1), "house", tc.origin + Vector2i(-3, 0), "player")


func _play_rival(s: GameSession, turn: int) -> void:
	var vills: Array[int] = _ids(s, "rival", "villager")
	var tc: Building = _tc(s, "rival")
	if turn == 1:
		s.order_build(vills.slice(0, 2), "house", tc.origin + Vector2i(-3, 0), "rival")
		s.order_gather(vills.slice(2), _near_resource(s, "rival", "gold"), "rival")
		s.queue_unit(tc.id, "villager", "rival")
		s.queue_unit(tc.id, "villager", "rival")
		s.cancel_queued(tc.id, 1, "rival")
		s.order_move(_ids(s, "rival", "scout"), tc.origin + Vector2i(6, -6), "rival")
	elif turn == 2:
		s.order_gather(vills.slice(0, 1), _near_resource(s, "rival", "wood"), "rival")


func test_dos_clientes_con_las_mismas_ordenes_llegan_al_mismo_estado() -> void:
	var a := _client("player")
	var b := _client("player")
	assert_eq(a.checksum(), b.checksum(), "misma semilla, mismo estado inicial")
	for turn in range(1, 7):
		var log := sent(a)
		_play_player(a, turn)
		a.net = false
		var wire: Variant = JSON.parse_string(log.to_text())
		OrderLog.from_variant(wire).apply(b, "player")
		for s: GameSession in [a, b]:
			_play_rival(s, turn)
			s.end_turn()
		assert_eq(a.state.turn, turn + 1)
		assert_eq(a.checksum(), b.checksum(), "turno %d: sumas iguales" % turn)
	var r_houses: int = a.state.buildings.values().filter(func(h: Building) -> bool: return h.owner == "rival" and h.kind == "house").size()
	assert_eq(r_houses, 1, "la casa del rival existe")


func test_registro_a_texto_y_vuelta() -> void:
	var log := OrderLog.new()
	log.add("order_move", [[3, 1] as Array[int], Vector2i(7, -2)])
	log.add("queue_unit", [12, "villager"])
	log.add("no_existe", [1])
	var back := OrderLog.from_variant(log.to_text())
	assert_eq(back.entries.size(), 2, "lo que no es una orden no se apunta")
	assert_eq(back.entries[0]["a"][1], [7.0, -2.0], "las casillas viajan como [x, y]")
	assert_eq(OrderLog._parse(OrderLog.FUNCS["order_move"], back.entries[0]["a"]), [[3, 1], Vector2i(7, -2)])


func test_ordenes_mal_formadas_de_la_red_se_ignoran() -> void:
	var a := _client("player")
	var before: String = a.checksum()
	var bad := OrderLog.from_variant([
		{"f": "free", "a": []},
		{"f": "order_move", "a": ["hola", [1, 2]]},
		{"f": "order_move", "a": [[1], [1.5, 2]]},
		{"f": "queue_unit", "a": [1]},
		{"f": "set_army", "a": [[1], "x"]},
		"basura",
		{"f": "order_move"},
	])
	assert_eq(bad.entries.size(), 4, "solo quedan las que nombran una orden y traen lista de argumentos")
	assert_eq(bad.apply(a, "rival"), 0, "ninguna tiene argumentos válidos")
	assert_eq(a.checksum(), before, "el estado no cambia")
	assert_eq(OrderLog.from_variant("{no es json").entries.size(), 0)
	assert_eq(OrderLog.from_variant(42).entries.size(), 0)


func test_las_ordenes_de_la_red_solo_valen_sobre_lo_propio() -> void:
	# El rival intenta mover las unidades del jugador: no pasa nada.
	var a := _client("player")
	var p_ids: Array[int] = _ids(a, "player")
	var before: Dictionary = {}
	for id in p_ids:
		before[id] = a.state.units[id].pos
	OrderLog.from_variant([{"f": "order_move", "a": [p_ids, [1, 1]]}]).apply(a, "rival")
	a.end_turn()
	for id in p_ids:
		assert_eq(a.state.units[id].pos, before[id], "la unidad %d del jugador no se mueve" % id)


func test_la_suma_de_control_cambia_si_cambia_el_estado() -> void:
	var a := _client("player")
	var b := _client("player")
	assert_eq(a.checksum(), b.checksum())
	assert_eq(a.checksum().length(), 64, "SHA-256 en hexadecimal")
	b.state.stocks["gold"] += 1
	assert_true(a.checksum() != b.checksum())
	var c := _client("player", 22)
	assert_true(a.checksum() != c.checksum(), "otra semilla, otra suma")


func test_solo_se_mandan_las_ordenes_del_jugador_local() -> void:
	var a := _client("player")
	var log := sent(a)
	a.order_move(_ids(a, "rival", "scout"), Vector2i(5, 5), "rival")
	assert_true(log.is_empty(), "las del rival no")
	a.order_next(_ids(a, "player"), Order.TYPE_MOVE, _tc(a, "player").origin + Vector2i(4, 4), -1, "player")
	assert_eq(log.entries.map(func(e: Dictionary) -> String: return e["f"]), ["order_next"], "encolar, una vez (aunque use mover por dentro)")
	a.is_resolving = true
	a.order_move(_ids(a, "player", "scout"), Vector2i(3, 3), "player")
	assert_eq(log.entries.size(), 1, "lo que se ordena mientras se resuelve no se manda")


func test_cancelar_ordenes_se_repite_en_el_otro_navegador() -> void:
	var a := _client("player")
	var b := _client("player")
	var log := sent(a)
	var scouts: Array[int] = _ids(a, "player", "scout")
	assert_true(a.order_explore(scouts, "player"))
	assert_true(a.cancel_orders(scouts, "player"))
	for id in scouts:
		assert_eq(a.state.units[id].order, null)
	OrderLog.from_variant(log.to_text()).apply(b, "player")
	assert_eq(a.checksum(), b.checksum())
