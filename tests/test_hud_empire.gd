extends "res://tests/base_test.gd"
## Información de la HUD sobre todo el imperio: puntuación, producción, grupos de control y novedades del turno.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	return s


func _unit(s: GameSession, kind: String, owner: String = "player", at := Vector2i(5, 5)) -> Unit:
	var u: Unit = Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _building(s: GameSession, kind: String, owner: String = "player") -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.owner = owner
	b.hp = 100
	b.max_hp = 100
	b.complete = true
	b.effort = 10
	s.state.buildings[b.id] = b
	return b


func test_score_adds_economy_army_and_empire() -> void:
	var s: GameSession = _session()
	assert_eq(Score.of(s.state, s.data, "player"), {"economy": 0, "army": 0, "empire": 0, "total": 0})
	s.state.stats["player"]["gathered"]["wood"] = 205
	s.state.stats["player"]["killed"] = 2
	s.state.ages["player"] = 3
	_building(s, "house") # 50 de madera
	_unit(s, "villager")
	_unit(s, "spearman", "rival")
	assert_eq(Score.of(s.state, s.data, "player"), {"economy": 20, "army": 20, "empire": 205, "total": 245})
	var foe: Dictionary = Score.of(s.state, s.data, "rival")
	assert_true(int(foe["army"]) > 0, "sus tropas cuentan")
	assert_eq(foe["total"], foe["army"])


func test_score_ignores_what_is_unfinished_or_lost() -> void:
	var s: GameSession = _session()
	_building(s, "house").complete = false
	_building(s, "house").hp = 0
	_unit(s, "spearman").dead = true
	assert_eq(Score.of(s.state, s.data, "player")["total"], 0)


func test_score_details_only_for_oneself() -> void:
	var s: GameSession = _session()
	var points: Dictionary = Score.of(s.state, s.data, "rival")
	assert_true(Hud.score_help(s.state, s.data, "player", "player", points).contains("Ejército"))
	assert_true(not Hud.score_help(s.state, s.data, "rival", "player", points).contains("Ejército"), "delataría lo que esconde la niebla")


func test_empire_queue_joins_same_kind() -> void:
	var s: GameSession = _session()
	var one: Building = _building(s, "barracks")
	var two: Building = _building(s, "barracks")
	var total: int = s.state.mods_of("player", s.data).train_turns("spearman")
	one.queue = [{"unit_kind": "spearman", "cost": {}, "remaining": total}, {"unit_kind": "spearman", "cost": {}, "remaining": total}]
	two.queue = [{"unit_kind": "spearman", "cost": {}, "remaining": 1}]
	_building(s, "barracks", "rival").queue = [{"unit_kind": "archer", "cost": {}, "remaining": 1}]
	var site: Building = _building(s, "house")
	site.complete = false
	site.progress = 5
	var list: Array[Dictionary] = EmpireQueue.entries(s.state, s.data, "player")
	assert_eq(list.map(func(e: Dictionary) -> Array: return [e["id"], e["count"], e["turns"]]), [["unit:spearman", 3, 1], ["work:house", 1, 0]])
	assert_eq(list[0]["ids"], [two.id, one.id] as Array[int], "primero, donde antes sale")
	assert_eq(list[1]["progress"], 0.5)
	assert_true(String(list[1]["description"]).contains("Nadie"), "obra sin aldeanos")


func test_group_bar_rows() -> void:
	var s: GameSession = _session()
	var a: Unit = _unit(s, "spearman")
	var b: Unit = _unit(s, "archer")
	var c: Unit = _unit(s, "archer")
	var made := ControlGroups.new()
	made.assign(2, [a.id, b.id, c.id] as Array[int], s.state, "player")
	assert_eq(GroupBar.rows(made, s.state, "player"), [{"group": 2, "kind": "archer", "count": 3, "hp": 1.0}] as Array[Dictionary])
	for u in [a, b, c]:
		u.dead = true
	assert_eq(GroupBar.rows(made, s.state, "player").size(), 0, "sin nadie vivo no sale")


func test_turn_news() -> void:
	var s: GameSession = _session()
	var hurt: Unit = _unit(s, "spearman")
	var fallen: Unit = _unit(s, "archer")
	fallen.dead = true
	var born: Unit = _unit(s, "villager")
	var foe: Unit = _unit(s, "horseman", "rival", Vector2i(9, 9))
	var home: Building = _building(s, "house")
	var events: Array[Dictionary] = [
		{"type": "attacked", "attacker_id": foe.id, "victim_id": hurt.id, "damage": 2},
		{"type": "attacked", "attacker_id": foe.id, "victim_id": hurt.id, "damage": 2},
		{"type": "attacked", "attacker_id": foe.id, "building_id": home.id, "damage": 2},
		{"type": "attacked", "attacker_id": hurt.id, "victim_id": foe.id, "damage": 99},
		{"type": "died", "victim_id": fallen.id, "kind": "archer", "pos": Vector2i(5, 5), "owner": "player"},
		{"type": "died", "victim_id": foe.id, "kind": "horseman", "pos": Vector2i(9, 9), "owner": "rival"},
		{"type": "spawned", "unit_id": born.id, "building_id": home.id, "pos": Vector2i(6, 6)},
		{"type": "built", "building_id": home.id, "kind": "house", "pos": Vector2i(1, 1)},
	]
	var mine: Array[Dictionary] = TurnNews.rows(events, s.state, s.data, "player")
	assert_eq(mine.map(func(r: Dictionary) -> String: return r["text"]), ["{death} %s" % s.data.display_name("archer"),
		"{attack} Te atacan {town_center} 1", "{attack} Te atacan {population} 1", "{death} Enemigos 1",
		"{repair} %s" % s.state.building_name(home, s.data), "{population} +1 %s" % s.data.display_name("villager")])
	assert_eq(TurnNews.danger_cells(mine).size(), 3, "lo malo se señala en el minimapa")
	assert_eq(TurnNews.rows(events, s.state, s.data, "p3").size(), 0, "lo de otros no se cuenta")
