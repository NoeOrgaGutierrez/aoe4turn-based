class_name WorkSplit
extends RefCounted
## Aldeanos de la máquina (los del jugador, `HandWork`), por grupos. La IA dice cuántos quiere en cada recurso (`GameState.work_split`) y
## cuántos en cada obra (`Building.crew`); quién va a cada sitio lo decide esto, y los que falten se encargan solos en el centro urbano.
## Se aplica al acabar cada turno, al cambiar un número y al colocar una obra. Determinista y solo con lo que conoce su dueño.

const TYPES: Array[String] = ["food", "wood", "gold", "stone"]


## Pone a cada aldeano de `who` donde hace falta: primero las obras y luego los recursos. Quien ya está bien no se mueve.
## Los que tienen un enemigo cerca, o les acaba de pegar (`hits`), antes que nada huyen (`Flee`). `places`: los sitios, si ya están
## calculados. Devuelve los ids de los que cambian.
static func assign(state: GameState, data: GameData, who: String, hits: Dictionary = {}, places: Places = null) -> Array[int]:
	var changed: Array[int] = []
	if not state.work_split.has(who):
		return changed
	if state.sheltering.has(who):
		Refuge.assign(state, data, who, changed)
		if state.sheltering.has(who):
			return changed
	var fleeing: Dictionary = Flee.assign(state, data, who, changed, hits)
	if places == null:
		places = Places.new(state, data, who)
	places.recount() # `Flee.assign` ha podido cambiar órdenes
	_crew_sites(state, data, who, places, changed, fleeing)
	var goals: Dictionary = state.work_split[who]
	var kept: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	var free: Array[Unit] = []
	for u in villagers(state, who):
		if fleeing.has(u.id):
			continue
		var type: String = work_of(u)
		if type != "" and not u.order.auto:
			kept[type] += 1 # orden dada a mano (partidas guardadas de antes): la termina
		elif type != "" and int(kept[type]) < int(goals.get(type, 0)) and places.suits(u):
			kept[type] += 1
		elif type != "" or u.is_idle():
			free.append(u)
	var full: Dictionary = {} # recursos sin sitio conocido y seguro
	while not free.is_empty():
		var type: String = _most_needed(goals, kept, full)
		if type == "":
			break
		var site: Dictionary = places.best(type, free)
		if site.is_empty():
			full[type] = true
			continue
		_send(places, free, type, site, changed)
		kept[type] += 1
	_fill_farms(state, places, who, changed)
	# Los que no caben en lo suyo ayudan mientras tanto en otra cosa.
	var waiting: int = 0
	for type: String in full:
		waiting += int(goals[type]) - int(kept[type])
	for u: Unit in free.duplicate():
		if waiting > 0 and work_of(u) != "" and places.suits(u):
			free.erase(u)
			waiting -= 1
	while waiting > 0 and not free.is_empty():
		var best: String = ""
		var site: Dictionary = {}
		for type in TYPES:
			if not full.has(type) and (best == "" or int(goals.get(type, 0)) > int(goals.get(best, 0))):
				var at: Dictionary = places.best(type, free)
				if not at.is_empty():
					best = type
					site = at
		if site.is_empty():
			break
		_send(places, free, best, site, changed)
		waiting -= 1
	for u in free: # sobran: esperan a que haga falta alguien
		if not u.is_idle():
			_stop(u)
			changed.append(u.id)
	return changed


## Primero, todas las granjas en uso: quien saca comida de otro sitio pasa a la que quede libre, el más cercano a ella.
static func _fill_farms(state: GameState, places: Places, who: String, changed: Array[int]) -> void:
	var outside: Array[Unit] = villagers(state, who).filter(func(u: Unit) -> bool:
		return work_of(u) == "food" and u.order.type == Order.TYPE_GATHER and u.order.auto)
	while not outside.is_empty():
		var farm: Dictionary = places.best_farm(outside)
		if farm.is_empty():
			return
		_send(places, outside, "food", farm, changed)


## Los que acaban de terminar el depósito `b` se quedan en lo que tengan más a mano de lo que se deja en él, hasta
## `auto_work_range` pasos. Los que sobren ahí los recoloca `assign` al acabar el turno.
static func start_at(state: GameState, data: GameData, b: Building, builders: Array[Unit]) -> void:
	var places := Places.new(state, data, b.owner)
	for u in builders:
		var only: Array[Unit] = [u]
		var type: String = ""
		var site: Dictionary = {}
		for t in TYPES:
			if state.mods_of(b.owner, data).accepts_type(b.kind, t):
				var at: Dictionary = places.best(t, only)
				if not at.is_empty() and int(at["steps"]) <= data.auto_work_range(b.kind) and (site.is_empty() or int(at["cost"]) < int(site["cost"])):
					type = t
					site = at
		if type != "":
			places.send(u, type, site["goal"])


## Al acabar el turno, en cada recurso, quien trabaja en un sitio malo se pasa a otro claramente mejor (un campamento nuevo
## junto al bosque), como mucho `moves_per_turn`.
static func improve(state: GameState, data: GameData, who: String, places: Places = null) -> void:
	if not state.work_split.has(who):
		return
	var rules: Dictionary = data.work_split_rules()
	if places == null:
		places = Places.new(state, data, who)
	places.recount()
	for type in TYPES:
		var at_work: Array = [] # [lo que cuesta su sitio, aldeano], el peor primero
		for u in villagers(state, who):
			if work_of(u) == type and u.order.type == Order.TYPE_GATHER and u.order.auto \
					and state.resources.has(u.order.target_resource_id):
				at_work.append([places.cost(type, u), u])
		at_work.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1].id < b[1].id)
		var moved: int = 0
		for w: Array in at_work:
			if moved >= int(rules["moves_per_turn"]):
				break
			# Se vuelve a mirar lo que cuesta el suyo: si otro acaba de irse, está menos lleno.
			var most: int = places.cost(type, w[1]) - int(rules["move_gain"])
			var site: Dictionary = places.best(type, [w[1]] as Array[Unit], most)
			if not site.is_empty() and int(site["cost"]) <= most:
				places.send(w[1], type, site["goal"])
				moved += 1


## Aldeanos que quiere tener `who` en total.
static func wanted(state: GameState, who: String) -> int:
	var total: int = 0
	for type: String in state.work_split.get(who, {}):
		total += int(state.work_split[who][type])
	return total


## Encarga los aldeanos que faltan, de uno en uno en cada centro urbano, y anula los encargos que ya no hacen falta.
static func staff(state: GameState, data: GameData, who: String) -> void:
	if not state.work_split.has(who):
		return
	var goal: int = wanted(state, who)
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


## Turnos que faltan para acabar la obra `site` con los grupos que van a ella, contando el camino. Sin ninguno, lo que tardaría un grupo.
static func turns_left(state: GameState, data: GameData, site: Building) -> int:
	if state.rts != null:
		return ceili(state.rts.site_turns(site))
	var left: int = site.effort - site.progress
	var arrive: Dictionary = {} # turno en que empiezan -> figuras
	var last: int = 0
	var field: PackedInt32Array = []
	for u in builders(state, site.owner, site.id):
		var steps: int = 0
		if not site.is_adjacent(u.pos):
			if field.is_empty():
				field = Pathfinder.distance_field_from(state.map, site.adjacent_cells(), site.owner)
			steps = field[u.pos.y * state.map.width + u.pos.x]
		if steps >= 0:
			var turn: int = 1 + ceili(float(maxi(steps - u.steps_left(), 0)) / maxi(u.move_per_turn, 1))
			arrive[turn] = int(arrive.get(turn, 0)) + u.figures()
			last = maxi(last, turn)
	if arrive.is_empty():
		return data.group_turns(left)
	var hands: int = 0
	for turn in range(1, last + 1):
		hands += int(arrive.get(turn, 0))
		left -= hands
		if left <= 0:
			return turn
	return last + ceili(float(left) / maxi(hands, 1))


## Cuántos aldeanos caben como mucho en una obra de `kind`: sus turnos de trabajo, sin pasar de los aldeanos que hay. En una
## muralla, todos: se reparten por la línea.
static func max_crew(state: GameState, data: GameData, who: String, kind: String) -> int:
	var have: int = maxi(villagers(state, who).size() + Refuge.count_inside(state, who), 1)
	kind = GameData.base_kind(kind)
	return have if kind == WallBuilder.WALL_KIND else clampi(data.max_builders(kind), 1, have)


## Cuántos caben en la obra `site`: en una reparación, como mucho sus turnos de trabajo.
static func max_site_crew(state: GameState, data: GameData, who: String, site: Building) -> int:
	var most: int = max_crew(state, data, who, site.kind)
	return mini(most, data.builders_for(site.effort)) if site.repairing else most


## Los `count` aldeanos que irían a construir a `cell`: antes los que no hacen nada y luego los más cercanos. Los que huyen y los
## de `busy` (id -> true), no.
static func pick_builders(state: GameState, who: String, cell: Vector2i, count: int, busy: Dictionary = {}) -> Array[int]:
	var pool: Array[Unit] = villagers(state, who).filter(func(u: Unit) -> bool:
		return not busy.has(u.id) and (u.is_idle() or (u.order.type != Order.TYPE_BUILD and not Flee.running(u))))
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


## Lleva a cada obra los aldeanos que pide (`crew`) y suelta a los que sobran. A una obra con un enemigo cerca no va nadie hasta
## que pase el peligro.
static func _crew_sites(state: GameState, data: GameData, who: String, places: Places, changed: Array[int], fleeing: Dictionary) -> void:
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var site: Building = state.buildings[id]
		if site.owner != who or site.complete or site.is_ruined() or site.crew < 0:
			continue
		var at: Array[Unit] = builders(state, who, id)
		var crew: int = 0 if site.cells().any(places.threatened) else site.crew
		while at.size() > crew:
			var u: Unit = at.pop_back()
			_stop(u)
			changed.append(u.id)
		if at.size() < crew:
			for uid in pick_builders(state, who, site.origin, mini(crew, data.max_builders(site.kind)) - at.size(), fleeing):
				places.leave(state.units[uid])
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


static func _send(places: Places, free: Array[Unit], type: String, site: Dictionary, changed: Array[int]) -> void:
	var u: Unit = site["unit"]
	free.erase(u)
	places.send(u, type, site["goal"])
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


## Al agotarse su recurso, el siguiente para `u`, elegido como en el reparto. null si no hay o si, para la comida, queda una
## granja libre.
static func next_resource(state: GameState, data: GameData, u: Unit, type: String) -> ResourceNode:
	return Places.new(state, data, u.owner).best(type, [u] as Array[Unit]).get("goal") as ResourceNode


## Sitios donde puede trabajar la gente de `who`, del mejor al peor. En la base de un enemigo, solo lo que tenga al lado un depósito propio. Lo que cuesta cada uno es, sobre todo, los pasos que hay
## andando hasta un depósito propio (se hacen en cada viaje) y luego los que da el aldeano para llegar (una sola vez); a igual
## distancia, se prefiere un depósito con muchos recursos alrededor. Desde `per_resource` aldeanos, cada uno de más en el mismo
## recurso cuesta como `crowd_weight`: se reparten por un bosque, pero nadie cruza el mapa teniendo una mina al lado.
class Places:
	const FAR := 1 << 30

	var _state: GameState
	var _data: GameData
	var _who: String
	var _rules: Dictionary
	var _busy: Dictionary = {} # id de recurso o de granja -> cuántos trabajan
	var _sites: Dictionary = {} # tipo -> sitios {goal, steps, cost, stand, near, room}, el mejor primero
	var _farms: Array[Dictionary] = []
	var _by_type: Dictionary = {} # tipo -> recursos conocidos y con algo
	var _costs: Dictionary = {} # id de recurso -> cost
	var _enemy: EnemyBase
	var _stores: Dictionary = {} # tipo -> depósitos propios (`_depots`)
	var risky: bool = false # `best` ha descartado algún sitio por el peligro
	var _foes: Array[Dictionary] = []
	var _danger: Dictionary = {} # casilla -> hay un enemigo cerca
	var _fields: Dictionary = {} # tipo -> pasos desde cada casilla hasta un depósito
	var _checks: int = -1 # caminos que aún se pueden mirar con enemigos cerca; -1 = todos. En tiempo real, unos cuantos: cada uno cuesta
	var _walks: Dictionary = {} # aldeano y destino -> ese camino pasa cerca de un enemigo
	var _routes: Dictionary = {} # id de recurso o de granja -> el viaje al depósito pasa cerca de un enemigo

	func _init(state: GameState, data: GameData, who: String) -> void:
		_state = state
		_data = data
		_who = who
		_rules = data.work_split_rules()
		_enemy = EnemyBase.of(state, data, who)
		_foes = Flee.foes(state, data, who)
		if state.rts != null:
			_checks = state.rts.rule("walk_checks")
		recount()

	## Vuelve a contar quién trabaja en cada sitio. Lo demás vale mientras no cambien el mapa, los edificios ni las posiciones.
	func recount() -> void:
		_busy.clear()
		for u in WorkSplit.villagers(_state, _who):
			_count(u, 1)

	## El mejor sitio de `type` con hueco, sin enemigos a la vista cerca y al que llega alguno de `units`: {goal, steps, cost,
	## unit}, con el aldeano más cercano. Sin `units` no se mira quién va. Las granjas libres, antes que el resto de la comida.
	## Vacío si no hay. Con `most`, los recursos que cuestan más no interesan, y así no se mira cómo llegar a ellos.
	func best(type: String, units: Array[Unit] = [], most: int = FAR) -> Dictionary:
		var farm: Dictionary = best_farm(units) if type == "food" else {}
		if not farm.is_empty():
			return farm
		_find(type)
		return _pick(type, _sites[type], units, most)

	## La mejor granja libre, como `best`.
	func best_farm(units: Array[Unit] = []) -> Dictionary:
		_find("food")
		return _pick("food", _farms, units)

	## Lo que le cuesta a `u` el recurso en el que está, comparable con el `cost` de `best`. `FAR` si no se llega.
	func cost(type: String, u: Unit) -> int:
		_find(type)
		if not _costs.has(u.order.target_resource_id):
			return FAR
		var id: int = u.order.target_resource_id
		return int(_costs[id]) + _crowd(int(_busy.get(id, 1)) - 1) + WorkSplit._apart(u.pos, u.order.target_pos)

	## Lo que añade a un recurso que ya haya `at` aldeanos en él.
	func _crowd(at: int) -> int:
		return maxi(at + 1 - int(_rules["per_resource"]), 0) * int(_rules["crowd_weight"])

	## `u` deja su trabajo por una obra.
	func leave(u: Unit) -> void:
		_count(u, -1)

	func send(u: Unit, type: String, goal: Variant) -> void:
		_count(u, -1)
		WorkSplit._order(u, type, goal)
		_count(u, 1)

	## ¿Puede seguir `u` donde trabaja? Sin enemigos cerca, ni ahí ni en el viaje al depósito, y, si recoge, donde le toca (`_open`).
	func suits(u: Unit) -> bool:
		if not _foes.is_empty() and not threatened(u.order.target_pos):
			var type: String = WorkSplit.work_of(u)
			var id: int = u.order.target_building_id if u.order.type == Order.TYPE_FARM else u.order.target_resource_id
			_find(type)
			for site: Dictionary in (_farms if u.order.type == Order.TYPE_FARM else _sites[type]):
				if site["goal"].id == id and _risky_route(type, site):
					return false
		return not threatened(u.order.target_pos) \
			and (u.order.type != Order.TYPE_GATHER or _open(WorkSplit.work_of(u), u.order.target_pos))

	## ¿Se recoge `type` en `cell`? En cualquier sitio, pero en la base de un enemigo (`EnemyBase`) solo con un depósito propio cerca: nadie se
	## mete en ella por su cuenta.
	func _open(type: String, cell: Vector2i) -> bool:
		if not _enemy.has(cell):
			return true
		return _depots(type).any(func(b: Building) -> bool: return WorkSplit._gap(cell, b) <= int(_rules["around_radius"]))

	## Depósitos propios en pie que aceptan `type`.
	func _depots(type: String) -> Array[Building]:
		if not _stores.has(type):
			var out: Array[Building] = []
			for b: Building in _state.buildings.values():
				if b.owner == _who and b.complete and not b.is_ruined() and _state.mods_of(_who, _data).accepts_type(b.kind, type):
					out.append(b)
			_stores[type] = out
		return _stores[type]

	func threatened(cell: Vector2i) -> bool:
		if not _danger.has(cell):
			_danger[cell] = Flee.margin(_foes, cell) <= 0
		return _danger[cell]

	## ¿Pasa cerca de un enemigo el viaje de `site` al depósito?
	func _risky_route(type: String, site: Dictionary) -> bool:
		var id: int = site["goal"].id
		if _foes.is_empty():
			return false
		if not _routes.has(id):
			var field: PackedInt32Array = _fields[type]
			var map: GameMap = _state.map
			var c: Vector2i = site["stand"]
			var left: int = field[c.y * map.width + c.x]
			while left > 0 and not threatened(c):
				left -= 1
				for d in Pathfinder.NEIGHBORS:
					if map.in_bounds(c + d) and field[(c.y + d.y) * map.width + c.x + d.x] == left:
						c += d
						break
			_routes[id] = threatened(c)
		return _routes[id]

	## ¿Se acerca `u` a un enemigo al ir hasta `stand`?
	func _risky_walk(u: Unit, stand: Vector2i) -> bool:
		var key := Vector4i(u.pos.x, u.pos.y, stand.x, stand.y)
		if not _walks.has(key):
			_walks[key] = _near_foes(u, stand)
		return _walks[key]

	func _near_foes(u: Unit, stand: Vector2i) -> bool:
		var box := Rect2i(u.pos, Vector2i.ONE).merge(Rect2i(stand, Vector2i.ONE))
		if not _foes.any(func(f: Dictionary) -> bool:
				var at: Vector2i = (f["tower"] as Building).origin if f.has("tower") else f["pos"]
				return box.grow(int(f["reach"]) + 3).has_point(at)):
			return false
		if _checks == 0:
			return true # sin saberlo, no se arriesga: se vuelve a mirar en el repaso siguiente
		_checks = maxi(_checks - 1, -1)
		# Buscar la ruta es lo caro: si, por los pasos que son, ninguna de las más cortas puede pasar por donde alcanza alguien, sobra.
		var steps: int = Pathfinder.steps_to_nearest(_state.map, u.pos, [stand] as Array[Vector2i], _who)[0]
		if not _foes.any(func(f: Dictionary) -> bool: return _detour(f, u.pos) + _detour(f, stand) <= steps):
			return false
		return Pathfinder.find_path(_state.map, u.pos, stand, {}, _who).any(threatened)

	## Pasos que hay, como poco, de `cell` a donde alcanza `f`.
	func _detour(f: Dictionary, cell: Vector2i) -> int:
		var d: int = Defensas.footprint_distance(cell, f["tower"]) if f.has("tower") else WorkSplit._apart(cell, f["pos"])
		return maxi(d - int(f["reach"]), 0)

	func _count(u: Unit, delta: int) -> void:
		if WorkSplit.work_of(u) != "":
			var at: int = u.order.target_building_id if u.order.type == Order.TYPE_FARM else u.order.target_resource_id
			_busy[at] = int(_busy.get(at, 0)) + delta

	func _pick(type: String, sites: Array[Dictionary], units: Array[Unit], most: int = FAR) -> Dictionary:
		var out: Dictionary = {}
		for site in sites:
			if not out.is_empty() and int(site["cost"]) >= int(out["cost"]):
				break # los que quedan no mejoran ni con el aldeano al lado
			if int(site["cost"]) > most:
				break
			var goal: Variant = site["goal"]
			var at: int = int(_busy.get(goal.id, 0))
			if at >= int(site["room"]):
				continue
			var cost_here: int = int(site["cost"]) + (0 if goal is Building else _crowd(at))
			var cell: Vector2i = (goal as Building).origin if goal is Building else (goal as ResourceNode).pos
			if not out.is_empty() and cost_here >= int(out["cost"]):
				continue
			if threatened(cell) or _risky_route(type, site):
				risky = true
				continue
			var unit: Unit = null
			var walk: int = 0 if units.is_empty() else FAR
			for u in units:
				var d: int = WorkSplit._apart(u.pos, cell)
				if d < walk and cost_here + d <= most and (out.is_empty() or cost_here + d < int(out["cost"])) \
						and Pathfinder.reaches(_state.map, u.pos, site["stand"], _who) and not _risky_walk(u, site["stand"]):
					unit = u
					walk = d
			if walk == FAR or (not out.is_empty() and cost_here + walk >= int(out["cost"])):
				continue
			out = {"goal": goal, "steps": site["steps"], "cost": cost_here + walk, "unit": unit}
		return out

	## Calcula los sitios de `type`: lo conocido por su dueño, con los pasos de verdad hasta el depósito más cercano.
	func _find(type: String) -> void:
		if _sites.has(type):
			return
		var found: Array[Dictionary] = []
		_sites[type] = found
		var depots: Array[Building] = _depots(type)
		var doors: Array[Vector2i] = []
		for b in depots:
			doors.append_array(b.adjacent_cells())
		if depots.is_empty():
			return
		var map: GameMap = _state.map
		var field: PackedInt32Array = Pathfinder.distance_field_from(map, doors, _who)
		_fields[type] = field
		var vision: Vision = _state.vision_of(_who)
		var around: Array[int] = [] # recursos que tiene cerca cada depósito
		around.resize(depots.size())
		var zones: Array[Rect2i] = [] # lo que cada depósito tiene cerca
		for b in depots:
			zones.append(Rect2i(b.origin, b.size).grow(int(_rules["around_radius"])))
		if _by_type.is_empty():
			for t in WorkSplit.TYPES:
				_by_type[t] = [] as Array[ResourceNode]
			for id: int in _state.resources:
				var one: ResourceNode = _state.resources[id]
				if _by_type.has(one.type) and one.remaining > 0 and (vision == null or vision.seen_resources.has(id)):
					_by_type[one.type].append(one)
		for r: ResourceNode in _by_type.get(type, []):
			if not _open(type, r.pos):
				continue
			var near: Array[int] = []
			for i in zones.size():
				if zones[i].has_point(r.pos):
					around[i] += 1
					near.append(i)
			var cells: Array[Vector2i] = []
			for d in Pathfinder.NEIGHBORS:
				cells.append(r.pos + d)
			_add(found, r, cells, field, near)
		for site in found:
			var most: int = 0
			for i: int in site["near"]:
				most = maxi(most, around[i])
			site["cost"] = int(site["cost"]) - mini(most, int(_rules["around_max"]))
			_costs[site["goal"].id] = site["cost"]
		found.sort_custom(_cheaper)
		if type == "food":
			for f: Building in _state.buildings.values():
				if f.owner == _who and f.complete and not f.is_ruined() and _data.is_farm(f.kind):
					_add(_farms, f, f.cells(), field, [] as Array[int])
			_farms.sort_custom(_cheaper)

	## Apunta el sitio con los pasos desde la mejor de `cells`; si a ninguna se llega desde un depósito, no cuenta.
	func _add(to: Array[Dictionary], goal: Variant, cells: Array[Vector2i], field: PackedInt32Array, near: Array[int]) -> void:
		var steps: int = -1
		var stand: Vector2i = Pathfinder.NO_CELL
		var open: int = 0
		for c in cells:
			if _state.map.in_bounds(c):
				var d: int = field[c.y * _state.map.width + c.x]
				open += 1 if d >= 0 else 0
				if d >= 0 and (steps < 0 or d < steps):
					steps = d
					stand = c
		if steps >= 0:
			# En un recurso caben los que tengan casilla al lado; en una granja, sus trabajadores.
			var room: int = _data.workers((goal as Building).kind) if goal is Building else open
			to.append({"goal": goal, "steps": steps, "cost": steps * int(_rules["distance_weight"]), "stand": stand, "near": near, "room": room})

	static func _cheaper(a: Dictionary, b: Dictionary) -> bool:
		return a["cost"] < b["cost"] if a["cost"] != b["cost"] else a["goal"].id < b["goal"].id


static func _gap(cell: Vector2i, b: Building) -> int:
	return maxi(maxi(b.origin.x - cell.x, cell.x - (b.origin.x + b.size.x - 1)),
		maxi(b.origin.y - cell.y, cell.y - (b.origin.y + b.size.y - 1)))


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
