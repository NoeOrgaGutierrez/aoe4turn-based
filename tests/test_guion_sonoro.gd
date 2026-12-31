extends "res://tests/base_test.gd"
## Pruebas del guion que convierte eventos de turno en sonidos (#229).


func _celda_a_mundo(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * 10, cell.y * 10)


func _no_visible(_cell: Vector2i) -> bool:
	return false


func _animador() -> TurnAnimator:
	var animator := TurnAnimator.new()
	animator.move_phase = 0.2
	animator.action_time = 0.5
	animator.duration = 0.7
	return animator


func _contexto() -> Dictionary:
	return {
		"me": Unit.OWNER_PLAYER,
		"unidades": {
			1: {"kind": "villager", "owner": Unit.OWNER_PLAYER},
			2: {"kind": "soldier", "owner": Unit.OWNER_RIVAL},
		},
		"edificios": {
			10: {"kind": "town_center", "owner": Unit.OWNER_PLAYER},
		},
		"visible": Callable(self, "_no_visible"),
	}


func test_la_flecha_de_un_edificio_suena() -> void:
	var events: Array[Dictionary] = [{"type": "defense_shot", "building_id": 10, "victim_id": 2, "damage": 5, "from": Vector2i(1, 1),
		"to": Vector2i(4, 1), "hp": 10, "owner": Unit.OWNER_PLAYER}]
	var sounds: Array = GuionSonoro.construir(events, _animador(), Callable(self, "_celda_a_mundo"), _contexto()) \
		.map(func(cue: Dictionary) -> StringName: return cue["sonido"])
	assert_true(sounds.has(Sonidos.COMBATE_FLECHA) and sounds.has(Sonidos.COMBATE_FLECHA_IMPACTO), str(sounds))


func test_la_torre_moderna_no_suena_a_flecha() -> void:
	var events: Array[Dictionary] = [{"type": "defense_shot", "building_id": 10, "victim_id": 2, "damage": 5, "from": Vector2i(1, 1),
		"to": Vector2i(4, 1), "hp": 10, "owner": Unit.OWNER_PLAYER, "shot": "rafaga"}]
	var sounds: Array = GuionSonoro.construir(events, _animador(), Callable(self, "_celda_a_mundo"), _contexto()) \
		.map(func(cue: Dictionary) -> StringName: return cue["sonido"])
	assert_true(sounds.has(Sonidos.COMBATE_FUSIL), str(sounds))
	assert_true(not sounds.has(Sonidos.COMBATE_FLECHA) and not sounds.has(Sonidos.COMBATE_FLECHA_IMPACTO), str(sounds))


func test_avisos_de_produccion_obra_ataque_y_epoca_son_globales() -> void:
	var events: Array[Dictionary] = [
		{"type": "spawned", "unit_id": 3, "building_id": 10, "pos": Vector2i(1, 1)},
		{"type": "built", "building_id": 10, "kind": "town_center", "pos": Vector2i(2, 2)},
		{"type": "attacked", "attacker_id": 2, "victim_id": 1, "from": Vector2i(8, 8),
			"to": Vector2i(1, 1), "ranged": false},
		{"type": "age_advanced", "owner": Unit.OWNER_PLAYER, "age": 2},
		{"type": "age_advanced", "owner": Unit.OWNER_RIVAL, "age": 2},
	]
	var cues: Array[Dictionary] = GuionSonoro.construir(events, _animador(), Callable(self, "_celda_a_mundo"),
		_contexto())
	var notices: Array[StringName] = []
	for cue: Dictionary in cues:
		if bool(cue["aviso"]):
			notices.append(cue["sonido"])
	assert_true(notices.has(Sonidos.AVISO_UNIDAD_LISTA), "avisa la unidad propia producida")
	assert_true(notices.has(Sonidos.AVISO_EDIFICIO_LISTO), "avisa el edificio propio terminado")
	assert_true(notices.has(Sonidos.AVISO_ATAQUE), "avisa el ataque aunque la casilla rival no sea visible")
	assert_true(notices.has(Sonidos.AVISO_EPOCA), "avisa el avance de época propio")
	assert_eq(notices.count(Sonidos.AVISO_EPOCA), 1, "no avisa el avance de época rival")
	for cue: Dictionary in cues:
		if bool(cue["aviso"]):
			assert_eq(cue["pos"], null, "un aviso no depende de la cámara")


func test_trabajo_rival_en_niebla_no_genera_sonido_posicional() -> void:
	var events: Array[Dictionary] = [
		{"type": "gathered", "unit_id": 2, "resource_type": "wood", "resource_id": 8, "pos": Vector2i(8, 8)},
	]
	var cues: Array[Dictionary] = GuionSonoro.construir(events, _animador(), Callable(self, "_celda_a_mundo"),
		_contexto())
	assert_true(cues.is_empty(), "no se oye trabajo rival fuera de la visión")
