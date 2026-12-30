extends "res://tests/base_test.gd"
## Unidades propias de franceses, rus, chinos y mongoles: rasgos de combate (docs/diseño/combate.md).


func _data() -> GameData:
	var data := GameData.new()
	assert_true(data.load_all(), str(data.errors))
	return data


func _state(civ: String) -> GameState:
	var s := GameState.new()
	s.map = GameMap.create(40, 40)
	s.civs = {"player": civ, "rival": "inglaterra"}
	return s


func _unit(s: GameState, data: GameData, kind: String, pos: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.new_id(), kind, pos, data)
	u.owner = owner
	s.units[u.id] = u
	return u


func _order(u: Unit, type: String, pos: Vector2i, target: int = -1) -> void:
	var o := Order.new()
	o.type = type
	o.target_pos = pos
	o.target_unit_id = target
	u.order = o


## Aldeano rival: 25 de vida y sin ataque propio que estorbe; aquí con mucha vida para medir el daño.
func _dummy(s: GameState, data: GameData, pos: Vector2i) -> Unit:
	var u := _unit(s, data, "villager", pos, "rival")
	u.hp = 500
	return u


func test_la_unidad_propia_sustituye_a_la_comun_solo_en_su_civilizacion() -> void:
	var data := _data()
	var knights: Array = ["evolve_knight"]
	assert_eq(data.producible_kinds("stable", 3, "francia", knights), ["royal_knight"] as Array[String])
	assert_eq(data.producible_kinds("stable", 3, "mongolia", knights), ["knight", "mangudai"] as Array[String])
	assert_eq(data.producible_kinds("stable", 3, "inglaterra", knights), ["knight"] as Array[String])
	var guns: Array = ["evolve_archer", "evolve_crossbowman", "evolve_musketeer"]
	assert_eq(data.producible_kinds("archery_range", 5, "rus", guns), ["strelets"] as Array[String])
	assert_eq(data.producible_kinds("archery_range", 5, "rus", guns + ["evolve_rifleman"]), ["rifleman"] as Array[String], "el fusilero lo jubila")


func test_caballero_real_carga_mas_fuerte() -> void:
	var data := _data()
	var mods := _state("francia").mods_of("player", data)
	assert_eq(mods.charged_damage("royal_knight", 4, 12, 1), 18, "×1,25 de los franceses por ×1,2 suyo")
	assert_eq(mods.charged_damage("royal_knight", 3, 12, 1), 12)


func test_quietos_el_paves_protege_y_el_strelets_pega_mas() -> void:
	var data := _data()
	var s := _state("francia")
	var u := _unit(s, data, "pavise_crossbowman", Vector2i(5, 5))
	assert_eq(UnitTraits.braced(s, data, 40, u), 32, "un 20 % menos")
	u.defending = true
	assert_eq(UnitTraits.braced(s, data, 40, u), 24, "y además un 25 % menos si se defiende")
	u.defending = false
	var g := GameSession.new()
	g.data = data
	g.state = s
	g.order_move([u.id] as Array[int], Vector2i(8, 5))
	assert_eq(UnitTraits.braced(s, data, 40, u), 40, "se ha movido")
	var st := _unit(s, data, "strelets", Vector2i(20, 20))
	assert_eq(UnitTraits.attack_of(s, data, st), 18)


func test_auras_del_kan_y_del_monje() -> void:
	var data := _data()
	var s := _state("mongolia")
	var near := _unit(s, data, "clubman", Vector2i(5, 5))
	var far := _unit(s, data, "clubman", Vector2i(15, 5))
	_unit(s, data, "khan", Vector2i(9, 5))
	_unit(s, data, "khan", Vector2i(8, 5))
	assert_eq(UnitTraits.attack_of(s, data, near), 8, "dos auras no se suman")
	assert_eq(UnitTraits.attack_of(s, data, far), 7)
	var monk := _unit(s, data, "warrior_monk", Vector2i(17, 5))
	assert_eq(UnitTraits.braced(s, data, 40, far), 40, "el monje aún no golpea")
	monk.attack_unit_id = 999
	assert_eq(UnitTraits.braced(s, data, 40, far), 36)
	assert_eq(UnitTraits.attack_of(s, data, far), 8)


func test_zhuge_nu_dispara_dos_veces() -> void:
	var data := _data()
	var s := _state("china")
	var u := _unit(s, data, "zhuge_nu", Vector2i(5, 5))
	assert_eq(UnitTraits.damage(s, data, u, _dummy(s, data, Vector2i(6, 5))), 4 * 8)
	assert_eq(UnitTraits.damage(s, data, u, _unit(s, data, "knight", Vector2i(6, 6), "rival")), 4 * 8)


func test_nido_de_abejas_hiere_alrededor_y_no_a_los_suyos() -> void:
	var data := _data()
	var s := _state("china")
	var u := _unit(s, data, "nest_of_bees", Vector2i(5, 5))
	var a := _dummy(s, data, Vector2i(10, 5))
	var b := _dummy(s, data, Vector2i(11, 5))
	var c := _dummy(s, data, Vector2i(12, 5))
	var mine := _unit(s, data, "villager", Vector2i(10, 6))
	_order(u, Order.TYPE_ATTACK, a.pos, a.id)
	play(s, data)
	assert_eq([a.hp, b.hp, c.hp, mine.hp], [465, 472, 500, mine.max_hp])


func test_mangudai_dispara_sin_pararse() -> void:
	var data := _data()
	var s := _state("mongolia")
	var u := _unit(s, data, "mangudai", Vector2i(5, 5))
	var a := _dummy(s, data, Vector2i(9, 9))
	var b := _dummy(s, data, Vector2i(12, 8))
	_order(u, Order.TYPE_MOVE, Vector2i(12, 5))
	play(s, data)
	assert_eq(u.pos, Vector2i(12, 5), "llega a su destino")
	assert_eq([a.hp, b.hp], [486, 500], "un solo disparo, al primero que tuvo a alcance")
