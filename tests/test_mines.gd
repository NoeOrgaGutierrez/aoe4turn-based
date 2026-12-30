extends "res://tests/base_test.gd"
## Vetas de oro y piedra repartidas por todo el mapa (`MineGenerator`).


func _data() -> GameData:
	var d := GameData.new()
	assert_true(d.load_all(), "datos cargados")
	return d


## Minas de `type` fuera de las zonas de inicio.
func _far_mines(s: GameState, data: GameData, type: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r: ResourceNode in s.resources.values():
		if r.type == type and MapGenerator._far_from(r.pos, data.start_positions(), data.start_radius() + 3):
			out.append(r.pos)
	return out


func test_every_map_type_has_as_much_gold_as_stone() -> void:
	var data := _data()
	var vein: Array = data.mine_rules()["vein"]
	for type: String in data.map_types_data["types"]:
		for size: int in [56, 72, 96]:
			var s: GameState = MapGenerator.generate(5, data, type, size)
			var veins: int = MineGenerator.total(data, data.map_size()) / 2
			for ore in MineGenerator.TYPES:
				var cells: Array[Vector2i] = _far_mines(s, data, ore)
				var tag: String = "%s %s %d: %d" % [ore, type, size, cells.size()]
				assert_true(cells.size() >= veins * int(vein[0]), tag)
				if not type in ["montanas", "azar"]: # las montañas llevan además las suyas
					assert_true(cells.size() <= veins * int(vein[1]), tag)


func test_mines_reach_the_whole_map() -> void:
	var data := _data()
	for sd in [1, 7, 42]:
		var s: GameState = MapGenerator.generate(sd, data, "continental", 72)
		var all: Array[Vector2i] = _far_mines(s, data, "gold") + _far_mines(s, data, "stone")
		var quarters: Dictionary = {}
		for c in all:
			quarters[Vector2i(c.x / 36, c.y / 36)] = true
		assert_true(quarters.size() >= 3, "en casi todos los cuartos del mapa, semilla %d" % sd)
		for r: ResourceNode in s.resources.values():
			if r.type in MineGenerator.TYPES:
				assert_eq(r.remaining, data.resource_amount(r.type), "la cantidad de siempre")


## No están repartidas a medida: ni las mismas ni a la misma distancia para cada jugador.
func test_mines_are_not_dealt_evenly() -> void:
	var data := _data()
	var uneven: int = 0
	for sd in 6:
		var s: GameState = MapGenerator.generate(sd, data, "arena", 72)
		var near: Array[int] = [0, 0]
		for c in _far_mines(s, data, "gold"):
			var d: Array = data.start_positions().map(func(p: Vector2i) -> float: return p.distance_to(c))
			near[0 if d[0] < d[1] else 1] += 1
		uneven += int(near[0] != near[1])
	assert_true(uneven >= 3, "mapas desiguales: %d de 6" % uneven)


func test_count_comes_from_the_data() -> void:
	var data := _data()
	data.config["mines"] = {"count": 0}
	var s: GameState = MapGenerator.generate(5, data, "continental", 72)
	assert_true(_far_mines(s, data, "gold").is_empty() and _far_mines(s, data, "stone").is_empty(), "sin vetas: solo las de las bases")
