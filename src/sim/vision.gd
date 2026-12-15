class_name Vision
extends RefCounted
## Niebla de guerra: casillas exploradas y visibles, y memoria de lo visto (spec 007).
## Solo depende de datos y estado: sin azar, determinista y serializable (principio II).

const UNSEEN: int = 0
const EXPLORED: int = 1
const VISIBLE: int = 2

var width: int = 0
var height: int = 0
## 1 = alguna vez visible. Monótono: nunca vuelve a 0.
var explored: PackedByteArray = PackedByteArray()
## 1 = visible ahora. visible ⊆ explored. No se serializa.
var visible: PackedByteArray = PackedByteArray()
## Última instantánea vista de cada recurso: id -> {type, pos, remaining}.
var seen_resources: Dictionary = {}
## Última instantánea vista de cada edificio: id -> {kind, origin, size, complete, progress, effort}.
var seen_buildings: Dictionary = {}


static func create(w: int, h: int) -> Vision:
	var v := Vision.new()
	v.width = w
	v.height = h
	v.explored.resize(w * h)
	v.explored.fill(0)
	v.visible.resize(w * h)
	v.visible.fill(0)
	return v


func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height


func is_visible(p: Vector2i) -> bool:
	return in_bounds(p) and visible[p.y * width + p.x] == 1


func is_explored(p: Vector2i) -> bool:
	return in_bounds(p) and explored[p.y * width + p.x] == 1


## UNSEEN, EXPLORED o VISIBLE. Fuera del mapa cuenta como UNSEEN.
func cell_state(p: Vector2i) -> int:
	if is_visible(p):
		return VISIBLE
	if is_explored(p):
		return EXPLORED
	return UNSEEN


func knows_resource(id: int) -> bool:
	return seen_resources.has(id)


func knows_building(id: int) -> bool:
	return seen_buildings.has(id)


## true si toda la huella está dentro del mapa y ya explorada.
func footprint_explored(origin: Vector2i, size: Vector2i) -> bool:
	for y in size.y:
		for x in size.x:
			if not is_explored(origin + Vector2i(x, y)):
				return false
	return true


## Recalcula `visible` desde las unidades y edificios y actualiza lo explorado y la memoria.
func update(state: GameState, data: GameData) -> void:
	_compute_visible(state, data, {})
	_update_memory(state)


## Copia solo visual (casillas visibles y exploradas, sin memoria) para la niebla en tiempo real.
func duplicate_visual() -> Vision:
	var v := Vision.create(width, height)
	v.explored = explored.duplicate()
	v.visible = visible.duplicate()
	return v


## Visibilidad con posiciones interpoladas `unit_pos` (id -> Vector2 en casillas) en vez de las
## del estado; marca explorado lo visible. No toca la memoria. Con las posiciones finales da lo
## mismo que `update` (spec 165, plan decisión 9): solo la capa visual la usa mientras se anima.
func live_update(state: GameState, data: GameData, unit_pos: Dictionary) -> void:
	_compute_visible(state, data, unit_pos)


func _compute_visible(state: GameState, data: GameData, unit_pos: Dictionary) -> void:
	visible.fill(0)
	for id in _sorted(state.units):
		var u: Unit = state.units[id]
		_reveal_from(unit_pos.get(id, u.pos), data.vision_radius(u.kind))
	for id in _sorted(state.buildings):
		var b: Building = state.buildings[id]
		var r: int = data.vision_radius(b.kind) if b.complete else data.site_vision()
		_reveal(b.origin, b.size, r)


## Casillas visibles desde la posición real `pos` con visión `r`: las que tienen su centro a
## distancia euclídea ≤ r (spec 165, FR-015). Función pura, reutilizable por la UI para la niebla
## en tiempo real; devuelve las casillas dentro del mapa de `w`×`h`.
static func cells_seen_from(pos: Vector2, r: float, w: int, h: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var x0: int = maxi(floori(pos.x - r - 0.5), 0)
	var x1: int = mini(ceili(pos.x + r + 0.5), w - 1)
	var y0: int = maxi(floori(pos.y - r - 0.5), 0)
	var y1: int = mini(ceili(pos.y + r + 0.5), h - 1)
	var r2: float = r * r + 1e-9
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if Vector2(x + 0.5, y + 0.5).distance_squared_to(pos) <= r2:
				out.append(Vector2i(x, y))
	return out


func _reveal_from(pos: Vector2, r: int) -> void:
	for c in cells_seen_from(pos, float(r), width, height):
		var i: int = c.y * width + c.x
		visible[i] = 1
		explored[i] = 1


## Marca visibles y exploradas las casillas a distancia euclídea ≤ r de la huella.
func _reveal(origin: Vector2i, size: Vector2i, r: int) -> void:
	var r2: int = r * r
	var x0: int = maxi(origin.x - r, 0)
	var x1: int = mini(origin.x + size.x - 1 + r, width - 1)
	var y0: int = maxi(origin.y - r, 0)
	var y1: int = mini(origin.y + size.y - 1 + r, height - 1)
	for y in range(y0, y1 + 1):
		var dy: int = maxi(maxi(origin.y - y, 0), y - (origin.y + size.y - 1))
		for x in range(x0, x1 + 1):
			var dx: int = maxi(maxi(origin.x - x, 0), x - (origin.x + size.x - 1))
			if dx * dx + dy * dy <= r2:
				var i: int = y * width + x
				visible[i] = 1
				explored[i] = 1


func _update_memory(state: GameState) -> void:
	for id in state.resources:
		var r: ResourceNode = state.resources[id]
		if is_visible(r.pos):
			seen_resources[id] = {"type": r.type, "pos": r.pos, "remaining": r.remaining}
	for id in seen_resources.keys():
		if not state.resources.has(id) and is_visible(seen_resources[id]["pos"]):
			seen_resources.erase(id)
	for id in state.buildings:
		var b: Building = state.buildings[id]
		if _any_visible(b.origin, b.size):
			seen_buildings[id] = {"kind": b.kind, "origin": b.origin, "size": b.size,
				"complete": b.complete, "progress": b.progress, "effort": b.effort}
	for id in seen_buildings.keys():
		if not state.buildings.has(id) \
				and _any_visible(seen_buildings[id]["origin"], seen_buildings[id]["size"]):
			seen_buildings.erase(id)


func _any_visible(origin: Vector2i, size: Vector2i) -> bool:
	for y in size.y:
		for x in size.x:
			if is_visible(origin + Vector2i(x, y)):
				return true
	return false


static func _sorted(entities: Dictionary) -> Array:
	var ids: Array = entities.keys()
	ids.sort()
	return ids


func to_dict() -> Dictionary:
	var res: Array = []
	for id in _sorted(seen_resources):
		var s: Dictionary = seen_resources[id]
		res.append({"id": id, "type": s["type"], "pos": [s["pos"].x, s["pos"].y],
			"remaining": s["remaining"]})
	var blds: Array = []
	for id in _sorted(seen_buildings):
		var s: Dictionary = seen_buildings[id]
		blds.append({"id": id, "kind": s["kind"], "origin": [s["origin"].x, s["origin"].y],
			"size": [s["size"].x, s["size"].y], "complete": s["complete"],
			"progress": s["progress"], "effort": s["effort"]})
	return {
		"width": width,
		"height": height,
		"explored": Marshalls.raw_to_base64(explored),
		"seen_resources": res,
		"seen_buildings": blds,
	}


static func from_dict(d: Dictionary) -> Vision:
	var v := Vision.create(int(d["width"]), int(d["height"]))
	var raw: PackedByteArray = Marshalls.base64_to_raw(String(d["explored"]))
	if raw.size() == v.explored.size():
		v.explored = raw
	for r in d.get("seen_resources", []):
		v.seen_resources[int(r["id"])] = {"type": String(r["type"]),
			"pos": Vector2i(int(r["pos"][0]), int(r["pos"][1])), "remaining": int(r["remaining"])}
	for b in d.get("seen_buildings", []):
		v.seen_buildings[int(b["id"])] = {"kind": String(b["kind"]),
			"origin": Vector2i(int(b["origin"][0]), int(b["origin"][1])),
			"size": Vector2i(int(b["size"][0]), int(b["size"][1])),
			"complete": bool(b["complete"]), "progress": int(b["progress"]),
			"effort": int(b["effort"])}
	return v
