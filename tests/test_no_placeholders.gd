extends "res://tests/base_test.gd"
## SC-001: el mapa inicial no usa formas provisionales (círculos ni cuadros de color) para las
## entidades; todo sale de sprites del catálogo de arte.


func test_no_placeholder_drawing_code() -> void:
	var src: String = FileAccess.get_file_as_string("res://src/ui/iso_map_view.gd")
	# draw_circle sigue en partículas y marcadores (efectos, no entidades).
	assert_true(not src.contains("Color(0.95, 0.8, 0.65)"), "sin aldeano provisional")
	assert_true(not src.contains("RESOURCE_COLORS[u.carry_type]"), "sin carga provisional")
	assert_true(not src.contains("RESOURCE_COLORS.get(type"), "sin icono de recurso provisional")


func test_catalog_covers_initial_map_entities() -> void:
	var cat := ArtCatalog.load_default()
	var s := GameSession.new()
	s.new_game(42)
	assert_true(cat.has_entry("unit/villager_idle"), "sprite de aldeano")
	for b: Building in s.state.buildings.values():
		assert_true(cat.has_entry("building/" + b.kind), "sprite de " + b.kind)
	for rs: ResourceNode in s.state.resources.values():
		var key: String = ArtVariation.resource_art_key(rs.type, s.state.seed, rs.pos, s.data.biome_ids()[s.state.map.get_biome(rs.pos)])
		assert_true(cat.has_entry(key), "sprite de recurso " + key)
