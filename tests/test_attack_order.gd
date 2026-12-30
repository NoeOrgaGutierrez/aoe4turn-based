extends "res://tests/base_test.gd"
## Orden de atacar (#220, parte 4): persecución, golpe en el mismo turno, persistencia, rechazos, plan del turno,
## guardado y animación de golpe y muerte.


func _session() -> GameSession:
	var s := GameSession.new()
	listen(s)
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	single_villagers(s.data)
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


## Lancero propio y garrotero a `gap` casillas de distancia en x; la visión se calcula para que el enemigo se vea.
func _duel(gap: int) -> Array:
	var s := _session()
	var sp := _add(s, "spearman", Vector2i(10, 10))
	var r := _add(s, "clubman", Vector2i(10 + gap, 10), "rival")
	s.state.vision.update(s.state, s.data)
	return [s, sp, r]


func _tick(s: GameSession) -> Array[Dictionary]:
	return tick(s)


func test_order_attack_sets_a_persistent_order() -> void:
	var d: Array = _duel(9)
	var s: GameSession = d[0]
	s.state.vision.visible.fill(1)
	var res: Dictionary = s.order_attack([d[1].id], d[2].id)
	assert_true(res["ok"])
	var o: Order = (d[1] as Unit).order
	assert_eq(o.type, Order.TYPE_ATTACK)
	assert_eq(o.target_unit_id, (d[2] as Unit).id)
	assert_true(o.is_active())


func test_scout_cannot_attack_and_state_is_unchanged() -> void:
	var s := _session()
	var sc := _add(s, "scout", Vector2i(10, 10))
	var r := _add(s, "clubman", Vector2i(12, 10), "rival")
	s.state.vision.update(s.state, s.data)
	var before: Dictionary = s.state.to_dict()
	var res: Dictionary = s.order_attack([sc.id], r.id)
	assert_true(not res["ok"])
	assert_eq(res["reason"], "cannot_attack")
	assert_eq(s.state.to_dict(), before, "el estado no cambia")


func test_cannot_attack_own_or_missing_or_unseen() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var b := _add(s, "spearman", Vector2i(11, 10))
	assert_eq(s.order_attack([a.id], b.id)["reason"], "not_enemy")
	assert_eq(s.order_attack([a.id], 999)["reason"], "not_found")
	var far := _add(s, "clubman", Vector2i(40, 40), "rival")
	s.state.vision.update(s.state, s.data)
	assert_eq(s.order_attack([a.id], far.id)["reason"], "unexplored", "solo se ataca lo que se ve")


func test_player_can_order_attack_against_an_enemy_building() -> void:
	var s := _session()
	var attacker := _add(s, "spearman", Vector2i(10, 10))
	var target := Building.new()
	target.id = s.state.new_id()
	target.kind = "house"
	target.origin = Vector2i(11, 10)
	target.size = s.data.building_size(target.kind)
	target.owner = Unit.OWNER_RIVAL
	target.init_hp(s.data)
	s.state.buildings[target.id] = target
	s.state.update_visions(s.data)
	var hp_before: int = target.hp

	assert_true(s.order_attack_building([attacker.id] as Array[int], target.id)["ok"])
	_tick(s)
	assert_eq(target.hp, hp_before - 4 * s.data.damage(attacker.attack, target.armor))
	assert_eq(attacker.order.target_building_id, target.id)


func test_villager_can_be_ordered_to_attack() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(10, 10))
	var r := _add(s, "clubman", Vector2i(11, 10), "rival")
	s.state.vision.update(s.state, s.data)
	r.attack = 0
	assert_true(s.order_attack([v.id], r.id)["ok"])
	var ev: Array[Dictionary] = _tick(s)
	assert_true(ev.any(func(e: Dictionary) -> bool: return e["type"] == "attacked" and e["attacker_id"] == v.id and e["damage"] == 2),
		"el aldeano golpea al cerrar la ronda con su ataque (3), y el otro se defiende")


func test_walks_and_strikes_in_the_same_turn_when_movement_is_left() -> void:
	var d: Array = _duel(4) # distancia 4: 3 pasos y le sobra 1
	var s: GameSession = d[0]
	s.order_attack([d[1].id], d[2].id)
	assert_true(TurnResolver._cheb((d[1] as Unit).pos, (d[2] as Unit).pos) <= 1, "quedan a alcance")
	assert_eq((d[2] as Unit).hp, (d[2] as Unit).max_hp - 4 * 8, "4 lanceros: 8 − armadura 0 cada uno")


func test_arriving_with_all_movement_spent_strikes_in_the_same_turn() -> void:
	# #243: se acabó "golpea solo si le sobra movimiento": llegar con 4 de 4 casillas golpea igual.
	var s := _session()
	var sp := _add(s, "spearman", Vector2i(10, 10))
	var r := _add(s, "clubman", Vector2i(15, 10), "rival")
	s.state.vision.update(s.state, s.data)
	s.order_attack([sp.id], r.id)
	r.attack = 0 # el garrotero no se mueve ni golpea: solo importa el lancero
	_tick(s)
	assert_eq(TurnResolver._cheb(sp.pos, r.pos), 1, "4 pasos y queda adyacente")
	assert_eq(r.hp, r.max_hp - 4 * 8, "y golpea en el turno en que entra a alcance")


func test_chases_far_target_over_several_turns() -> void:
	var s := _session()
	var sp := _add(s, "spearman", Vector2i(10, 10))
	var r := _add(s, "clubman", Vector2i(30, 10), "rival")
	r.attack = 0
	s.state.vision.update(s.state, s.data)
	# Fuera de la visión (5) del garrotero: no se mueve; el lancero le persigue.
	s.state.vision.explored.fill(1)
	s.state.vision.visible.fill(1)
	s.order_attack([sp.id], r.id)
	_tick(s)
	assert_eq(sp.pos.x, 14)
	assert_eq(r.hp, r.max_hp)
	for i in 3:
		_tick(s)
	assert_eq(r.hp, r.max_hp)
	_tick(s)
	assert_true(r.hp < r.max_hp, "tras acercarse, golpea")
	assert_true(not sp.order.is_active(), "tras pegar se decide otra vez a quién atacar")


func test_attacks_until_the_target_dies_then_goes_idle() -> void:
	var d: Array = _duel(1)
	var s: GameSession = d[0]
	var sp: Unit = d[1]
	var r: Unit = d[2]
	r.attack = 0
	var turns: int = 0
	while not r.dead and turns < 10:
		s.order_attack([sp.id], r.id)
		turns += 1
		if not r.dead:
			assert_true(not sp.order.is_active(), "cada turno se decide otra vez")
			_tick(s)
	assert_true(r.dead, "el garrotero muere")
	assert_eq(turns, 3, "80 de vida: 32 y luego, defendiéndose, 24")
	assert_true(not sp.order.is_active(), "la orden se da por cumplida en cuanto muere")
	_tick(s)
	assert_true(not sp.order.is_active(), "orden completada")
	assert_eq(sp.state, Unit.State.IDLE)
	assert_true(not s.state.units.has(r.id), "el muerto desaparece")


func test_another_order_stops_the_attack() -> void:
	var d: Array = _duel(1)
	var s: GameSession = d[0]
	var sp: Unit = d[1]
	var r: Unit = d[2]
	s.order_attack([sp.id], r.id)
	assert_eq(r.hp, r.max_hp - 4 * 8)
	r.attack = 0
	_tick(s)
	s.order_move([sp.id], Vector2i(10, 20))
	assert_eq(sp.order.type, Order.TYPE_MOVE)
	assert_true(sp.pos.y > 10, "se va")


func test_target_killed_by_someone_else_completes_the_order() -> void:
	var d: Array = _duel(6)
	var s: GameSession = d[0]
	s.state.vision.visible.fill(1)
	var sp: Unit = d[1]
	var r: Unit = d[2]
	s.order_attack([sp.id], r.id)
	r.dead = true
	_tick(s)
	assert_true(not sp.order.is_active())


func test_attack_resolution_is_deterministic_and_survives_save_and_load() -> void:
	var d: Array = _duel(8)
	var s: GameSession = d[0]
	s.state.vision.visible.fill(1)
	s.order_attack([d[1].id], d[2].id)
	_tick(s)
	var saved: Dictionary = s.state.to_dict()
	var loaded: GameState = GameState.from_dict(saved, s.data)
	assert_true(loaded != null)
	assert_eq((loaded.units[d[1].id] as Unit).order.target_unit_id, d[2].id, "el objetivo se guarda")
	for i in 3:
		tick(s)
		play(loaded, s.data)
	assert_eq(loaded.to_dict(), s.state.to_dict(), "cargar a mitad no cambia el resultado")


func test_plan_shows_target_and_whether_it_hits() -> void:
	var d: Array = _duel(4)
	var s: GameSession = d[0]
	later(s, func() -> void: s.order_attack([d[1].id], d[2].id))
	var before: Dictionary = s.state.to_dict()
	var plan: Dictionary = TurnResolver.preview_unit(s.state, s.data, d[1].id)
	assert_eq(s.state.to_dict(), before, "el plan no toca el estado")
	assert_true(plan["target"] != null)
	assert_eq(plan["target"]["pos"], Vector2i(14, 10))
	assert_true(plan["target"]["hits"], "se acerca y le sobra movimiento: golpea este turno")
	assert_eq((plan["turn"] as Array).size(), 3)


func test_plan_target_far_away_does_not_hit_yet() -> void:
	var s := _session()
	var sp := _add(s, "spearman", Vector2i(10, 10))
	var r := _add(s, "clubman", Vector2i(30, 10), "rival")
	s.state.vision.update(s.state, s.data)
	s.state.vision.visible.fill(1)
	later(s, func() -> void: s.order_attack([sp.id], r.id))
	var plan: Dictionary = TurnResolver.preview_unit(s.state, s.data, sp.id)
	assert_true(plan["target"] != null)
	assert_true(not plan["target"]["hits"])
	assert_true(not (plan["rest"] as Array).is_empty() or not (plan["turn"] as Array).is_empty())


func test_plan_without_attack_order_has_no_target() -> void:
	var s := _session()
	var sp := _add(s, "spearman", Vector2i(10, 10))
	s.order_move([sp.id], Vector2i(20, 10))
	assert_true(TurnResolver.preview_unit(s.state, s.data, sp.id)["target"] == null)


func test_died_event_carries_owner_and_kind() -> void:
	var d: Array = _duel(1)
	var s: GameSession = d[0]
	(d[2] as Unit).hp = 1
	s.order_attack([d[1].id], d[2].id)
	var events: Array[Dictionary] = _tick(s)
	var died: Array = events.filter(func(e: Dictionary) -> bool: return e["type"] == "died")
	assert_eq(died.size(), 1)
	assert_eq(died[0]["kind"], "clubman")
	assert_eq(died[0]["owner"], "rival")
	assert_true((d[2] as Unit).dead, "muere en el turno en que llega a cero")
	assert_true(not s.state.units.has((d[2] as Unit).id), "se retira al empezar el turno siguiente")


func _cell_to_world(c: Vector2i) -> Vector2:
	return Vector2(c.x * 10, c.y * 10)


func test_animator_plays_strike_facing_the_target() -> void:
	var d: Array = _duel(1)
	var s: GameSession = d[0]
	s.order_attack([d[1].id], d[2].id)
	var events: Array[Dictionary] = _tick(s)
	var a := TurnAnimator.build(events, _cell_to_world, "normal", 2.0)
	var id: int = d[1].id
	assert_true(a.has_unit(id))
	a.advance(a.duration)
	assert_eq(a.anim_of(id), "attack")
	assert_eq(a.strike_facing_of(id), Vector2i(1, 0), "mira hacia el garrotero")


func test_animator_plays_death_in_the_turn_the_unit_is_killed() -> void:
	var d: Array = _duel(1)
	var s: GameSession = d[0]
	(d[2] as Unit).hp = 1
	var rid: int = d[2].id
	s.order_attack([d[1].id], rid)
	var events: Array[Dictionary] = _tick(s)
	var a := TurnAnimator.build(events, _cell_to_world, "normal", 2.0)
	assert_true(a.has_unit(rid), "la muerte se anima en el mismo turno del golpe")
	a.advance(a.duration)
	assert_eq(a.anim_of(rid), "die")
	assert_true(a.duration > 0.0)


func test_attack_and_die_sheets_fall_back_to_idle() -> void:
	var c := ArtCatalog.new()
	var entry: Dictionary = {"sheet": "res://assets/art/unit/spearman_idle.png", "frame_size": [64, 72], "frames": 2,
		"fps": 2.0, "loop": true, "directions": 8, "anchor": [32, 56]}
	assert_true(c.load_entries({"unit/villager_idle": entry, "unit/spearman_idle": entry, "unit/spearman_attack": entry}))
	assert_eq(VisualState.unit_sheet("spearman", "attack", c), "unit/spearman_attack")
	assert_eq(VisualState.unit_sheet("spearman", "die", c), "unit/spearman_idle", "sin hoja de muerte: quieto")
	assert_eq(VisualState.unit_sheet("clubman", "attack", c), "unit/villager_idle")
	assert_eq(VisualState.unit_sheet("villager", "die", c), "unit/villager_idle")


func test_real_catalog_has_spearman_attack_and_die() -> void:
	var c := ArtCatalog.new()
	c.load_file("res://assets/art/catalog.json")
	assert_true(c.has_entry("unit/spearman_attack"))
	assert_true(c.has_entry("unit/spearman_die"))
	assert_eq(VisualState.unit_sheet("spearman", "die", c), "unit/spearman_die")
