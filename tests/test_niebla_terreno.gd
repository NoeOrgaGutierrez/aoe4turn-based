extends "res://tests/base_test.gd"
## El suelo del mapa solo se pinta donde el jugador ya ha explorado: las casillas nunca vistas no enseñan biomas, orillas,
## bordes ni minas, y su niebla es opaca (el terreno real no se transparenta).


func _view(seed_value: int = 11) -> IsoMapView:
	var session := GameSession.new()
	session.new_game(seed_value)
	var v := IsoMapView.new()
	v._ready()
	v.session = session
	v.refresh()
	return v


func test_las_casillas_nunca_exploradas_no_tienen_suelo() -> void:
	var v := _view()
	var s: GameState = v.session.state
	var vis: Vision = s.vision_of(v.session.me)
	var painted := 0
	for y in s.map.height:
		for x in s.map.width:
			var p := Vector2i(x, y)
			var known: bool = vis.is_explored(p) or vis.is_visible(p)
			assert_eq(v.ground.ground_at(p) != GroundLayer.UNKNOWN, known, "suelo solo donde se ha explorado %s" % [p])
			painted += int(known)
	assert_true(painted > 0 and painted < s.map.width * s.map.height, "se explora solo una parte del mapa")
	v.free()


func test_al_explorar_aparece_el_suelo_nuevo() -> void:
	var v := _view()
	var s: GameState = v.session.state
	var vis: Vision = s.vision_of(v.session.me)
	var target := Vector2i(-1, -1)
	for y in s.map.height:
		for x in s.map.width:
			if target.x < 0 and not vis.is_explored(Vector2i(x, y)):
				target = Vector2i(x, y)
	vis.explored[target.y * s.map.width + target.x] = 1
	v._sync_shown_resources()
	assert_eq(v.ground.ground_at(target), GroundLayer.OF_TERRAIN[s.map.get_terrain(target)], "recién explorada: con su suelo")
	v.free()


func test_las_minas_no_conocidas_no_pintan_tierra() -> void:
	var v := _view()
	var s: GameState = v.session.state
	var vis: Vision = s.vision_of(v.session.me)
	for r: ResourceNode in s.resources.values():
		if (r.type == "gold" or r.type == "stone") and not vis.knows_resource(r.id):
			assert_true(v.ground.ground_at(r.pos) != GroundLayer.DIRT, "mina desconocida: sin tierra bajo ella")
	v.free()


func test_la_profundidad_del_agua_no_insinua_la_tierra_no_explorada() -> void:
	var map := GameMap.create(6, 1)
	for x in range(1, 6):
		map.set_terrain(Vector2i(x, 0), GameMap.TERRAIN_WATER)
	var vis := Vision.create(6, 1)
	vis.explored.fill(1)
	var shore: PackedByteArray = GroundLayer.build_cells(map, vis, {})
	assert_eq([shore[1 * 3 + 1], shore[2 * 3 + 1], shore[4 * 3 + 1]], [0, 85, 255], "más hondo cuanto más lejos de la orilla")
	vis.explored[0] = 0
	var hidden: PackedByteArray = GroundLayer.build_cells(map, vis, {})
	assert_eq(hidden[0], GroundLayer.UNKNOWN)
	assert_eq(hidden[2], 0, "nunca vista: sin luz")
	assert_eq(hidden[1 * 3 + 1], 255, "la orilla desconocida no aclara el agua")
