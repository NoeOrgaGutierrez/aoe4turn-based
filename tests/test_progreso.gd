extends "res://tests/base_test.gd"


func _data() -> GameData:
	var d := GameData.new()
	assert_true(d.load_all(), "load_all: %s" % str(d.errors))
	return d


func _building(state: GameState, data: GameData, kind: String) -> Building:
	var b := Building.new()
	b.id = state.new_id()
	b.kind = kind
	b.owner = Unit.OWNER_PLAYER
	b.size = data.building_size(kind)
	b.init_hp(data)
	state.buildings[b.id] = b
	return b


func test_avanzar_edad_paga_encola_y_aplica_al_completar() -> void:
	var data := _data()
	var state := GameState.new()
	state.stocks = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	var town_center := _building(state, data, "town_center")
	_building(state, data, "lumber_camp")
	_building(state, data, "barracks")

	assert_eq(Progress.can_advance(state, data, town_center), "")
	assert_true(Progress.advance_age(state, data, town_center))
	assert_eq(state.stocks["food"], 700)
	assert_eq(state.stocks["wood"], 850)
	assert_eq(town_center.queue[0]["age"], 2)
	assert_eq(town_center.queue[0]["remaining"], data.age_turns(2))

	var events: Array[Dictionary] = Progress.complete(state, data, town_center, town_center.queue.pop_front())
	assert_eq(state.age_of(Unit.OWNER_PLAYER), 2)
	assert_eq(events.size(), 1)
	assert_eq(events[0]["type"], "age_advanced")
	assert_eq(Progress.can_advance(state, data, town_center), "requirements")


func test_investigar_forja_actualiza_el_ataque_de_unidades_existentes() -> void:
	var data := _data()
	var state := GameState.new()
	state.ages["player"] = 2
	state.civs["player"] = "valle"
	state.stocks = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	var smithy := _building(state, data, "blacksmith")
	var id: int = state.new_id()
	var unit := Unit.create(id, "clubman", Vector2i.ZERO, data)
	state.units[id] = unit
	var base_attack: int = unit.attack

	assert_eq(Progress.can_research(state, data, smithy, "melee_1"), "")
	assert_true(Progress.research(state, data, smithy, "melee_1"))
	var event: Dictionary = Progress.complete(state, data, smithy, smithy.queue.pop_front())[0]

	assert_eq(event["type"], "researched")
	assert_true(state.has_tech("player", "melee_1"))
	assert_eq(unit.attack, base_attack + 1)
	assert_eq(Progress.can_research(state, data, smithy, "melee_1"), "researched")


func test_civilizacion_y_mejora_aplican_multiplicadores_de_recoleccion() -> void:
	var data := _data()
	var civ: Modifiers = Modifiers.build(data, "valle", 1, [])
	var tech: Modifiers = Modifiers.build(data, "", 1, ["wood_axes"])
	assert_eq(civ.gather_permille("food"), 1150)
	assert_eq(civ.gather_permille("wood"), 1000)
	assert_eq(tech.gather_permille("wood"), 1200)


func test_progreso_ausente_en_guardado_vuelve_a_edad_uno() -> void:
	var state := GameState.new()
	state.progress_from_dict({})
	assert_eq(state.age_of("player"), 1)
	assert_eq(state.age_of("rival"), 1)
	assert_eq(state.civ_of("player"), "")
	assert_true(state.techs_of("player").is_empty())
