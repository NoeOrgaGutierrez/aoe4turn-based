class_name ScoutExplorer
extends RefCounted
## Exploración automática del explorador (#187). Elige, sin azar y sin cambiar el estado, adónde ir este
## turno para descubrir casillas nunca vistas (`Vision.explored == 0`). Usa el mapa real (la ruta no
## revela nada). Las casillas inalcanzables (agua, cercadas) no cuentan como pendientes.

const KIND_NONE := "none"
const KIND_VISIT := "visit"
const KIND_HOME := "home"


## Decisión para `u`: {"kind": KIND_VISIT, "target": Vector2i} o {"kind": KIND_HOME, "target": Vector2i}
## (nada alcanzable por descubrir: volver al centro urbano) o {"kind": KIND_NONE} (sin centro urbano o
## sin niebla: la orden termina). Las distancias son pasos de ruta (8 vecinas, sin cortar esquinas).
static func choose(state: GameState, data: GameData, u: Unit) -> Dictionary:
	var vision: Vision = state.vision_of(u.owner)
	if vision == null:
		return {"kind": KIND_NONE}
	var map: GameMap = state.map
	var field: PackedInt32Array = Pathfinder.distance_field(map, u.pos, u.owner)
	var towers: Array[Building] = CombatForecast._known_towers(state, data, vision, u.owner) # no acaba el turno a su alcance
	# Un tesoro conocido y sin guardar cerca de la ruta va antes que seguir descubriendo.
	var loot_dist: int = int(data.treasure_rules()["detour"]) + 1
	var loot: Vector2i = Pathfinder.NO_CELL
	for t: Dictionary in state.treasures:
		if Treasures.taken_by(t, u.owner):
			continue
		var cell: Vector2i = t["pos"]
		var d: int = field[cell.y * map.width + cell.x]
		if d >= 0 and d < loot_dist and vision.is_explored(cell) and not _under_fire(data, towers, cell):
			loot = cell
			loot_dist = d
	if loot != Pathfinder.NO_CELL:
		return {"kind": KIND_VISIT, "target": loot}
	var radius: int = state.mods_of(u.owner, data).vision_radius(u.kind, data.vision_radius(u.kind))
	var best: int = -1
	var best_gain: int = 0
	var best_dist: int = 0
	var near: int = -1 # casilla nunca vista más cercana por ruta (si nada a alcance descubre)
	var near_dist: int = 0
	for i in field.size():
		var d: int = field[i]
		if d < 0:
			continue
		var p := Vector2i(i % map.width, i / map.width)
		if not towers.is_empty() and _under_fire(data, towers, p):
			continue
		if not vision.is_explored(p) and (near < 0 or d < near_dist):
			near = i
			near_dist = d
		if d > u.pace():
			continue
		var gain: int = _unexplored_seen_from(vision, p, radius)
		if gain > best_gain or (gain == best_gain and gain > 0 and d < best_dist):
			best = i
			best_gain = gain
			best_dist = d
	if best >= 0:
		return {"kind": KIND_VISIT, "target": Vector2i(best % map.width, best / map.width)}
	if near >= 0:
		return {"kind": KIND_VISIT, "target": Vector2i(near % map.width, near / map.width)}
	var home: Building = town_center(state, u.owner)
	if home == null:
		return {"kind": KIND_NONE}
	# Casilla adyacente al centro urbano más cercana por ruta (empate: menor y, luego x).
	var target: Vector2i = u.pos
	var target_dist: int = -1
	for c in home.adjacent_cells():
		var d: int = field[c.y * map.width + c.x] if map.in_bounds(c) else -1
		if d >= 0 and (target_dist < 0 or d < target_dist
				or (d == target_dist and (c.y < target.y or (c.y == target.y and c.x < target.x)))):
			target = c
			target_dist = d
	return {"kind": KIND_HOME, "target": target}


static func _under_fire(data: GameData, towers: Array[Building], p: Vector2i) -> bool:
	for b in towers:
		if Defensas.footprint_distance(p, b) <= int(data.defense(b.kind)["range"]):
			return true
	return false


## Casillas nunca vistas que descubriría una unidad con visión `r` desde `p`.
static func _unexplored_seen_from(vision: Vision, p: Vector2i, r: int) -> int:
	var gain: int = 0
	for y in range(maxi(p.y - r, 0), mini(p.y + r, vision.height - 1) + 1):
		for x in range(maxi(p.x - r, 0), mini(p.x + r, vision.width - 1) + 1):
			if (x - p.x) * (x - p.x) + (y - p.y) * (y - p.y) <= r * r \
					and vision.explored[y * vision.width + x] == 0:
				gain += 1
	return gain


## Centro urbano del jugador `owner`: el de menor id que esté terminado y en pie o, si no hay ninguno, el de menor id.
static func town_center(state: GameState, owner: String = Unit.OWNER_PLAYER) -> Building:
	var fallback: Building = null
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if b.kind != "town_center" or b.owner != owner:
			continue
		if b.complete and not b.is_ruined():
			return b
		if fallback == null:
			fallback = b
	return fallback
