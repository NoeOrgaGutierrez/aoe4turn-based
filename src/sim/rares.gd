class_name Rares
extends RefCounted
## Recursos raros (`docs/diseño/comercio.md`): sitios neutrales del mapa (`rare` en `data/buildings.json`) que no se recogen con aldeanos. Un
## comerciante que va allí se queda instalado y, mientras siga vivo en su sitio, su jugador tiene la ventaja del recurso y algo de oro
## cada turno. Uno por sitio: el primero que llega. `GameState.rares_held` guarda de quién es cada uno.


static func is_rare(data: GameData, b: Building) -> bool:
	return b != null and data.buildings.get(b.kind, {}).has("rare")


## Clases de recurso raro que hay en `data/`, por orden.
static func kinds(data: GameData) -> Array[String]:
	var out: Array[String] = []
	for kind in data.buildings:
		if data.buildings[kind].has("rare"):
			out.append(String(kind))
	return out


## Recursos raros que conoce `who`, por id.
static func known(state: GameState, data: GameData, who: String) -> Array[Building]:
	var out: Array[Building] = []
	var fog: Vision = state.vision_of(who)
	for b in _all(state, data):
		if fog == null or fog.knows_building(b.id):
			out.append(b)
	return out


static func _all(state: GameState, data: GameData) -> Array[Building]:
	var out: Array[Building] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		if is_rare(data, state.buildings[id]):
			out.append(state.buildings[id])
	return out


## Recurso raro al que está destinado `u`, o null. Antes acaba lo que lleve encima.
static func site_of(state: GameState, data: GameData, u: Unit) -> Building:
	if u.route < 0 or u.carry_amount > 0 or u.cargo_to != "" or not Trade.is_trader(data, u.kind):
		return null
	var b: Building = state.buildings.get(u.route)
	return b if is_rare(data, b) else null


## ¿Está `u` instalado en `b`?
static func settled(state: GameState, data: GameData, u: Unit, b: Building) -> bool:
	return not u.dead and Trade.is_trading(u) and site_of(state, data, u) == b and b.is_adjacent(u.pos)


## Clases distintas que tiene `who`: tener dos iguales no da el doble.
static func held_kinds(state: GameState, who: String) -> Array[String]:
	var out: Array[String] = []
	for id in state.rares_held:
		var b: Building = state.buildings.get(id)
		if state.rares_held[id] == who and b != null and not out.has(b.kind):
			out.append(b.kind)
	out.sort()
	return out


## De quién es `b` según lo que ve `who`: "" si no es de nadie o no lo ve ahora mismo.
static func holder_seen(state: GameState, b: Building, who: String) -> String:
	var owner: String = String(state.rares_held.get(b.id, ""))
	if owner == "" or state.allied(owner, who):
		return owner
	var fog: Vision = state.vision_of(who)
	return owner if fog == null or b.cells().any(fog.is_visible) else ""


## Comerciante de `market` más cercano a `b` que aún no está destinado a un recurso raro, o null.
static func free_trader(state: GameState, data: GameData, market: Building, b: Building) -> Unit:
	var best: Unit = null
	for u in Trade.traders(state, data, market.owner, market.id):
		if u.cargo_to != "" or is_rare(data, state.buildings.get(u.route)):
			continue
		if best == null or Trade._far(u.pos, b) + (100 if u.carry_amount > 0 else 0) < Trade._far(best.pos, b) + (100 if best.carry_amount > 0 else 0):
			best = u
	return best


## Al acabar el turno: quien estaba instalado y sigue, se lo queda; si no, pasa al que haya llegado (si llegan varios a la vez, a suertes).
static func update(state: GameState, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var there: Dictionary = {} # sitio -> bandos con un comerciante instalado, por orden de plaza
	for u: Unit in state.units.values():
		var b: Building = site_of(state, data, u)
		if b == null or not settled(state, data, u, b) or state.eliminated.has(u.owner):
			continue
		if not there.has(b.id):
			there[b.id] = [] as Array[String]
		if not there[b.id].has(u.owner):
			there[b.id].append(u.owner)
	for b in _all(state, data):
		var before: String = String(state.rares_held.get(b.id, ""))
		var who: Array = there.get(b.id, [])
		if who.has(before) or (before == "" and who.is_empty()):
			continue
		var now: String = ""
		if not who.is_empty():
			who.sort_custom(func(x: String, y: String) -> bool: return state.players.find(x) < state.players.find(y))
			now = who[absi(hash([state.seed, state.turn, b.id])) % who.size()]
		if now == "":
			state.rares_held.erase(b.id)
		else:
			state.rares_held[b.id] = now
		out.append({"type": "rare", "building_id": b.id, "kind": b.kind, "owner": now, "before": before, "pos": b.origin})
		for owner: String in [before, now]:
			if owner != "":
				state.refresh_units(owner, data)
	return out


## Lo que da cada turno a `who` cada sitio suyo: sitio -> {recurso: cantidad}.
static func income(state: GameState, data: GameData, who: String) -> Dictionary:
	var out: Dictionary = {}
	var ids: Array = state.rares_held.keys()
	ids.sort()
	for id in ids:
		if state.rares_held[id] == who and state.buildings.has(id):
			out[id] = data.buildings[(state.buildings[id] as Building).kind]["rare"].get("income", {})
	return out


# --- En el mapa ---

## Coloca los recursos raros en parejas espejadas, con un generador propio. Por cada 2 jugadores, `safe_pairs` parejas del mismo recurso a media
## distancia de las bases (uno para cada lado) y `middle_pairs` de recursos distintos cerca del centro, para disputárselos.
static func place(state: GameState, data: GameData, reach: PackedByteArray) -> void:
	var cfg: Dictionary = data.config.get("rares", {})
	var list: Array[String] = kinds(data)
	if cfg.is_empty() or list.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([state.seed, "rares"])
	for i in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: String = list[i]
		list[i] = list[j]
		list[j] = t
	var taken: Array[Vector2i] = []
	for b in state.buildings.values():
		if Trade.is_post(data, b):
			taken.append(b.origin)
	var next: int = 0
	for middle: bool in [true, false]:
		for _i in MapTypes.per_players(int(cfg["middle_pairs" if middle else "safe_pairs"]), state.players.size()):
			var at: Array[Vector2i] = _pair(state, data, reach, rng, cfg, taken, data.building_size(list[0]), middle)
			if at.is_empty():
				continue
			for n in 2:
				_add(state, data, list[next % list.size()], at[n])
				if middle or n == 1:
					next += 1
			taken.append_array(at)
	state.rebuild_occupancy()


static func _pair(state: GameState, data: GameData, reach: PackedByteArray, rng: RandomNumberGenerator, cfg: Dictionary, taken: Array[Vector2i],
		size: Vector2i, middle: bool) -> Array[Vector2i]:
	var map := Vector2i(state.map.width, state.map.height)
	var side: int = mini(map.x, map.y)
	var starts: Array[Vector2i] = data.start_positions()
	for attempt in 3000:
		var ease: float = float(attempt) / 3000.0 # si el terreno no deja, se va conformando
		var c := Vector2i(rng.randi_range(2, map.x - size.x - 2), rng.randi_range(2, map.y - size.y - 2))
		var m: Vector2i = MapGenerator.mirror(c + size - Vector2i.ONE, map)
		var off: Vector2i = (c * 2 + size - map).abs() / 2
		if middle and maxi(off.x, off.y) > side * (float(cfg["middle_distance"]) + 0.35 * ease):
			continue
		var near: int = int(side * float(cfg["min_start_distance"]) * (1.0 - 0.5 * ease))
		var apart: int = maxi(int(side * float(cfg["min_distance"]) * (1.0 - 0.6 * ease)), size.x + 3)
		if MapGenerator._far_from(c, starts, near) and MapGenerator._far_from(m, starts, near) \
				and MapGenerator._far_from(c, taken + ([m] as Array[Vector2i]), apart) and MapGenerator._far_from(m, taken, apart) \
				and Trade._clear(state, c, size, reach) and Trade._clear(state, m, size, reach):
			return [c, m]
	return []


static func _add(state: GameState, data: GameData, kind: String, at: Vector2i) -> void:
	var b := Building.new()
	b.id = state.new_id()
	b.kind = kind
	b.owner = Unit.OWNER_NEUTRAL
	b.origin = at
	b.size = data.building_size(kind)
	b.init_hp(data)
	state.buildings[b.id] = b
