extends "res://tests/base_test.gd"
## US2: construir una casa (FR-004..FR-006, FR-009..FR-011, FR-014, SC-003..SC-005).


func _session(wood: int = 100) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.origin = Vector2i(2, 2)
	s.state.buildings[tc.id] = tc
	s.state.rebuild_occupancy()
	s.state.stocks["wood"] = wood
	return s


func _villager(s: GameSession, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), "villager", pos, s.data)
	s.state.units[u.id] = u
	return u


func _turns(s: GameSession, n: int) -> void:
	for i in n:
		s.end_turn()


func _build_order(site: Building) -> Order:
	var o := Order.new()
	o.type = Order.TYPE_BUILD
	o.target_building_id = site.id
	return o


func test_can_build_motivos() -> void:
	var s := _session(100)
	s.data.buildings["town_center"]["frontier"] = 60 # todo el mapa es suyo
	var u := _villager(s, Vector2i(9, 10))
	assert_eq(s.can_build(u.id, "house", Vector2i(10, 10)), {"ok": true, "reason": ""})
	assert_eq(s.can_build(u.id, "no_existe", Vector2i(10, 10))["reason"], "not_buildable")
	assert_eq(s.can_build(u.id, "house", Vector2i(39, 39))["reason"], "out_of_bounds")
	assert_eq(s.can_build(u.id, "house", Vector2i(-1, 5))["reason"], "out_of_bounds")
	assert_eq(s.can_build(u.id, "house", Vector2i(3, 3))["reason"], "blocked") # centro urbano
	var rn := ResourceNode.new()
	rn.id = s.state.new_id()
	rn.pos = Vector2i(21, 21)
	s.state.resources[rn.id] = rn
	s.state.rebuild_occupancy()
	assert_eq(s.can_build(u.id, "house", Vector2i(20, 20))["reason"], "blocked") # recurso
	s.state.map.set_terrain(Vector2i(30, 30), GameMap.TERRAIN_WATER)
	assert_eq(s.can_build(u.id, "house", Vector2i(29, 29))["reason"], "blocked") # agua
	_villager(s, Vector2i(15, 15))
	assert_eq(s.can_build(u.id, "house", Vector2i(14, 14))["reason"], "")
	s.state.stocks["wood"] = 49
	assert_eq(s.can_build(u.id, "house", Vector2i(10, 10))["reason"], "no_resources")
	s.state.stocks["wood"] = 100
	s.is_resolving = true
	assert_eq(s.can_build(u.id, "house", Vector2i(10, 10))["reason"], "resolving")


func test_unreachable() -> void:
	var s := _session(100)
	s.data.buildings["town_center"]["frontier"] = 60 # todo el mapa es suyo
	var u := _villager(s, Vector2i(0, 39))
	# Muro de agua que aísla la esquina (0..2, 37..39).
	for x in 4:
		s.state.map.set_terrain(Vector2i(x, 36), GameMap.TERRAIN_WATER)
	for y in [37, 38, 39]:
		s.state.map.set_terrain(Vector2i(3, y), GameMap.TERRAIN_WATER)
	assert_eq(s.can_build(u.id, "house", Vector2i(20, 20))["reason"], "unreachable")


func test_order_build_paga_y_ocupa() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(9, 10))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	assert_true(r["ok"], "ok")
	assert_eq(s.state.stocks["wood"], 50)
	var b: Building = s.state.buildings[int(r["building_id"])]
	assert_true(not b.complete, "es obra")
	assert_eq(b.effort, 6)
	assert_eq(b.progress, 0)
	assert_eq(b.origin, Vector2i(10, 10))
	for c in [Vector2i(10, 10), Vector2i(11, 10), Vector2i(10, 11), Vector2i(11, 11)]:
		assert_true(s.state.map.blocked.has(c), "ocupa %s" % str(c))
	assert_eq(u.order.type, Order.TYPE_BUILD)
	assert_eq(u.order.target_building_id, b.id)


func test_rechazo_no_cambia_estado() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(9, 10))
	var before: Dictionary = s.state.to_dict()
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(39, 39))
	assert_true(not r["ok"])
	assert_eq(r["reason"], "out_of_bounds")
	assert_eq(s.state.to_dict(), before)
	assert_eq(s.state.stocks["wood"], 100)


func test_obras_solapadas() -> void:
	var s := _session(200)
	var u := _villager(s, Vector2i(9, 10))
	assert_true(s.order_build([u.id], "house", Vector2i(10, 10))["ok"])
	assert_eq(s.state.stocks["wood"], 150)
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(11, 11))
	assert_eq(r["reason"], "blocked")
	assert_eq(s.state.stocks["wood"], 150)


func test_progreso_y_fin() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(9, 10))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	var b: Building = s.state.buildings[int(r["building_id"])]
	assert_eq(s.population()["max"], 10)
	_turns(s, 5)
	assert_eq(b.progress, 5, "aporta desde el primer turno")
	assert_true(not b.complete)
	assert_eq(s.population()["max"], 10, "obra no suma")
	_turns(s, 1)
	assert_true(b.complete, "completa tras 6 resoluciones")
	assert_eq(s.population()["max"], 15)
	assert_eq(u.order.status, Order.STATUS_COMPLETED)
	assert_eq(u.state, Unit.State.IDLE)


func test_evento_built() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(9, 10))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	var events: Array[Dictionary] = []
	s.turn_resolved.connect(func(e: Array[Dictionary]) -> void: events.append_array(e))
	_turns(s, 6)
	var built: Array = events.filter(func(e: Dictionary) -> bool: return e["type"] == "built")
	assert_eq(built.size(), 1)
	assert_eq(int(built[0]["building_id"]), int(r["building_id"]))
	assert_eq(built[0]["pos"], Vector2i(10, 10))


func test_camina_hasta_la_obra() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(25, 25))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	var b: Building = s.state.buildings[int(r["building_id"])]
	_turns(s, 1)
	assert_eq(b.progress, 0, "aún camina")
	for i in 60:
		if b.complete:
			break
		s.end_turn()
	assert_true(b.complete, "acaba tras llegar")


func test_tope_200_con_casas() -> void:
	var s := _session(100)
	add_finished_houses(s.state, 60)
	assert_eq(s.population()["max"], 200)


func test_obra_rodeada_espera() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(25, 25))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	var b: Building = s.state.buildings[int(r["building_id"])]
	# Rodea la obra con recursos: todas las casillas adyacentes quedan bloqueadas.
	for c in b.adjacent_cells():
		var rn := ResourceNode.new()
		rn.id = s.state.new_id()
		rn.pos = c
		s.state.resources[rn.id] = rn
	s.state.rebuild_occupancy()
	_turns(s, 3)
	assert_eq(b.progress, 0)
	assert_eq(s.state.stocks["wood"], 50)
	assert_true(not b.complete)
	assert_true(u.order.is_active(), "sigue esperando")


func test_cancelar_sin_progreso_reembolsa() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(25, 25))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	var id: int = int(r["building_id"])
	assert_true(s.cancel_construction(id))
	assert_eq(s.state.stocks["wood"], 100)
	assert_true(not s.state.buildings.has(id))
	assert_true(not s.state.map.blocked.has(Vector2i(10, 10)))
	assert_true(not s.state.map.blocked.has(Vector2i(11, 11)))
	assert_eq(u.order.status, Order.STATUS_CANCELLED)


func test_cancelar_con_progreso_no_reembolsa() -> void:
	var s := _session(100)
	var u := _villager(s, Vector2i(9, 10))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	_turns(s, 2)
	assert_true(s.cancel_construction(int(r["building_id"])))
	assert_eq(s.state.stocks["wood"], 50)
	assert_true(not s.state.map.blocked.has(Vector2i(10, 10)))


func test_cancelar_edificio_terminado_falla() -> void:
	var s := _session(100)
	var tc: Building = s.state.buildings.values()[0]
	assert_true(not s.cancel_construction(tc.id))
	assert_true(not s.cancel_construction(9999))
	var u := _villager(s, Vector2i(9, 10))
	var r: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	_turns(s, 6)
	assert_true(not s.cancel_construction(int(r["building_id"])))


func test_continuidad_si_cambia_la_orden() -> void:
	var s := _session(100)
	var a := _villager(s, Vector2i(9, 10))
	var b2 := _villager(s, Vector2i(9, 11))
	var r: Dictionary = s.order_build([a.id], "house", Vector2i(10, 10))
	var site: Building = s.state.buildings[int(r["building_id"])]
	_turns(s, 2)
	assert_eq(site.progress, 2)
	s.order_move([a.id], Vector2i(30, 30))
	_turns(s, 2)
	assert_eq(site.progress, 2, "sin constructor no avanza ni pierde progreso")
	b2.order = _build_order(site)
	_turns(s, 4)
	assert_true(site.complete)


func test_continuidad_si_muere_el_constructor() -> void:
	var s := _session(100)
	var c := _villager(s, Vector2i(9, 10))
	var d := _villager(s, Vector2i(9, 11))
	var r: Dictionary = s.order_build([c.id], "house", Vector2i(10, 10))
	var site: Building = s.state.buildings[int(r["building_id"])]
	_turns(s, 1)
	s.state.units.erase(c.id)
	_turns(s, 1)
	assert_eq(site.progress, 1)
	d.order = _build_order(site)
	_turns(s, 5)
	assert_true(site.complete)


func test_secuencia_cuadra_reservas() -> void:
	var s := _session(200)
	var u := _villager(s, Vector2i(9, 10))
	var r1: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	assert_eq(s.state.stocks["wood"], 150)
	assert_true(s.cancel_construction(int(r1["building_id"])))
	assert_eq(s.state.stocks["wood"], 200)
	var r2: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	_turns(s, 1)
	assert_true(s.cancel_construction(int(r2["building_id"])))
	assert_eq(s.state.stocks["wood"], 150)
	var r3: Dictionary = s.order_build([u.id], "house", Vector2i(10, 10))
	assert_true(r3["ok"])
	assert_eq(s.state.stocks["wood"], 100)


# --- US3: construir entre varios aldeanos (FR-008, FR-011, SC-003) ---

func _site(s: GameSession) -> Building:
	var starter := _villager(s, Vector2i(9, 10))
	var r: Dictionary = s.order_build([starter.id], "house", Vector2i(10, 10))
	return s.state.buildings[int(r["building_id"])]


func test_help_build_da_orden_build() -> void:
	var s := _session(100)
	var site := _site(s)
	var h := _villager(s, Vector2i(9, 11))
	var r: Dictionary = s.order_help_build([h.id], site.id)
	assert_true(r["ok"], "ok")
	assert_eq(h.order.type, Order.TYPE_BUILD)
	assert_eq(h.order.target_building_id, site.id)
	assert_eq(s.state.stocks["wood"], 50, "ayudar no cuesta")


func test_help_build_dos_aldeanos_3_turnos() -> void:
	var s := _session(100)
	var site := _site(s)
	var h := _villager(s, Vector2i(9, 11))
	s.order_help_build([h.id], site.id)
	_turns(s, 2)
	assert_eq(site.progress, 4, "doble de rápido")
	assert_true(not site.complete)
	_turns(s, 1)
	assert_true(site.complete, "⌈6/2⌉ = 3")


func test_help_build_tres_aldeanos_2_turnos() -> void:
	var s := _session(100)
	var site := _site(s)
	var h1 := _villager(s, Vector2i(9, 11))
	var h2 := _villager(s, Vector2i(11, 9))
	s.order_help_build([h1.id, h2.id], site.id)
	_turns(s, 1)
	assert_true(not site.complete)
	_turns(s, 1)
	assert_true(site.complete, "⌈6/3⌉ = 2")


func test_help_build_not_a_site() -> void:
	var s := _session(100)
	var h := _villager(s, Vector2i(9, 11))
	assert_eq(s.order_help_build([h.id], 9999)["reason"], "not_a_site")
	var tc_id: int = s.state.buildings.keys()[0]
	assert_eq(s.order_help_build([h.id], tc_id)["reason"], "not_a_site")
	var site := _site(s)
	_turns(s, 6)
	assert_true(site.complete)
	assert_eq(s.order_help_build([h.id], site.id)["reason"], "not_a_site")


func test_help_build_site_full() -> void:
	var s := _session(100)
	var site := _site(s) # 1 constructor
	var helpers: Array[int] = []
	for i in 5:
		helpers.append(_villager(s, Vector2i(9, 11 + i)).id)
	assert_true(s.order_help_build(helpers, site.id)["ok"], "llega a 6")
	var extra := _villager(s, Vector2i(9, 20))
	var r: Dictionary = s.order_help_build([extra.id], site.id)
	assert_eq(r["ok"], false)
	assert_eq(r["reason"], "site_full")
	assert_true(extra.order == null, "sin orden")


func test_help_build_solo_aportan_max_builders() -> void:
	var s := _session(100)
	var site := _site(s)
	var ids: Array[int] = []
	for i in 7:
		ids.append(_villager(s, Vector2i(9, 11 + i)).id)
	assert_true(s.order_help_build(ids, site.id)["ok"])
	_turns(s, 1)
	assert_eq(site.progress, 6, "máximo 6 constructores por turno (= effort)")


func test_help_build_reasignar_conserva_progreso() -> void:
	var s := _session(100)
	var site := _site(s)
	var h := _villager(s, Vector2i(9, 11))
	s.order_help_build([h.id], site.id)
	_turns(s, 1)
	assert_eq(site.progress, 2)
	s.order_move([h.id], Vector2i(30, 30))
	_turns(s, 1)
	assert_eq(site.progress, 3, "avanza solo con el que queda")
	_turns(s, 3)
	assert_true(site.complete)


# --- 004 US1: campamentos de recursos (FR-001, FR-003, FR-004) ---

const CAMPS: Array[String] = ["lumber_camp", "mill", "mining_camp"]


func test_camp_can_build_y_rechazos() -> void:
	for kind in CAMPS:
		var s := _session(100)
		s.data.buildings["town_center"]["frontier"] = 60 # todo el mapa es suyo
		var u := _villager(s, Vector2i(9, 10))
		assert_eq(s.can_build(u.id, kind, Vector2i(10, 10)), {"ok": true, "reason": ""}, kind)
		assert_eq(s.can_build(u.id, kind, Vector2i(3, 3))["reason"], "blocked", kind)
		assert_eq(s.can_build(u.id, kind, Vector2i(39, 39))["reason"], "out_of_bounds", kind)
		var rn := ResourceNode.new()
		rn.id = s.state.new_id()
		rn.pos = Vector2i(21, 21)
		s.state.resources[rn.id] = rn
		s.state.rebuild_occupancy()
		assert_eq(s.can_build(u.id, kind, Vector2i(20, 20))["reason"], "blocked", kind)
		s.state.stocks["wood"] = 99
		var r: Dictionary = s.order_build([u.id], kind, Vector2i(10, 10))
		assert_eq(r["reason"], "no_resources", kind)
		assert_eq(s.state.stocks["wood"], 99, "rechazo sin gasto: %s" % kind)


func test_camp_gasto_exacto_y_obra() -> void:
	for kind in CAMPS:
		var s := _session(250)
		var u := _villager(s, Vector2i(9, 10))
		var r: Dictionary = s.order_build([u.id], kind, Vector2i(10, 10))
		assert_true(r["ok"], kind)
		assert_eq(s.state.stocks["wood"], 150, "gasta exactamente 100: %s" % kind)
		var b: Building = s.state.buildings[int(r["building_id"])]
		assert_eq(b.kind, kind)
		assert_true(not b.complete)
		assert_eq(b.effort, 4)


func test_camp_progreso_y_evento_built() -> void:
	for kind in CAMPS:
		for n in [1, 2, 4]:
			var s := _session(100)
			var ids: Array[int] = []
			for i in n:
				ids.append(_villager(s, Vector2i(9, 10 + i)).id)
			var r: Dictionary = s.order_build(ids, kind, Vector2i(10, 10))
			var b: Building = s.state.buildings[int(r["building_id"])]
			var events: Array[Dictionary] = []
			s.turn_resolved.connect(func(e: Array[Dictionary]) -> void: events.append_array(e))
			_turns(s, 1)
			assert_eq(b.progress, n, "%s: %d aldeanos aportan %d" % [kind, n, n])
			_turns(s, ceili(4.0 / n) - 1)
			assert_true(b.complete, "%s terminado con %d aldeanos" % [kind, n])
			var built: Array = events.filter(func(e: Dictionary) -> bool: return e["type"] == "built")
			assert_eq(built.size(), 1, kind)
			assert_eq(int(built[0]["building_id"]), b.id)
			assert_eq(built[0]["kind"], kind)
			assert_eq(s.population()["max"], 10, "un campamento no suma población")


func test_camp_cancelar_reembolsa() -> void:
	for kind in CAMPS:
		var s := _session(100)
		var u := _villager(s, Vector2i(25, 25))
		var r: Dictionary = s.order_build([u.id], kind, Vector2i(10, 10))
		assert_eq(s.state.stocks["wood"], 0)
		assert_true(s.cancel_construction(int(r["building_id"])), kind)
		assert_eq(s.state.stocks["wood"], 100, "reembolso exacto: %s" % kind)
		for c in [Vector2i(10, 10), Vector2i(11, 10), Vector2i(10, 11), Vector2i(11, 11), Vector2i(12, 12)]:
			assert_true(not s.state.map.blocked.has(c), "casilla libre %s" % str(c))
		assert_eq(u.order.status, Order.STATUS_CANCELLED)


## El molino ocupa 3×3 casillas, como el cuartel o la granja; los campamentos siguen en 2×2.
func test_molino_ocupa_3x3() -> void:
	for kind in CAMPS:
		var s := _session(100)
		var u := _villager(s, Vector2i(9, 10))
		assert_true(s.order_build([u.id], kind, Vector2i(10, 10))["ok"], kind)
		var lado: int = 3 if kind == "mill" else 2
		for y in range(9, 14):
			for x in range(9, 14):
				var dentro: bool = x >= 10 and x < 10 + lado and y >= 10 and y < 10 + lado
				assert_eq(s.state.map.blocked.has(Vector2i(x, y)), dentro, "%s: casilla %d,%d" % [kind, x, y])
	var t := _session(100)
	var v := _villager(t, Vector2i(9, 10))
	assert_eq(t.can_build(v.id, "mill", Vector2i(38, 20))["reason"], "out_of_bounds", "no cabe en el borde")


func test_camp_solape_mismo_turno() -> void:
	var s := _session(300)
	var u := _villager(s, Vector2i(9, 10))
	assert_true(s.order_build([u.id], "lumber_camp", Vector2i(10, 10))["ok"])
	var r: Dictionary = s.order_build([u.id], "mill", Vector2i(11, 11))
	assert_eq(r["reason"], "blocked")
	assert_eq(s.state.stocks["wood"], 200, "el segundo no gasta")


func test_camp_max_builders() -> void:
	var s := _session(100)
	var starter := _villager(s, Vector2i(9, 10))
	var r: Dictionary = s.order_build([starter.id], "mining_camp", Vector2i(10, 10))
	var site: Building = s.state.buildings[int(r["building_id"])]
	var helpers: Array[int] = []
	for i in 3:
		helpers.append(_villager(s, Vector2i(9, 11 + i)).id)
	assert_true(s.order_help_build(helpers, site.id)["ok"], "llega a 4")
	var extra := _villager(s, Vector2i(9, 20))
	assert_eq(s.order_help_build([extra.id], site.id)["reason"], "site_full")


func test_construir_sobre_unidades_las_aparta() -> void:
	var s := _session(100)
	var builder := _villager(s, Vector2i(9, 10))
	var a := _villager(s, Vector2i(10, 10))
	var o := Order.new()
	o.type = Order.TYPE_MOVE
	o.target_pos = Vector2i(20, 10)
	a.order = o
	a.path = Pathfinder.find_path(s.state.map, a.pos, o.target_pos)
	var r: Dictionary = s.order_build([builder.id] as Array[int], "house", Vector2i(10, 10))
	assert_true(r["ok"], "se crea la obra")
	var b: Building = s.state.buildings[r["building_id"]]
	assert_true(not (b.occupies(a.pos)), "la unidad sale de la huella")
	assert_true(maxi(absi(a.pos.x - 10), absi(a.pos.y - 10)) <= 2, "queda adyacente")
	assert_eq(a.order, o, "conserva su orden")
	assert_eq(a.path.back(), Vector2i(20, 10), "ruta recalculada hasta el destino")
	assert_eq(a.path.front() == a.pos, false)


func test_construir_sobre_grupo_respeta_capacidad() -> void:
	var s := _session(100)
	var builder := _villager(s, Vector2i(9, 10))
	var ids: Array[int] = []
	for i in 8:
		ids.append(_villager(s, Vector2i(10, 10) + Vector2i(i % 2, i / 4)).id)
	var r: Dictionary = s.order_build([builder.id] as Array[int], "house", Vector2i(10, 10))
	assert_true(r["ok"])
	var counts: Dictionary = {}
	for u: Unit in s.state.units.values():
		counts[u.pos] = int(counts.get(u.pos, 0)) + 1
		assert_true(not (s.state.buildings[r["building_id"]].occupies(u.pos)), "nadie en la huella")
	for c in counts:
		assert_true(int(counts[c]) <= s.data.tile_capacity(), "máx por casilla")


func test_construir_sin_sitio_para_apartar_rechaza() -> void:
	var s := _session(100)
	s.data.buildings["town_center"]["frontier"] = 60 # todo el mapa es suyo
	var builder := _villager(s, Vector2i(5, 5))
	# Huella 2x2 rodeada de agua: las unidades no tienen a dónde ir.
	for y in range(29, 33):
		for x in range(29, 33):
			s.state.map.set_terrain(Vector2i(x, y), GameMap.TERRAIN_WATER)
	for p in [Vector2i(30, 30), Vector2i(31, 30), Vector2i(30, 31), Vector2i(31, 31)]:
		s.state.map.set_terrain(p, GameMap.TERRAIN_GRASS)
	for i in 5:
		_villager(s, Vector2i(30, 30))
	var wood: int = int(s.state.stocks["wood"])
	var r: Dictionary = s.order_build([builder.id] as Array[int], "house", Vector2i(30, 30))
	assert_true(not r["ok"])
	assert_eq(r["reason"], "no_room_to_displace")
	assert_eq(int(s.state.stocks["wood"]), wood, "no se cobra")
