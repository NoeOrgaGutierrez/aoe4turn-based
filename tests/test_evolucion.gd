extends "res://tests/base_test.gd"
## Evolución de tropas (`docs/diseño/evolucion.md`): cada línea avanza solo pagando su mejora, y entonces cambian todas.


func _data() -> GameData:
	var d := GameData.new()
	assert_true(d.load_all(), "datos cargados: %s" % [d.errors])
	return d


func _session(civ: String = "inglaterra", age: int = 3) -> GameSession:
	var s := GameSession.new()
	s.data = _data()
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	s.state.ages["player"] = age
	s.state.civs["player"] = civ
	for t in GameData.RESOURCE_TYPES:
		s.state.stocks[t] = 5000
	add_finished_houses(s.state, 4)
	return s


func _building(s: GameSession, kind: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.origin = at
	b.size = s.data.building_size(kind)
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	return b


func _unit(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.mods_of(owner, s.data).apply_to_unit(u)
	s.state.units[u.id] = u
	return u


## Investiga `tech` en `b` y pasa los turnos que tarda. Devuelve los eventos del último.
func _research(s: GameSession, b: Building, tech: String) -> Array[Dictionary]:
	assert_eq(s.can_research(b.id, tech)["reason"], "", tech)
	assert_true(s.research_tech(b.id, tech))
	var events: Array[Dictionary] = []
	for i in s.data.tech_turns(tech):
		events = TurnResolver.resolve(s.state, s.data)
	assert_true(s.state.has_tech("player", tech))
	return events


func test_cada_linea_tiene_una_tropa_en_cada_edad_desde_que_aparece() -> void:
	var d := _data()
	var lines: Dictionary = {"slinger": ["archer", "crossbowman", "musketeer", "rifleman", "soldier"],
		"clubman": ["spearman", "swordsman", "halberdier", "machine_gunner", "anti_tank"],
		"horseman": ["knight", "cuirassier", "dragoon", "tank"], "catapult": ["cannon", "artillery", "rocket_launcher"]}
	for first: String in lines:
		var at: String = first
		assert_eq(d.evolution_to(first), "", "la primera tropa no pide mejora")
		for next: String in lines[first]:
			assert_eq(d.replaced_by(at), next)
			assert_eq(d.kind_age(next), d.kind_age(at) + 1)
			var tech: String = d.evolution_to(next)
			assert_eq(d.tech_requires(tech), d.evolution_to(at), "un paso detrás de otro")
			assert_eq(d.can_produce(d.tech_building(tech), next), true, "se investiga donde se entrena")
			at = next
		assert_eq(d.replaced_by(at), "")
		assert_eq(d.kind_age(at), 6)


func test_avanzar_de_edad_no_evoluciona_nada() -> void:
	var s := _session("inglaterra", 6)
	var bar := _building(s, "barracks", Vector2i(10, 10))
	var old := _unit(s, "clubman", Vector2i(20, 20))
	s.state.refresh_units("player", s.data)
	assert_eq(old.kind, "clubman")
	assert_eq(s.producible_kinds(bar.id), ["clubman", "slinger"] as Array[String], "si no mejora, sigue con lo de antes")
	assert_eq(s.can_queue(bar.id, "swordsman")["reason"], "evolve")
	assert_eq(s.can_research(bar.id, "evolve_swordsman")["reason"], "requires", "los pasos no se saltan")
	assert_eq(s.can_research(bar.id, "evolve_spearman")["reason"], "", "los atrasados se pueden pagar más tarde")


func test_la_mejora_cambia_todas_las_tropas_de_la_linea() -> void:
	var s := _session()
	var bar := _building(s, "barracks", Vector2i(10, 10))
	var a := _unit(s, "clubman", Vector2i(20, 20))
	var hurt := _unit(s, "clubman", Vector2i(30, 5))
	hurt.hp = hurt.max_hp / 2
	var foe := _unit(s, "clubman", Vector2i(35, 35), "rival")
	var other := _unit(s, "slinger", Vector2i(22, 20))
	hurt.army = 3
	assert_true(s.queue_unit(bar.id, "clubman"))
	bar.queue[0]["remaining"] = 90
	bar.waiting = ["clubman"] as Array[String]
	s.state.stocks["wood"] = 0 # «Repetir» espera y no se mete en la cola
	var changed: Dictionary = {}
	s.state.techs["player"] = ["evolve_spearman"]
	changed = Progress.evolve(s.state, s.data, "player", "spearman")
	assert_eq(changed, {a.id: "clubman", hurt.id: "clubman"})
	assert_eq([a.kind, a.hp, a.attack], ["spearman", 100, 8])
	assert_eq([hurt.kind, hurt.hp, hurt.max_hp, hurt.army], ["spearman", 50, 100, 3], "la misma parte de vida y su ejército")
	assert_eq([foe.kind, other.kind], ["clubman", "slinger"], "ni el enemigo ni las otras líneas")
	assert_eq(String(bar.queue[0]["unit_kind"]), "spearman", "también lo que estaba en cola")
	assert_eq(bar.waiting, ["spearman"] as Array[String])
	assert_eq(s.producible_kinds(bar.id), ["slinger", "spearman"] as Array[String])
	assert_eq(s.can_queue(bar.id, "clubman")["reason"], "superseded")


func test_se_paga_y_ocupa_la_cola_del_edificio_que_la_entrena() -> void:
	var s := _session()
	var ran := _building(s, "archery_range", Vector2i(10, 10))
	var smith := _building(s, "blacksmith", Vector2i(15, 10))
	var u := _unit(s, "slinger", Vector2i(20, 20))
	assert_eq(s.can_research(smith.id, "evolve_archer")["reason"], "wrong_building", "la herrería solo ataque y vida")
	var before: int = s.state.stocks["food"]
	assert_true(s.research_tech(ran.id, "evolve_archer"))
	assert_eq(before - int(s.state.stocks["food"]), 50)
	assert_eq(ran.queue.size(), 1)
	s.cancel_queued(ran.id, 0)
	var events: Array[Dictionary] = _research(s, ran, "evolve_archer")
	assert_eq(u.kind, "archer")
	var done: Array = events.filter(func(e: Dictionary) -> bool: return e["type"] == "researched")
	assert_eq(done[0]["evolved"], {u.id: "slinger"}, "el turno se enseña con lo que eran")


func test_las_propias_ocupan_su_paso_y_siguen_la_linea() -> void:
	var s := _session("inglaterra", 5)
	var ran := _building(s, "archery_range", Vector2i(10, 10))
	var u := _unit(s, "slinger", Vector2i(20, 20))
	var seen: Array[String] = []
	for tech in ["evolve_archer", "evolve_crossbowman", "evolve_musketeer", "evolve_rifleman"]:
		_research(s, ran, tech)
		seen.append(u.kind)
	assert_eq(seen, ["archer", "longbowman", "redcoat", "rifleman"] as Array[String])
	# Las que acompañan a otra (zhuge nu, mangudai...) salen con su paso y también evolucionan.
	var c := _session("china", 4)
	var range_c := _building(c, "archery_range", Vector2i(10, 10))
	c.state.techs["player"] = ["evolve_archer"]
	assert_true(not c.producible_kinds(range_c.id).has("zhuge_nu"))
	c.state.techs["player"] = ["evolve_archer", "evolve_crossbowman"]
	assert_eq(c.producible_kinds(range_c.id), ["crossbowman", "zhuge_nu"] as Array[String])
	var z := _unit(c, "zhuge_nu", Vector2i(20, 20))
	_research(c, range_c, "evolve_musketeer")
	assert_eq(z.kind, "musketeer")


func test_el_triangulo_se_mantiene_en_todas_las_edades() -> void:
	var d := _data()
	for trio: Array in [["spearman", "horseman", "archer"], ["swordsman", "knight", "crossbowman"], ["halberdier", "cuirassier", "musketeer"],
			["machine_gunner", "dragoon", "rifleman"], ["anti_tank", "tank", "soldier"]]:
		for i in 3:
			var winner: String = trio[i]
			var loser: String = trio[(i + 1) % 3]
			assert_true(d.bonus_vs(winner, d.unit_class(loser)) >= 1.5, "%s gana a %s" % [winner, loser])
			assert_eq(d.bonus_vs(loser, d.unit_class(winner)), 1.0, "%s no gana a %s" % [loser, winner])


## Ya no se construye, pero las de partidas guardadas siguen funcionando.
func test_la_fabrica_pide_haber_llegado_al_tanque() -> void:
	var s := _session("inglaterra", 6)
	var f := _building(s, "factory", Vector2i(10, 10))
	assert_eq(s.can_queue(f.id, "tank")["reason"], "evolve")
	s.state.techs["player"] = ["evolve_knight", "evolve_cuirassier", "evolve_dragoon", "evolve_tank"]
	assert_eq(s.can_queue(f.id, "tank")["reason"], "")


func test_el_edificio_solo_ofrece_el_paso_siguiente() -> void:
	var s := _session("inglaterra", 6)
	var ran := _building(s, "archery_range", Vector2i(10, 10))
	s.state.techs["player"] = ["evolve_archer"]
	assert_eq(Progress.available_techs(s.state, s.data, ran), ["evolve_crossbowman"] as Array[String])
	var early := _session("inglaterra", 1)
	var bar := _building(early, "barracks", Vector2i(10, 10))
	assert_eq(Progress.available_techs(early.state, early.data, bar), ["evolve_spearman"] as Array[String], "ni los de edades futuras")
	assert_eq(s.data.tech_name("evolve_crossbowman", "inglaterra"), "Evolución a arqueros largos")
	assert_true(s.data.tech_description("evolve_crossbowman", "inglaterra").contains("arqueros pasan a ser arqueros largos"))


func test_un_guardado_antiguo_conserva_las_tropas_de_su_edad() -> void:
	var s := GameSession.new()
	s.new_game(7)
	s.state.ages["player"] = 3
	var d: Dictionary = s.state.to_dict()
	d["version"] = 7
	var old: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(d)), s.data)
	assert_true(old.has_tech("player", "evolve_crossbowman") and old.has_tech("player", "evolve_knight"))
	assert_true(not old.has_tech("player", "evolve_musketeer") and not old.has_tech("rival", "evolve_archer"))
	assert_eq(old.units.values().filter(func(u: Unit) -> bool: return u.owner == "player" and u.kind == "swordsman").size(), 1)


func test_la_maquina_paga_sus_evoluciones() -> void:
	var s := GameSession.new()
	s.new_game(7)
	var tc: Building = null
	for b: Building in s.state.buildings.values():
		if b.owner == "rival" and b.kind == "town_center":
			tc = b
	s.state.ages["rival"] = 2
	var bar := _building(s, "barracks", tc.origin + Vector2i(-6, -6))
	bar.owner = "rival"
	for t in GameData.RESOURCE_TYPES:
		s.state.rival_stocks[t] = 5000
	s.state.rebuild_occupancy()
	RivalAI.play(s)
	assert_true(Progress.tech_queued(s.state, "rival", "evolve_spearman"))


## Hasta la versión 10 había armadura: al abrir una partida así, cada tropa toma la vida de ahora y sigue igual de herida.
func test_guardado_con_armadura_pasa_a_vida() -> void:
	var s := GameSession.new()
	s.new_game(7)
	var u := Unit.create(s.state.new_id(), "swordsman", Vector2i(2, 2), s.data)
	s.state.units[u.id] = u
	s.state.refresh_units(Unit.OWNER_PLAYER, s.data)
	var full: int = u.max_hp
	u.max_hp = 120
	u.hp = 100
	var d: Dictionary = s.state.to_dict()
	d["version"] = 10
	var back := GameState.from_dict(d)
	assert_eq([back.units[u.id].hp, back.units[u.id].max_hp], [full - 20, full])
