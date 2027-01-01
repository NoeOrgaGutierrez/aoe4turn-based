class_name HolySites
extends RefCounted
## Lugares sagrados (`docs/diseño/mapa.md`): un círculo de piedras de 3×3 casillas que se pisa y en el que no se construye. Da oro cada turno
## a quien tenga una tropa encima; con tropas de dos bandos enemigos, a nadie. No se conquista: quien se va deja de cobrar. No cuentan para
## ganar. `GameState.holy_sites` guarda los centros; quién lo ocupa sale siempre de dónde están las tropas.

## Casillas del centro al borde.
const RADIUS := 1


static func rules(data: GameData) -> Dictionary:
	var out: Dictionary = {"count": 0, "gold": 0, "min_distance": 0.25}
	out.merge(data.config.get("holy_sites", {}), true)
	return out


static func cells(site: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = [site] # el centro, el primero
	for d in Pathfinder.NEIGHBORS:
		out.append(site + d)
	return out


## Lugar sagrado (su número) en el que está `cell`, o -1.
static func at(state: GameState, cell: Vector2i) -> int:
	return int(state.map.reserved.get(cell, -1))


## ¿Puede `u` ocupar un lugar sagrado? Solo las tropas que pelean, y a pie de tierra.
static func counts(data: GameData, u: Unit) -> bool:
	return not u.dead and not u.flying and data.is_military(u.kind)


## Quién tiene tropas en cada lugar sagrado: número -> bandos, por orden de plaza. Sin entrada, no hay nadie. `sees`: Callable(Unit) -> bool;
## sin ella cuentan todas.
static func presence(state: GameState, data: GameData, sees: Callable = Callable()) -> Dictionary:
	var out: Dictionary = {}
	if state.holy_sites.is_empty():
		return out
	for u: Unit in state.units.values():
		var i: int = int(state.map.reserved.get(u.pos, -1))
		if i < 0 or not counts(data, u) or (sees.is_valid() and not sees.call(u)):
			continue
		var who: Array = out.get_or_add(i, [])
		if not who.has(u.owner):
			who.append(u.owner)
	for who: Array in out.values():
		who.sort_custom(func(a: String, b: String) -> bool: return GameState.SEATS.find(a) < GameState.SEATS.find(b))
	return out


## ¿Hay en `who` (bandos) dos que no son aliados?
static func contested(state: GameState, who: Array) -> bool:
	return who.any(func(o: String) -> bool: return not state.allied(o, who[0]))


## Lo que gana cada bando con `gold` por sitio: [bando, oro, sitio]. Los aliados que comparten uno se lo reparten, y lo que no se puede partir
## va al primero.
static func shares(state: GameState, data: GameData, gold: int) -> Array[Array]:
	var out: Array[Array] = []
	var held: Dictionary = presence(state, data)
	for i in state.holy_sites.size():
		var who: Array = held.get(i, [])
		if who.is_empty() or contested(state, who):
			continue
		for n in who.size():
			out.append([who[n], gold / who.size() + (gold % who.size() if n == 0 else 0), state.holy_sites[i]])
	return out


## Oro por turno que gana `who` con las tropas donde están.
static func income(state: GameState, data: GameData, who: String) -> int:
	var sum: int = 0
	for s in shares(state, data, int(rules(data)["gold"])):
		if s[0] == who:
			sum += int(s[1])
	return sum


## Cobro: el oro de un turno o, en tiempo real, la parte que toca en el pulso `tick` cobrando cada `every` de `turn`.
static func collect(state: GameState, data: GameData, tick: int = 1, every: int = 1, turn: int = 1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state.holy_sites.is_empty():
		return out
	var gold: int = int(rules(data)["gold"])
	for s in shares(state, data, gold * tick / turn - gold * (tick - every) / turn):
		CivIncome._pay(state, out, s[0], "gold", s[1], s[2])
	return out


## Coloca los lugares sagrados: el primero, lo más cerca que se pueda del centro del mapa; los demás, al azar. Todos lejos de las bases y entre
## sí, con el anillo de alrededor libre (se talan los árboles que haya). Generador propio: no gasta números del `rng` del mapa. `reach`: casillas a las que se llega.
static func place(state: GameState, data: GameData, reach: PackedByteArray) -> void:
	var cfg: Dictionary = rules(data)
	var wanted: int = MapTypes.per_players(int(cfg["count"]), state.players.size())
	if wanted <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([state.seed, "holy_sites"])
	var size := Vector2i(state.map.width, state.map.height)
	var starts: Array[Vector2i] = data.start_positions()
	var near: int = maxi(int(mini(size.x, size.y) * float(cfg["min_distance"])), data.start_radius() + 2)
	var trees: Dictionary = {} # casilla -> id
	for r: ResourceNode in state.resources.values():
		if r.type == "wood":
			trees[r.pos] = r.id
	var found: Array[Vector2i] = []
	var middle: Vector2i = _nearest_to(state, size / 2, starts, near, reach, trees)
	if middle != Pathfinder.NO_CELL:
		found.append(middle)
	for attempt in 6000:
		if found.size() >= wanted:
			break
		# Si el terreno no deja, se va conformando con sitios más cerca de las bases y entre sí.
		var d: int = maxi(int(near * (1.0 - 0.5 * float(attempt) / 6000.0)), data.start_radius())
		var c := Vector2i(rng.randi_range(3, size.x - 4), rng.randi_range(3, size.y - 4))
		if MapGenerator._far_from(c, starts, d) and MapGenerator._far_from(c, found, d) and _clear(state, c, reach, trees):
			found.append(c)
	for c in found:
		for y in range(c.y - RADIUS - 1, c.y + RADIUS + 2):
			for x in range(c.x - RADIUS - 1, c.x + RADIUS + 2):
				state.resources.erase(trees.get(Vector2i(x, y), -1))
	state.rebuild_occupancy()
	state.holy_sites = found


## El sitio libre más cercano a `p`, a `near` o más de las bases; en anillos cada vez mayores.
static func _nearest_to(state: GameState, p: Vector2i, starts: Array[Vector2i], near: int, reach: PackedByteArray,
		trees: Dictionary) -> Vector2i:
	for r in maxi(p.x, p.y):
		for y in range(p.y - r, p.y + r + 1):
			for x in range(p.x - r, p.x + r + 1, 1 if absi(y - p.y) == r else maxi(r * 2, 1)):
				var c := Vector2i(x, y)
				if MapGenerator._far_from(c, starts, near) and _clear(state, c, reach, trees):
					return c
	return Pathfinder.NO_CELL


## ¿Cabe un sitio en `c`, con una casilla libre alrededor? Los árboles no estorban: se talan al ponerlo.
static func _clear(state: GameState, c: Vector2i, reach: PackedByteArray, trees: Dictionary) -> bool:
	var reached: bool = false
	for y in range(c.y - RADIUS - 1, c.y + RADIUS + 2):
		for x in range(c.x - RADIUS - 1, c.x + RADIUS + 2):
			var p := Vector2i(x, y)
			if not state.map.is_buildable_ground(p) or (not trees.has(p) and not state.map.is_walkable(p)):
				return false
			reached = reached or reach[y * state.map.width + x] == 1
	return reached and not state.treasures.any(func(t: Dictionary) -> bool: return Treasures._dist(t["pos"], c) <= RADIUS + 2) \
		and not state.relics.any(func(r: Vector2i) -> bool: return Treasures._dist(r, c) <= RADIUS + 2)
