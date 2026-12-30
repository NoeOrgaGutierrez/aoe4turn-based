extends "res://tests/base_test.gd"
## Mecánicas y unidades propias de ingleses y japoneses (docs/diseño/civilizaciones.md).


func _data() -> GameData:
	var data := GameData.new()
	assert_true(data.load_all(), str(data.errors))
	return data


func _state(civ: String) -> GameState:
	var s := GameState.new()
	s.map = GameMap.create(40, 40)
	s.civs = {"player": civ, "rival": "rus"}
	s.stocks = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	return s


func _unit(s: GameState, data: GameData, kind: String, pos: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.new_id(), kind, pos, data)
	u.owner = owner
	s.units[u.id] = u
	return u


func _building(s: GameState, data: GameData, kind: String, origin: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.new_id()
	b.kind = kind
	b.origin = origin
	b.size = data.building_size(kind)
	b.init_hp(data)
	s.buildings[b.id] = b
	s.rebuild_occupancy()
	return b


func test_ingleses_la_alarma_vale_cerca_del_centro_urbano() -> void:
	var data := _data()
	var s := _state("inglaterra")
	var tc := _building(s, data, "town_center", Vector2i(10, 10))
	var near := _unit(s, data, "clubman", Vector2i(16, 11))
	var far := _unit(s, data, "clubman", Vector2i(17, 11))
	assert_eq(UnitTraits.attack_of(s, data, near), 8, "a 4 casillas")
	assert_eq(UnitTraits.attack_of(s, data, far), 7, "a 5 casillas")
	tc.hp = 0
	assert_eq(UnitTraits.attack_of(s, data, near), 7, "en ruinas no da la alarma")


func test_casaca_roja_pega_mas_junto_a_otro() -> void:
	var data := _data()
	var s := _state("inglaterra")
	var a := _unit(s, data, "redcoat", Vector2i(5, 5))
	assert_eq(UnitTraits.attack_of(s, data, a), 16)
	_unit(s, data, "redcoat", Vector2i(6, 6))
	_unit(s, data, "redcoat", Vector2i(5, 6))
	assert_eq(UnitTraits.attack_of(s, data, a), 17, "dos compañeros no suman dos veces")


func test_japoneses_la_granja_rinde_mas_junto_al_centro_urbano() -> void:
	var data := _data()
	var s := _state("japon")
	_building(s, data, "town_center", Vector2i(10, 10))
	var near := _building(s, data, "farm", Vector2i(15, 10))
	var far := _building(s, data, "farm", Vector2i(16, 20))
	assert_eq(TurnResolver.farm_permille(s, data, near), 1100)
	assert_eq(TurnResolver.farm_permille(s, data, far), 1000)
	s.ages["player"] = 6
	assert_eq(TurnResolver.farm_permille(s, data, near), 1350)
	var worker := _unit(s, data, "villager", Vector2i(16, 11))
	var o := Order.new()
	o.type = Order.TYPE_FARM
	o.target_building_id = near.id
	worker.order = o
	for i in 2:
		play(s, data)
	assert_eq(worker.carry_amount, 56, "dos turnos de cuatro a 5, con +35 % y +4 %: 4 × 14")


func test_japoneses_la_casa_recibe_comida_y_el_campamento_investiga() -> void:
	var data := _data()
	var s := _state("japon")
	s.ages["player"] = 2
	var house := _building(s, data, "house", Vector2i(5, 5))
	var camp := _building(s, data, "mining_camp", Vector2i(10, 5))
	var mods := s.mods_of("player", data)
	assert_true(mods.accepts_type("house", "food"))
	assert_true(not mods.accepts_type("house", "wood"))
	assert_true(Progress.available_techs(s, data, house).is_empty(), "sin cola no investiga")
	assert_eq(Progress.can_research(s, data, camp, "melee_1"), "")
	s.civs["player"] = "rus"
	assert_eq(Progress.can_research(s, data, camp, "melee_1"), "wrong_building")
	assert_true(not s.mods_of("player", data).accepts_type("house", "food"))


func test_samurai_desvia_solo_el_primer_golpe() -> void:
	var data := _data()
	var s := _state("japon")
	var samurai := _unit(s, data, "samurai", Vector2i(5, 5))
	samurai.hp = 60
	for pos in [Vector2i(4, 5), Vector2i(6, 5)]:
		var foe := _unit(s, data, "swordsman", pos, "rival")
		var o := Order.new()
		o.type = Order.TYPE_ATTACK
		o.target_unit_id = samurai.id
		o.target_pos = samurai.pos
		foe.order = o
	var hit: int = data.damage_vs("swordsman", 11, "samurai", samurai.armor) * 4 # cada escuadra pega con sus cuatro
	s.ai.clear()
	var g := GameSession.new()
	g.data = data
	g.state = s
	TroopTurns.finish(s, data, "rival")
	assert_eq(samurai.hp, 60 - hit - hit / 2)


func test_samurai_vuelve_a_desviar_en_el_turno_siguiente() -> void:
	var data := _data()
	var s := _state("japon")
	var samurai := _unit(s, data, "samurai", Vector2i(5, 5))
	assert_eq(UnitTraits.parry(data, samurai), 0.5)
	UnitTraits.deflect(data, [{"unit": samurai, "damage": 10, "step": 0}] as Array[Dictionary])
	assert_eq(UnitTraits.parry(data, samurai), 1.0, "ya ha desviado el de este turno")
	assert_true(Unit.from_dict(JSON.parse_string(JSON.stringify(samurai.to_dict()))).parried, "se guarda")
	TroopTurns.begin(s, data, "player")
	assert_eq(UnitTraits.parry(data, samurai), 0.5)
