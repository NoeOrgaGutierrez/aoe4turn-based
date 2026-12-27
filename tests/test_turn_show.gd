extends "res://tests/base_test.gd"
## Cámara del turno: qué escenas se eligen (`TurnScenes`) y cómo se reparten en el tiempo (`TurnShow`).


func _w(c: Vector2i) -> Vector2:
	return Vector2((c.x - c.y) * 32.0, (c.x + c.y) * 16.0)


func _soldier(s: GameState, id: int, owner: String, pos: Vector2i) -> void:
	var u := Unit.new()
	u.id = id
	u.kind = "spearman"
	u.owner = owner
	u.pos = pos
	u.attack = 5
	s.units[id] = u


func _hit(a: int, v: int, from: Vector2i, to: Vector2i) -> Dictionary:
	return {"type": "attacked", "attacker_id": a, "victim_id": v, "damage": 5, "from": from, "to": to, "hp": 1,
		"ranged": false, "step": 0}


## Dos combates lejanos (uno con una baja propia), un combate ajeno en la niebla y un paseo.
func _battle(s: GameState) -> Array[Dictionary]:
	_soldier(s, 1, "player", Vector2i(10, 10))
	_soldier(s, 2, "rival", Vector2i(11, 10))
	_soldier(s, 3, "player", Vector2i(40, 40))
	_soldier(s, 4, "rival", Vector2i(41, 40))
	_soldier(s, 5, "rival", Vector2i(90, 90))
	_soldier(s, 6, "neutral", Vector2i(91, 90))
	_soldier(s, 7, "player", Vector2i(20, 20))
	return [
		_hit(1, 2, Vector2i(10, 10), Vector2i(11, 10)),
		_hit(4, 3, Vector2i(41, 40), Vector2i(40, 40)),
		{"type": "died", "victim_id": 3, "owner": "player", "kind": "spearman", "pos": Vector2i(40, 40)},
		_hit(5, 6, Vector2i(90, 90), Vector2i(91, 90)),
		{"type": "moved", "unit_id": 7, "from": Vector2i(20, 20), "to": Vector2i(21, 20), "path": [Vector2i(21, 20)] as Array[Vector2i]}]


func test_scenes_pick_what_matters_and_the_player_sees() -> void:
	var s := GameState.new()
	var sees := func(c: Vector2i) -> bool: return c.x < 60
	var got: Array[Dictionary] = TurnScenes.pick(_battle(s), s, GameData.new(), "player", sees)
	assert_eq(got.size(), 2, "el combate en la niebla y el paseo no son escenas")
	assert_eq(got[0]["title"], "Combate · pierdes 1", "primero la baja propia")
	assert_eq(got[1]["title"], "Combate", "")
	assert_eq(got[1]["cell"], Vector2i(11, 10), "")


func test_each_scene_waits_for_the_camera() -> void:
	var s := GameState.new()
	var ev: Array[Dictionary] = _battle(s)
	var picked: Array[Dictionary] = TurnScenes.pick(ev, s, GameData.new(), "player", func(_c: Vector2i) -> bool: return true)
	var show: TurnShow = TurnShow.build_show(ev, picked, _w, "normal", 1.5, {}, func(_from: Variant, _to: Vector2) -> bool: return false)
	var second: Dictionary = show.scenes[1]
	show.advance(show.scenes[0]["play"] + 1.9)
	assert_eq(show.anim_of(3), "die", "en la primera escena cae el lancero")
	assert_eq(show.anim_of(int(picked[1]["units"].keys()[0])), "idle", "la segunda aún no ha empezado")
	assert_eq(show.position_of(7), _w(Vector2i(21, 20)), "lo que no sale en ninguna escena ya se ha movido")
	show.advance(float(second["play"]) + 1.9 - show.time)
	assert_eq(show.scene_now()["title"], second["title"], "la cámara está en la segunda")
	assert_eq(show.anim_of(3), "die", "los caídos siguen en el suelo")
	show.skip()
	assert_true(show.is_finished() and show.scene_now().is_empty(), "")


## El parte cuenta los golpes en orden, cada respuesta detrás de su golpe, con la vida que queda tras cada uno.
func test_fight_log_tells_each_blow() -> void:
	var data := GameData.new()
	data.load_all()
	var state := GameState.new()
	for i in 3:
		var u := Unit.create(state.new_id(), "spearman", Vector2i(5 + i, 5), data)
		u.owner = "rival" if i == 2 else "player"
		state.units[u.id] = u
	var ids: Array = state.units.keys()
	var events: Array[Dictionary] = [
		{"n": 0, "type": "attacked", "attacker_id": ids[0], "victim_id": ids[2], "damage": 7, "hp": 8, "step": 0},
		{"n": 1, "type": "attacked", "attacker_id": ids[1], "victim_id": ids[2], "damage": 7, "hp": 1, "step": 0},
		{"n": 2, "type": "attacked", "attacker_id": ids[2], "victim_id": ids[0], "damage": 7, "hp": 15, "step": 0, "counter": true},
	]
	var texts: Array = FightLog.lines(events, state, data, "player").map(func(l: Dictionary) -> String: return l["text"])
	assert_eq(texts, ["Tu lancero 1 → lancero del rival: −7, le quedan 8", "Responde lancero del rival → tu lancero 1: −7, le quedan 15",
		"Tu lancero 2 → lancero del rival: −7, le quedan 1"])


## «Enemigos a la vista» sale por el que viene y por el que se descubre al andar, y solo si se sigue viendo al acabar el turno.
func test_enemies_in_sight_are_the_ones_seen_when_the_turn_ends() -> void:
	var s := GameState.new()
	_soldier(s, 1, "rival", Vector2i(30, 10)) # quieto: lo descubre el jugador
	_soldier(s, 2, "rival", Vector2i(10, 50)) # entra donde el jugador ya no ve
	_soldier(s, 3, "rival", Vector2i(31, 40)) # llega andando
	_soldier(s, 4, "rival", Vector2i(12, 80)) # ya se veía
	var events: Array[Dictionary] = []
	for m: Array in [[2, Vector2i(10, 51)], [3, Vector2i(35, 40)]]:
		var to: Vector2i = (s.units[m[0]] as Unit).pos
		events.append({"type": "moved", "unit_id": m[0], "from": m[1], "to": to, "path": [to] as Array[Vector2i]})
	var before := func(c: Vector2i) -> bool: return c.x < 20 and c.y != 51
	var after := func(c: Vector2i) -> bool: return c.x < 32 and c.y != 50
	var got: Array[Dictionary] = TurnScenes.pick(events, s, GameData.new(), "player", before, after)
	assert_eq(got.map(func(it: Dictionary) -> Array: return it["seen"]), [[Vector2i(30, 10)], [Vector2i(31, 40)]], "")
	assert_eq(got[0]["title"], "Enemigos a la vista", "")
