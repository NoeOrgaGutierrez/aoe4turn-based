extends "res://tests/base_test.gd"
## #227: murallas y puertas. Datos, bloqueo del paso (la puerta solo deja pasar a su dueño), rutas recalculadas al
## construir o destruir tramos, el soldado sin camino que ataca el muro, la línea de muralla con un arrastre (también en
## red), uniones para dibujar y partidas guardadas.


func _session() -> GameSession:
	var s := GameSession.new()
	listen(s)
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	s.state.ages = {"player": 3, "rival": 3}
	s.state.stocks = {"food": 0, "wood": 0, "gold": 0, "stone": 200}
	return s


func _unit(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


## Tramo terminado (sin cobrar). Hay que llamar a `state.rebuild_occupancy()` tras colocar varios.
func _piece(s: GameSession, at: Vector2i, kind: String = "wall", owner: String = "player") -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.owner = owner
	b.origin = at
	b.size = s.data.building_size(kind)
	b.barrier = s.data.barrier(kind)
	b.init_hp(s.data)
	b.complete = true
	s.state.buildings[b.id] = b
	return b


## Columna de muralla en x entre y0 e y1 (incluidos).
func _column(s: GameSession, x: int, y0: int, y1: int, owner: String = "player") -> Array[Building]:
	var out: Array[Building] = []
	for y in range(y0, y1 + 1):
		out.append(_piece(s, Vector2i(x, y), "wall", owner))
	s.state.rebuild_occupancy()
	return out


func _tick(s: GameSession) -> Array[Dictionary]:
	return tick(s)


func _of_type(events: Array[Dictionary], type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		if e["type"] == type:
			out.append(e)
	return out


func _path(s: GameSession, from: Vector2i, to: Vector2i, who: String) -> Array[Vector2i]:
	return Pathfinder.find_path(s.state.map, from, to, {}, who)


func test_datos_de_muralla_y_puerta() -> void:
	var d := GameData.new()
	assert_true(d.load_all(), str(d.errors))
	assert_eq(d.building_size("wall"), Vector2i(1, 1))
	assert_eq(d.max_hp("wall"), 400)
	assert_eq(d.armor("wall"), 8)
	assert_eq(d.building_cost("wall"), {"stone": 5})
	assert_eq(d.build_effort("wall"), 1)
	assert_eq(d.barrier("wall"), "wall")
	assert_eq(d.building_size("gate"), Vector2i(1, 1))
	assert_eq(d.building_cost("gate"), {"stone": 30})
	assert_eq(d.build_effort("gate"), 2)
	assert_eq(d.barrier("gate"), "gate")
	assert_true(d.is_barrier("wall") and d.is_barrier("gate"))
	assert_true(not d.is_barrier("tower") and not d.is_barrier("house"))
	assert_true(d.is_buildable("wall") and d.is_buildable("gate"))
	assert_true(not d.is_defensive("wall"), "la muralla no dispara")


func test_la_muralla_bloquea_a_todos() -> void:
	var s := _session()
	_column(s, 20, 0, 47)
	for who in ["player", "rival", "neutral"]:
		assert_true(_path(s, Vector2i(10, 20), Vector2i(30, 20), who).is_empty(), "%s no pasa" % who)
	assert_true(not s.state.map.is_walkable_for(Vector2i(20, 20), "player"))
	assert_true(not _path(s, Vector2i(10, 20), Vector2i(10, 30), "rival").is_empty(), "su lado sí es transitable")


func test_la_puerta_solo_deja_pasar_a_su_dueno() -> void:
	var s := _session()
	_column(s, 20, 0, 47)
	_piece(s, Vector2i(20, 10), "gate", "player")
	s.state.rebuild_occupancy()
	var gate := Vector2i(20, 10)
	assert_true(s.state.map.gates.has(gate))
	var mine: Array[Vector2i] = _path(s, Vector2i(10, 20), Vector2i(30, 20), "player")
	assert_true(not mine.is_empty() and mine.has(gate), "el dueño cruza por la puerta")
	assert_true(_path(s, Vector2i(10, 20), Vector2i(30, 20), "rival").is_empty(), "el enemigo no")
	assert_true(_path(s, Vector2i(10, 20), Vector2i(30, 20), "neutral").is_empty(), "el neutral tampoco")
	assert_true(s.state.map.is_walkable_for(gate, "player"))
	assert_true(not s.state.map.is_walkable_for(gate, "rival"))
	assert_eq(s.state.map.walkable_grid()[gate.y * 48 + gate.x], 0, "la rejilla general no cambia")
	assert_eq(s.state.map.walkable_grid_for("player")[gate.y * 48 + gate.x], 1)
	assert_eq(s.state.map.walkable_grid_for("rival")[gate.y * 48 + gate.x], 0)


func test_la_puerta_del_rival_no_abre_al_jugador() -> void:
	var s := _session()
	_column(s, 20, 0, 47, "rival")
	_piece(s, Vector2i(20, 10), "gate", "rival")
	s.state.rebuild_occupancy()
	assert_true(_path(s, Vector2i(10, 20), Vector2i(30, 20), "player").is_empty())
	assert_true(not _path(s, Vector2i(10, 20), Vector2i(30, 20), "rival").is_empty())


func test_las_unidades_cruzan_la_puerta_propia_y_las_enemigas_no() -> void:
	var s := _session()
	_column(s, 20, 0, 47)
	_piece(s, Vector2i(20, 24), "gate", "player")
	s.state.rebuild_occupancy()
	var mine := _unit(s, "villager", Vector2i(16, 24), "player")
	var foe := _unit(s, "villager", Vector2i(16, 26), "rival")
	s.order_move([mine.id] as Array[int], Vector2i(26, 24), "player")
	s.order_move([foe.id] as Array[int], Vector2i(26, 26), "rival")
	for i in 6:
		_tick(s)
	assert_eq(mine.pos, Vector2i(26, 24), "el dueño llegó al otro lado")
	assert_true(foe.pos.x < 20, "el enemigo se queda de su lado")


func test_la_puerta_en_obra_no_abre_hasta_terminar() -> void:
	var s := _session()
	reveal_all(s.state)
	_column(s, 20, 0, 47)
	var gate: Building = null
	s.state.buildings.erase(s.state.buildings.keys()[24])
	s.state.rebuild_occupancy()
	var v := _unit(s, "villager", Vector2i(18, 24), "player")
	var r: Dictionary = s.order_build([v.id] as Array[int], "gate", Vector2i(20, 24))
	assert_true(r["ok"], str(r))
	gate = s.state.buildings[r["building_id"]]
	assert_true(not s.state.map.gates.has(Vector2i(20, 24)), "una obra no es una puerta")
	assert_true(_path(s, Vector2i(10, 24), Vector2i(30, 24), "player").is_empty())
	for i in 10:
		_tick(s)
		if gate.complete:
			break
	assert_true(gate.complete)
	assert_eq(s.state.map.gates.get(Vector2i(20, 24)), "player", "al terminar se abre a su dueño")
	assert_true(not _path(s, Vector2i(10, 24), Vector2i(30, 24), "player").is_empty())


func test_la_ruta_se_recalcula_al_construir_un_tramo() -> void:
	var s := _session()
	reveal_all(s.state)
	var m := _unit(s, "villager", Vector2i(5, 20), "player")
	var b := _unit(s, "villager", Vector2i(12, 40), "player")
	s.order_move([m.id] as Array[int], Vector2i(40, 20), "player")
	_tick(s)
	assert_eq(m.pos.x, 9, "ya iba por la ruta recta")
	var r: Dictionary = s.build_wall_line([b.id] as Array[int], Vector2i(20, 10), Vector2i(20, 30), "player")
	assert_true(r["ok"], str(r))
	var detour: bool = false
	for i in 20:
		_tick(s)
		assert_true(not (m.pos.x == 20 and m.pos.y >= 10 and m.pos.y <= 30), "no atraviesa la muralla en %s" % m.pos)
		if m.pos.x == 20 and (m.pos.y < 10 or m.pos.y > 30):
			detour = true
		if m.pos == Vector2i(40, 20):
			break
	assert_eq(m.pos, Vector2i(40, 20), "llega rodeando la línea")
	assert_true(detour, "pasa por fuera de la línea")
	assert_eq(m.path_version, s.state.map.version, "la ruta sigue la versión del mapa")


func _turns_to_arrive(destroy: bool) -> int:
	var s := _session()
	var column: Array[Building] = _column(s, 20, 0, 40)
	var m := _unit(s, "villager", Vector2i(15, 20), "player")
	s.order_move([m.id] as Array[int], Vector2i(25, 20), "player")
	_tick(s)
	if destroy:
		for piece in column:
			if piece.origin.y >= 20 and piece.origin.y <= 24:
				piece.hp = 0
		assert_eq(Defensas.take_down_barriers(s.state).size(), 5)
	for i in 30:
		_tick(s)
		if m.pos == Vector2i(25, 20):
			return i + 2
	return -1


func test_la_ruta_se_recalcula_al_destruir_un_tramo() -> void:
	var rodeo: int = _turns_to_arrive(false)
	var directo: int = _turns_to_arrive(true)
	assert_true(rodeo > 0 and directo > 0, "llegan: %d %d" % [rodeo, directo])
	assert_true(directo <= 5, "abierto el hueco acorta la ruta: %d" % directo)
	assert_true(rodeo > directo + 3, "rodeando tarda mucho más: %d contra %d" % [rodeo, directo])


func test_el_muro_destruido_desaparece_y_deja_paso() -> void:
	var s := _session()
	s.state.vision = null
	var column: Array[Building] = _column(s, 20, 0, 47)
	var piece: Building = column[20]
	piece.hp = 1
	var foe := _unit(s, "spearman", Vector2i(19, 20), "rival")
	assert_true(s.order_attack_building([foe.id] as Array[int], piece.id, "rival")["ok"])
	var version: int = s.state.map.version
	var ev: Array[Dictionary] = _tick(s)
	var ruined: Array[Dictionary] = _of_type(ev, "ruined")
	assert_eq(ruined.size(), 1)
	assert_eq(ruined[0]["building_id"], piece.id)
	assert_eq(ruined[0]["kind"], "wall")
	assert_eq(ruined[0]["removed"], true)
	assert_true(not s.state.buildings.has(piece.id), "el tramo desaparece")
	assert_true(not s.state.map.blocked.has(Vector2i(20, 20)))
	assert_true(s.state.map.version > version)
	assert_true(not _path(s, Vector2i(10, 20), Vector2i(30, 20), "rival").is_empty(), "hay paso")


func _march(s: GameSession, u: Unit, at: Vector2i) -> void:
	var ai := RivalAI.new()
	ai.who = "rival"
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	RivalAIGuerra._march(ai, [u] as Array[Unit], at)


func test_la_maquina_sin_camino_ataca_el_muro_que_le_cierra() -> void:
	var s := _session()
	s.state.vision = null
	var column: Array[Building] = _column(s, 20, 0, 47)
	for piece in column:
		piece.hp = 3
	var foe := _unit(s, "spearman", Vector2i(16, 20), "rival")
	var removed: int = 0
	for i in 12:
		_march(s, foe, Vector2i(26, 20))
		removed += _of_type(_tick(s), "ruined").size()
		if foe.pos == Vector2i(26, 20):
			break
	assert_eq(removed, 1, "rompe un solo tramo")
	assert_eq(foe.pos, Vector2i(26, 20), "y pasa por el hueco")
	assert_eq(s.state.buildings.size(), 47)


func test_mover_sin_camino_no_ataca_el_muro() -> void:
	var s := _session()
	s.state.vision = null
	var column: Array[Building] = _column(s, 20, 0, 47)
	var foe := _unit(s, "spearman", Vector2i(16, 20), "rival")
	s.order_move([foe.id] as Array[int], Vector2i(26, 20), "rival")
	for i in 6:
		_tick(s)
	assert_true(foe.pos.x < 20)
	for piece in column:
		assert_eq(piece.hp, 400, "nadie toca la muralla")


func test_el_enemigo_rodea_si_hay_hueco() -> void:
	var s := _session()
	s.state.vision = null
	var column: Array[Building] = _column(s, 20, 0, 40)
	var foe := _unit(s, "spearman", Vector2i(16, 20), "rival")
	for i in 20:
		_march(s, foe, Vector2i(26, 20))
		_tick(s)
		if foe.pos == Vector2i(26, 20):
			break
	assert_eq(foe.pos, Vector2i(26, 20), "rodea la muralla por el hueco")
	for piece in column:
		assert_eq(piece.hp, 400, "sin atacar nada")


func test_linea_de_muralla_recta_y_diagonal() -> void:
	assert_eq(WallBuilder.line(Vector2i(3, 5), Vector2i(8, 5)), [Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 5),
		Vector2i(6, 5), Vector2i(7, 5), Vector2i(8, 5)] as Array[Vector2i])
	assert_eq(WallBuilder.line(Vector2i(8, 5), Vector2i(6, 5)), [Vector2i(8, 5), Vector2i(7, 5), Vector2i(6, 5)] as Array[Vector2i],
		"hacia atrás, en orden desde el inicio")
	assert_eq(WallBuilder.line(Vector2i(2, 2), Vector2i(2, 4)), [Vector2i(2, 2), Vector2i(2, 3), Vector2i(2, 4)] as Array[Vector2i])
	assert_eq(WallBuilder.line(Vector2i(0, 0), Vector2i(3, 3)), [Vector2i(0, 0), Vector2i(1, 1), Vector2i(2, 2),
		Vector2i(3, 3)] as Array[Vector2i])
	assert_eq(WallBuilder.line(Vector2i(3, 0), Vector2i(1, 2)), [Vector2i(3, 0), Vector2i(2, 1), Vector2i(1, 2)] as Array[Vector2i],
		"diagonal hacia abajo a la izquierda")
	assert_eq(WallBuilder.line(Vector2i(4, 4), Vector2i(4, 4)), [Vector2i(4, 4)] as Array[Vector2i], "una casilla")


func test_linea_de_muralla_ajusta_a_la_direccion_mas_cercana() -> void:
	var horizontal: Array[Vector2i] = WallBuilder.line(Vector2i(0, 0), Vector2i(10, 3))
	assert_eq(horizontal.size(), 11)
	for c in horizontal:
		assert_eq(c.y, 0, "casi horizontal = horizontal")
	var diagonal: Array[Vector2i] = WallBuilder.line(Vector2i(0, 0), Vector2i(5, 4))
	assert_eq(diagonal.size(), 6)
	assert_eq(diagonal[5], Vector2i(5, 5))
	var long: Array[Vector2i] = WallBuilder.line(Vector2i(0, 0), Vector2i(500, 0))
	assert_eq(long.size(), WallBuilder.MAX_LENGTH, "no más de MAX_LENGTH casillas")


func test_build_wall_line_con_un_arrastre() -> void:
	var s := _session()
	reveal_all(s.state)
	var a := _unit(s, "villager", Vector2i(10, 10), "player")
	var b := _unit(s, "villager", Vector2i(10, 12), "player")
	var r: Dictionary = s.build_wall_line([a.id, b.id] as Array[int], Vector2i(12, 10), Vector2i(17, 10), "player")
	assert_true(r["ok"], str(r))
	assert_eq(r["reason"], "")
	assert_eq(r["building_ids"].size(), 6, "una obra por casilla")
	assert_eq(r["skipped"].size(), 0)
	assert_eq(s.state.stocks["stone"], 200 - 6 * 5, "cobra cada tramo")
	for i in 6:
		var site: Building = s.state.buildings[r["building_ids"][i]]
		assert_eq(site.kind, "wall")
		assert_eq(site.origin, Vector2i(12 + i, 10))
		assert_true(not site.complete)
	assert_eq(a.order.type, Order.TYPE_BUILD)
	assert_eq(b.order.type, Order.TYPE_BUILD)
	assert_true(a.order.target_building_id != b.order.target_building_id, "se reparten por la línea")
	for i in 20:
		_tick(s)
	for id in r["building_ids"]:
		assert_true(s.state.buildings[id].complete, "la línea se levanta sola con dos aldeanos")


func test_un_grupo_levanta_cuatro_tramos_por_turno() -> void:
	var s := _session()
	reveal_all(s.state)
	var u := _unit(s, "villager", Vector2i(12, 11), "player")
	assert_eq(u.figures(), 4)
	var r: Dictionary = s.build_wall_line([u.id] as Array[int], Vector2i(12, 10), Vector2i(23, 10), "player")
	var done: Array[int] = []
	for i in 3:
		_tick(s)
		done.append(r["building_ids"].filter(func(id: int) -> bool: return s.state.buildings[id].complete).size())
	assert_eq(done, [4, 8, 12] as Array[int], "las manos que sobran en un tramo siguen con los de al lado")


func test_dos_grupos_no_desperdician_manos_en_la_muralla() -> void:
	var s := _session()
	reveal_all(s.state)
	# El segundo grupo empieza en mitad de la línea: ningún tramo recibe trabajo de más ni cuenta dos veces a quien está en él.
	var a := _unit(s, "villager", Vector2i(12, 11), "player")
	var b := _unit(s, "villager", Vector2i(16, 11), "player")
	var r: Dictionary = s.build_wall_line([a.id, b.id] as Array[int], Vector2i(12, 10), Vector2i(19, 10), "player")
	_tick(s)
	for id in r["building_ids"]:
		var site: Building = s.state.buildings[id]
		assert_true(site.progress <= site.effort)
	assert_eq(r["building_ids"].filter(func(id: int) -> bool: return s.state.buildings[id].complete).size(), 8, "ocho personas, ocho tramos")


func test_las_manos_que_sobran_solo_siguen_en_la_muralla() -> void:
	var s := _session()
	reveal_all(s.state)
	s.state.stocks["wood"] = 500
	var u := _unit(s, "villager", Vector2i(12, 11), "player")
	assert_true(s.order_build([u.id] as Array[int], "house", Vector2i(13, 12), "player")["ok"])
	var house: Building = s.state.buildings[u.order.target_building_id]
	s.build_wall_line([u.id] as Array[int], Vector2i(12, 10), Vector2i(12, 10), "player")
	_tick(s)
	assert_eq(house.progress, 0, "una casa al lado no recibe nada")


func test_build_wall_line_sin_recursos_y_con_obstaculos() -> void:
	var s := _session()
	reveal_all(s.state)
	var a := _unit(s, "villager", Vector2i(10, 10), "player")
	s.state.stocks["stone"] = 12
	var r: Dictionary = s.build_wall_line([a.id] as Array[int], Vector2i(12, 10), Vector2i(17, 10), "player")
	assert_true(r["ok"])
	assert_eq(r["building_ids"].size(), 2, "alcanza para dos tramos")
	assert_eq(r["skipped"].size(), 4)
	assert_eq(s.state.stocks["stone"], 2)
	s.state.stocks["stone"] = 0
	var none: Dictionary = s.build_wall_line([a.id] as Array[int], Vector2i(12, 14), Vector2i(17, 14), "player")
	assert_true(not none["ok"])
	assert_eq(none["reason"], "no_resources")
	s.state.stocks["stone"] = 100
	_piece(s, Vector2i(14, 20), "house")
	var tree := ResourceNode.new()
	tree.id = s.state.new_id()
	tree.pos = Vector2i(16, 20)
	tree.type = "wood"
	tree.remaining = 100
	s.state.resources[tree.id] = tree
	s.state.rebuild_occupancy()
	var gap: Dictionary = s.build_wall_line([a.id] as Array[int], Vector2i(12, 20), Vector2i(18, 20), "player")
	assert_true(gap["ok"])
	assert_eq(gap["skipped"], [Vector2i(14, 20), Vector2i(15, 20), Vector2i(16, 20)] as Array[Vector2i],
		"salta lo que no se puede levantar (la casa ocupa 2×2)")
	assert_eq(gap["building_ids"].size(), 4)


func test_build_wall_line_solo_con_aldeanos_propios() -> void:
	var s := _session()
	reveal_all(s.state)
	var foe := _unit(s, "villager", Vector2i(10, 10), "rival")
	var sp := _unit(s, "spearman", Vector2i(10, 12), "player")
	assert_true(not s.build_wall_line([foe.id] as Array[int], Vector2i(12, 10), Vector2i(15, 10), "player")["ok"], "ajeno")
	assert_eq(s.build_wall_line([sp.id] as Array[int], Vector2i(12, 10), Vector2i(15, 10), "player")["reason"], "cannot_work")
	assert_true(not s.build_wall_line([] as Array[int], Vector2i(12, 10), Vector2i(15, 10), "player")["ok"])
	assert_eq(s.state.buildings.size(), 0)
	assert_eq(s.state.stocks["stone"], 200)


func test_vista_previa_de_la_linea() -> void:
	var s := _session()
	reveal_all(s.state)
	s.state.stocks["stone"] = 12
	var a := _unit(s, "villager", Vector2i(10, 10), "player")
	var p: Dictionary = s.preview_wall_line(a.id, Vector2i(12, 10), Vector2i(15, 10))
	assert_eq(p["cells"], WallBuilder.line(Vector2i(12, 10), Vector2i(15, 10)))
	assert_eq(p["reasons"], ["", "", "no_resources", "no_resources"] as Array[String])
	assert_eq(p["cost"], {"stone": 10})
	assert_eq(s.state.stocks["stone"], 12, "no cambia nada")
	assert_eq(s.state.buildings.size(), 0)


func test_resumen_de_prevision_muestra_coste_y_tramos_validos() -> void:
	var resumen: String = SelectionController.wall_preview_message({
		"cost": {"stone": 10},
		"reasons": ["", "", "no_resources", "no_resources"],
	})
	assert_eq(resumen, "Coste previsto: 10 Piedra (2/4 tramos válidos)")


func test_la_linea_viaja_por_la_red() -> void:
	var a := GameSession.new()
	a.rival_ai_enabled = false
	a.new_game(21, "normal")
	var b := GameSession.new()
	b.rival_ai_enabled = false
	b.new_game(21, "normal")
	for s in [a, b]:
		reveal_all(s.state)
		s.state.rival_vision.explored.fill(1)
		s.state.ages = {"player": 3, "rival": 3}
	var log := sent(a)
	var tc: Building = null
	for bld: Building in a.state.buildings.values():
		if bld.kind == "town_center" and bld.owner == "player":
			tc = bld
	var vills: Array[int] = []
	for u: Unit in a.state.units.values():
		if u.owner == "player" and u.kind == "villager":
			vills.append(u.id)
	vills.sort()
	var from: Vector2i = tc.origin + Vector2i(-2, -6)
	var r: Dictionary = a.build_wall_line(vills.slice(0, 2), from, from + Vector2i(4, 0), "player")
	assert_true(r["ok"], str(r))
	assert_eq(log.entries[0]["f"], "build_wall_line")
	OrderLog.from_variant(log.to_text()).apply(b, "player")
	assert_eq(a.checksum(), b.checksum())
	var walls: int = 0
	for bld: Building in b.state.buildings.values():
		if bld.kind == "wall" and bld.owner == "player":
			walls += 1
	assert_eq(walls, r["building_ids"].size(), "el otro navegador levanta las mismas obras")


func test_uniones_de_la_muralla() -> void:
	var s := _session()
	var w1 := _piece(s, Vector2i(10, 10))
	var w2 := _piece(s, Vector2i(11, 10))
	var w3 := _piece(s, Vector2i(12, 10))
	var lone := _piece(s, Vector2i(20, 20))
	var data: GameData = s.data
	assert_eq(Defensas.wall_neighbours(s.state.buildings, data, w1), Defensas.BIT_E)
	assert_eq(Defensas.wall_neighbours(s.state.buildings, data, w2), Defensas.BIT_E | Defensas.BIT_W)
	assert_eq(Defensas.wall_neighbours(s.state.buildings, data, w3), Defensas.BIT_W)
	assert_eq(Defensas.wall_neighbours(s.state.buildings, data, lone), 0)
	assert_eq(w2.wall_neighbours(s.state.buildings, data), 68, "E (4) + O (64)")
	var diag := _piece(s, Vector2i(13, 11))
	assert_eq(Defensas.wall_neighbours(s.state.buildings, data, w3), Defensas.BIT_W | Defensas.BIT_SE)
	assert_eq(Defensas.wall_neighbours(s.state.buildings, data, diag), Defensas.BIT_NW)
	var gate := _piece(s, Vector2i(11, 9), "gate")
	assert_eq(Defensas.wall_neighbours(s.state.buildings, data, w2),
		Defensas.BIT_E | Defensas.BIT_W | Defensas.BIT_N, "la puerta también se une")
	assert_eq(Defensas.wall_neighbours(s.state.buildings, data, gate),
		Defensas.BIT_S | Defensas.BIT_SW | Defensas.BIT_SE)
	var enemy := _piece(s, Vector2i(11, 11), "wall", "rival")
	assert_eq(Defensas.wall_neighbours(s.state.buildings, data, w2),
		Defensas.BIT_E | Defensas.BIT_W | Defensas.BIT_N, "las del otro bando no se unen")
	assert_eq(Defensas.wall_neighbours(s.state.buildings, data, enemy), 0)
	w3.hp = 0
	assert_eq(Defensas.wall_neighbours(s.state.buildings, data, w2), Defensas.BIT_W | Defensas.BIT_N, "ni las ruinas")


func test_la_torre_se_une_a_la_muralla() -> void:
	var s := _session()
	var tower := Building.new()
	tower.id = s.state.new_id()
	tower.kind = "tower"
	tower.origin = Vector2i(10, 10)
	tower.size = Vector2i(2, 2)
	tower.init_hp(s.data)
	s.state.buildings[tower.id] = tower
	var w := _piece(s, Vector2i(12, 10))
	var w2 := _piece(s, Vector2i(12, 11))
	assert_eq(Defensas.wall_neighbours(s.state.buildings, s.data, tower), Defensas.BIT_E | Defensas.BIT_SE | Defensas.BIT_NE,
		"vecinas a su huella")
	assert_eq(Defensas.wall_neighbours(s.state.buildings, s.data, w), Defensas.BIT_W | Defensas.BIT_S | Defensas.BIT_SW)
	assert_eq(Defensas.wall_neighbours(s.state.buildings, s.data, w2), Defensas.BIT_W | Defensas.BIT_N | Defensas.BIT_NW)


func test_partida_antigua_y_guardado() -> void:
	var s := _session()
	_piece(s, Vector2i(10, 10), "wall")
	_piece(s, Vector2i(11, 10), "gate", "rival")
	var house := _piece(s, Vector2i(20, 20), "house")
	house.barrier = ""
	s.state.rebuild_occupancy()
	var u := _unit(s, "villager", Vector2i(5, 5))
	var saved: Dictionary = s.state.to_dict()
	var back: GameState = GameState.from_dict(saved, s.data)
	assert_true(back != null)
	var kinds: Dictionary = {}
	for b: Building in back.buildings.values():
		kinds[b.kind] = b.barrier
	assert_eq(kinds, {"wall": "wall", "gate": "gate", "house": ""})
	assert_eq(back.map.gates, {Vector2i(11, 10): "rival"}, "la puerta se reconstruye al cargar")
	# Un guardado anterior no trae `barrier` ni `path_version`.
	var old: Dictionary = saved.duplicate(true)
	for bd in old["buildings"]:
		bd.erase("barrier")
	var legacy: GameState = GameState.from_dict(old, s.data)
	assert_true(legacy != null)
	for b: Building in legacy.buildings.values():
		assert_eq(b.barrier, "")
	assert_true(not (saved["units"][0] as Dictionary).has("path_version"), "es dato derivado: no se guarda")
	assert_eq(u.path_version, -1)
	var plain: Dictionary = house.to_dict()
	assert_true(not plain.has("barrier"), "las casas siguen guardándose igual")


func test_muralla_y_puerta_son_deterministas() -> void:
	var sums: Array[String] = []
	var logs: Array[String] = []
	for i in 2:
		var s := _session()
		reveal_all(s.state)
		_column(s, 20, 0, 40)
		var m := _unit(s, "villager", Vector2i(15, 20), "player")
		var foe := _unit(s, "spearman", Vector2i(16, 22), "rival")
		s.order_move([m.id] as Array[int], Vector2i(26, 20), "player")
		s.order_move([foe.id] as Array[int], Vector2i(26, 22), "rival")
		var all: Array = []
		for k in 12:
			all.append(_tick(s))
		logs.append(var_to_str(all))
		sums.append(OrderLog.checksum(s.state))
	assert_eq(logs[0], logs[1])
	assert_eq(sums[0], sums[1])
