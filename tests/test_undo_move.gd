extends "res://tests/base_test.gd"
## Deshacer el último movimiento (`docs/diseño/turnos_por_orden.md`).


func _session(reveal: bool = true) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.rival_ai_enabled = false
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	if reveal:
		reveal_all(s.state)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	s.state.update_visions(s.data)
	return u


func test_vuelve_a_su_casilla_con_sus_pasos_y_su_orden() -> void:
	var s := _session()
	var id: int = _add(s, "spearman", Vector2i(10, 10)).id
	assert_eq(s.undo_refusal(), "nothing")
	s.order_move([id], Vector2i(30, 10))
	s.end_turn()
	var before: String = s.checksum()
	s.order_move([id], Vector2i(s.state.units[id].pos.x, 11))
	assert_true(s.checksum() != before)
	assert_eq(s.undo_last(), [id] as Array[int])
	assert_eq(s.checksum(), before, "todo como antes, también el viaje que llevaba")
	assert_eq(s.undo_refusal(), "nothing", "solo el último")


func test_vuelve_el_grupo_entero() -> void:
	var s := _session()
	var a: int = _add(s, "spearman", Vector2i(10, 10)).id
	var b: int = _add(s, "archer", Vector2i(11, 10)).id
	s.order_move([a, b], Vector2i(13, 13))
	s.undo_last()
	assert_eq([s.state.units[a].pos, s.state.units[b].pos], [Vector2i(10, 10), Vector2i(11, 10)])


func test_no_si_ha_peleado() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var foe := _add(s, "spearman", Vector2i(12, 10), "rival")
	s.order_attack([a.id], foe.id)
	assert_eq(s.undo_refusal(), "fought")
	assert_true(s.undo_last().is_empty())
	assert_eq(a.acted, Unit.ACT_STRUCK)


func test_acercarse_sin_pegar_si_se_deshace() -> void:
	var s := _session()
	var a: int = _add(s, "spearman", Vector2i(10, 10)).id
	var foe := _add(s, "spearman", Vector2i(30, 10), "rival")
	_add(s, "spearman", Vector2i(28, 10)) # quien lo ve
	s.order_attack([a], foe.id)
	assert_true(s.state.units[a].pos != Vector2i(10, 10))
	assert_eq(s.undo_refusal(), "")
	s.undo_last()
	assert_eq(s.state.units[a].pos, Vector2i(10, 10))
	assert_true(s.state.units[a].is_idle())


func test_no_si_ha_descubierto_mapa() -> void:
	var s := _session(false)
	var a := _add(s, "spearman", Vector2i(10, 10))
	s.order_move([a.id], Vector2i(12, 10))
	assert_eq(s.undo_refusal(), "discovered")


func test_no_si_ha_visto_a_un_enemigo() -> void:
	var s := _session()
	s.state.vision.explored.fill(1)
	var a := _add(s, "spearman", Vector2i(10, 10))
	var r: int = s.data.vision_radius("spearman")
	_add(s, "spearman", Vector2i(10 + r + 1, 10), "rival")
	s.state.update_visions(s.data)
	s.order_move([a.id], Vector2i(9, 10))
	assert_eq(s.undo_refusal(), "", "alejándose no ve nada")
	s.undo_last()
	s.order_move([a.id], Vector2i(11, 10))
	assert_eq(s.undo_refusal(), "discovered")


func test_no_si_ha_cogido_un_tesoro() -> void:
	var s := _session()
	s.state.stocks["player"] = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	s.state.treasures.append({"pos": Vector2i(12, 10), "type": "gold", "amount": 50})
	var a := _add(s, "spearman", Vector2i(10, 10))
	s.order_move([a.id], Vector2i(12, 10))
	assert_eq(s.undo_refusal(), "treasure")


func test_no_si_ya_ha_hecho_otra_cosa_o_ha_acabado_el_turno() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	s.order_move([a.id], Vector2i(11, 10))
	s.defend([a.id])
	assert_eq(s.undo_refusal(), "changed")
	s.end_turn()
	s.order_move([a.id], Vector2i(12, 10))
	assert_eq(s.undo_refusal(), "")
	s.end_turn()
	assert_eq(s.undo_refusal(), "nothing")


func test_no_si_le_han_ocupado_la_casilla() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	s.order_move([a.id], Vector2i(11, 10))
	_add(s, "spearman", Vector2i(10, 10))
	assert_eq(s.undo_refusal(), "occupied")


func test_aldeano_mandado_a_trabajar_por_error() -> void:
	var s := _session()
	var v: int = _add(s, "villager", Vector2i(10, 10)).id
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "wood"
	r.pos = Vector2i(20, 10)
	r.remaining = 100
	s.state.resources[r.id] = r
	s.state.map.blocked[r.pos] = true
	reveal_all(s.state)
	s.order_gather([v], r.id)
	assert_true(s.state.units[v].pos != Vector2i(10, 10))
	s.undo_last()
	assert_eq(s.state.units[v].pos, Vector2i(10, 10))
	assert_true(s.state.units[v].is_idle())


## En red, la orden viaja como las demás y deja a las dos pantallas igual.
func test_en_red_se_repite_igual() -> void:
	var s := GameSession.new()
	s.new_match(7, [{"civ": "inglaterra"}, {"civ": "francia"}])
	s.net = true
	s.hold_resolution = false
	s.open_round()
	var log := OrderLog.new()
	s.ordered.connect(log.add)
	var start: String = s.checksum()
	var own: Array = s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == s.me and not s.data.can_explore(u.kind))
	var u: Unit = own[0]
	s.order_move([u.id], s.state.buildings.values()[0].origin + Vector2i(-1, -1))
	assert_eq(s.undo_refusal(), "", "cerca de casa no se descubre nada")
	s.undo_last()
	assert_eq(s.checksum(), start)
	assert_eq(log.entries.map(func(e: Dictionary) -> String: return e["f"]), ["order_move", "undo_move"])
	s.rewind()
	s.replaying = true
	assert_eq(OrderLog.from_variant(log.to_text()).apply(s, s.me), 2)
	assert_eq(s.checksum(), start)
