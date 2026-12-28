class_name TurnScenes
extends RefCounted
## Qué merece verse de un turno resuelto. De los eventos y de lo que ve el jugador saca unas pocas escenas, la más
## importante primero, para que la cámara vaya de una a otra (`TurnShow`). Lógica pura: no toca la escena ni la cámara.
##
## Cada escena: `{cell: casilla central, title: rótulo, units y buildings: {id: true} que la protagonizan,
## score, show: casillas que tienen que verse}`; con enemigos recién avistados, `seen`: sus casillas.

## Como mucho estas escenas por turno: todo lo interesante, salvo en un turno desmesurado.
const MAX_SCENES := 12
## Mirando una partida entre máquinas se ve lo de todos: solo lo más importante, para que el turno no se eternice.
const MAX_WATCHED := 4
## Lo que pasa a esta distancia o menos (en casillas) es la misma escena.
const MERGE_RADIUS := 7
const SCORE_AGE := 80
const SCORE_RUINED := 60
const SCORE_MY_DEATH := 40
const SCORE_ENEMY_DEATH := 30
const SCORE_BUILDING_HIT := 15
const SCORE_ENEMY_SEEN := 25
const SCORE_BUILT := 20
const SCORE_HIT := 10


## `sees`: Callable(casilla) -> bool, lo que el jugador veía al empezar el turno. `sees_after`: lo que ve al acabarlo.
static func pick(events: Array[Dictionary], state: GameState, data: GameData, me: String, sees: Callable,
		sees_after: Callable = sees) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var before: Dictionary = Conquest.owners_before(events)
	for ev in events:
		var it: Dictionary = _item(ev, state, data, me, sees, before)
		if not it.is_empty():
			_add(found, it)
	for it in _sighted(events, state, me, sees, sees_after):
		_add(found, it)
	for ev in events:
		if ev.has("building_id"):
			for s in found:
				if (s["units"] as Dictionary).has(int(ev["victim_id"])) if String(ev["type"]) == "defense_shot" else _owns(s, ev, state):
					s["buildings"][int(ev["building_id"])] = true
	for s in found:
		s["title"] = _title(s)
		s["opening"] = _title(s, false)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["score"] > b["score"] if a["score"] != b["score"] else a["order"] < b["order"])
	return found.slice(0, MAX_WATCHED if me == GameSession.WATCHER else MAX_SCENES)


## `before`: dueño que tenían los edificios conquistados este turno (`Conquest.owners_before`).
static func _item(ev: Dictionary, state: GameState, data: GameData, me: String, sees: Callable, before: Dictionary) -> Dictionary:
	match String(ev["type"]):
		"attacked":
			var a: Unit = state.units.get(int(ev["attacker_id"]))
			var v: Unit = state.units.get(int(ev.get("victim_id", -1)))
			var b: Building = state.buildings.get(int(ev.get("building_id", -1)))
			var mine: bool = (a != null and a.owner == me) or (v != null and v.owner == me) or (b != null and before.get(b.id, b.owner) == me)
			if not mine and not (sees.call(ev["from"]) and sees.call(ev["to"])):
				return {}
			var ids: Array[int] = [int(ev["attacker_id"])]
			if ev.has("victim_id"):
				ids.append(int(ev["victim_id"]))
			var it: Dictionary = _new(ev["to"], SCORE_HIT, ids)
			it["fight"] = true
			if b != null:
				(it["show"] as Array).append_array(_corners(b))
				it["score"] = SCORE_BUILDING_HIT
				it["siege"] = ("Atacan: %s" if before.get(b.id, b.owner) == me else "Asedio: %s") % data.display_name(b.kind)
			return it
		"defense_shot":
			var v: Unit = state.units.get(int(ev["victim_id"]))
			if String(ev["owner"]) != me and (v == null or v.owner != me):
				return {}
			var it: Dictionary = _new(ev["to"], SCORE_HIT, [int(ev["victim_id"])] as Array[int])
			it["fight"] = true
			return it
		"died":
			var own: bool = String(ev["owner"]) == me
			if not own and not sees.call(ev["pos"]):
				return {}
			var it: Dictionary = _new(ev["pos"], SCORE_MY_DEATH if own else SCORE_ENEMY_DEATH, [int(ev["victim_id"])] as Array[int])
			it["fight"] = true
			it["lost" if own else "killed"] = 1
			return it
		"ruined":
			var b: Building = state.buildings.get(int(ev["building_id"]))
			var mine: bool = b != null and before.get(b.id, b.owner) == me
			if b == null or (not mine and not sees.call(ev["pos"])):
				return {}
			var it: Dictionary = _new_at(b, SCORE_RUINED)
			it["ruin"] = ("Has perdido: %s" if mine else "Destruido: %s") % data.display_name(b.kind)
			return it
		"captured":
			if me != String(ev["owner"]) and me != String(ev["from"]) and not sees.call(ev["pos"]):
				return {}
			var b: Building = state.buildings[int(ev["building_id"])]
			var it: Dictionary = _new_at(b, SCORE_RUINED)
			it["ruin"] = ("Conquistado: %s" if me == String(ev["owner"]) else "Te conquistan: %s" if me == String(ev["from"])
				else "Conquistan: %s") % data.display_name(b.kind)
			var city: int = (ev["city"] as Array).size()
			if city > 0:
				it["ruin"] += " y %d edificio%s" % [city, "" if city == 1 else "s"]
			return it
		"age_advanced":
			if String(ev["owner"]) != me and me != GameSession.WATCHER:
				return {}
			var b: Building = state.buildings.get(int(ev["building_id"]))
			if b == null:
				return {}
			var it: Dictionary = _new_at(b, SCORE_AGE)
			it["news"] = "Avanzas a la %s" % data.age_name(int(ev["age"])) if String(ev["owner"]) == me \
				else Hud.ages_news(state, data, [ev] as Array[Dictionary], me).trim_suffix(".")
			return it
		"researched":
			var step: String = data.tech_unit(String(ev["tech"]))
			var b: Building = state.buildings.get(int(ev["building_id"]))
			if String(ev["owner"]) != me or step == "" or b == null:
				return {}
			var it: Dictionary = _new(b.origin + b.size / 2, SCORE_BUILT, [] as Array[int])
			it["news"] = "Ya tienes %s" % data.plural_name(data.version_of(step, state.civ_of(me)))
			return it
		"treasure":
			if String(ev["owner"]) != me:
				return {}
			var it: Dictionary = _new(ev["pos"], SCORE_BUILT, [] as Array[int])
			it["news"] = "Tesoro: +%d de %s" % [int(ev["amount"]), Hud.BAR_NAMES[ev["resource_type"]].to_lower()]
			return it
		"built":
			var b: Building = state.buildings.get(int(ev["building_id"]))
			if b == null or b.owner != me or not _matters(b, data):
				return {}
			var it: Dictionary = _new_at(b, SCORE_BUILT)
			it["news"] = "Terminado: %s" % data.display_name(b.kind)
			return it
	return {}


## Enemigos que no se veían al empezar el turno y se ven al acabarlo, porque vienen ellos o porque el jugador se ha movido.
static func _sighted(events: Array[Dictionary], state: GameState, me: String, sees: Callable, sees_after: Callable) -> Array[Dictionary]:
	var from: Dictionary = {} # unidad -> casilla en la que empezó el turno
	for ev in events:
		if String(ev["type"]) == "moved" and not from.has(int(ev["unit_id"])):
			from[int(ev["unit_id"])] = ev["from"]
	var out: Array[Dictionary] = []
	for u: Unit in state.units.values():
		if u.owner == me or u.dead or u.attack <= 0 or sees.call(from.get(u.id, u.pos)) or not sees_after.call(u.pos):
			continue
		var it: Dictionary = _new(u.pos, SCORE_ENEMY_SEEN, [u.id] as Array[int])
		it["seen"] = [u.pos]
		out.append(it)
	return out


## Obras que se anuncian: las que entrenan, investigan o defienden (no casas, granjas, depósitos ni tramos de muralla).
static func _matters(b: Building, data: GameData) -> bool:
	return b.barrier == "" and b.kind != "monument" \
		and (not (data.buildings[b.kind].get("produces", []) as Array).is_empty() or int(data.buildings[b.kind].get("attack", 0)) > 0)


static func _new(cell: Vector2i, score: int, ids: Array[int]) -> Dictionary:
	var units: Dictionary = {}
	for id in ids:
		units[id] = true
	return {"cell": cell, "score": score, "units": units, "buildings": {}, "show": [cell]}


## Escena de un edificio: se ve entero.
static func _new_at(b: Building, score: int) -> Dictionary:
	var it: Dictionary = _new(b.origin + b.size / 2, score, [] as Array[int])
	it["show"] = _corners(b)
	return it


static func _corners(b: Building) -> Array:
	var far: Vector2i = b.origin + b.size - Vector2i.ONE
	return [b.origin, far, Vector2i(b.origin.x, far.y), Vector2i(far.x, b.origin.y)]


## Un suceso de edificio es de la escena que tiene su casilla.
static func _owns(s: Dictionary, ev: Dictionary, state: GameState) -> bool:
	var b: Building = state.buildings.get(int(ev["building_id"]))
	return b != null and (s["cells"] as Array).has(b.origin + b.size / 2)


## Une el suceso a la escena que comparte unidad o está al lado; si toca a varias, las junta todas.
static func _add(found: Array[Dictionary], it: Dictionary) -> void:
	it["order"] = found.size()
	it["cells"] = [it["cell"]]
	for i in range(found.size() - 1, -1, -1):
		var s: Dictionary = found[i]
		var d: Vector2i = ((s["cell"] as Vector2i) - (it["cell"] as Vector2i)).abs()
		if maxi(d.x, d.y) > MERGE_RADIUS and not _share_unit(s["units"], it["units"]):
			continue
		found.remove_at(i)
		it["order"] = mini(it["order"], s["order"])
		it["score"] += s["score"]
		(it["units"] as Dictionary).merge(s["units"])
		(it["cells"] as Array).append_array(s["cells"])
		(it["show"] as Array).append_array(s["show"])
		for k in ["lost", "killed"]:
			it[k] = int(it.get(k, 0)) + int(s.get(k, 0))
		if s.has("seen"):
			it["seen"] = (it.get("seen", []) as Array) + (s["seen"] as Array)
		for k in ["fight", "siege", "ruin", "news"]:
			if s.has(k):
				it[k] = s[k]
		var sum := Vector2i.ZERO
		for c: Vector2i in it["cells"]:
			sum += c
		it["cell"] = sum / (it["cells"] as Array).size()
	found.append(it)


static func _share_unit(a: Dictionary, b: Dictionary) -> bool:
	for id in a:
		if b.has(id):
			return true
	return false


## Rótulo de una escena; sin `tally`, sin decir aún cómo acaba el combate.
static func _title(s: Dictionary, tally: bool = true) -> String:
	for k in ["news", "ruin"]:
		if s.has(k):
			return s[k]
	if not s.has("fight"):
		return "Enemigos a la vista"
	var out: String = String(s.get("siege", "Combate"))
	if not tally:
		return out
	if int(s.get("lost", 0)) > 0:
		out += " · pierdes %d" % s["lost"]
	if int(s.get("killed", 0)) > 0:
		out += " · caen %d" % s["killed"]
	return out
