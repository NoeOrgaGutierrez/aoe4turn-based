class_name WorkSplit
extends RefCounted
## Aldeanos autónomos. Cada jugador dice cuántos quiere en cada recurso (`GameState.work_split`) y cuántos en cada obra
## (`Building.crew`); quién va a cada sitio lo decide esto, y los que falten se encargan solos en el centro urbano. Se aplica al
## acabar cada turno, al cambiar un número y al colocar una obra. Determinista y solo con lo que conoce su dueño.

const TYPES: Array[String] = ["food", "wood", "gold", "stone"]


## Reparto de salida: los aldeanos que ya hay, según los pesos de `data/`.
static func start(state: GameState, data: GameData, who: String) -> void:
	var weights: Dictionary = data.work_split_rules()["weights"]
	var out: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	for _i in villagers(state, who).size():
		var best: String = ""
		for type in TYPES:
			if int(weights[type]) > 0 and (best == "" or int(weights[type]) * (int(out[best]) + 1) > int(weights[best]) * (int(out[type]) + 1)):
				best = type
		out[best] += 1
	state.work_split[who] = out


## Pone a cada aldeano de `who` donde hace falta: primero las obras y luego los recursos. Quien ya está bien no se mueve.
## Devuelve los ids de los que cambian.
static func assign(state: GameState, data: GameData, who: String) -> Array[int]:
	var changed: Array[int] = []
	if not state.work_split.has(who):
		return changed
	if state.sheltering.has(who):
		Refuge.assign(state, data, who, changed)
		if state.sheltering.has(who):
			return changed
	_crew_sites(state, data, who, changed)
	var goals: Dictionary = state.work_split[who]
	var kept: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	var free: Array[Unit] = []
	for u in villagers(state, who):
		var type: String = work_of(u)
		if type != "" and not u.order.auto:
			kept[type] += 1 # orden dada a mano (partidas guardadas de antes): la termina
		elif type != "" and int(kept[type]) < int(goals.get(type, 0)) and not _threatened(state, data, who, u.order.target_pos):
			kept[type] += 1
		elif type != "" or u.is_idle():
			free.append(u)
	var full: Dictionary = {} # recursos sin sitio conocido y seguro
	while not free.is_empty():
		var type: String = _most_needed(goals, kept, full)
		if type == "":
			break
		var goal: Variant = _target(state, data, who, type)
		if goal == null:
			full[type] = true
			continue
		_send(free, type, goal, changed)
		kept[type] += 1
	# Los que no caben en lo suyo ayudan mientras tanto en otra cosa.
	var waiting: int = 0
	for type: String in full:
		waiting += int(goals[type]) - int(kept[type])
	for u: Unit in free.duplicate():
		if waiting > 0 and work_of(u) != "" and not _threatened(state, data, who, u.order.target_pos):
			free.erase(u)
			waiting -= 1
	while waiting > 0 and not free.is_empty():
		var best: String = ""
		var goal: Variant = null
		for type in TYPES:
			if not full.has(type) and (best == "" or int(goals.get(type, 0)) > int(goals.get(best, 0))):
				var at: Variant = _target(state, data, who, type)
				if at != null:
					best = type
					goal = at
		if goal == null:
			break
		_send(free, best, goal, changed)
		waiting -= 1
	for u in free: # sobran: esperan a que haga falta alguien
		if not u.is_idle():
			_stop(u)
			changed.append(u.id)
	return changed


## Al acabar el turno, en cada recurso, quien trabaja en un sitio malo se pasa a otro claramente mejor (un campamento nuevo
## junto al bosque), como mucho `moves_per_turn`.
static func improve(state: GameState, data: GameData, who: String) -> void:
	if not state.work_split.has(who):
		return
	var rules: Dictionary = data.work_split_rules()
	for type in TYPES:
		var places := Places.new(state, data, who, type)
		if places.depots.is_empty():
			continue
		for _i in int(rules["moves_per_turn"]):
			var worst: Unit = null
			var worst_cost: int = 0
			for u in villagers(state, who):
				if work_of(u) != type or u.order.type != Order.TYPE_GATHER or not u.order.auto \
						or not state.resources.has(u.order.target_resource_id):
					continue
				var cost: int = places.cost(state.resources[u.order.target_resource_id])
				if worst == null or cost > worst_cost:
					worst = u
					worst_cost = cost
			if worst == null:
				break
			var goal: Variant = _target(state, data, who, type)
			if goal == null or not goal is ResourceNode or worst_cost - places.cost(goal) < int(rules["move_gain"]):
				break
			_order(worst, type, goal)


## Un aldeano más (`delta` 1) o menos (-1) en `type`. Devuelve los ids de los que cambian de trabajo.
static func shift(state: GameState, data: GameData, who: String, type: String, delta: int) -> Array[int]:
	var none: Array[int] = []
	if not TYPES.has(type) or absi(delta) != 1:
		return none
	if not state.work_split.has(who):
		start(state, data, who)
	var goals: Dictionary = state.work_split[who]
	if delta > 0 and wanted(state, who) >= data.population_cap():
		return none
	goals[type] = maxi(int(goals.get(type, 0)) + delta, 0)
	var changed: Array[int] = assign(state, data, who)
	staff(state, data, who)
	return changed


## Aldeanos que quiere tener `who` en total.
static func wanted(state: GameState, who: String) -> int:
	var total: int = 0
	for type: String in state.work_split.get(who, {}):
		total += int(state.work_split[who][type])
	return total


## Encarga los aldeanos que faltan, de uno en uno en cada centro urbano, y anula los encargos que ya no hacen falta.
## Con la producción parada (`GameState.villagers_stopped`) no encarga ninguno y anula los que haya.
static func staff(state: GameState, data: GameData, who: String) -> void:
	if not state.work_split.has(who):
		return
	var goal: int = 0 if state.villagers_stopped.has(who) else wanted(state, who)
	var have: int = villagers(state, who).size() + Refuge.count_inside(state, who)
	var centers: Array[Building] = _centers(state, data, who)
	for b in centers:
		have += _queued(b)
	for b in centers:
		for i in range(b.queue.size() - 1, -1, -1):
			var job: Dictionary = b.queue[i]
			if String(job.get("unit_kind", "")) == "villager" and have - int(job.get("count", 1)) >= goal:
				have -= int(job.get("count", 1))
				Building.cancel(state, b, i)
	for b in centers:
		if have < goal and _queued(b) == 0 and Building.queue_unit(state, data, b, "villager"):
			have += _queued(b)


## Cómo van los aldeanos de `who`: `missing` (faltan por nacer), `spare` (sin trabajo que hacer), `turns` (para el siguiente; 0
## si no hay ninguno encargado), `reason` (por qué no se encarga: motivo de `Building.can_queue`) y `no_place` (recurso para
## el que hay aldeanos de sobra, pero ningún sitio donde mandarlos; "" si no pasa). `inside` están a salvo, `on_the_way` van de
## camino y `sheltering` dice si el aviso sigue dado (`Refuge`); `stopped`,
## si la producción está parada.
static func status(state: GameState, data: GameData, who: String) -> Dictionary:
	var inside: int = Refuge.count_inside(state, who)
	var have: int = villagers(state, who).size() + inside
	var out: Dictionary = {"inside": inside, "sheltering": state.sheltering.has(who), "on_the_way": Refuge.on_the_way(state, who),
		"missing": maxi(wanted(state, who) - have, 0), "turns": 0, "reason": "", "stopped": state.villagers_stopped.has(who), "no_place": _without_place(state, data, who),
		"spare": villagers(state, who).filter(func(u: Unit) -> bool: return u.is_idle()).size()}
	var centers: Array[Building] = _centers(state, data, who)
	for b in centers:
		var turns: int = 0
		for job: Dictionary in b.queue:
			turns += int(job["remaining"])
			if String(job.get("unit_kind", "")) == "villager":
				out["turns"] = turns if int(out["turns"]) == 0 else mini(int(out["turns"]), turns)
				break
	if int(out["missing"]) > 0 and int(out["turns"]) == 0:
		out["reason"] = "no_center" if centers.is_empty() else Building.can_queue(state, data, centers[0], "villager")
	return out


static func _without_place(state: GameState, data: GameData, who: String) -> String:
	var goals: Dictionary = state.work_split.get(who, {})
	var at: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	var spare: int = 0 # parados o en un recurso donde sobran
	for u in villagers(state, who):
		var type: String = work_of(u)
		if type != "":
			at[type] += 1
		if u.is_idle() or (type != "" and int(at[type]) > int(goals.get(type, 0))):
			spare += 1
	if spare > 0:
		for type in TYPES:
			if int(at[type]) < int(goals.get(type, 0)) and _target(state, data, who, type) == null:
				return type
	return ""


static func _queued(b: Building) -> int:
	var n: int = 0
	for job: Dictionary in b.queue:
		if String(job.get("unit_kind", "")) == "villager":
			n += int(job.get("count", 1))
	return n


## Edificios en pie de `who` que crean aldeanos, el de la cola más corta primero.
static func _centers(state: GameState, data: GameData, who: String) -> Array[Building]:
	var out: Array[Building] = []
	for b: Building in state.buildings.values():
		if b.owner == who and b.complete and not b.is_ruined() and data.can_produce(b.kind, "villager"):
			out.append(b)
	out.sort_custom(func(a: Building, b: Building) -> bool:
		return a.queue.size() < b.queue.size() if a.queue.size() != b.queue.size() else a.id < b.id)
	return out


# --- Obras ---

## Aldeanos de `who` con orden de construir en `site_id` (-1 = en cualquier obra), por id.
static func builders(state: GameState, who: String, site_id: int = -1) -> Array[Unit]:
	return villagers(state, who).filter(func(u: Unit) -> bool:
		return not u.is_idle() and u.order.type == Order.TYPE_BUILD and (site_id < 0 or u.order.target_building_id == site_id))


## Cuántos aldeanos caben como mucho en una obra de `kind`: sus turnos de trabajo, sin pasar de los aldeanos que hay. En una
## muralla, todos: se reparten por la línea.
static func max_crew(state: GameState, data: GameData, who: String, kind: String) -> int:
	var have: int = maxi(villagers(state, who).size() + Refuge.count_inside(state, who), 1)
	kind = GameData.base_kind(kind)
	return have if kind == WallBuilder.WALL_KIND else clampi(data.max_builders(kind), 1, have)


## Los `count` aldeanos que irían a construir a `cell`: antes los que no hacen nada y luego los más cercanos.
static func pick_builders(state: GameState, who: String, cell: Vector2i, count: int) -> Array[int]:
	var pool: Array[Unit] = villagers(state, who).filter(func(u: Unit) -> bool: return u.is_idle() or u.order.type != Order.TYPE_BUILD)
	pool.sort_custom(func(a: Unit, b: Unit) -> bool:
		if a.is_idle() != b.is_idle():
			return a.is_idle()
		var da: int = _apart(a.pos, cell)
		var db: int = _apart(b.pos, cell)
		return da < db if da != db else a.id < b.id)
	var out: Array[int] = []
	for u: Unit in pool.slice(0, count):
		out.append(u.id)
	return out


## Lleva a cada obra los aldeanos que pide (`crew`) y suelta a los que sobran.
static func _crew_sites(state: GameState, data: GameData, who: String, changed: Array[int]) -> void:
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var site: Building = state.buildings[id]
		if site.owner != who or site.complete or site.is_ruined() or site.crew < 0:
			continue
		var at: Array[Unit] = builders(state, who, id)
		while at.size() > site.crew:
			var u: Unit = at.pop_back()
			_stop(u)
			changed.append(u.id)
		if at.size() < site.crew:
			for uid in pick_builders(state, who, site.origin, mini(site.crew, data.max_builders(site.kind)) - at.size()):
				build_order(state.units[uid], site)
				changed.append(uid)


static func build_order(u: Unit, site: Building) -> void:
	var o := Order.new()
	o.auto = true
	o.type = Order.TYPE_BUILD
	o.target_building_id = site.id
	o.target_pos = site.origin
	u.order = o
	u.path.clear()
	u.state = Unit.State.MOVING_TO_TARGET


# --- Recursos ---

## El recurso al que le faltan más aldeanos, sin contar los de `full` ("" si no falta en ninguno).
static func _most_needed(goals: Dictionary, kept: Dictionary, full: Dictionary) -> String:
	var best: String = ""
	var most: int = 0
	for type in TYPES:
		var gap: int = int(goals.get(type, 0)) - int(kept[type])
		if gap > most and not full.has(type):
			best = type
			most = gap
	return best


static func _send(free: Array[Unit], type: String, goal: Variant, changed: Array[int]) -> void:
	var u: Unit = _nearest(free, goal)
	free.erase(u)
	_order(u, type, goal)
	changed.append(u.id)


static func _stop(u: Unit) -> void:
	u.order = null
	u.path.clear()
	u.state = Unit.State.IDLE


## Recurso en el que trabaja un aldeano ("" = en ninguno); cultivar es comida.
static func work_of(u: Unit) -> String:
	if u.is_idle():
		return ""
	if u.order.type == Order.TYPE_FARM:
		return "food"
	return u.order.resource_type if u.order.type == Order.TYPE_GATHER and TYPES.has(u.order.resource_type) else ""


static func villagers(state: GameState, who: String) -> Array[Unit]:
	var out: Array[Unit] = []
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = state.units[id]
		if u.owner == who and u.kind == "villager" and not u.dead:
			out.append(u)
	return out


## Lo que cuesta trabajar en cada recurso de un tipo: cuenta la distancia a un depósito propio y, a favor, los recursos con
## sitio que ese depósito tiene alrededor. Así se prefiere un campamento junto a un bosque a un árbol suelto.
class Places:
	var depots: Array[Building] = []
	var busy: Dictionary = {} # id de recurso o de granja -> cuántos trabajan
	var _rules: Dictionary
	var _around: Array[int] = [] # recursos con sitio alrededor de cada depósito
	var _ids: Array[int] = [] # recursos conocidos con sitio
	var _far: Array[int] = [] # los que están más allá de `max_distance`: solo si no queda nada mejor

	func _init(state: GameState, data: GameData, who: String, type: String) -> void:
		_rules = data.work_split_rules()
		for b: Building in state.buildings.values():
			if b.owner == who and b.complete and not b.is_ruined() and data.accepts(b.kind).has(type):
				depots.append(b)
		if depots.is_empty():
			return
		for u in WorkSplit.villagers(state, who):
			if WorkSplit.work_of(u) != "":
				var at: int = u.order.target_building_id if u.order.type == Order.TYPE_FARM else u.order.target_resource_id
				busy[at] = int(busy.get(at, 0)) + 1
		var vision: Vision = state.vision_of(who)
		_around.resize(depots.size())
		for id: int in state.resources:
			var r: ResourceNode = state.resources[id]
			if r.type != type or r.remaining <= 0 or int(busy.get(id, 0)) >= int(_rules["per_resource"]) \
					or (vision != null and not vision.knows_resource(id)):
				continue
			var gap: int = 1 << 30
			for i in depots.size():
				var d: int = WorkSplit._gap(r.pos, depots[i])
				gap = mini(gap, d)
				if d <= int(_rules["around_radius"]):
					_around[i] += 1
			if gap <= int(_rules["max_distance"]):
				_ids.append(id)
			else:
				_far.append(id)

	func cost(r: ResourceNode) -> int:
		var best: int = 1 << 30
		for i in depots.size():
			best = mini(best, WorkSplit._gap(r.pos, depots[i]) * int(_rules["distance_weight"]) \
				- mini(_around[i], int(_rules["around_max"])))
		return best

	## Recursos con sitio, del mejor al peor (a igualdad, id menor): los que están a mano y detrás los lejanos.
	func ranked(state: GameState) -> Array[ResourceNode]:
		var out: Array[ResourceNode] = []
		for ids: Array[int] in [_ids, _far]:
			var costs: Dictionary = {}
			for id in ids:
				costs[id] = cost(state.resources[id])
			ids.sort_custom(func(a: int, b: int) -> bool: return costs[a] < costs[b] if costs[a] != costs[b] else a < b)
			for id in ids:
				out.append(state.resources[id])
		return out


## Granja libre o recurso donde mandar al siguiente: el mejor sitio (`Places`) conocido, con hueco, al que se llega y sin
## enemigos a la vista cerca. null si no hay.
static func _target(state: GameState, data: GameData, who: String, type: String) -> Variant:
	var places := Places.new(state, data, who, type)
	if places.depots.is_empty():
		return null
	if type == "food":
		var farms: Array = state.buildings.keys()
		farms.sort()
		for id in farms:
			var f: Building = state.buildings[id]
			if f.owner == who and f.complete and not f.is_ruined() and data.is_farm(f.kind) \
					and int(places.busy.get(id, 0)) < data.workers(f.kind) and not _threatened(state, data, who, f.origin):
				return f
	var reach: PackedInt32Array = PackedInt32Array()
	for r in places.ranked(state):
		if _threatened(state, data, who, r.pos):
			continue
		if reach.is_empty():
			reach = Pathfinder.distance_field(state.map, places.depots[0].adjacent_cells()[0], who)
		if _reachable(state.map, reach, r.pos):
			return r
	return null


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
		if state.allied(u.owner, who) or u.dead or u.attack <= 0 or not data.is_military(u.kind):
			continue
		var d: Vector2i = (u.pos - cell).abs()
		if maxi(d.x, d.y) <= int(data.work_split_rules()["danger_radius"]) and (vision == null or vision.is_visible(u.pos)):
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
		if _apart(u.pos, cell) < best_d:
			best_d = _apart(u.pos, cell)
			best = u
	return best


static func _apart(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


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
