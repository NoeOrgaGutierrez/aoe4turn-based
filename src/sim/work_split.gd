class_name WorkSplit
extends RefCounted
## Reparto automático de aldeanos. Cada jugador dice cuántos quiere en cada recurso (`GameState.work_split`) y los que
## están libres van solos: los inactivos, los recién nacidos y los que terminan una obra. Quien tiene una orden dada a mano
## no se toca. Se aplica al acabar cada turno y al cambiar el reparto. Determinista y solo con lo que conoce su dueño.

const TYPES: Array[String] = ["food", "wood", "gold", "stone"]


## Pone a trabajar a los aldeanos libres de `who` y pasa de un recurso a otro a los del reparto que sobren. Devuelve los ids
## de los que reciben una orden nueva.
static func assign(state: GameState, data: GameData, who: String) -> Array[int]:
	var changed: Array[int] = []
	var weights: Dictionary = state.work_split.get(who, {})
	if weights.is_empty():
		return changed
	var free: Array[Unit] = [] # sin nada que hacer
	var mine: Array[Unit] = [] # ya puestos por el reparto
	var counts: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	for u in _villagers(state, who):
		if u.is_idle():
			if u.guard == "":
				free.append(u)
		elif u.order.auto:
			mine.append(u)
		elif work_of(u) != "":
			counts[work_of(u)] += 1
	var targets: Dictionary = {}
	var wanted: Dictionary = _wanted(state, data, who, weights, counts, mine, free.size() + mine.size(), targets)
	for u in mine:
		if int(wanted[work_of(u)]) > 0:
			wanted[work_of(u)] -= 1
		else:
			free.append(u)
	for type in TYPES:
		for _i in int(wanted[type]):
			if free.is_empty():
				return changed
			var goal: Variant = _target(state, data, who, type)
			if goal == null:
				break
			var u: Unit = _nearest(free, goal)
			free.erase(u)
			_order(u, type, goal)
			changed.append(u.id)
	return changed


## Mueve un aldeano hacia `type` (`delta` 1) o fuera de él (-1), y deja ese reparto para los que vengan. Devuelve los ids
## de los que cambian de trabajo.
static func shift(state: GameState, data: GameData, who: String, type: String, delta: int) -> Array[int]:
	var none: Array[int] = []
	if not TYPES.has(type) or absi(delta) != 1:
		return none
	var counts: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	var idle: int = 0
	for u in _villagers(state, who):
		if work_of(u) != "":
			counts[work_of(u)] += 1
		elif u.is_idle() and u.guard == "":
			idle += 1
	var from: String = type
	var to: String = type
	if delta > 0:
		from = "" if idle > 0 else _most(counts, type)
		if from == "" and idle == 0:
			return none
	else:
		if int(counts[type]) == 0:
			return none
		to = ""
		for other in TYPES: # el siguiente trabajo con más gente y sitio donde ir
			if other != type and (to == "" or int(counts[other]) > int(counts[to])) and _target(state, data, who, other) != null:
				to = other
		if to == "":
			return none
	if _target(state, data, who, to) == null:
		return none
	if from != "":
		counts[from] -= 1
		_release(state, who, from)
	counts[to] += 1
	state.work_split[who] = counts
	return assign(state, data, who)


## Recurso en el que trabaja un aldeano ("" = en ninguno); cultivar es comida.
static func work_of(u: Unit) -> String:
	if u.is_idle():
		return ""
	if u.order.type == Order.TYPE_FARM:
		return "food"
	return u.order.resource_type if u.order.type == Order.TYPE_GATHER and TYPES.has(u.order.resource_type) else ""


static func _villagers(state: GameState, who: String) -> Array[Unit]:
	var out: Array[Unit] = []
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = state.units[id]
		if u.owner == who and u.kind == "villager" and not u.dead:
			out.append(u)
	return out


## Cuántos del reparto tocan a cada recurso: cada uno va donde más falta hace según los pesos y los que ya hay (`counts`, a
## mano). Un recurso sin sitio conocido y seguro solo conserva a los que ya están.
static func _wanted(state: GameState, data: GameData, who: String, weights: Dictionary, counts: Dictionary, mine: Array[Unit],
		total: int, targets: Dictionary) -> Dictionary:
	var out: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	var placed: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	for u in mine:
		placed[work_of(u)] += 1
	for _i in total:
		var best: String = ""
		for type in TYPES:
			if int(weights.get(type, 0)) <= 0:
				continue
			if int(out[type]) >= int(placed[type]):
				if not targets.has(type):
					targets[type] = _target(state, data, who, type) != null
				if not targets[type]:
					continue
			if best == "" or int(weights[type]) * (int(counts[best]) + int(out[best]) + 1) \
					> int(weights[best]) * (int(counts[type]) + int(out[type]) + 1):
				best = type
		if best == "":
			break
		out[best] += 1
	return out


## Recurso (o granja libre) donde mandar al siguiente: conocido, con sitio, sin enemigos a la vista cerca y lo más próximo a
## un depósito propio que lo acepte. null si no hay.
static func _target(state: GameState, data: GameData, who: String, type: String) -> Variant:
	var rules: Dictionary = data.work_split_rules()
	var depots: Array[Building] = []
	for b: Building in state.buildings.values():
		if b.owner == who and b.complete and not b.is_ruined() and data.accepts(b.kind).has(type):
			depots.append(b)
	if depots.is_empty():
		return null
	var busy: Dictionary = {} # id de recurso o de granja -> cuántos trabajan
	for u in _villagers(state, who):
		if work_of(u) != "":
			var at: int = u.order.target_building_id if u.order.type == Order.TYPE_FARM else u.order.target_resource_id
			busy[at] = int(busy.get(at, 0)) + 1
	if type == "food":
		var farms: Array = state.buildings.keys()
		farms.sort()
		for id in farms:
			var f: Building = state.buildings[id]
			if f.owner == who and f.complete and not f.is_ruined() and data.is_farm(f.kind) \
					and int(busy.get(id, 0)) < data.workers(f.kind) and not _threatened(state, data, who, f.origin):
				return f
	var vision: Vision = state.vision_of(who)
	var reach: PackedInt32Array = PackedInt32Array()
	var best: ResourceNode = null
	var best_d: int = int(rules["max_distance"]) + 1
	var ids: Array = state.resources.keys()
	ids.sort()
	for id in ids:
		var r: ResourceNode = state.resources[id]
		if r.type != type or r.remaining <= 0 or int(busy.get(id, 0)) >= int(rules["per_resource"]) \
				or (vision != null and not vision.knows_resource(id)):
			continue
		var d: int = best_d
		for b in depots:
			d = mini(d, _gap(r.pos, b))
		if d >= best_d or _threatened(state, data, who, r.pos):
			continue
		if reach.is_empty():
			reach = Pathfinder.distance_field(state.map, depots[0].adjacent_cells()[0], who)
		if _reachable(state.map, reach, r.pos):
			best = r
			best_d = d
	return best


static func _reachable(map: GameMap, field: PackedInt32Array, cell: Vector2i) -> bool:
	for d in Pathfinder.NEIGHBORS:
		var c: Vector2i = cell + d
		if map.in_bounds(c) and field[c.y * map.width + c.x] >= 0:
			return true
	return false


## ¿Hay cerca un enemigo que pega y que el jugador ve?
static func _threatened(state: GameState, data: GameData, who: String, cell: Vector2i) -> bool:
	var vision: Vision = state.vision_of(who)
	for u: Unit in state.units.values():
		if u.owner == who or u.dead or u.attack <= 0 or not data.is_military(u.kind):
			continue
		var d: Vector2i = (u.pos_for_others() - cell).abs()
		if maxi(d.x, d.y) <= int(data.work_split_rules()["danger_radius"]) and (vision == null or vision.is_visible(u.pos_for_others())):
			return true
	return false


static func _gap(cell: Vector2i, b: Building) -> int:
	return maxi(maxi(b.origin.x - cell.x, cell.x - (b.origin.x + b.size.x - 1)),
		maxi(b.origin.y - cell.y, cell.y - (b.origin.y + b.size.y - 1)))


static func _nearest(units: Array[Unit], goal: Variant) -> Unit:
	var cell: Vector2i = (goal as Building).origin if goal is Building else (goal as ResourceNode).pos
	var best: Unit = units[0]
	var best_d: int = 1 << 30
	for u in units:
		var d: Vector2i = (u.pos - cell).abs()
		if maxi(d.x, d.y) < best_d:
			best_d = maxi(d.x, d.y)
			best = u
	return best


static func _order(u: Unit, type: String, goal: Variant) -> void:
	var o := Order.new()
	o.auto = true
	if goal is Building:
		o.type = Order.TYPE_FARM
		o.target_building_id = (goal as Building).id
		o.target_pos = (goal as Building).origin
	else:
		o.type = Order.TYPE_GATHER
		o.target_resource_id = (goal as ResourceNode).id
		o.target_pos = (goal as ResourceNode).pos
		o.resource_type = type
	u.order = o
	u.path.clear()
	u.state = Unit.State.RETURNING if u.carry_amount > 0 and u.carry_type != type else Unit.State.GATHERING


## El recurso con más gente, sin contar `skip` ("" si no hay nadie en los demás).
static func _most(counts: Dictionary, skip: String) -> String:
	var best: String = ""
	for type in TYPES:
		if type != skip and int(counts[type]) > 0 and (best == "" or int(counts[type]) > int(counts[best])):
			best = type
	return best


## Si en `type` solo hay gente puesta a mano, uno pasa al reparto: el jugador acaba de pedir que cambie.
static func _release(state: GameState, who: String, type: String) -> void:
	var last: Unit = null
	for u in _villagers(state, who):
		if work_of(u) == type:
			if u.order.auto:
				return
			last = u
	if last != null:
		last.order.auto = true
