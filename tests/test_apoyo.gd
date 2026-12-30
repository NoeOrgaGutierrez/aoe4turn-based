extends "res://tests/base_test.gd"
## Apoyo de las tropas que se defienden (`Support`, `docs/diseño/turnos_por_orden.md`).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.rival_ai_enabled = false
	s.state = GameState.new()
	s.state.map = GameMap.create(32, 32)
	s.state.vision = Vision.create(32, 32)
	s.state.ai.clear()
	reveal_all(s.state)
	return s


## Tropa del rival que se defiende.
func _foe(s: GameSession, kind: String, at: Vector2i) -> Unit:
	var u := _add(s, kind, at, "rival")
	u.defending = true
	return u


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _half(s: GameSession, u: Unit, a: Unit) -> int:
	return UnitTraits.damage(s.state, s.data, u, a) / 2


func _attack(s: GameSession, a: Unit, t: Unit) -> void:
	assert_true(s.order_attack([a.id] as Array[int], t.id)["ok"], "orden de atacar")


func test_apoyan_las_que_llegan_a_mitad_de_fuerza() -> void:
	var s := _session()
	var me := _add(s, "spearman", Vector2i(10, 10))
	var t := _foe(s, "spearman", Vector2i(11, 10))
	var bow := _foe(s, "archer", Vector2i(13, 10))
	var beside := _foe(s, "spearman", Vector2i(11, 11))
	_foe(s, "spearman", Vector2i(13, 11)) # no llega
	var back: int = UnitTraits.answer(s.state, s.data, t, me)
	var help: int = _half(s, bow, me) + _half(s, beside, me)
	var life: int = me.hp
	var f: Dictionary = CombatForecast.fight(s.state, s.data, [me.id] as Array[int], t.id, -1, "player")
	_attack(s, me, t)
	assert_eq(life - me.hp, back + help)
	assert_eq([f["received"], f["support"], f["helpers"]], [back + help, help, [bow.id, beside.id]], "el pronóstico lo dice antes")
	assert_true(bow.defending and beside.defending, "siguen defendiéndose")


func test_una_vez_por_ronda() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var b := _add(s, "spearman", Vector2i(10, 11))
	var t := _foe(s, "spearman", Vector2i(11, 10))
	var bow := _foe(s, "archer", Vector2i(13, 10))
	_attack(s, a, t)
	assert_true(bow.helped)
	var life: int = b.hp
	var back: int = UnitTraits.answer(s.state, s.data, t, b)
	_attack(s, b, t)
	assert_eq(life - b.hp, back, "ya ha apoyado")
	s.end_turn()
	while s.is_resolving:
		s.finish_resolution()
	assert_true(not bow.helped, "en la ronda siguiente puede otra vez")


func test_no_apoya_quien_no_se_defiende() -> void:
	var s := _session()
	var me := _add(s, "spearman", Vector2i(10, 10))
	var t := _foe(s, "spearman", Vector2i(11, 10))
	_foe(s, "archer", Vector2i(13, 10)).defending = false
	assert_eq(Support.expected(s.state, s.data, me, t, me.pos), 0)


func test_a_quien_tira_de_lejos_no_se_le_apoya() -> void:
	var s := _session()
	var me := _add(s, "horseman", Vector2i(10, 10))
	var t := _foe(s, "archer", Vector2i(11, 10))
	_foe(s, "archer", Vector2i(12, 10))
	assert_eq(Support.expected(s.state, s.data, me, t, me.pos), 0, "a los arqueros sueltos se les gana llegando a ellos")


func test_apoya_a_un_aliado_y_a_un_aldeano() -> void:
	var s := _session()
	var me := _add(s, "spearman", Vector2i(10, 10))
	var bow := _foe(s, "archer", Vector2i(13, 10))
	var friend := _add(s, "spearman", Vector2i(11, 10), "p3")
	var worker := _add(s, "villager", Vector2i(10, 11), "rival")
	assert_eq(Support.expected(s.state, s.data, me, friend, me.pos), 0, "sin alianza no")
	assert_eq(Support.expected(s.state, s.data, me, worker, me.pos), _half(s, bow, me))
	s.state.sides = {"rival": "rival", "p3": "rival"}
	assert_eq(Support.expected(s.state, s.data, me, friend, me.pos), _half(s, bow, me))


func test_no_gastan_si_ya_cae_con_la_respuesta() -> void:
	var s := _session()
	var me := _add(s, "spearman", Vector2i(10, 10))
	me.hp = 1
	var t := _foe(s, "spearman", Vector2i(11, 10))
	var bow := _foe(s, "archer", Vector2i(13, 10))
	_attack(s, me, t)
	assert_true(me.dead or not s.state.units.has(me.id))
	assert_true(not bow.helped)


func test_desde_lejos_a_los_de_delante_no_llegan_los_de_detras() -> void:
	var s := _session()
	var far: int = s.data.unit_range(Unit.create(-1, "archer", Vector2i.ZERO, s.data))
	var me := _add(s, "archer", Vector2i(10, 10))
	var t := _foe(s, "spearman", Vector2i(10 + far, 10))
	_foe(s, "archer", Vector2i(11 + far, 10))
	var life: int = me.hp
	_attack(s, me, t)
	assert_eq(me.hp, life)


func test_el_pronostico_no_delata_a_quien_no_se_ve() -> void:
	var s := _session()
	var me := _add(s, "spearman", Vector2i(10, 10))
	var t := _foe(s, "spearman", Vector2i(11, 10))
	var bow := _foe(s, "archer", Vector2i(13, 10))
	s.state.vision.visible.fill(0)
	s.state.vision.visible[t.pos.y * 32 + t.pos.x] = 1
	assert_true(not s.state.vision_of("player").is_visible(bow.pos))
	var f: Dictionary = CombatForecast.fight(s.state, s.data, [me.id] as Array[int], t.id, -1, "player")
	assert_eq(f["support"], 0)


func test_se_guarda_y_se_cuenta() -> void:
	var s := _session()
	var me := _add(s, "spearman", Vector2i(10, 10))
	var t := _foe(s, "spearman", Vector2i(11, 10))
	var bow := _foe(s, "archer", Vector2i(13, 10))
	var got: Array = []
	s.troops_acted.connect(func(ev: Array[Dictionary]) -> void: got.append_array(ev))
	_attack(s, me, t)
	assert_true(Unit.from_dict(bow.to_dict()).helped)
	var evs: Array[Dictionary] = []
	evs.assign(got)
	assert_eq(evs.filter(func(e: Dictionary) -> bool: return e.has("support")).size(), 1)
	var lines: Array[Dictionary] = FightLog.lines(evs, s.state, s.data, "player")
	assert_eq(lines.filter(func(l: Dictionary) -> bool: return String(l["text"]).begins_with("Apoya")).size(), 1)
	assert_true(String(lines[0]["text"]).begins_with("Tu"), "primero el ataque")
