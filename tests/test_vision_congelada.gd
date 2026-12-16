extends "res://tests/base_test.gd"
## Visión congelada durante la animación del turno (#210): todo cambio de visión se ve al empezar el turno siguiente.


func _view() -> IsoMapView:
	var session := GameSession.new()
	session.new_game(11)
	var v := IsoMapView.new()
	v._ready()
	v.session = session
	v._sync_shown_resources()
	return v


func test_durante_la_animacion_se_dibuja_la_vision_del_turno_anterior() -> void:
	var v := _view()
	var s: GameState = v.session.state
	var far := Vector2i(s.map.width - 1, s.map.height - 1)
	assert_eq(s.vision.cell_state(far), Vision.UNSEEN, "la esquina opuesta empieza sin ver")
	# La simulación ya ha resuelto el turno y la visión real ve la casilla nueva.
	s.vision.visible[far.y * s.vision.width + far.x] = 1
	v._animating = true
	assert_eq(v._drawn_vision().cell_state(far), Vision.UNSEEN, "durante la animación sigue sin verse")
	v._animating = false
	assert_eq(v._drawn_vision().cell_state(far), Vision.VISIBLE, "al acabar la animación ya se ve")
	v.free()


func test_las_unidades_propias_se_dibujan_aunque_salgan_del_radio_congelado() -> void:
	var v := _view()
	var s: GameState = v.session.state
	var u: Unit = s.units.values()[0]
	var far := Vector2i(s.map.width - 1, s.map.height - 1)
	u.pos = far # ya ha llegado (estado final), fuera de la visión congelada
	v._animating = true
	assert_eq(v._drawn_vision().cell_state(far), Vision.UNSEEN, "su casilla no se revela durante la animación")
	assert_true(v.unit_shown(u), "la unidad propia se sigue dibujando sobre la niebla")
	v.free()
