extends "res://tests/base_test.gd"
## Rodear y terreno (`Battleground`): daño de más a quien está entre dos enemigos o en un vado, y de menos a los disparos entre árboles.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func test_opposite_sides() -> void:
	assert_true(Battleground.opposite(Vector2i(-1, 0), Vector2i(1, 0)))
	assert_true(Battleground.opposite(Vector2i(-1, 0), Vector2i(1, 1)))
	assert_true(not Battleground.opposite(Vector2i(-1, 0), Vector2i(0, 1)))
	assert_true(not Battleground.opposite(Vector2i(-1, 0), Vector2i(-1, 0)))


func test_surrounded_takes_more_damage() -> void:
	var s := _session()
	var t := _add(s, "spearman", Vector2i(10, 10), "rival")
	var a := _add(s, "swordsman", Vector2i(9, 10))
	var normal: int = UnitTraits.damage(s.state, s.data, a, t)
	var b := _add(s, "swordsman", Vector2i(10, 11))
	assert_true(not Battleground.surrounded(s.state, s.data, t), "por el mismo lado no")
	b.pos = Vector2i(11, 10)
	assert_true(Battleground.surrounded(s.state, s.data, t))
	assert_eq(UnitTraits.damage(s.state, s.data, a, t), normal * (100 + s.data.flank_pct()) / 100)
	b.kind = "scout"
	b.attack = 0
	assert_true(not Battleground.surrounded(s.state, s.data, t), "un explorador no rodea")
	_add(s, "spearman", Vector2i(11, 11), "rival")
	assert_true(not Battleground.surrounded(s.state, s.data, a), "ni cuentan los de lados contiguos")


func test_ground_changes_damage() -> void:
	var s := _session()
	var t := _add(s, "spearman", Vector2i(10, 10), "rival")
	var sword := _add(s, "swordsman", Vector2i(9, 10))
	var bow := _add(s, "archer", Vector2i(7, 10))
	var cut: int = UnitTraits.damage(s.state, s.data, sword, t)
	var shot: int = UnitTraits.damage(s.state, s.data, bow, t)
	s.state.map.set_terrain(t.pos, GameMap.TERRAIN_FORD)
	assert_eq(UnitTraits.damage(s.state, s.data, sword, t), cut * 125 / 100)
	assert_eq(UnitTraits.damage(s.state, s.data, bow, t), shot * 125 / 100)
	s.state.map.set_terrain(t.pos, GameMap.TERRAIN_LEAF)
	assert_eq(UnitTraits.damage(s.state, s.data, sword, t), cut, "el bosque no para una espada")
	assert_eq(UnitTraits.damage(s.state, s.data, bow, t), shot * 75 / 100)


## Dos escuadras que salen del mismo lado: la segunda da la vuelta y lo rodean, sin que haya que decirle la casilla.
func test_second_squad_goes_around() -> void:
	var s := _session()
	var t := _add(s, "spearman", Vector2i(20, 20), "rival")
	var a := _add(s, "horseman", Vector2i(17, 20))
	var b := _add(s, "horseman", Vector2i(16, 20))
	s.order_attack([a.id, b.id] as Array[int], t.id)
	assert_true(TurnResolver.preview_side(s.state, s.data, "player")["flanked"].has(t.id), "se ve antes de terminar el turno")
	TurnResolver.resolve(s.state, s.data)
	assert_true(Battleground.opposite(a.pos - t.pos, b.pos - t.pos), "%s %s" % [a.pos, b.pos])


## Una línea de tres se tapa los lados: nadie puede pasar entre ellas en un turno.
func test_a_line_protects_its_flanks() -> void:
	var s := _session()
	var t := _add(s, "spearman", Vector2i(20, 20), "rival")
	for y in [17, 18, 19, 21, 22, 23]:
		_add(s, "spearman", Vector2i(20, y), "rival").stance = Unit.STANCE_HOLD
	t.stance = Unit.STANCE_HOLD
	var a := _add(s, "swordsman", Vector2i(17, 20))
	var b := _add(s, "swordsman", Vector2i(16, 20))
	s.order_attack([a.id, b.id] as Array[int], t.id)
	assert_true(not TurnResolver.preview_side(s.state, s.data, "player")["flanked"].has(t.id))


## En una esquina del mapa no hay lado de enfrente: la segunda ataca por donde pueda, y el turno se resuelve igual.
func test_no_opposite_side_in_a_corner() -> void:
	var s := _session()
	var t := _add(s, "spearman", Vector2i(0, 0), "rival")
	t.stance = Unit.STANCE_HOLD
	var a := _add(s, "horseman", Vector2i(3, 0))
	var b := _add(s, "horseman", Vector2i(4, 1))
	s.order_attack([a.id, b.id] as Array[int], t.id)
	var before: int = t.hp
	TurnResolver.resolve(s.state, s.data)
	assert_true(maxi(absi(b.pos.x - t.pos.x), absi(b.pos.y - t.pos.y)) == 1 or t.hp <= 0, "llega: %s" % b.pos)
	assert_true(t.hp < before, "y pegan")
