extends "res://tests/base_test.gd"
## Dibujo de los recursos (`DepthLayer`, `PropAtlas`): se quedan dibujados y solo se rehace lo que cambia, sin que se note.


func _view() -> IsoMapView:
	var s := GameSession.new()
	s.new_game(4242)
	var v := IsoMapView.new()
	v._ready()
	v.bind(s)
	return v


func test_atlas_has_the_same_pixels_as_the_sheets() -> void:
	var art: ArtCatalog = ArtCatalog.load_default()
	var atlas: PropAtlas = PropAtlas.build(art)
	var all: Image = atlas.texture.get_image()
	for key: String in ["resource/tree_0", "resource/mountain_peak", "resource/gold_mine"]:
		var e: Dictionary = art.get_entry(key)
		var sheet: Image = art.get_texture(key).get_image()
		var cell := Vector2i(int(e["frame_size"][0]), int(e["frame_size"][1]))
		for f in int(e["frames"]):
			var frame: Image = sheet.get_region(Rect2i(Vector2i(f * cell.x, 0), cell))
			var sprite: Array = atlas.sprite(key, f)
			var at := Vector2i((sprite[0] as Rect2).position) + Vector2i(int(e["anchor"][0]), int(e["anchor"][1]))
			var zone := Rect2i(at, Vector2i((sprite[0] as Rect2).size))
			assert_true(zone.encloses(frame.get_used_rect()), "%s %d: entra el dibujo entero" % [key, f])
			assert_eq(all.get_region(Rect2i(sprite[1] as Rect2)).get_data(), frame.get_region(zone).get_data(), "%s %d" % [key, f])


func test_only_known_resources_are_drawn_and_only_changes_are_redrawn() -> void:
	var v: IsoMapView = _view()
	var vision: Vision = v.session.state.vision_of(v.session.me)
	assert_eq(v.depth._props.size(), vision.seen_resources.size() + v._peaks.size(), "lo conocido, y nada más")
	v.depth.sync()
	assert_true(v.depth._dirty.is_empty(), "nada pendiente")
	var id: int = vision.seen_resources.keys().filter(func(r: int) -> bool:
		return vision.is_visible(vision.seen_resources[r]["pos"]))[0]
	var before: DepthLayer._Prop = v.depth._props[id]
	assert_true(before.lit, "a la vista")
	# Se recuerda, pero ya no se ve: a oscuras.
	vision.visible.fill(0)
	v.refresh()
	assert_eq(v.depth._props[id], before, "es el mismo dibujo")
	assert_true(not before.lit, "oscurecido")
	# Agotado: desaparece de todas partes.
	vision.seen_resources.erase(id)
	v.refresh()
	assert_true(not v.depth._props.has(id), "quitado")
	assert_true(not v.depth.hides(before.body, before.pos.y - 1.0) or v.depth._buckets.values().all(
		func(b: Dictionary) -> bool: return not b.has(before)), "ya no tapa a nadie")
	v.free()


func test_opening_the_fog_lights_what_is_there() -> void:
	var v: IsoMapView = _view()
	var vision: Vision = v.session.state.vision_of(v.session.me)
	var id: int = vision.seen_resources.keys()[0]
	var cell: Vector2i = vision.seen_resources[id]["pos"]
	vision.visible.fill(0)
	v.refresh()
	vision.visible[cell.y * vision.width + cell.x] = 1
	v.depth.open(PackedInt32Array([cell.y * vision.width + cell.x]), vision.width)
	assert_true((v.depth._props[id] as DepthLayer._Prop).lit, "aclarado")
	v.free()


func test_a_resource_in_front_hides_a_unit() -> void:
	var v: IsoMapView = _view()
	var p: DepthLayer._Prop = v.depth._props.values()[0]
	assert_true(v.depth.hides(p.body, p.pos.y - 1.0), "lo de detrás queda tapado")
	assert_true(not v.depth.hides(Rect2(-5000, -5000, 10, 10), 0.0), "lejos no hay nada")
	v.free()


func test_all_slots_at_once_match_one_by_one() -> void:
	var units: Dictionary = {}
	for i in 9:
		var u := Unit.new()
		u.id = i + 1
		u.kind = "horseman" if i % 4 == 1 else "spearman"
		u.pos = Vector2i(i % 3, 0) if i < 8 else Vector2i(9, 9)
		units[u.id] = u
	var all: Dictionary = UnitSlots.offsets(units)
	for id: int in units:
		assert_eq(all.get(id, Vector2.ZERO), UnitSlots.offset_of(units, id), "unidad %d" % id)
