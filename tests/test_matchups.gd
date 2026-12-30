extends "res://tests/base_test.gd"
## #221 parte 6: triángulo de ventajas (`class`/`bonus`), tooltips «fuerte contra…» y la IA que elige composición y
## contraataca según lo que ve.


func _game() -> GameSession:
	var s := GameSession.new()
	s.new_game(7)
	s.state.options = TroopTurns.TOGETHER.duplicate()
	s.rival_ai_enabled = false
	return s


func _unit(s: GameSession, kind: String, owner: String, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, pos, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _rival_tc(s: GameSession) -> Building:
	for b: Building in s.state.buildings.values():
		if b.owner == "rival" and b.kind == "town_center":
			return b
	return null


func _rival_building(s: GameSession, kind: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.owner = "rival"
	b.origin = at
	b.size = s.data.building_size(kind)
	b.complete = true
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	return b


func test_datos_de_clase_y_bonus() -> void:
	var d := GameData.new()
	assert_true(d.load_all())
	assert_eq(d.unit_class("spearman"), "spear")
	assert_eq(d.unit_class("archer"), "archer")
	assert_eq(d.unit_class("horseman"), "cavalry")
	assert_eq(d.unit_class("clubman"), "infantry")
	assert_eq(d.bonus_vs("spearman", "cavalry"), 1.5)
	assert_eq(d.bonus_vs("horseman", "archer"), 1.5)
	assert_eq(d.bonus_vs("archer", "spear"), 1.5)
	assert_eq(d.bonus_vs("spearman", "archer"), 1.0, "sin bonus fuera del triángulo")
	assert_eq(d.strong_against("spearman"), ["horseman", "knight", "cuirassier", "dragoon", "tank",
		"royal_knight", "warrior_monk", "khan", "mangudai"] as Array[String])
	assert_eq(d.weak_against("horseman"), ["spearman", "swordsman", "halberdier", "machine_gunner", "anti_tank",
		"samurai", "landsknecht"] as Array[String])


func test_dano_con_bonus_del_triangulo() -> void:
	var d := GameData.new()
	assert_true(d.load_all())
	assert_eq(d.damage_vs("spearman", 8, "horseman", 1), 11, "lancero contra jinete: floor(8×1,5) − 1")
	assert_eq(d.damage_vs("horseman", 9, "archer", 0), 13, "jinete contra arquero")
	assert_eq(d.damage_vs("archer", 5, "spearman", 1), 6, "arquero contra lancero: floor(7,5) − 1")
	assert_eq(d.damage_vs("archer", 5, "horseman", 1), 4, "arquero contra jinete, sin bonus")
	assert_eq(d.damage_vs("horseman", 9, "spearman", 1), 8, "jinete contra lancero, sin bonus")
	assert_eq(d.damage_vs("spearman", 8, "clubman", 0), 8, "los garroteros no tienen clase de triángulo")


func test_el_resolvedor_aplica_el_bonus_a_unidades() -> void:
	var s := _game()
	s.state.civs = {"player": "rus", "rival": "rus"} # sin la alarma de los ingleses
	s.data.buildings["town_center"].erase("defense") # ni dispare el centro urbano
	s.state.units.clear() # que no peguen también los garroteros del principio
	var sp := _unit(s, "spearman", "player", Vector2i(20, 20))
	var hs := _unit(s, "horseman", "rival", Vector2i(21, 20))
	s.state.update_visions(s.data)
	assert_true(s.order_attack([sp.id] as Array[int], hs.id)["ok"])
	var ev: Array[Dictionary] = TurnResolver.resolve(s.state, s.data)
	var dmg: Array[int] = []
	for e in ev:
		if e["type"] == "attacked":
			dmg.append(int(e["damage"]))
	assert_true(4 * 11 in dmg, "cada lancero hace 11 al jinete")
	assert_eq(hs.hp, hs.max_hp - 4 * 11)


func test_sin_bonus_contra_edificios() -> void:
	var s := _game()
	var tc: Building = _rival_tc(s)
	var hs := _unit(s, "horseman", "player", tc.origin + Vector2i(-1, -1))
	s.state.update_visions(s.data)
	s.state.vision.seen_buildings[tc.id] = {"kind": tc.kind, "owner": tc.owner, "origin": tc.origin,
		"size": tc.size, "complete": true, "progress": 0, "effort": 0, "ruined": false}
	var hp0: int = tc.hp
	assert_true(s.order_attack_building([hs.id] as Array[int], tc.id)["ok"])
	TurnResolver.resolve(s.state, s.data)
	assert_eq(hp0 - tc.hp, 2 * s.data.damage(9, 3), "contra edificios, ataque − armadura sin multiplicar")


func test_tooltip_dice_contra_que_es_fuerte() -> void:
	var d := GameData.new()
	assert_true(d.load_all())
	assert_eq(OrderList.matchup_text(d, "spearman"),
		"Fuerte contra jinetes y caballeros (×1,5). Débil contra honderos, arqueros y ballesteros.")
	assert_eq(OrderList.matchup_text(d, "archer"), "Fuerte contra lanceros y espadachines (×1,5). Débil contra jinetes y caballeros.")
	assert_eq(OrderList.matchup_text(d, "horseman"),
		"Fuerte contra honderos, arqueros y ballesteros (×1,5). Débil contra lanceros y espadachines.")
	assert_eq(OrderList.matchup_text(d, "villager"), "")


func test_el_boton_de_entrenar_lleva_el_texto() -> void:
	var s := _game()
	var b: Building
	for x: Building in s.state.buildings.values():
		if x.owner == "player" and x.kind == "town_center":
			b = x
	var barracks := Building.new()
	barracks.id = s.state.new_id()
	barracks.kind = "barracks"
	barracks.owner = "player"
	barracks.origin = b.origin + Vector2i(6, 0)
	barracks.size = s.data.building_size("barracks")
	barracks.complete = true
	barracks.init_hp(s.data)
	s.state.buildings[barracks.id] = barracks
	s.state.ages["player"] = 2
	s.state.techs["player"] = ["evolve_spearman"]
	var entries: Array[Dictionary] = OrderList.for_selection(s.state, s.data, [] as Array[int], barracks.id, false)
	var found: bool = false
	for e in entries:
		if e["id"] == "train:spearman":
			found = true
			assert_true(String(e["description"]).contains("Fuerte contra jinetes"), "descripción: " + String(e["description"]))
	assert_true(found)


## Rival en edad 2, con cuartel, campo de tiro y establo terminados, recursos de sobra y un enemigo a la vista.
func _comp_setup(enemy_kind: String, visible_enemy: bool) -> Array:
	var s := _game()
	s.state.ages["rival"] = 2
	s.state.techs["rival"] = ["evolve_spearman", "evolve_archer"]
	var tc: Building = _rival_tc(s)
	var barr: Building = _rival_building(s, "barracks", tc.origin + Vector2i(-6, -6))
	var arch: Building = _rival_building(s, "archery_range", tc.origin + Vector2i(-10, -6))
	var stab: Building = _rival_building(s, "stable", tc.origin + Vector2i(-6, -10))
	s.state.rival_stocks.merge({"food": 2000, "wood": 2000, "gold": 2000}, true)
	for i in 8:
		var h := _rival_building(s, "house", tc.origin + Vector2i(-14 + 2 * i, 5))
	for i in 3:
		_unit(s, enemy_kind, "player", tc.origin + Vector2i(-3 + i, 3) if visible_enemy else Vector2i(60, 60))
	s.state.turn = 5
	s.state.update_visions(s.data)
	return [s, barr, arch, stab]


func _queued(b: Building) -> Array[String]:
	var out: Array[String] = []
	for q in b.queue:
		out.append(String(q["unit_kind"]))
	return out


func test_ia_contra_lanceros_hace_arqueros_y_no_jinetes() -> void:
	var r: Array = _comp_setup("spearman", true)
	RivalAI.play(r[0])
	assert_true(not _queued(r[2]).is_empty(), "el campo de tiro entrena arqueros")
	assert_true(_queued(r[3]).is_empty(), "no entrena jinetes contra lanceros")


func test_ia_contra_arqueros_hace_jinetes_y_no_lanceros() -> void:
	var r: Array = _comp_setup("archer", true)
	RivalAI.play(r[0])
	assert_true(not _queued(r[3]).is_empty(), "el establo entrena jinetes")
	assert_true(not _queued(r[1]).has("spearman"), "no entrena lanceros: los arqueros los vencen")


func test_ia_contra_jinetes_hace_lanceros_y_no_arqueros() -> void:
	var r: Array = _comp_setup("horseman", true)
	RivalAI.play(r[0])
	assert_true(not _queued(r[1]).is_empty(), "el cuartel entrena lanceros")
	assert_true(_queued(r[2]).is_empty(), "no entrena arqueros: los jinetes los vencen")


func test_ia_no_cambia_por_lo_que_no_ve() -> void:
	var a: Array = _comp_setup("spearman", false)
	var b: Array = _comp_setup("archer", false)
	RivalAI.play(a[0])
	RivalAI.play(b[0])
	for i in [1, 2, 3]:
		assert_eq(_queued(a[i]), _queued(b[i]), "lo que no ve no cambia la composición")
	assert_true(not _queued(a[3]).is_empty(), "sin enemigos a la vista, entrena como siempre (establo)")


func test_ia_contraataca_a_quien_vence() -> void:
	var s := _game()
	for id: int in s.state.units.keys(): # solo el lancero: con más tropas se reparten los golpes para tumbar a uno
		if s.state.units[id].kind == "clubman":
			s.state.units.erase(id)
	var tc: Building = _rival_tc(s)
	var me := _unit(s, "spearman", "rival", tc.origin + Vector2i(-3, -3))
	# Un arquero algo más lejos y un jinete más cerca: el lancero va a por el jinete (11 > 7).
	var arch := _unit(s, "archer", "player", tc.origin + Vector2i(-3, 1))
	var hs := _unit(s, "horseman", "player", tc.origin + Vector2i(-3, 0))
	s.state.update_visions(s.data)
	RivalAI.play(s)
	assert_eq(me.order.target_unit_id, hs.id, "el lancero elige al jinete")
	# El jinete elige al arquero aunque el lancero esté más cerca.
	var s2 := _game()
	var tc2: Building = _rival_tc(s2)
	var h2 := _unit(s2, "horseman", "rival", tc2.origin + Vector2i(-3, -3))
	var sp := _unit(s2, "spearman", "player", tc2.origin + Vector2i(-3, -1))
	var ar := _unit(s2, "archer", "player", tc2.origin + Vector2i(-3, 1))
	s2.state.update_visions(s2.data)
	RivalAI.play(s2)
	assert_eq(h2.order.target_unit_id, ar.id, "el jinete elige al arquero")
	assert_true(sp.id != ar.id)
