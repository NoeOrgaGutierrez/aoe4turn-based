extends "res://tests/base_test.gd"
## Visión durante la animación del turno: la del turno anterior, que se abre según andan las unidades propias. Lo demás (lo que
## se deja de ver, lo que cambia en lo ya conocido) se ve al empezar el turno siguiente (#210).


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
	assert_eq(v._drawn_vision().cell_state(far), Vision.UNSEEN, "su casilla no se revela sin andar")
	assert_true(v.unit_shown(u), "la unidad propia se sigue dibujando sobre la niebla")
	v.free()


func test_la_niebla_se_abre_al_andar_y_ensena_al_enemigo() -> void:
	var v := _view()
	var s: GameState = v.session.state
	var u: Unit = s.units.values().filter(func(x: Unit) -> bool: return x.owner == "player" and x.kind == "scout")[0]
	var from: Vector2i = u.pos
	var path: Array[Vector2i] = []
	for i in 12:
		path.append(from + (Vector2i(i + 1, 0) if from.x < s.map.width / 2 else Vector2i(-i - 1, 0)))
	var enemy: Unit = Unit.create(s.new_id(), "spearman", path[-1], v.session.data)
	enemy.owner = "rival"
	s.units[enemy.id] = enemy
	assert_true(not v._shown_vision.is_visible(enemy.pos), "empieza en la niebla")
	u.pos = path[-1]
	s.update_visions(v.session.data)
	var events: Array[Dictionary] = [{"type": "moved", "unit_id": u.id, "from": from, "to": u.pos, "path": path}]
	v._on_turn_resolved(events)
	v._open_fog()
	assert_true(not v.unit_shown(enemy), "al echar a andar aún no se ve")
	v.animator.skip()
	v._open_fog()
	assert_true(v.unit_shown(enemy), "al llegar se ve, sin esperar al turno siguiente")
	assert_true(v._shown_vision.is_visible(from), "lo que se deja de ver no se tapa hasta el turno siguiente")
	v.free()


func test_el_caido_deja_de_verse_al_acabar_la_animacion() -> void:
	var v := _view()
	var s: GameState = v.session.state
	var at: Vector2i = s.units.values()[0].pos
	for owner: String in ["player", "rival"]:
		var u: Unit = Unit.create(s.new_id(), "spearman", at, v.session.data)
		u.owner = owner
		u.hp = 0
		u.dead = true
		s.units[u.id] = u
		var events: Array[Dictionary] = [{"type": "died", "victim_id": u.id, "kind": u.kind, "pos": at, "owner": owner}]
		v._on_turn_resolved(events)
		assert_true(v.unit_shown(u), "se le ve caer (%s)" % owner)
		v.skip_animation()
		assert_true(s.units.has(u.id), "sigue en el estado hasta el turno siguiente")
		assert_true(not v.unit_shown(u), "pero ya no se ve (%s)" % owner)
		assert_true(not v.hovered_units(at).has(u), "ni se resalta")
	v.free()
