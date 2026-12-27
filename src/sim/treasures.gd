class_name Treasures
extends RefCounted
## Tesoros del mapa: premian explorar y limpiar campamentos. Los sueltos van en pares espejados, los dos jugadores tienen
## los mismos a la misma distancia; cada campamento de saqueadores guarda además su botín. Se recogen al pasar por
## ellos y se cobran al resolver el turno. Cada uno: `{pos: Vector2i, type: recurso, amount: int}` en `GameState.treasures`, y `taken`, los
## jugadores que ya lo han cogido este turno (el otro no lo sabe hasta que se resuelve).


## Coloca los tesoros con un generador propio (no gasta números del `rng` del mapa). `reach`: casillas a las que se llega
## desde las bases.
static func place(state: GameState, data: GameData, reach: PackedByteArray) -> void:
	var cfg: Dictionary = data.treasure_rules()
	for cell in state.relics: # el centro de cada campamento
		state.treasures.append({"pos": cell, "type": "gold", "amount": int(cfg["camp_gold"])})
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([state.seed, "treasures"])
	var starts: Array[Vector2i] = data.start_positions()
	var size := Vector2i(state.map.width, state.map.height)
	var types: Array = (cfg["amounts"] as Dictionary).keys()
	var pairs: int = 0
	var wanted: int = MapTypes.per_players(int(cfg["pairs"]), state.players.size())
	for _attempt in 2000:
		if pairs >= wanted:
			return
		var c := Vector2i(rng.randi_range(2, size.x - 3), rng.randi_range(2, size.y - 3))
		var m: Vector2i = MapGenerator.mirror(c, size)
		var near: int = 1 << 30
		for s in starts:
			near = mini(near, mini(_dist(c, s), _dist(m, s)))
		if near < int(cfg["min_start_distance"]) or near > int(cfg["max_start_distance"]) \
				or not _fits(state, c, reach, int(cfg["spacing"])) or not _fits(state, m, reach, int(cfg["spacing"])) \
				or _dist(c, m) < int(cfg["spacing"]):
			continue
		var type: String = types[pairs % types.size()]
		for cell: Vector2i in [c, m]:
			state.treasures.append({"pos": cell, "type": type, "amount": int(cfg["amounts"][type])})
		pairs += 1


## `who` coge los tesoros por los que pasa andando este turno, sobre o junto a `cells`: ya son suyos aunque
## siga su camino, y los cobra al resolver el turno. Devuelve los cogidos.
static func claim(state: GameState, who: String, cells: Array[Vector2i]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state.stocks_of(who).is_empty(): # los saqueadores y los lobos no cogen nada
		return out
	for t: Dictionary in state.treasures:
		if not cells.any(func(c: Vector2i) -> bool: return _dist(c, t["pos"]) <= 1) \
				or taken_by(t, who) or UnitTraits.guarded(state, t["pos"], who):
			continue
		t["taken"] = t.get("taken", []) + [who]
		out.append(t)
	return out


static func taken_by(t: Dictionary, who: String) -> bool:
	return (t.get("taken", []) as Array).has(who)


## Se lleva el tesoro quien pasó por él andando o acaba el turno encima o al lado, si ya no lo guarda ningún saqueador. Si son
## varios jugadores en el mismo turno, se reparte a partes iguales.
static func collect(state: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t: Dictionary in state.treasures.duplicate():
		var who: Array[String] = _takers(state, t["pos"])
		if UnitTraits.guarded(state, t["pos"]):
			who.clear()
		for owner: String in t.get("taken", []):
			if not who.has(owner):
				who.append(owner)
		if who.is_empty():
			continue
		state.treasures.erase(t)
		for owner in who:
			var amount: int = int(t["amount"]) / who.size()
			var stocks: Dictionary = state.stocks_of(owner)
			stocks[t["type"]] = int(stocks[t["type"]]) + amount
			out.append({"type": "treasure", "owner": owner, "pos": t["pos"], "resource_type": t["type"], "amount": amount})
	return out


static func _takers(state: GameState, cell: Vector2i) -> Array[String]:
	var out: Array[String] = []
	for who: String in state.players:
		if state.units.values().any(func(u: Unit) -> bool: return u.owner == who and not u.dead and _dist(u.pos, cell) <= 1):
			out.append(who)
	return out


static func _fits(state: GameState, c: Vector2i, reach: PackedByteArray, spacing: int) -> bool:
	if not state.map.is_walkable(c) or reach[c.y * state.map.width + c.x] != 1:
		return false
	return state.treasures.all(func(t: Dictionary) -> bool: return _dist(t["pos"], c) >= spacing)


static func _dist(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
