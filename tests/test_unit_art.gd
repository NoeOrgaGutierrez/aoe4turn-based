extends "res://tests/base_test.gd"
## Cada civilización dibuja sus propias tropas: en el mapa y en los retratos, en todas las edades en que existen.


## Tropas que aún usan el dibujo de otra (`sprite`); ver «Pendiente» en `docs/diseño/evolucion.md`.
const BORROWED: Array[String] = ["halberdier", "cuirassier", "machine_gunner", "dragoon", "anti_tank", "rocket_launcher"]


func test_every_civilization_draws_its_own_units() -> void:
	var data := GameData.new()
	data.load_all()
	var art := ArtCatalog.load_default()
	var missing: Array[String] = []
	var colorless: Array[String] = []
	for civ: String in ["inglaterra", "francia", "alemania", "rus", "china", "japon", "mongolia", "otomanos"]:
		for kind: String in data.units:
			var info: Dictionary = data.units[kind]
			if not info.has("age") or not data.available_to(kind, civ):
				continue
			for age in range(int(info["age"]), 7):
				var sheet: String = VisualState.unit_sheet(data.sprite_kind(kind, civ), "idle", art, civ, age, kind)
				if BORROWED.has(kind):
					var lent: String = data.sprite_kind(kind, civ)
					assert_true(sheet.begins_with("unit/%s_idle_%s" % [lent, civ]), "%s de %s con dibujo prestado" % [kind, civ])
					assert_true(VisualState.portrait_key(kind, civ, age, art, lent).begins_with("ui/portrait_%s_%s" % [lent, civ]), "y su retrato")
					continue
				if not sheet.begins_with("unit/%s_idle_%s" % [kind, civ]):
					missing.append("%s %s %d" % [civ, kind, age])
				if not VisualState.portrait_key(kind, civ, age, art).begins_with("ui/portrait_%s_%s" % [kind, civ]):
					missing.append("retrato %s %s %d" % [civ, kind, age])
				elif not _has_owner_color(art, sheet) and not colorless.has(sheet):
					colorless.append(sheet)
	assert_eq(missing, [] as Array[String], "tropas sin dibujo propio")
	assert_eq(colorless, [] as Array[String], "tropas sin color de jugador")


## La máscara pinta el color del dueño: si está vacía, no se sabe de quién es la tropa.
func _has_owner_color(art: ArtCatalog, sheet: String) -> bool:
	return art.get_texture(sheet, true).get_image().get_used_rect().has_area()


func test_neutral_units_have_their_own_art() -> void:
	var art := ArtCatalog.load_default()
	for kind in ["raider", "wolf"]:
		assert_eq(VisualState.unit_sheet(kind, "walk", art, "", 1, kind), "unit/%s_walk" % kind)
		assert_eq(VisualState.portrait_key(kind, "", 1, art), "ui/portrait_" + kind)
