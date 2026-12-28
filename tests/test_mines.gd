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


## Pasos andando desde la base de `who` hasta la casilla libre más cercana a `p`, sin contar árboles ni bichos.
func _walk(s: GameState, data: GameData, who: int, p: Vector2i) -> int:
	var map := GameMap.create(s.map.width, s.map.height)
	for y in map.height:
		for x in map.width:
			map.set_terrain(Vector2i(x, y), s.map.get_terrain(Vector2i(x, y)))
	var field: PackedInt32Array = Pathfinder.distance_field(map, data.start_positions()[who])
	return field[p.y * map.width + p.x]


func test_every_map_type_has_the_same_mines_for_both() -> void:
	var data := _data()
	for type: String in data.map_types_data["types"]:
		for size: int in [56, 72, 96]:
			var s: GameState = MapGenerator.generate(5, data, type, size)
			var want: int = MineGenerator.per_player(data, data.map_size(), 2) / 2 * int(data.mine_rules()["vein"]) * 2
			for ore in MineGenerator.TYPES:
				var cells: Array[Vector2i] = _far_mines(s, data, ore)
				var tag: String = "%s %s %d" % [ore, type, size]
				if type == "montanas": # lleva además las vetas de sus montañas
					assert_true(cells.size() >= want, tag)
				else:
					assert_eq(cells.size(), want, tag)
				for c in cells:
					assert_true(cells.has(MapGenerator.mirror(c, data.map_size())), "espejo " + tag)


func test_mines_reach_the_whole_map() -> void:
	var data := _data()
	for sd in [1, 7, 42]:
		var s: GameState = MapGenerator.generate(sd, data, "continental", 72)
		var all: Array[Vector2i] = _far_mines(s, data, "gold") + _far_mines(s, data, "stone")
		var quarters: Dictionary = {}
		for c in all:
			quarters[Vector2i(c.x / 36, c.y / 36)] = true
		assert_eq(quarters.size(), 4, "en los cuatro cuartos del mapa, semilla %d" % sd)
		for r: ResourceNode in s.resources.values():
			if r.type in MineGenerator.TYPES:
				assert_eq(r.remaining, data.resource_amount(r.type), "la cantidad de siempre")


func test_with_more_players_everyone_gets_the_same() -> void:
	var data := _data()
	for players in [3, 5, 8]:
		var s: GameState = MapGenerator.generate(11, data, "lagos", 72, players)
		var each: int = MineGenerator.per_player(data, data.map_size(), players) / 2 * int(data.mine_rules()["vein"])
		for ore in MineGenerator.TYPES:
			var cells: Array[Vector2i] = _far_mines(s, data, ore)
			assert_eq(cells.size(), each * players, "%s con %d jugadores" % [ore, players])
			var by_player: Array = []
			for i in players:
				by_player.append([])
			for c in cells:
				var walks: Array[int] = []
				for i in players:
					walks.append(_walk(s, data, i, c))
				by_player[walks.find(walks.min())].append(walks.min())
			for i in players:
				by_player[i].sort()
				assert_eq(by_player[i].size(), each, "%s del jugador %d de %d" % [ore, i, players])
				for k in mini(by_player[i].size(), by_player[0].size()):
					assert_true(absi(by_player[i][k] - by_player[0][k]) <= 5, "a los mismos pasos: %s y %s" % [by_player[i], by_player[0]])


func test_count_comes_from_the_data() -> void:
	var data := _data()
	data.config["mines"] = {"count": 0}
	var s: GameState = MapGenerator.generate(5, data, "continental", 72)
	assert_true(_far_mines(s, data, "gold").is_empty() and _far_mines(s, data, "stone").is_empty(), "sin vetas: solo las de las bases")
