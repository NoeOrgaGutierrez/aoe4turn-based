extends "res://tests/base_test.gd"
## Templo y curanderos (docs/diseño/combate.md, tiempo_real.md).

const P := Unit.OWNER_PLAYER
const R := Unit.OWNER_RIVAL


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), str(s.data.errors))
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	s.state.civs = {P: "inglaterra", R: "rus"}
	s.state.ages = {P: 3, R: 3}
	s.state.stocks = {"food": 5000, "wood": 5000, "gold": 5000, "stone": 5000}
	reveal_all(s.state)
	return s


func _unit(s: GameSession, kind: String, at: Vector2i, owner: String = P, hp: int = 0) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	if hp > 0:
		u.hp = hp
	s.state.units[u.id] = u
	return u


func _building(s: GameSession, kind: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.origin = at
	b.size = s.data.building_size(kind)
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _heal(s: GameSession, h: Unit, t: Unit) -> Dictionary:
	return s.order_heal([h.id] as Array[int], t.id)


func test_cura_a_su_lado_y_levanta_a_los_caidos() -> void:
	var s := _session()
	var h := _unit(s, "healer", Vector2i(10, 10))
	var t := _unit(s, "spearman", Vector2i(14, 10))
	var full: int = t.max_hp
	t.hp = full / 4
	assert_eq(t.figures(), 1)
	assert_true(_heal(s, h, t)["ok"])
	s.end_turn() if h.acted != Unit.ACT_STRUCK else null
	assert_true(TurnResolver._cheb(h.pos, t.pos) == 1, "ha ido a su lado: %s" % h.pos)
	assert_eq(t.hp, full / 4 + full * 25 / 100, "una cura, no más")
	assert_eq(t.figures(), 2, "se levanta uno")
	for i in 4:
		s.end_turn()
	assert_eq(t.hp, full, "la orden sigue hasta que está sana")
	assert_true(h.is_idle())


func test_una_sola_cura_por_turno() -> void:
	var s := _session()
	var h := _unit(s, "healer", Vector2i(10, 10))
	var a := _unit(s, "spearman", Vector2i(11, 10), P, 30)
	var b := _unit(s, "spearman", Vector2i(9, 10), P, 30)
	_heal(s, h, a)
	var hp: int = a.hp
	assert_true(hp > 30)
	_heal(s, h, b)
	assert_eq(b.hp, 30, "ya ha gastado su acción")
	s.end_turn()
	assert_eq(a.hp, hp)


func test_no_cura_a_quien_ha_peleado() -> void:
	var s := _session()
	var h := _unit(s, "healer", Vector2i(10, 10))
	var t := _unit(s, "spearman", Vector2i(11, 10), P, 60)
	var foe := _unit(s, "spearman", Vector2i(12, 10), R)
	assert_true(s.order_attack([t.id] as Array[int], foe.id)["ok"])
	assert_true(t.fought and foe.fought, "pelean los dos, también quien se defiende")
	var hp: int = t.hp
	assert_true(_heal(s, h, t)["ok"], "se puede mandar: lo curará cuando pare")
	assert_eq(t.hp, hp)
	s.state.units.erase(foe.id)
	s.end_turn()
	assert_eq(t.fought, false)
	s.end_turn()
	assert_true(t.hp > hp, "un turno después, sin pelear, sí")


func test_lo_que_no_se_cura() -> void:
	var s := _session()
	var h := _unit(s, "healer", Vector2i(10, 10))
	assert_eq(_heal(s, h, _unit(s, "catapult", Vector2i(11, 10), P, 5))["reason"], "machine")
	assert_eq(_heal(s, h, _unit(s, "spearman", Vector2i(11, 11)))["reason"], "healthy")
	assert_eq(_heal(s, h, _unit(s, "spearman", Vector2i(9, 10), R, 9))["reason"], "not_ally")
	assert_eq(_heal(s, _unit(s, "spearman", Vector2i(9, 9)), _unit(s, "spearman", Vector2i(9, 11), P, 9))["reason"], "cannot_heal")


func test_el_curandero_no_ataca_y_se_guarda() -> void:
	var s := _session()
	var h := _unit(s, "healer", Vector2i(10, 10))
	var t := _unit(s, "spearman", Vector2i(20, 10), P, 10)
	t.fought = true
	_heal(s, h, t)
	var again := GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	assert_eq((again.units[h.id] as Unit).order.type, Order.TYPE_HEAL)
	assert_eq((again.units[t.id] as Unit).fought, true)
	assert_eq(t.copy().fought, true)
	assert_eq(h.attack, 0)


func test_templo_entrena_mejora_y_cambia_de_nombre() -> void:
	var s := _session()
	var temple := _building(s, "temple", Vector2i(20, 20))
	_building(s, "town_center", Vector2i(3, 3))
	var h := _unit(s, "healer", Vector2i(30, 10), P, 9)
	assert_eq(s.data.display_name("temple", 2), "Templo")
	assert_eq(s.data.display_name("temple", 6), "Hospital")
	assert_true(s.queue_unit(temple.id, "healer"))
	assert_true(not s.queue_unit(temple.id, "monk"), "hace falta la mejora")
	assert_true(s.research_tech(temple.id, "evolve_monk"))
	for i in 8:
		s.end_turn()
	assert_eq(h.kind, "monk", "los de antes también cambian")
	assert_eq(h.max_hp, s.data.units["monk"]["hp"])
	assert_eq(s.state.units.values().filter(func(u: Unit) -> bool: return u.kind == "monk").size(), 2)


func test_encolar_la_cura_y_repetirla_desde_el_registro() -> void:
	var a := _session()
	var b := _session()
	for s: GameSession in [a, b]:
		_unit(s, "healer", Vector2i(10, 10))
		_unit(s, "spearman", Vector2i(12, 10), P, 20)
		_unit(s, "spearman", Vector2i(15, 10), P, 60)
	var h: int = a.state.units.keys()[0]
	var log := sent(a)
	assert_true(_heal(a, a.state.units[h], a.state.units[h + 1])["ok"])
	assert_true(a.order_next([h] as Array[int], Order.TYPE_HEAL, Vector2i(15, 10), h + 2)["ok"])
	assert_eq((a.state.units[h] as Unit).queue.size(), 1, "la segunda, detrás")
	OrderLog.from_variant(log.to_text()).apply(b, P)
	for i in 8:
		if i > 0:
			b.end_turn()
	assert_eq(b.state.units[h + 1].hp, b.state.units[h + 1].max_hp)
	assert_eq(b.state.units[h + 2].hp, b.state.units[h + 2].max_hp, "y luego cura al otro")


# --- La máquina ---

const LEVELS: Array[String] = ["easy", "normal", "hard", "devil"]


## Una máquina del nivel `level` con ocho escuadras de lanceros y sin enemigos a la vista.
func _machine(level: String) -> GameSession:
	var s := GameSession.new()
	s.new_game(7)
	s.rival_ai_enabled = false
	s.state.ai[R] = level
	s.state.turn = 60
	s.state.ages[R] = 2
	s.state.stocks_of(R).merge({"food": 1500, "wood": 6000, "gold": 1500, "stone": 500}, true)
	var tc: Building = _center(s)
	for i in 8:
		_unit(s, "spearman", tc.origin + Vector2i(-3 - i % 4, 5 + i / 4), R)
	for i in 10:
		_done(s, "house", tc.origin + Vector2i(-12 - 3 * (i % 2), -6 + i / 2 * 3))
	s.state.update_visions(s.data)
	return s


func _center(s: GameSession) -> Building:
	for b: Building in s.state.buildings.values():
		if b.owner == R and b.kind == "town_center":
			return b
	return null


func _done(s: GameSession, kind: String, at: Vector2i) -> Building:
	var b := _building(s, kind, at)
	b.owner = R
	b.hp = b.max_hp
	b.complete = true
	return b


func test_la_maquina_pone_el_templo_y_crea_curanderos_en_cada_dificultad() -> void:
	for level in LEVELS:
		var s := _machine(level)
		var tc: Building = _center(s)
		for i in 14:
			_unit(s, "villager", tc.origin + Vector2i(-2 - i % 7, 8 + i / 7), R)
		_done(s, "barracks", tc.origin + Vector2i(-8, 0))
		_done(s, "archery_range", tc.origin + Vector2i(-8, -5))
		s.rival_ai_enabled = true
		for i in 12: # antes van los depósitos que le faltan
			if not s.state.buildings.values().any(func(b: Building) -> bool: return b.kind == "temple"):
				s.end_turn()
		assert_true(s.state.buildings.values().any(func(b: Building) -> bool: return b.kind == "temple" and b.owner == R), "%s: pone el templo" % level)
		s = _machine(level)
		var temple := _done(s, "temple", _center(s).origin + Vector2i(-8, 0))
		RivalAI.play(s)
		assert_true(not temple.queue.is_empty() and "healer" in str(temple.queue), "%s: crea curanderos" % level)


func test_la_maquina_cura_en_cada_dificultad() -> void:
	for level in LEVELS:
		var s := _machine(level)
		var at: Vector2i = _center(s).origin + Vector2i(-3, 7)
		_unit(s, "healer", at, R)
		var t: Unit = null
		for u: Unit in s.state.units.values():
			if u.owner == R and u.kind == "spearman":
				t = u
		t.hp = t.max_hp / 4
		s.rival_ai_enabled = true
		s.end_turn()
		assert_true(t.hp > t.max_hp / 4, "%s: lo cura" % level)


func test_la_maquina_cura_en_tiempo_real_en_cada_dificultad() -> void:
	for level in LEVELS:
		var s := RtsSession.new()
		s.new_match(11, [{"ai": ""}, {"ai": level}])
		var tc: Building = _center(s)
		var h := _unit(s, "healer", tc.origin + Vector2i(-2, 5), R)
		var t := _unit(s, "spearman", tc.origin + Vector2i(-5, 5), R, 20)
		_run(s, 30.0)
		assert_true(s.state.units.has(h.id) and t.hp > 20, "%s: lo cura (%d)" % [level, t.hp])


func _rts() -> RtsSession:
	var s := RtsSession.new()
	s.new_match(11, [{"ai": ""}, {"ai": ""}])
	return s


func _field(s: RtsSession, side: int) -> Vector2i:
	for y in range(2, s.state.map.height - side - 2):
		for x in range(2, s.state.map.width - side - 2):
			var at := Vector2i(x, y)
			if s.state.buildings.values().any(func(b: Building) -> bool: return Vector2(b.origin - at).length() < 16.0):
				continue
			if range(side * side).all(func(i: int) -> bool: return s.state.map.is_walkable(at + Vector2i(i % side, i / side))):
				return at
	return Vector2i(-1, -1)


func _run(s: RtsSession, seconds: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in int(seconds * 10.0):
		s.step()
		out.append_array(s.state.rts.events)
	return out


func test_rts_cura_solo_y_para_si_pelea() -> void:
	var s := _rts()
	var at: Vector2i = _field(s, 9)
	var h := _unit(s, "healer", at)
	var t := _unit(s, "spearman", at + Vector2i(5, 5), P, 20)
	_run(s, 20.0)
	assert_true(t.hp > 40, "va solo: %d" % t.hp)
	assert_true(TurnResolver._cheb(h.pos, t.pos) == 1)
	var foe := _unit(s, "spearman", at + Vector2i(6, 5), R)
	foe.hp = foe.max_hp
	_run(s, 2.0)
	var seen: Array[Dictionary] = _run(s, 4.0)
	assert_true(seen.any(func(e: Dictionary) -> bool: return e["type"] == "attacked"), "pelean")
	assert_true(not seen.any(func(e: Dictionary) -> bool: return e["type"] == "healed"), "mientras pelea no lo cura")
	for u: Unit in [foe]:
		s.state.units.erase(u.id)
	if s.state.units.has(t.id):
		_run(s, 60.0)
		assert_eq(t.hp, t.max_hp, "y luego lo termina de curar")
		assert_eq(h.pos, at, "vuelve a su sitio")


func test_rts_orden_y_avance() -> void:
	var s := _rts()
	var at: Vector2i = _field(s, 12)
	var h := _unit(s, "healer", at)
	var near := _unit(s, "spearman", at + Vector2i(3, 0), P, 40)
	var far := _unit(s, "spearman", at + Vector2i(11, 11), P, 40)
	assert_true(s.order_heal([h.id] as Array[int], far.id)["ok"])
	_run(s, 32.0)
	assert_true(far.hp > 40 and near.hp == 40, "obedece: %d %d" % [far.hp, near.hp])
	s.order_advance([h.id] as Array[int], at)
	_run(s, 60.0)
	assert_eq(near.hp, near.max_hp, "avanzando cura a los que se cruza")
	assert_eq(h.pos, at, "y llega")


func test_rts_dos_curanderos_se_reparten_y_se_guarda_igual() -> void:
	var s := _rts()
	var at: Vector2i = _field(s, 9)
	for i in 2:
		_unit(s, "healer", at + Vector2i(i, 0))
		_unit(s, "spearman", at + Vector2i(4 * i + 1, 4), P, 20)
	_run(s, 6.0)
	var aims: Dictionary = {}
	for b: RtsBody in s.state.rts.bodies.values():
		if b.foe >= 0:
			aims[b.foe] = true
	assert_eq(aims.size(), 2, "uno cada uno")
	var copy := GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	var other := RtsSession.new()
	other.data = s.data
	other.state = copy
	_run(s, 10.0)
	_run(other, 10.0)
	assert_eq(JSON.stringify(other.state.to_dict()), JSON.stringify(s.state.to_dict()), "una partida cargada sigue igual")
