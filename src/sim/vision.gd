class_name Vision
extends RefCounted
## Niebla de guerra: casillas exploradas y visibles, y memoria de lo visto (spec 007).
## Solo depende de datos y estado: sin azar, determinista y serializable (principio II).

const UNSEEN: int = 0
const EXPLORED: int = 1
const VISIBLE: int = 2

## Jugador al que pertenece esta niebla (#222): solo ven por ella sus unidades y edificios y los de sus aliados.
var owner: String = Unit.OWNER_PLAYER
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
## Cuenta las veces que se ha recalculado la memoria (`update`): invalida la caché de `known_map`. No se serializa.
var _revision: int = 0
var _known: GameMap = null
var _known_map_id: int = 0
var _known_terrain: PackedInt32Array = PackedInt32Array()
var _known_explored: PackedByteArray = PackedByteArray()
var _known_memory: Vector3i = Vector3i.ZERO


static func create(w: int, h: int, for_owner: String = Unit.OWNER_PLAYER) -> Vision:
	var v := Vision.new()
	v.owner = for_owner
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
	visible.fill(0)
	for id in _sorted(state.units):
		var u: Unit = state.units[id]
		if u.dead or not state.allied(u.owner, owner):
			continue # solo ven las unidades vivas de su dueño y de sus aliados
		_reveal(u.pos, Vector2i.ONE, state.mods_of(u.owner, data).vision_radius(u.kind, data.vision_radius(u.kind)))
	for id in _sorted(state.buildings):
		var b: Building = state.buildings[id]
		if not state.allied(b.owner, owner):
			continue
		var r: int = data.vision_radius(b.kind) if b.complete else data.site_vision()
		_reveal(b.origin, b.size, r)
	_update_memory(state)
	_revision += 1


## Descubre lo que se ve con radio `r` desde cada casilla del camino de una unidad.
func discover(cells: Array[Vector2i], state: GameState, r: int) -> void:
	for c in cells:
		_reveal(c, Vector2i.ONE, r)
	_update_memory(state)
	_revision += 1


## Marca visibles y exploradas las casillas a distancia euclídea ≤ r de la huella.
func _reveal(origin: Vector2i, size: Vector2i, r: int) -> void:
	var r2: int = r * r
	var x0: int = maxi(origin.x - r, 0)
	var x1: int = mini(origin.x + size.x - 1 + r, width - 1)
	var y0: int = maxi(origin.y - r, 0)
	var y1: int = mini(origin.y + size.y - 1 + r, height - 1)
	for y in range(y0, y1 + 1):
		var dy: int = maxi(maxi(origin.y - y, 0), y - (origin.y + size.y - 1))
		var half: int = r # lo que sobresale de la huella en esta fila
		while half * half + dy * dy > r2:
			half -= 1
		for i in range(y * width + maxi(origin.x - half, x0), y * width + mini(origin.x + size.x - 1 + half, x1) + 1):
			visible[i] = 1
			explored[i] = 1


## Abre la niebla que se dibuja mientras se anima el turno: descubre `lit` ([casilla, radio] cada uno), solo lo que `after` (la
## visión al acabar) tiene explorado, para no enseñar nada que después se vuelva a tapar. Apunta lo que aún no se conocía; lo ya
## conocido se queda como estaba. Devuelve las casillas abiertas (`y * ancho + x`).
func open(lit: Array, after: Vision, state: GameState) -> PackedInt32Array:
	var opened := PackedInt32Array()
	for l: Array in lit:
		var c: Vector2i = l[0]
		var r: int = l[1]
		for y in range(maxi(c.y - r, 0), mini(c.y + r, height - 1) + 1):
			for x in range(maxi(c.x - r, 0), mini(c.x + r, width - 1) + 1):
				var i: int = y * width + x
				if visible[i] == 0 and after.explored[i] == 1 and (x - c.x) * (x - c.x) + (y - c.y) * (y - c.y) <= r * r:
					visible[i] = 1
					explored[i] = 1
					opened.append(i)
	if opened.is_empty():
		return opened
	for id in state.resources:
		if not seen_resources.has(id) and is_visible(state.resources[id].pos):
			_remember_resource(state.resources[id])
	for id in state.buildings:
		var b: Building = state.buildings[id]
		if not seen_buildings.has(id) and _any_visible(b.origin, b.size):
			_remember_building(b)
	_revision += 1
	return opened


func _remember_resource(r: ResourceNode) -> void:
	seen_resources[r.id] = {"type": r.type, "pos": r.pos, "remaining": r.remaining, "kind": r.kind}


func _remember_building(b: Building) -> void:
	seen_buildings[b.id] = {"kind": b.kind, "owner": b.owner, "origin": b.origin, "size": b.size,
		"complete": b.complete, "progress": b.progress, "effort": b.effort, "ruined": b.is_ruined(),
		"hp": b.hp, "max_hp": b.max_hp}
	if b.repairing:
		seen_buildings[b.id]["repairing"] = true
	if b.monument_age > 0:
		seen_buildings[b.id]["monument_age"] = b.monument_age


func _update_memory(state: GameState) -> void:
	for id in state.resources:
		var r: ResourceNode = state.resources[id]
		var p: Vector2i = r.pos
		if p.x < 0 or p.y < 0 or p.x >= width or p.y >= height or visible[p.y * width + p.x] == 0:
			continue
		var known: Dictionary = seen_resources.get(id, {})
		if known.is_empty() or known["remaining"] != r.remaining or known["pos"] != p or known["type"] != r.type or known.get("kind", "") != r.kind:
			_remember_resource(r)
	for id in seen_resources.keys():
		if not state.resources.has(id) and is_visible(seen_resources[id]["pos"]):
			seen_resources.erase(id)
	for id in state.buildings:
		var b: Building = state.buildings[id]
		if _any_visible(b.origin, b.size):
			_remember_building(b)
	for id in seen_buildings.keys():
		if not state.buildings.has(id) \
				and _any_visible(seen_buildings[id]["origin"], seen_buildings[id]["size"]):
			seen_buildings.erase(id)


## El mapa tal como lo conoce este jugador, para previsualizar rutas y repartir destinos sin delatar nada que no ha
## visto: el terreno sin explorar cuenta como transitable y solo bloquean los recursos y edificios de su memoria.
## Se reutiliza mientras no cambien la niebla, la memoria ni el terreno: es de solo lectura (quien necesite
## modificarlo, como el plan de una unidad, debe copiarlo).
func known_map(map: GameMap, data: GameData) -> GameMap:
	var memory := Vector3i(_revision, seen_resources.size(), seen_buildings.size())
	if _known != null and _known_map_id == map.get_instance_id() and _known_memory == memory \
			and _known_explored == explored and _known_terrain == map.terrain:
		return _known
	var k := GameMap.new()
	k.width = map.width
	k.height = map.height
	k.biome = map.biome
	k.terrain = map.terrain.duplicate()
	if explored.size() == k.terrain.size():
		for i in k.terrain.size():
			if explored[i] == 0 and k.terrain[i] == GameMap.TERRAIN_WATER:
				k.terrain[i] = GameMap.TERRAIN_GRASS
	for id in seen_resources:
		k.blocked[seen_resources[id]["pos"]] = true
	for id in seen_buildings:
		var b: Dictionary = seen_buildings[id]
		if data.is_walkable_building(String(b["kind"])):
			continue
		var origin: Vector2i = b["origin"]
		var size: Vector2i = b["size"]
		for y in size.y:
			for x in size.x:
				k.blocked[origin + Vector2i(x, y)] = true
	_known = k
	_known_map_id = map.get_instance_id()
	_known_memory = memory
	_known_explored = explored.duplicate()
	_known_terrain = map.terrain.duplicate()
	return k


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


## Copia completa, incluida `visible` (que `to_dict` no guarda). La UI la usa para congelar la visión durante la animación.
func duplicate() -> Vision:
	var v := Vision.create(width, height, owner)
	v.explored = explored.duplicate()
	v.visible = visible.duplicate()
	v.seen_resources = seen_resources.duplicate(true)
	v.seen_buildings = seen_buildings.duplicate(true)
	return v


func to_dict() -> Dictionary:
	var res: Array = []
	for id in _sorted(seen_resources):
		var s: Dictionary = seen_resources[id]
		res.append({"id": id, "type": s["type"], "pos": [s["pos"].x, s["pos"].y],
			"remaining": s["remaining"], "kind": String(s.get("kind", ""))})
	var blds: Array = []
	for id in _sorted(seen_buildings):
		var s: Dictionary = seen_buildings[id]
		blds.append({"id": id, "kind": s["kind"], "owner": s.get("owner", Unit.OWNER_PLAYER), "origin": [s["origin"].x, s["origin"].y],
			"size": [s["size"].x, s["size"].y], "complete": s["complete"],
			"progress": s["progress"], "effort": s["effort"], "ruined": bool(s.get("ruined", false)),
			"hp": int(s.get("hp", 0)), "max_hp": int(s.get("max_hp", 0))})
		if s.get("repairing", false):
			blds[-1]["repairing"] = true
		if s.has("monument_age"):
			blds[-1]["monument_age"] = s["monument_age"]
	return {
		"owner": owner,
		"width": width,
		"height": height,
		"explored": Marshalls.raw_to_base64(explored),
		"seen_resources": res,
		"seen_buildings": blds,
	}


static func from_dict(d: Dictionary) -> Vision:
	var v := Vision.create(int(d["width"]), int(d["height"]), String(d.get("owner", Unit.OWNER_PLAYER)))
	var raw: PackedByteArray = Marshalls.base64_to_raw(String(d["explored"]))
	if raw.size() == v.explored.size():
		v.explored = raw
	for r in d.get("seen_resources", []):
		v.seen_resources[int(r["id"])] = {"type": String(r["type"]),
			"pos": Vector2i(int(r["pos"][0]), int(r["pos"][1])), "remaining": int(r["remaining"]),
			"kind": ResourceNode.kind_from(r)}
	for b in d.get("seen_buildings", []):
		v.seen_buildings[int(b["id"])] = {"kind": String(b["kind"]), "owner": String(b.get("owner", Unit.OWNER_PLAYER)),
			"origin": Vector2i(int(b["origin"][0]), int(b["origin"][1])),
			"size": Vector2i(int(b["size"][0]), int(b["size"][1])),
			"complete": bool(b["complete"]), "progress": int(b["progress"]),
			"effort": int(b["effort"]), "ruined": bool(b.get("ruined", false)),
			"hp": int(b.get("hp", 0)), "max_hp": int(b.get("max_hp", 0))}
		if b.get("repairing", false):
			v.seen_buildings[int(b["id"])]["repairing"] = true
		if b.has("monument_age"):
			v.seen_buildings[int(b["id"])]["monument_age"] = int(b["monument_age"])
	return v
