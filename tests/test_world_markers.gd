extends "res://tests/base_test.gd"
## Tests de 006 (US4): marcadores de orden con vida limitada y texto de depósito (FR-026/027).


func test_marker_kinds_and_expiry() -> void:
	var m := WorldMarkers.new()
	for k in ["move", "gather", "build", "rally"]:
		assert_true(m.add(k, Vector2i(2, 3)), "tipo %s válido" % k)
	assert_eq(m.active().size(), 4)
	m.advance(WorldMarkers.LIFETIME * 0.5)
	assert_eq(m.active().size(), 4, "siguen vivos a media vida")
	assert_true(absf(float(m.active()[0]["t"]) - 0.5) < 0.001, "progreso 0.5")
	m.advance(WorldMarkers.LIFETIME)
	assert_true(m.is_empty(), "se eliminan solos")


func test_unknown_marker_kind_is_rejected() -> void:
	var m := WorldMarkers.new()
	assert_true(not m.add("nada", Vector2i.ZERO), "tipo desconocido no se añade")
	assert_true(m.is_empty())


func test_deposit_text() -> void:
	assert_eq(WorldMarkers.deposit_text("wood", 30), "30 Madera")
	assert_eq(WorldMarkers.deposit_text("food", 5), "5 Comida")
	assert_eq(WorldMarkers.deposit_text("stone", 1), "1 Piedra")
