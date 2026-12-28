extends "res://tests/base_test.gd"
## Tests de 005 (granjas). Centro urbano en (2,2) (3×3); molino (3×3) terminado en (7,2).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.ages[Unit.OWNER_PLAYER] = 2
	s.state.map = GameMap.create(40, 40)
	s.state.stocks["wood"] = 500
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.kind = "town_center"
	tc.size = Vector2i(3, 3)
	tc.origin = Vector2i(2, 2)
	s.state.buildings[tc.id] = tc
	s.state.rebuild_occupancy()
	return s


func _mill(s: GameSession, origin: Vector2i = Vector2i(7, 2), complete: bool = true) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "mill"
	b.size = s.data.building_size("mill")
	b.origin = origin
	b.complete = complete
	if not complete:
		b.effort = 4
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func test_setup_session() -> void:
	var s := _session()
	var m := _mill(s)
	assert_eq(s.state.buildings.size(), 2)
	assert_true(m.complete, "molino terminado")
	assert_eq(Order.TYPE_FARM, "farm")


func test_farm_order_roundtrip() -> void:
	var o := Order.new()
	o.type = Order.TYPE_FARM
	o.target_building_id = 7
	var r := Order.from_dict(o.to_dict())
	assert_eq(r.type, Order.TYPE_FARM)
	assert_eq(r.target_building_id, 7)


# --- US1: construir una granja (transitable, en cualquier sitio) ---

func _villager(s: GameSession, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), "villager", pos, s.data)
	s.state.units[u.id] = u
	return u


func test_coste_exacto_al_ordenar() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(13, 3))
	var r: Dictionary = s.order_build([u.id], "farm", Vector2i(10, 2))
	assert_true(r["ok"], "granja ordenada")
	assert_eq(int(s.state.stocks["wood"]), 440, "60 de madera")
	var b: Building = s.state.buildings[int(r["building_id"])]
	assert_eq(b.kind, "farm")
	assert_eq(b.size, Vector2i(3, 3))
	assert_true(not b.complete)


func test_sin_madera_rechazado() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(13, 3))
	s.state.stocks["wood"] = 59
	var r: Dictionary = s.order_build([u.id], "farm", Vector2i(10, 2))
	assert_true(not r["ok"])
	assert_eq(r["reason"], "no_resources")
	assert_eq(int(s.state.stocks["wood"]), 59, "sin gasto")
	assert_eq(s.can_build(u.id, "farm", Vector2i(10, 2))["reason"], "no_resources")


func test_se_puede_colocar_lejos_de_molino_y_centro() -> void:
	var s := _session()
	s.data.buildings["town_center"]["frontier"] = 60 # todo el mapa es suyo
	_mill(s)
	var u := _villager(s, Vector2i(20, 20))
	var r: Dictionary = s.order_build([u.id], "farm", Vector2i(20, 22))
	assert_true(r["ok"], "granja en cualquier sitio")
	assert_eq(int(s.state.stocks["wood"]), 440)
	var b: Building = s.state.buildings[int(r["building_id"])]
	assert_true(b.walkable, "transitable")
	assert_true(s.state.map.is_walkable(Vector2i(21, 23)), "se puede pisar la huella")


func test_no_se_solapa_con_otra_granja() -> void:
	var s := _session()
	_farm(s, Vector2i(20, 20))
	var u := _villager(s, Vector2i(30, 30))
	assert_eq(s.can_build(u.id, "farm", Vector2i(21, 21))["reason"], "blocked")


func test_aldeano_cultiva_sobre_la_granja() -> void:
	var s := _session()
	_mill(s)
	var f := _farm(s)
	var u := _villager(s, Vector2i(14, 3))
	assert_true(s.order_farm([u.id], f.id)["ok"])
	_turns(s, 1)
	assert_true(f.occupies(u.pos), "trabaja en sus casillas")
	assert_eq(u.carry_amount, 5)


func test_se_puede_cruzar_la_granja() -> void:
	var s := _session()
	var f := _farm(s, Vector2i(10, 10))
	var path := Pathfinder.find_path(s.state.map, Vector2i(11, 9), Vector2i(11, 13))
	assert_true(not path.is_empty(), "ruta")
	var on_farm: bool = false
	for p in path:
		on_farm = on_farm or f.occupies(p)
	assert_true(on_farm, "pasa por encima")
	var r := Building.from_dict(f.to_dict())
	assert_true(r.walkable, "walkable sobrevive a guardar/restaurar")


func test_rechazos_de_huella() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(20, 20))
	# Casilla ocupada por un edificio.
	assert_eq(s.can_build(u.id, "farm", Vector2i(4, 3))["reason"], "blocked")
	# Recurso en la huella.
	var rn := ResourceNode.new()
	rn.id = s.state.new_id()
	rn.pos = Vector2i(11, 3)
	s.state.resources[rn.id] = rn
	s.state.rebuild_occupancy()
	assert_eq(s.can_build(u.id, "farm", Vector2i(10, 2))["reason"], "blocked")
	# Terreno no transitable.
	s.state.map.set_terrain(Vector2i(6, 2), GameMap.TERRAIN_WATER)
	assert_eq(s.can_build(u.id, "farm", Vector2i(5, 2))["reason"], "blocked")
	# Fuera del mapa (molino en el borde).
	_mill(s, Vector2i(35, 2))
	assert_eq(s.can_build(u.id, "farm", Vector2i(38, 2))["reason"], "out_of_bounds")


func test_construccion_termina_y_evento_built() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(13, 3))
	var r: Dictionary = s.order_build([u.id], "farm", Vector2i(10, 2))
	var b: Building = s.state.buildings[int(r["building_id"])]
	var events: Array[Dictionary] = []
	s.turn_resolved.connect(func(e: Array[Dictionary]) -> void: events.append_array(e))
	var turns: int = 0
	while not b.complete and turns < 20:
		s.end_turn()
		turns += 1
	assert_true(b.complete, "granja terminada")
	assert_true(turns < 10, "SC-001: lista en menos de 10 turnos (%d)" % turns)
	var built: Array = events.filter(func(e: Dictionary) -> bool: return e["type"] == "built")
	assert_eq(built.size(), 1)
	assert_eq(int(built[0]["building_id"]), b.id)
	assert_eq(u.order.type, Order.TYPE_FARM, "el constructor pasa a cultivar (#201)")
	assert_eq(u.order.target_building_id, b.id)


func test_cancelar_reembolsa_y_libera() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(13, 3))
	var r: Dictionary = s.order_build([u.id], "farm", Vector2i(10, 2))
	assert_eq(int(s.state.stocks["wood"]), 440)
	assert_eq(s.can_build(u.id, "farm", Vector2i(10, 2))["reason"], "blocked", "huella ocupada desde la orden")
	assert_true(s.cancel_construction(int(r["building_id"])))
	assert_eq(int(s.state.stocks["wood"]), 500, "SC-005: reembolso íntegro")
	assert_true(s.can_build(u.id, "farm", Vector2i(10, 2))["ok"], "casillas libres")


func test_varias_granjas_junto_al_mismo_molino() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(20, 20))
	assert_true(s.order_build([u.id], "farm", Vector2i(10, 2))["ok"], "primera")
	assert_true(s.order_build([u.id], "farm", Vector2i(7, 5))["ok"], "segunda")
	assert_eq(int(s.state.stocks["wood"]), 380)


func test_solape_en_el_mismo_turno() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(20, 20))
	var v := _villager(s, Vector2i(21, 20))
	assert_true(s.order_build([u.id], "farm", Vector2i(10, 2))["ok"])
	var r: Dictionary = s.order_build([v.id], "farm", Vector2i(11, 3))
	assert_true(not r["ok"], "solapada")
	assert_eq(r["reason"], "blocked")
	assert_eq(int(s.state.stocks["wood"]), 440, "solo se paga una")


func test_ayuda_y_cancelacion_aceptan_granja() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(13, 3))
	var v := _villager(s, Vector2i(13, 4))
	var r: Dictionary = s.order_build([u.id], "farm", Vector2i(10, 2))
	var id: int = int(r["building_id"])
	# max_builders = effort = 3: varios aldeanos pueden construir la granja a la vez.
	assert_true(s.order_help_build([v.id], id)["ok"])
	# Quien ya construye puede reasignarse a su propia obra.
	assert_true(s.order_help_build([u.id], id)["ok"])
	assert_true(s.cancel_construction(id))


# --- US2: un aldeano cultiva la granja sin agotarla ---

func _farm(s: GameSession, origin: Vector2i = Vector2i(10, 2), complete: bool = true) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "farm"
	b.size = Vector2i(3, 3)
	b.walkable = true
	b.origin = origin
	b.complete = complete
	if not complete:
		b.effort = 3
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _turns(s: GameSession, n: int) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for _i in n:
		all.append_array(TurnResolver.resolve(s.state, s.data))
	return all


func test_camina_y_produce() -> void:
	var s := _session()
	_mill(s)
	var f := _farm(s)
	var u := _villager(s, Vector2i(14, 3))
	var r: Dictionary = s.order_farm([u.id], f.id)
	assert_true(r["ok"], "orden aceptada")
	assert_eq(r["assigned_id"], u.id)
	var ev := _turns(s, 1)
	assert_true(f.occupies(u.pos), "llega a la granja")
	var food: int = 0
	for e in ev:
		if e["type"] == "gathered":
			food += int(e["amount"])
			assert_eq(e["resource_type"], "food")
			assert_eq(int(e["resource_id"]), -1)
	assert_eq(food, 5, "produce food_rate en el turno")
	assert_eq(u.carry_amount, 5)


func test_acumula_y_deposita_con_carga_llena() -> void:
	var s := _session()
	_mill(s)
	var f := _farm(s)
	var u := _villager(s, Vector2i(13, 3))
	s.order_farm([u.id], f.id)
	var before: int = int(s.state.stocks["food"])
	_turns(s, 1)
	assert_eq(u.carry_amount, 5, "acumula food_rate por turno")
	assert_eq(int(s.state.stocks["food"]), before)
	_turns(s, 2)
	assert_true(int(s.state.stocks["food"]) > before, "depositó en el molino")
	assert_true(u.order.is_active(), "la orden sigue activa")


func test_cien_turnos_sin_agotarse() -> void:
	var s := _session()
	_mill(s)
	var f := _farm(s)
	var u := _villager(s, Vector2i(13, 3))
	s.order_farm([u.id], f.id)
	var before: int = int(s.state.stocks["food"])
	var produced: int = 0
	var prev: int = before
	for _i in 120:
		for e in TurnResolver.resolve(s.state, s.data):
			if e["type"] == "gathered":
				produced += int(e["amount"])
		assert_true(int(s.state.stocks["food"]) >= prev, "las reservas no bajan")
		prev = int(s.state.stocks["food"])
	assert_true(u.order.is_active(), "granja sigue activa")
	assert_true(s.state.buildings.has(f.id))
	assert_eq(int(s.state.stocks["food"]) - before + u.carry_amount, produced, "depositado = producido")
	assert_true(produced >= 2 * 60, "tasa sostenida")


func test_sin_ocupante_no_produce() -> void:
	var s := _session()
	_mill(s)
	_farm(s)
	var before: int = int(s.state.stocks["food"])
	_turns(s, 10)
	assert_eq(int(s.state.stocks["food"]), before)


func test_granja_en_obra_not_a_farm() -> void:
	var s := _session()
	_mill(s)
	var f := _farm(s, Vector2i(10, 2), false)
	var u := _villager(s, Vector2i(14, 3))
	assert_eq(s.order_farm([u.id], f.id)["reason"], "not_a_farm")
	assert_eq(s.order_farm([u.id], 9999)["reason"], "not_a_farm")
	assert_true(u.order == null, "sin cambios")


func test_ruta_bloqueada_unreachable() -> void:
	var s := _session()
	_mill(s)
	var f := _farm(s)
	var u := _villager(s, Vector2i(30, 30))
	for d in Pathfinder.NEIGHBORS:
		s.state.map.blocked[u.pos + d] = true
	assert_eq(s.order_farm([u.id], f.id)["reason"], "unreachable")
	assert_true(u.order == null)


func test_sin_deposito_conserva_carga_y_orden() -> void:
	var s := _session()
	var m := _mill(s)
	var f := _farm(s)
	var u := _villager(s, Vector2i(13, 3))
	s.order_farm([u.id], f.id)
	var tc: Building = null
	for b: Building in s.state.buildings.values():
		if b.kind == "town_center":
			tc = b
	# Obras sin terminar (esfuerzo alto para que el resolutor no las complete).
	m.complete = false
	m.effort = 99
	tc.complete = false
	tc.effort = 99
	_turns(s, 8)
	assert_eq(u.carry_amount, 10, "conserva la carga")
	assert_true(u.order.is_active(), "conserva la orden")
	m.complete = true
	var before: int = int(s.state.stocks["food"])
	_turns(s, 3)
	assert_true(int(s.state.stocks["food"]) > before, "reintenta y deposita")


func test_carga_de_otro_recurso_se_deposita_antes() -> void:
	var s := _session()
	_mill(s)
	var f := _farm(s)
	var u := _villager(s, Vector2i(13, 3))
	u.carry_type = "wood"
	u.carry_amount = 4
	s.order_farm([u.id], f.id)
	var wood: int = int(s.state.stocks["wood"])
	_turns(s, 8)
	assert_eq(int(s.state.stocks["wood"]), wood + 4, "madera depositada")
	assert_true(u.carry_type in ["food", ""], "después solo cultiva comida")
	_turns(s, 10)
	assert_true(int(s.state.stocks["food"]) > 0, "ya cultiva y deposita comida")


func test_sin_granjas_las_bayas_siguen_igual() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(9, 5))
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "food"
	r.pos = Vector2i(9, 6)
	r.remaining = 100
	s.state.resources[r.id] = r
	s.state.map.blocked[r.pos] = true
	s.order_gather([u.id], r.id)
	_turns(s, 4)
	assert_true(r.remaining < 100, "recolecta bayas")
	assert_true(int(s.state.stocks["food"]) > 0, "deposita bayas")


func test_al_agotarse_la_comida_reasigna_a_una_granja_libre() -> void:
	var s := _session()
	var f := _farm(s, Vector2i(12, 2))
	var u := _villager(s, Vector2i(7, 3))
	var berries := ResourceNode.new()
	berries.id = s.state.new_id()
	berries.type = "food"
	berries.pos = Vector2i(8, 3)
	berries.remaining = 3
	s.state.resources[berries.id] = berries
	s.state.rebuild_occupancy()
	assert_true(s.order_gather([u.id], berries.id)["ok"])

	var events := _turns(s, 5)

	assert_eq(u.order.type, Order.TYPE_FARM)
	assert_eq(u.order.target_building_id, f.id)
	assert_true(u.order.is_active())
	assert_eq(events.filter(func(e: Dictionary) -> bool: return e["type"] == "depleted").size(), 1)
	assert_true(events.any(func(e: Dictionary) -> bool:
		return e["type"] == "deposited" and e["resource_type"] == "food" and int(e["amount"]) == 3))
	assert_true(events.any(func(e: Dictionary) -> bool:
		return e["type"] == "gathered" and int(e["resource_id"]) == -1))


func test_al_agotarse_la_comida_se_inactiva_si_no_hay_granjas_libres() -> void:
	var s := _session()
	var f := _farm(s, Vector2i(12, 2))
	var farmer := _villager(s, Vector2i(10, 2))
	var farm_order := Order.new()
	farm_order.type = Order.TYPE_FARM
	farm_order.target_building_id = f.id
	farm_order.target_pos = f.origin
	farmer.order = farm_order
	var u := _villager(s, Vector2i(7, 3))
	var berries := ResourceNode.new()
	berries.id = s.state.new_id()
	berries.type = "food"
	berries.pos = Vector2i(8, 3)
	berries.remaining = 3
	s.state.resources[berries.id] = berries
	s.state.rebuild_occupancy()
	assert_true(s.order_gather([u.id], berries.id)["ok"])

	_turns(s, 6)

	assert_eq(u.order.status, Order.STATUS_COMPLETED)
	assert_eq(u.state, Unit.State.IDLE)
	assert_eq(farmer.order.type, Order.TYPE_FARM)


func test_al_agotarse_la_comida_ignora_granjas_inaccesibles() -> void:
	var s := _session()
	_farm(s, Vector2i(12, 2))
	var u := _villager(s, Vector2i(7, 3))
	var berries := ResourceNode.new()
	berries.id = s.state.new_id()
	berries.type = "food"
	berries.pos = Vector2i(8, 3)
	berries.remaining = 3
	s.state.resources[berries.id] = berries
	for y in s.state.map.height:
		s.state.map.set_terrain(Vector2i(9, y), GameMap.TERRAIN_WATER)
	s.state.rebuild_occupancy()
	assert_true(s.order_gather([u.id], berries.id)["ok"])

	_turns(s, 6)

	assert_eq(u.order.status, Order.STATUS_COMPLETED)
	assert_eq(u.state, Unit.State.IDLE)


func test_granja_automatica_desempata_por_id() -> void:
	var s := _session()
	var first := _farm(s, Vector2i(10, 2))
	_farm(s, Vector2i(10, 8))
	var u := _villager(s, Vector2i(8, 5))

	assert_eq(TurnResolver._nearest_free_farm(s.state, s.data, u).id, first.id)


func test_una_granja_solo_admite_un_cultivador() -> void:
	var s := _session()
	_mill(s)
	var f := _farm(s)
	var a := _villager(s, Vector2i(14, 3))
	var b := _villager(s, Vector2i(14, 5))
	assert_true(s.order_farm([a.id], f.id)["ok"])
	assert_eq(s.order_farm([b.id], f.id)["reason"], "farm_taken")
	assert_true(b.order == null, "el segundo no recibe orden")
	# Con orden ya duplicada (p. ej. partida antigua) el resolver solo deja cultivar al menor id.
	var o := Order.new()
	o.type = Order.TYPE_FARM
	o.target_building_id = f.id
	o.target_pos = f.origin
	b.order = o
	_turns(s, 2)
	assert_true(b.order == null or not b.order.is_active(), "el segundo se cancela")
	assert_true(a.order != null and a.order.is_active())


# --- US3: solo un aldeano por granja ---

func test_us3_dos_ordenes_en_el_mismo_turno_gana_la_primera() -> void:
	var s := _session()
	_mill(s)
	var f := _farm(s)
	var a := _villager(s, Vector2i(14, 3))
	var b := _villager(s, Vector2i(14, 5))
	assert_true(s.order_farm([b.id], f.id)["ok"], "gana la primera emitida")
	var r: Dictionary = s.order_farm([a.id], f.id)
	assert_eq(r["reason"], "farm_taken")
	assert_eq(r["assigned_id"], -1)
	_turns(s, 3)
	assert_true(b.order != null and b.order.type == Order.TYPE_FARM)
	assert_true(a.order == null, "a sigue sin orden")


func test_us3_al_cambiar_de_orden_la_granja_queda_libre() -> void:
	var s := _session()
	_mill(s)
	var f := _farm(s)
	var a := _villager(s, Vector2i(14, 3))
	var b := _villager(s, Vector2i(14, 5))
	assert_true(s.order_farm([a.id], f.id)["ok"])
	s.order_move([a.id], Vector2i(16, 8))
	assert_true(s.order_farm([b.id], f.id)["ok"], "b puede ocuparla")


func test_us3_reasignar_el_mismo_aldeano_no_cuenta() -> void:
	var s := _session()
	_mill(s)
	var f := _farm(s)
	var a := _villager(s, Vector2i(14, 3))
	assert_true(s.order_farm([a.id], f.id)["ok"])
	assert_true(s.order_farm([a.id], f.id)["ok"], "el mismo aldeano puede repetir")


func test_us3_varios_seleccionados_asigna_el_menor_id() -> void:
	var s := _session()
	_mill(s)
	var f := _farm(s)
	var a := _villager(s, Vector2i(14, 3))
	var b := _villager(s, Vector2i(14, 5))
	var r: Dictionary = s.order_farm([b.id, a.id], f.id)
	assert_true(r["ok"])
	assert_eq(r["assigned_id"], mini(a.id, b.id))
	var other: Unit = b if a.id < b.id else a
	assert_true(other.order == null, "el otro no recibe orden")


func test_us3_un_aldeano_cultiva_una_sola_granja() -> void:
	var s := _session()
	_mill(s)
	var f1 := _farm(s)
	var f2 := _farm(s, Vector2i(10, 8))
	var a := _villager(s, Vector2i(14, 3))
	assert_true(s.order_farm([a.id], f1.id)["ok"])
	assert_true(s.order_farm([a.id], f2.id)["ok"])
	assert_eq(a.order.target_building_id, f2.id)
	var b := _villager(s, Vector2i(14, 5))
	assert_true(s.order_farm([b.id], f1.id)["ok"], "f1 quedó libre")
