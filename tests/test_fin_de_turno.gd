extends "res://tests/base_test.gd"
## Entre acabar un turno y empezar el siguiente nada se queda congelado (`docs/diseño/turnos.md`, «Animación por pasos»).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.rival_ai_enabled = false
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	reveal_all(s.state)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _view(s: GameSession) -> IsoMapView:
	var v := IsoMapView.new()
	v._ready()
	v.session = s
	return v


func test_la_pantalla_respira_entre_equipo_y_equipo() -> void:
	var s := _session()
	_add(s, "villager", Vector2i(5, 5))
	_add(s, "villager", Vector2i(30, 30), "rival")
	s.hold_resolution = true
	var pauses: Array = []
	s.phase_empty.connect(func() -> void: pauses.append(s.state.turn))
	s.end_turn()
	assert_eq([pauses.size(), s.state.turn, s.is_resolving, s.mid_round()], [1, 1, true, true], "espera a que se dibuje")
	var calls: int = 0
	while s.is_resolving and calls < 10:
		s.finish_resolution()
		calls += 1
	assert_eq([s.state.turn, s.is_resolving, s.mid_round()], [2, false, false], "y sigue hasta acabar la ronda")


func test_sin_pantalla_el_turno_va_seguido() -> void:
	var s := _session()
	_add(s, "villager", Vector2i(5, 5))
	s.end_turn()
	assert_eq([s.state.turn, s.is_resolving], [2, false])


func test_se_espera_a_quien_anda_pero_no_a_los_golpes() -> void:
	var s := _session()
	var a := _add(s, "villager", Vector2i(5, 5))
	var soldier := _add(s, "spearman", Vector2i(10, 10))
	var foe := _add(s, "spearman", Vector2i(11, 10), "rival")
	var v := _view(s)
	s.troops_acted.connect(v._on_troops_acted)
	assert_true(not v.walking_now())
	s.order_move([a.id], Vector2i(7, 5))
	assert_true(v.walking_now(), "el aldeano aún no ha llegado")
	v.skip_animation()
	assert_true(not v.walking_now(), "ya ha llegado")
	s.order_attack([soldier.id], foe.id)
	assert_true(v._animating and not v.walking_now(), "un golpe no se espera")
	v.free()


func test_los_gestos_no_vuelven_a_empezar_en_cada_fase() -> void:
	var s := _session()
	var a := _add(s, "villager", Vector2i(5, 5))
	var v := _view(s)
	s.troops_acted.connect(v._on_troops_acted)
	v._gesture_clock = 3.0
	s.order_move([a.id], Vector2i(7, 5))
	assert_eq(v._gesture_clock, 3.0, "sigue por donde iba")
	v.free()


func test_la_copia_de_un_recurso_es_igual_y_suelta() -> void:
	var r: ResourceNode = ResourceNode.from_dict({"id": 7, "type": "food", "pos": [3, 4], "remaining": 50, "kind": "deer"})
	var c: ResourceNode = r.copy()
	assert_eq(c.to_dict(), r.to_dict())
	c.remaining = 1
	assert_eq(r.remaining, 50)
