class_name WorldProgression
extends RefCounted
## Materializa en zonas aún desconocidas los descubrimientos de `data/world.json` al alcanzar cada edad.

const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
const PLACEMENT_TRIES: int = 500
const RESOURCE_MIN_DISTANCE: int = 5


static func apply(state: GameState, data: GameData) -> void:
	if state == null or data == null:
		return
	var highest_age: int = maxi(state.age_of(Unit.OWNER_PLAYER), state.age_of(Unit.OWNER_RIVAL))
	for event in data.world_events():
		var event_id: String = String(event["id"])
		if int(event["age"]) > highest_age or state.world_events.has(event_id):
			continue
		if _spawn_event(state, data, event):
			state.world_events.append(event_id)


static func _spawn_event(state: GameState, data: GameData, event: Dictionary) -> bool:
	var pairs: int = int(event["pairs"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([state.seed, "world", String(event["id"])])
	var staged: Array[Vector2i] = []
	var resource_types: Array[String] = []
	var options: Array = event.get("resource_types", [])
	var is_resource: bool = event.has("resource")
	var occupied_units: Dictionary = {}
	for unit: Unit in state.units.values():
		occupied_units[unit.pos] = true
	for pair_index in pairs:
		var found: bool = false
		for attempt in PLACEMENT_TRIES:
			var p := Vector2i(rng.randi_range(0, state.map.width - 1), rng.randi_range(0, state.map.height - 1))
			var q: Vector2i = MapGenerator.mirror(p, Vector2i(state.map.width, state.map.height))
			if not _valid_cell(state, data, p, staged, occupied_units, is_resource) \
					or not _valid_cell(state, data, q, staged, occupied_units, is_resource):
				continue
			if is_resource and (not _spaced_from_specials(state, p, staged) or not _spaced_from_specials(state, q, staged)):
				continue
			staged.append(p)
			staged.append(q)
			if is_resource:
				var choices: Array = options if not options.is_empty() else [data.world_resources()[String(event["resource"])]["type"]]
				resource_types.append(String(choices[rng.randi_range(0, choices.size() - 1)]))
			found = true
			break
		if not found:
			return false
	for pair_index in pairs:
		var kind: String = String(event.get("resource", ""))
		for offset in 2:
			var pos: Vector2i = staged[pair_index * 2 + offset]
			if is_resource:
				var node := ResourceNode.new()
				node.id = state.new_id()
				node.type = resource_types[pair_index] if kind == "cache" else String(data.world_resources()[kind]["type"])
				node.kind = kind
				node.pos = pos
				node.remaining = data.resource_amount(node.type, kind)
				state.resources[node.id] = node
			else:
				var unit := Unit.create(state.new_id(), String(event["unit"]), pos, data)
				unit.owner = Unit.OWNER_NEUTRAL
				unit.home = pos
				state.units[unit.id] = unit
	state.rebuild_occupancy()
	return true


static func _valid_cell(state: GameState, data: GameData, p: Vector2i, staged: Array[Vector2i],
		occupied_units: Dictionary, require_clear_neighbors: bool) -> bool:
	if not state.map.is_walkable(p) or not state.map.is_buildable_ground(p) or staged.has(p) or occupied_units.has(p):
		return false
	for start in data.start_positions():
		if _cheb(p, start) <= data.start_radius():
			return false
	for owner in [Unit.OWNER_PLAYER, Unit.OWNER_RIVAL]:
		var vision: Vision = state.vision_of(owner)
		if vision != null and vision.is_explored(p):
			return false
	if not require_clear_neighbors:
		return true
	for direction in DIRS:
		var neighbor: Vector2i = p + direction
		if not state.map.is_walkable(neighbor) or staged.has(neighbor):
			return false
	return true


static func _spaced_from_specials(state: GameState, p: Vector2i, staged: Array[Vector2i]) -> bool:
	for existing: ResourceNode in state.resources.values():
		if existing.kind != "" and _cheb(p, existing.pos) < RESOURCE_MIN_DISTANCE:
			return false
	for candidate in staged:
		if _cheb(p, candidate) < RESOURCE_MIN_DISTANCE:
			return false
	return true


static func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
