extends "res://tests/base_test.gd"
## Combate (#220, parte 1): vida, daño, muerte, ruinas y ataque automático de las unidades militares.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _house(s: GameSession, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "house"
	b.size = Vector2i(2, 2)
	b.origin = at
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func test_everything_has_hp_from_data() -> void:
	var d := GameData.new()
	d.load_all()
	for k in d.units:
		assert_true(d.max_hp(k) > 0, "unidad %s con vida" % k)
	for k in d.buildings:
		assert_true(d.max_hp(k) > 0, "edificio %s con vida" % k)
	assert_eq(d.max_hp("villager"), 12)
	assert_eq(d.max_hp("town_center"), 1000)


func test_damage_formula_with_minimum() -> void:
	var d := GameData.new()
	d.load_all()
	assert_eq(d.damage(8, 1), 7)
	assert_eq(d.damage(6, 0), 6)
	assert_eq(d.damage(1, 3), d.min_damage())
	assert_eq(d.damage(3, 3), d.min_damage())


func test_new_units_and_buildings_start_at_full_hp() -> void:
	var s := GameSession.new()
	s.new_game(5)
	for u: Unit in s.state.units.values():
		assert_eq(u.hp, u.max_hp)
		assert_true(u.owner in ["player", "rival", "neutral"], "dueño válido para %s" % u.kind)
		if u.kind in ["raider", "wolf"]:
			assert_eq(u.owner, "neutral", "%s es neutral" % u.kind)
		else:
			assert_true(u.owner in ["player", "rival"], "el resto es de un jugador")
	for b: Building in s.state.buildings.values():
		assert_eq(b.hp, s.state.mods_of(b.owner, s.data).building_hp(b.kind, s.data.max_hp(b.kind)))


func test_raider_attacks_adjacent_villager() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(10, 10))
	var r := _add(s, "raider", Vector2i(11, 10), "neutral")
	var events: Array[Dictionary] = TurnResolver.resolve(s.state, s.data)
	assert_eq(v.hp, v.max_hp - 6)
	assert_eq(r.hp, r.max_hp, "el aldeano no se defiende solo")
	var hit: bool = false
	for ev in events:
		if ev["type"] == "attacked" and ev["victim_id"] == v.id and ev["attacker_id"] == r.id:
			hit = true
	assert_true(hit, "evento attacked")


func test_raider_walks_and_attacks_in_same_turn() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(10, 10))
	var r := _add(s, "raider", Vector2i(14, 10), "neutral")
	TurnResolver.resolve(s.state, s.data)
	assert_eq(r.pos.x, 11, "se acerca hasta quedar adyacente")
	assert_eq(v.hp, v.max_hp - 6, "y golpea en el mismo turno")


func test_raider_ignores_enemy_beyond_vision() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(10, 10))
	var r := _add(s, "raider", Vector2i(20, 10), "neutral")
	TurnResolver.resolve(s.state, s.data)
	assert_eq(r.pos, Vector2i(20, 10))
	assert_eq(v.hp, v.max_hp)


func test_villager_does_not_attack_on_its_own() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(10, 10))
	var r := _add(s, "raider", Vector2i(11, 10), "neutral")
	TurnResolver.resolve(s.state, s.data)
	assert_eq(r.hp, r.max_hp)
	assert_eq(v.pos, Vector2i(10, 10))


func test_no_friendly_fire() -> void:
	var s := _session()
	var a := _add(s, "raider", Vector2i(10, 10), "neutral")
	var b := _add(s, "raider", Vector2i(11, 10), "neutral")
	TurnResolver.resolve(s.state, s.data)
	assert_eq(a.hp, a.max_hp)
	assert_eq(b.hp, b.max_hp)


func test_simultaneous_kill_both_die() -> void:
	var s := _session()
	var a := _add(s, "raider", Vector2i(10, 10), "player")
	var b := _add(s, "raider", Vector2i(11, 10), "neutral")
	a.hp = 5
	b.hp = 5
	TurnResolver.resolve(s.state, s.data)
	assert_true(a.dead and b.dead, "los dos mueren en el mismo turno")
	assert_eq(a.hp, 0)


func test_order_by_id_gives_no_advantage() -> void:
	var s := _session()
	var low := _add(s, "raider", Vector2i(10, 10), "player")
	var high := _add(s, "raider", Vector2i(11, 10), "neutral")
	low.hp = 6
	TurnResolver.resolve(s.state, s.data)
	assert_true(low.dead, "el de id menor, con vida justa, muere")
	assert_eq(high.hp, high.max_hp - 6, "pero el golpe del muerto cuenta igualmente")


func test_dead_unit_disappears_next_turn_and_does_not_count() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(10, 10))
	_add(s, "raider", Vector2i(11, 10), "neutral")
	v.hp = 3
	var events: Array[Dictionary] = TurnResolver.resolve(s.state, s.data)
	assert_true(v.dead)
	var killed: bool = false
	var died: bool = false
	for ev in events:
		killed = killed or ev["type"] == "killed"
		died = died or (ev["type"] == "died" and ev["victim_id"] == v.id)
	assert_true(killed, "evento killed")
	assert_true(died, "evento died en el turno en que llega a cero")
	assert_true(s.state.units.has(v.id), "permanece en el estado hasta terminar la animación")
	assert_eq(Population.current(s.state), 0, "el muerto ya no cuenta para la población")
	s.state.vision.update(s.state, s.data)
	assert_true(not (s.state.vision.is_visible(Vector2i(10, 10))), "ni ve")
	var ev2: Array[Dictionary] = TurnResolver.resolve(s.state, s.data)
	assert_true(not (s.state.units.has(v.id)), "desaparece al empezar el turno siguiente")
	died = false
	for ev in ev2:
		died = died or (ev["type"] == "died" and ev["victim_id"] == v.id)
	assert_true(not died, "no repite la animación el turno siguiente")


func test_dead_unit_drops_cargo_and_stops_acting() -> void:
	var s := _session()
	var v := _add(s, "villager", Vector2i(10, 10))
	_add(s, "raider", Vector2i(11, 10), "neutral")
	v.hp = 1
	v.carry_type = "wood"
	v.carry_amount = 5
	s.order_move([v.id], Vector2i(20, 10))
	TurnResolver.resolve(s.state, s.data)
	assert_eq(v.carry_amount, 0)


func test_attacked_villager_keeps_working() -> void:
	var s := _session()
	var tree := ResourceNode.new()
	tree.id = s.state.new_id()
	tree.type = "wood"
	tree.pos = Vector2i(14, 10)
	tree.remaining = 100
	s.state.resources[tree.id] = tree
	s.state.rebuild_occupancy()
	reveal_all(s.state)
	var v := _add(s, "villager", Vector2i(12, 10))
	s.order_gather([v.id], tree.id)
	_add(s, "raider", Vector2i(12, 11), "neutral")
	TurnResolver.resolve(s.state, s.data)
	assert_eq(v.order.type, Order.TYPE_GATHER)
	assert_true(v.order.is_active(), "sigue con su orden")
	assert_true(v.hp < v.max_hp)


func test_neutral_units_do_not_count_or_see() -> void:
	var s := _session()
	_add(s, "raider", Vector2i(30, 30), "neutral")
	s.state.vision.update(s.state, s.data)
	assert_eq(Population.current(s.state), 0)
	assert_true(not (s.state.vision.is_explored(Vector2i(30, 30))), "no ve por el jugador")


func test_player_military_attacks_neutral_automatically() -> void:
	var s := _session()
	var mine := _add(s, "raider", Vector2i(10, 10), "player")
	var foe := _add(s, "raider", Vector2i(13, 10), "neutral")
	TurnResolver.resolve(s.state, s.data)
	assert_true(foe.hp < foe.max_hp and mine.hp < mine.max_hp, "se golpean")


func test_auto_attack_keeps_existing_order() -> void:
	var s := _session()
	var mine := _add(s, "raider", Vector2i(10, 10), "player")
	_add(s, "raider", Vector2i(11, 10), "neutral")
	s.order_move([mine.id], Vector2i(10, 20))
	TurnResolver.resolve(s.state, s.data)
	assert_eq(mine.order.type, Order.TYPE_MOVE)
	assert_true(mine.pos.y > 10, "sigue su orden de mover")


func test_picks_nearest_then_lowest_id() -> void:
	var s := _session()
	var r := _add(s, "raider", Vector2i(10, 10), "neutral")
	var far := _add(s, "villager", Vector2i(10, 14))
	var near := _add(s, "villager", Vector2i(10, 12))
	TurnResolver.resolve(s.state, s.data)
	assert_true(near.hp < near.max_hp, "ataca al más cercano")
	assert_eq(far.hp, far.max_hp)
	assert_true(r.pos.y >= 11)


func test_raider_attacks_building_only_without_units_in_sight() -> void:
	var s := _session()
	var h := _house(s, Vector2i(10, 10))
	var r := _add(s, "raider", Vector2i(12, 10), "neutral")
	TurnResolver.resolve(s.state, s.data)
	assert_eq(h.hp, 300 - (6 - 3), "daño = ataque − armadura del edificio")
	var v := _add(s, "villager", Vector2i(13, 11))
	TurnResolver.resolve(s.state, s.data)
	assert_true(v.hp < v.max_hp, "con una unidad a la vista prefiere la unidad")
	assert_eq(r.owner, "neutral")


func test_building_at_zero_hp_is_ruined_and_stops_working() -> void:
	var s := _session()
	var b := _house(s, Vector2i(10, 10))
	b.complete = true
	b.queue.append({"unit_kind": "villager", "cost": {"food": 50}, "remaining": 2})
	var maximum_before: int = Population.maximum(s.state, s.data)
	b.hp = 2
	_add(s, "raider", Vector2i(12, 10), "neutral")
	var events: Array[Dictionary] = TurnResolver.resolve(s.state, s.data)
	assert_true(b.is_ruined())
	assert_eq(b.hp, 0)
	assert_true(b.queue.is_empty(), "la cola se pierde")
	assert_true(Population.maximum(s.state, s.data) < maximum_before, "sin población")
	assert_eq(Building.can_queue(s.state, s.data, b, "villager"), "ruined")
	var ruined: int = 0
	for ev in events:
		if ev["type"] == "ruined":
			ruined += 1
	assert_eq(ruined, 1)
	assert_true(s.state.map.blocked.has(Vector2i(10, 10)) or not s.state.map.is_walkable(Vector2i(10, 10)),
		"sigue ocupando su huella")
	var again: Array[Dictionary] = TurnResolver.resolve(s.state, s.data)
	for ev in again:
		assert_true(ev["type"] != "attacked", "nadie ataca unas ruinas")


func test_ruined_building_is_not_a_depot() -> void:
	var s := _session()
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.kind = "town_center"
	tc.size = Vector2i(3, 3)
	tc.origin = Vector2i(10, 10)
	tc.init_hp(s.data)
	s.state.buildings[tc.id] = tc
	assert_true(TurnResolver._depots(s.state, s.data, "wood", "player") == ([tc] as Array[Building]))
	tc.hp = 0
	assert_true(TurnResolver._depots(s.state, s.data, "wood", "player").is_empty())


func test_combat_is_deterministic_and_survives_save_load() -> void:
	var a := _session()
	var b := _session()
	for s in [a, b]:
		_add(s, "villager", Vector2i(10, 10))
		_add(s, "villager", Vector2i(10, 12))
		_add(s, "raider", Vector2i(14, 11), "neutral")
	for i in 3:
		TurnResolver.resolve(a.state, a.data)
	TurnResolver.resolve(b.state, b.data)
	var copy: GameState = GameState.from_dict(b.state.to_dict(), b.data)
	for i in 2:
		TurnResolver.resolve(b.state, b.data)
		TurnResolver.resolve(copy, b.data)
	assert_eq(JSON.stringify(b.state.to_dict()), JSON.stringify(copy.to_dict()), "guardar y cargar no cambia el combate")
	assert_eq(JSON.stringify(a.state.to_dict()), JSON.stringify(b.state.to_dict()), "mismo resultado")
	assert_eq(a.state.units[2].hp, b.state.units[2].hp)


# --- Parte 5: campamentos y correa (leash) ---

func _camp_raider(s: GameSession, at: Vector2i) -> Unit:
	var r := _add(s, "raider", at, "neutral")
	r.home = at
	return r


func test_raider_idle_at_camp_stays_still_without_enemies() -> void:
	var s := _session()
	var r := _camp_raider(s, Vector2i(20, 20))
	TurnResolver.resolve(s.state, s.data)
	assert_eq(r.pos, Vector2i(20, 20))


func test_raider_attacks_enemy_that_enters_its_vision() -> void:
	var s := _session()
	var r := _camp_raider(s, Vector2i(20, 20))
	var l := _add(s, "spearman", Vector2i(20, 24))
	TurnResolver.resolve(s.state, s.data)
	assert_true(r.pos != Vector2i(20, 20), "sale a por el lancero")
	assert_true(l.hp < l.max_hp or r.hp < r.max_hp or maxi(absi(r.pos.x - l.pos.x), absi(r.pos.y - l.pos.y)) <= 1,
		"se acerca y golpea")


func test_raider_does_not_chase_beyond_leash_and_goes_back() -> void:
	var s := _session()
	var leash: int = int(s.data.raider_camps()["leash"])
	var r := _camp_raider(s, Vector2i(10, 10))
	# Un aldeano fuera de la correa pero dentro de la visión: se ignora.
	var v := _add(s, "villager", Vector2i(10 + leash + 1, 10))
	r.pos = Vector2i(10 + leash, 10)
	TurnResolver.resolve(s.state, s.data)
	assert_eq(v.hp, v.max_hp, "no le ataca fuera de la correa")
	assert_true(r.pos.x < 10 + leash, "vuelve hacia su puesto")
	for i in 4:
		TurnResolver.resolve(s.state, s.data)
	assert_eq(r.pos, Vector2i(10, 10), "acaba en su puesto, quieto")


func test_raider_returns_when_enemy_is_gone() -> void:
	var s := _session()
	var r := _camp_raider(s, Vector2i(10, 10))
	var l := _add(s, "spearman", Vector2i(14, 10))
	TurnResolver.resolve(s.state, s.data)
	l.dead = true
	TurnResolver.resolve(s.state, s.data)
	for i in 3:
		TurnResolver.resolve(s.state, s.data)
	assert_eq(r.pos, Vector2i(10, 10), "vuelve al puesto al perder al enemigo")


func test_idle_player_spearman_attacks_raider_in_vision_but_villager_does_not() -> void:
	var s := _session()
	var r := _camp_raider(s, Vector2i(20, 20))
	var l := _add(s, "spearman", Vector2i(20, 25))
	var v := _add(s, "villager", Vector2i(30, 30))
	_add(s, "raider", Vector2i(32, 30), "neutral").home = Vector2i(40, 40) # lejos de su puesto, no ataca
	var before: Vector2i = v.pos
	TurnResolver.resolve(s.state, s.data)
	assert_true(r.hp < r.max_hp, "el lancero inactivo golpea al saqueador sin recibir orden")
	assert_true(l.order == null or not l.order.is_active(), "y no se le cambia la orden")
	assert_eq(v.pos, before, "el aldeano inactivo no ataca ni huye")


func test_home_roundtrips_in_save() -> void:
	var s := _session()
	var r := _camp_raider(s, Vector2i(20, 21))
	var copy: GameState = GameState.from_dict(s.state.to_dict(), s.data)
	assert_eq((copy.units[r.id] as Unit).home, Vector2i(20, 21))
