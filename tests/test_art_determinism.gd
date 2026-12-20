extends "res://tests/base_test.gd"
## Tests de 006 (variación determinista del arte, FR-009 / SC-003).

const W := 40
const H := 30


func _grid(seed_value: int) -> Array[int]:
	var out: Array[int] = []
	for y in H:
		for x in W:
			out.append(ArtVariation.grass_variant(seed_value, Vector2i(x, y)))
			out.append(ArtVariation.tree_variant(seed_value, Vector2i(x, y)))
	return out


func test_same_seed_same_distribution_in_every_cell() -> void:
	var a: Array[int] = _grid(12345)
	var b: Array[int] = _grid(12345)
	assert_eq(a.size(), W * H * 2)
	var diffs: int = 0
	for i in a.size():
		if a[i] != b[i]:
			diffs += 1
	assert_eq(diffs, 0, "100% de casillas iguales con la misma semilla")


func test_different_seed_changes_distribution() -> void:
	assert_true(_grid(1) != _grid(2), "otra semilla da otra distribución")


func test_variants_in_range_and_all_used() -> void:
	var grass: Dictionary = {}
	var trees: Dictionary = {}
	for y in H:
		for x in W:
			var g: int = ArtVariation.grass_variant(7, Vector2i(x, y))
			var t: int = ArtVariation.tree_variant(7, Vector2i(x, y))
			assert_true(g >= 0 and g < ArtVariation.GRASS_VARIANTS, "hierba en rango")
			assert_true(t >= 0 and t < ArtVariation.TREE_VARIANTS, "árbol en rango")
			grass[g] = true
			trees[t] = true
	assert_eq(grass.size(), ArtVariation.GRASS_VARIANTS, "se usan las 3 hierbas")
	assert_eq(trees.size(), ArtVariation.TREE_VARIANTS, "se usan las 3 variantes de árbol")


func test_variation_does_not_use_global_rng() -> void:
	seed(1)
	var a: int = ArtVariation.grass_variant(9, Vector2i(3, 4))
	seed(999)
	randf()
	assert_eq(ArtVariation.grass_variant(9, Vector2i(3, 4)), a)


func test_resource_art_keys_exist_in_catalog() -> void:
	var c := ArtCatalog.load_default()
	for t in GameData.RESOURCE_TYPES:
		for x in 12:
			var key: String = ArtVariation.resource_art_key(t, 5, Vector2i(x, x * 2))
			assert_true(c.has_entry(key), "clave de arte %s" % key)
	for kind in ["ruins", "iron_vein", "cache"]:
		var key: String = ArtVariation.resource_art_key("gold", 5, Vector2i.ZERO, "meadow", kind)
		assert_true(c.has_entry(key), "clave de arte especial %s" % key)
	for v in ArtVariation.GRASS_VARIANTS:
		assert_true(c.has_entry("terrain/grass_%d" % v), "hierba %d" % v)
	assert_true(c.has_entry("terrain/dirt"), "tierra")
	assert_true(c.has_entry("terrain/water"), "agua")


func test_resource_sheets_have_a_frame_per_stage() -> void:
	var c := ArtCatalog.load_default()
	var need: int = 1 + ArtVariation.STAGE_FRAME.values().max()
	for key in c.entries:
		if String(key).begins_with("resource/"):
			assert_eq(int(c.entries[key]["frames"]), need, "%s: una columna por etapa" % key)
	assert_eq(int(c.entries["terrain/water"]["frames"]), 16, "agua: 16 máscaras de orilla")


func test_resource_stage_maps_to_frame() -> void:
	var v := VisualState.load_default()
	assert_eq(ArtVariation.STAGE_FRAME[v.resource_stage("tree", 100, 100)], 0)
	assert_eq(ArtVariation.STAGE_FRAME[v.resource_stage("tree", 60, 100)], 1)
	assert_eq(ArtVariation.STAGE_FRAME[v.resource_stage("default", 20, 100)], 2)
	assert_eq(ArtVariation.STAGE_FRAME[v.resource_stage("tree", 0, 100)], 3, "tocón")
	assert_eq(ArtVariation.STAGE_FRAME[v.resource_stage("default", 0, 800)], 3, "agotada")


func test_shore_mask_marks_land_neighbours() -> void:
	var m := GameMap.create(4, 4)
	for y in 4:
		for x in 4:
			m.set_terrain(Vector2i(x, y), GameMap.TERRAIN_WATER)
	m.set_terrain(Vector2i(2, 1), GameMap.TERRAIN_GRASS) # +x del (1,1)
	m.set_terrain(Vector2i(1, 0), GameMap.TERRAIN_GRASS) # -y del (1,1)
	assert_eq(ArtVariation.shore_mask(m, Vector2i(1, 1)), ArtVariation.SHORE_SE | ArtVariation.SHORE_NE)
	assert_eq(ArtVariation.shore_mask(m, Vector2i(3, 3)), 0, "sin tierra cerca ni fuera del mapa")


func test_cada_bioma_tiene_seis_arboles_en_el_catalogo() -> void:
	var c := ArtCatalog.load_default()
	var data := GameData.new()
	assert_true(data.load_all(), "datos cargados")
	assert_true(ArtVariation.TREE_VARIANTS >= 6, "al menos 6 árboles por bioma")
	for b: String in data.biome_ids():
		var keys: Dictionary = {}
		for v in ArtVariation.TREE_VARIANTS:
			for x in 40:
				var k: String = ArtVariation.tree_art_key(3, Vector2i(x, v * 7 + x), b)
				assert_true(c.has_entry(k), "árbol %s en el catálogo" % k)
				keys[k] = true
		assert_true(keys.size() >= 6, "%s usa al menos 6 árboles distintos (%d)" % [b, keys.size()])
