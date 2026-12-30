extends "res://tests/base_test.gd"
## Unidades en reposo: poses encadenadas y vueltas de las que vuelan (docs/diseño/unidades.md, «En reposo»).


## Toda tropa con dibujo 3D tiene hoja de reposo que dice cómo se encadena, y las que vuelan dan vueltas.
func test_every_rest_sheet_says_how_it_plays() -> void:
	var art := ArtCatalog.load_default()
	var poses: int = 0
	for n in VisualState.load_default().rules["rest_sequence"]:
		poses = maxi(poses, int(n) + 1)
	for key: String in art.entries:
		var e: Dictionary = art.entries[key]
		if not key.begins_with("unit/") or not "_idle" in key or e.get("render", "") != "3d":
			continue
		assert_eq(e.get("rest", ""), "orbit" if key.begins_with("unit/fighter_") else "poses", "%s: cómo se mueve en reposo" % key)
		assert_eq(int(e["frames"]), poses, "%s: todas las poses de la secuencia" % key)


func test_poses_follow_the_sequence_out_of_step() -> void:
	var e := {"frames": 4, "fps": 1.0, "rest": "poses"}
	assert_eq(UnitRest.frame(e, [0, 3, 1], 0.0, 0), 0)
	assert_eq(UnitRest.frame(e, [0, 3, 1], 1.0, 0), 3)
	assert_eq(UnitRest.frame(e, [0, 3, 1], 3.0, 0), 0, "vuelve a empezar")
	var seen := {}
	for who in 12:
		seen[UnitRest.frame(e, [0, 1, 2, 3], 0.0, who)] = true
	assert_true(seen.size() > 1, "no van todas a la vez")


## Nunca se queda parada: en una vuelta pasa por los 64 rumbos y el sitio cambia a la vez, siempre avanzando hacia el morro.
func test_flyer_never_stops_and_goes_nose_first() -> void:
	var rest := UnitRest.new()
	rest.advance(5, 0.0, true, 0)
	var seen := {}
	var steps: int = 256
	for i in steps:
		var before: Vector2 = rest.offset(5)
		var o: Dictionary = rest.advance(5, (i + 1) * UnitRest.ORBIT_TIME / steps, true, 0)
		var moved: Vector2 = rest.offset(5) - before
		assert_true(moved.length() > 0.001, "se mueve")
		var cell: Vector2i = UnitRest.orbit_cell(o["turn"], 8)
		seen[cell] = true
		var nose: Vector2 = Vector2(0, 1).rotated((cell.y + cell.x / 8.0) * PI / 4)
		assert_true(moved.normalized().dot(nose) > 0.97, "va hacia donde apunta el morro (%s)" % cell)
	assert_eq(seen.size(), 64, "todos los rumbos de la hoja")


## Las filas de la hoja giran en el mismo sentido que la vuelta.
func test_orbit_turns_like_the_rows() -> void:
	for row in 8:
		var want := Vector2(SpriteAnimator.DIRECTIONS[row]).normalized()
		assert_true(Vector2(0, 1).rotated(row * PI / 4).dot(want) > 0.99, "fila %d" % row)


## Al partir encara su camino y vuelve al centro de la casilla enseguida; al llegar abre la vuelta desde ahí, sin saltos.
func test_flyer_leaves_and_returns_without_jumps() -> void:
	var rest := UnitRest.new()
	var now: float = 0.0
	rest.advance(1, now, true, 0)
	var last: Vector2 = rest.offset(1)
	var o: Dictionary = {}
	for i in 120:
		now += 1.0 / 60.0
		o = rest.advance(1, now, i >= 60, 3)
		assert_true(rest.offset(1).distance_to(last) < 0.12, "sin saltos (fotograma %d)" % i)
		last = rest.offset(1)
		if i == 59:
			assert_true(not o["steers"], "ya va recta")
			assert_eq(rest.offset(1), Vector2.ZERO, "por el centro")
			assert_eq(UnitRest.orbit_cell(float(o["turn"]) + 0.001, 8).y, 3, "encarada")
	assert_true(last.length() > 0.3, "vuelve a dar vueltas")
