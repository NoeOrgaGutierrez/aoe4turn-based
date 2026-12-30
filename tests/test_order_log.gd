extends "res://tests/base_test.gd"
## Órdenes en red y suma de control (#230, parte 3): dos clientes con las mismas órdenes llegan al mismo estado.


## Un "navegador": partida con la semilla dada, sin IA, apuntando las órdenes de `who`.
func _client(who: String, seed_value: int = 21) -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.log_owner = who
	s.new_game(seed_value, "normal")
	s.state.options = TroopTurns.TOGETHER.duplicate()
	s._begin_turn_log()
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


## Lo que viaja por la red: el registro como texto JSON y de vuelta.
func _wire(s: GameSession) -> Variant:
	return JSON.parse_string(s.order_log.to_text())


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
	var b := _client("rival")
	assert_eq(a.checksum(), b.checksum(), "misma semilla, mismo estado inicial")
	for turn in range(1, 7):
		_play_player(a, turn)
		_play_rival(b, turn)
		if turn == 1:
			assert_true(a.checksum() != b.checksum(), "cada uno ve antes solo sus órdenes")
		var pa: Variant = _wire(a)
		var pb: Variant = _wire(b)
		a.resolve_with_orders(pa, pb)
		b.resolve_with_orders(pa, pb)
		assert_eq(a.state.turn, turn + 1)
		assert_eq(a.checksum(), b.checksum(), "turno %d: sumas iguales" % turn)
		assert_eq(JSON.stringify(a.state.to_dict(), "", true), JSON.stringify(b.state.to_dict(), "", true), "turno %d" % turn)
	assert_true(a.state.rival_stocks != a.state.stocks, "las órdenes del rival se han aplicado (ha gastado en la casa)")
	var r_houses: int = 0
	for bld: Building in a.state.buildings.values():
		if bld.owner == "rival" and bld.kind == "house":
			r_houses += 1
	assert_eq(r_houses, 1, "la casa del rival existe en los dos")


func test_igual_que_aplicar_las_ordenes_en_una_sola_partida() -> void:
	# Referencia: una sola partida sin red donde se dan las órdenes del jugador y luego las del rival.
	var ref := GameSession.new()
	ref.rival_ai_enabled = false
	ref.new_game(21, "normal")
	ref.state.options = TroopTurns.TOGETHER.duplicate()
	ref._begin_turn_log()
	var a := _client("player")
	var b := _client("rival")
	for turn in range(1, 5):
		_play_player(ref, turn)
		_play_rival(ref, turn)
		ref.end_turn()
		_play_player(a, turn)
		_play_rival(b, turn)
		var pa: Variant = _wire(a)
		var pb: Variant = _wire(b)
		b.resolve_with_orders(pa, pb)
		a.resolve_with_orders(pa, pb)
		assert_eq(a.checksum(), ref.checksum(), "turno %d" % turn)
		assert_eq(b.checksum(), ref.checksum(), "turno %d" % turn)


func test_el_orden_en_que_se_dieron_las_ordenes_de_cada_uno_no_importa() -> void:
	# En `a` el jugador da sus órdenes; en `c` el rival da las suyas en local antes de que lleguen las del jugador.
	var a := _client("player")
	var c := _client("rival")
	_play_rival(c, 1)
	_play_player(a, 1)
	var pa: Variant = _wire(a)
	var pc: Variant = _wire(c)
	c.resolve_with_orders(pa, pc)
	a.resolve_with_orders(pa, pc)
	assert_eq(a.checksum(), c.checksum())


func test_solo_se_apuntan_las_ordenes_del_jugador_local() -> void:
	var a := _client("player")
	a.order_move(_ids(a, "rival", "scout"), Vector2i(5, 5), "rival")
	assert_true(a.order_log.is_empty(), "las del rival no se apuntan en el navegador del jugador")
	a.order_next(_ids(a, "player"), Order.TYPE_MOVE, _tc(a, "player").origin + Vector2i(4, 4), -1, "player")
	assert_eq(a.order_log.entries.size(), 1, "encolar se apunta una vez (aunque use mover por dentro)")
	assert_eq(a.order_log.entries[0]["f"], "order_next")
	a.resolve_with_orders(_wire(a), [])
	assert_true(a.order_log.is_empty(), "el turno siguiente empieza con el registro vacío")
	a.is_resolving = true
	a.order_move(_ids(a, "player", "scout"), Vector2i(3, 3), "player")
	assert_true(a.order_log.is_empty(), "lo que se ordena mientras se resuelve no se apunta")
	var plain := GameSession.new()
	plain.new_game(21, "normal")
	plain.state.options = TroopTurns.TOGETHER.duplicate()
	plain._begin_turn_log()
	assert_true(plain.order_log == null, "contra la IA no se apunta nada")


func test_cancel_orders_se_sincroniza_entre_clientes() -> void:
	var a := _client("player")
	var b := _client("player")
	var scouts: Array[int] = _ids(a, "player", "scout")
	assert_true(a.order_explore(scouts, "player"))
	assert_true(a.cancel_orders(scouts, "player"))
	for id in scouts:
		assert_eq(a.state.units[id].order, null)
	assert_eq(a.order_log.entries.map(func(e: Dictionary) -> String: return String(e["f"])),
		["order_explore", "cancel_orders"] as Array[String])
	var player_orders: Variant = _wire(a)
	a.resolve_with_orders(player_orders, [])
	b.resolve_with_orders(player_orders, [])
	assert_eq(a.checksum(), b.checksum(), "la cancelación se repite al reconstruir el turno en red")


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
		{"f": "set_stance", "a": [[1], 3]},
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
	a.resolve_with_orders([], [{"f": "order_move", "a": [p_ids, [1, 1]]}])
	for id in p_ids:
		assert_eq(a.state.units[id].pos, before[id], "la unidad %d del jugador no se mueve" % id)


func test_si_los_dos_construyen_en_la_misma_casilla_gana_el_jugador() -> void:
	var a := _client("player")
	var b := _client("rival")
	# Una casilla que los dos conocen: se revela el mapa en los dos navegadores igual.
	for s in [a, b]:
		reveal_all(s.state)
		s.state.rival_vision.explored.fill(1)
		for who in ["player", "rival"]: # un centro urbano es lo único que los dos pueden poner en el mismo sitio
			s.state.ages[who] = 2
			s.state.stocks_of(who).merge({"wood": 300, "stone": 200}, true)
		s.turn_start = s.state.to_dict()
	var men_a: Array[int] = _ids(a, "player", "villager").slice(0, 1)
	var men_b: Array[int] = _ids(b, "rival", "villager").slice(0, 1)
	var spot := Vector2i(50, 50)
	while spot.x < 80 and not (a.can_build(men_a[0], "town_center", spot, "player")["ok"] and b.can_build(men_b[0], "town_center", spot, "rival")["ok"]):
		spot.x += 1
	var ra: Dictionary = a.order_build(men_a, "town_center", spot, "player")
	var rb: Dictionary = b.order_build(men_b, "town_center", spot, "rival")
	assert_true(ra["ok"] and rb["ok"], "cada uno la ve colocada en su navegador: %s %s" % [ra["reason"], rb["reason"]])
	var pa: Variant = _wire(a)
	var pb: Variant = _wire(b)
	a.resolve_with_orders(pa, pb)
	b.resolve_with_orders(pa, pb)
	assert_eq(a.checksum(), b.checksum())
	var owners: Array[String] = []
	for bld: Building in a.state.buildings.values():
		if bld.origin == spot:
			owners.append(bld.owner)
	assert_eq(owners, ["player"] as Array[String], "se queda la obra del jugador")
	assert_eq(a.state.rival_stocks["wood"], 300, "al rival no se le cobra")


func test_la_suma_de_control_cambia_si_cambia_el_estado() -> void:
	var a := _client("player")
	var b := _client("player")
	assert_eq(a.checksum(), b.checksum())
	assert_eq(a.checksum().length(), 64, "SHA-256 en hexadecimal")
	b.state.stocks["gold"] += 1
	assert_true(a.checksum() != b.checksum())
	var c := _client("player", 22)
	assert_true(a.checksum() != c.checksum(), "otra semilla, otra suma")


func test_resolver_en_red_sobrevive_a_guardar_y_cargar_el_inicio_del_turno() -> void:
	# El inicio del turno viaja como JSON (copia local, parte 7): da lo mismo que la copia en memoria.
	var a := _client("player")
	var b := _client("rival")
	_play_player(a, 1)
	_play_rival(b, 1)
	b.turn_start = JSON.parse_string(JSON.stringify(b.turn_start))
	var pa: Variant = _wire(a)
	var pb: Variant = _wire(b)
	a.resolve_with_orders(pa, pb)
	b.resolve_with_orders(pa, pb)
	assert_eq(a.checksum(), b.checksum())
