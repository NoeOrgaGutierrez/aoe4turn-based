extends "res://tests/base_test.gd"
## Las unidades andan al recibir la orden (`GameSession.walk_now`) y el otro jugador lo ve al resolver el turno.


func _session() -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.data = GameData.new()
	s.data.load_all()
	s.state = GameState.new()
	s.state.map = GameMap.new()
	s.state.map.width = 40
	s.state.map.height = 40
	s.state.map.terrain.resize(1600)
	s.state.rebuild_occupancy()
	s.state.vision = Vision.create(40, 40)
	s.state.rival_vision = Vision.create(40, 40, Unit.OWNER_RIVAL)
	return s


func _unit(s: GameSession, kind: String, owner: String, at: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func test_walks_at_once_and_spends_its_movement() -> void:
	var s := _session()
	var u := _unit(s, "spearman", "player", Vector2i(5, 20))
	s.state.update_visions(s.data)
	var ids: Array[int] = [u.id]
	s.order_move(ids, Vector2i(8, 20))
	s.walk_now(ids)
	assert_eq(u.pos, Vector2i(8, 20), "anda al dar la orden")
	assert_true(s.state.vision.is_visible(Vector2i(8 + s.data.vision_radius("spearman"), 20)), "y descubre el mapa")
	assert_eq(u.pos_for_others(), Vector2i(5, 20), "los demás la ven donde empezó")
	s.order_move(ids, Vector2i(30, 20))
	s.walk_now(ids)
	assert_eq(u.pos, Vector2i(9, 20), "le quedaba una casilla de cuatro")
	s.end_turn()
	assert_eq(u.pos, Vector2i(9, 20), "al resolver no vuelve a andar")
	s.end_turn()
	assert_eq(u.pos, Vector2i(13, 20), "la orden sigue el turno siguiente")


func test_attacker_arrives_now_and_strikes_when_the_turn_resolves() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(13, 10))
	s.state.update_visions(s.data)
	var ids: Array[int] = [a.id]
	s.order_attack(ids, b.id)
	s.walk_now(ids)
	assert_eq(a.pos.x, 12, "llega a su lado")
	assert_eq(b.hp, b.max_hp, "el golpe espera a que se resuelva el turno")
	s.end_turn()
	assert_true(b.hp < b.max_hp, "")


func test_worker_waits_next_to_its_resource() -> void:
	var s := _session()
	var u := _unit(s, "villager", "player", Vector2i(10, 10))
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "wood"
	r.pos = Vector2i(13, 10)
	r.remaining = 100
	s.state.resources[r.id] = r
	s.state.rebuild_occupancy()
	s.state.update_visions(s.data)
	var ids: Array[int] = [u.id]
	s.order_gather(ids, r.id)
	s.walk_now(ids)
	assert_eq(u.pos.x, 12, "se para junto al árbol")
	s.end_turn()
	assert_eq(u.carry_amount, 5, "recoge al resolver, como siempre")


## En red los dos andan a la vez: si se buscan, al resolver se persiguen y acaban luchando en vez de cruzarse.
func test_two_armies_that_seek_each_other_meet() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(14, 10))
	s.state.update_visions(s.data)
	s.order_attack([a.id] as Array[int], b.id)
	s.walk_now([a.id] as Array[int])
	s.order_attack([b.id] as Array[int], a.id, "rival")
	s.walk_now([b.id] as Array[int], "rival")
	assert_eq(b.pos.x, 11, "va a donde la vio, no a donde está")
	s.end_turn()
	assert_true(a.hp < a.max_hp and b.hp < b.max_hp, "")
