class_name MapConnectivity
extends RefCounted
## Comprobación de caminos al generar el mapa: desde la base del jugador se debe poder llegar a todo lo garantizado
## (recursos iniciales de las dos zonas y unidades del rival). Si algo quedó aislado por árboles, bosques o vetas se
## abre un paso borrando los recursos no garantizados del camino; si lo corta el terreno, el mapa se descarta.

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## Coste, al buscar dónde abrir paso, de atravesar un recurso que se puede borrar.
const REMOVABLE_COST: float = 8.0


## Casillas alcanzables (1) desde `origin` andando por `grid` (índice `y * w + x`; 1 = transitable) con 4 vecinos.
## Es la conectividad real de las unidades: no hay diagonales entre dos casillas bloqueadas.
static func field(grid: PackedByteArray, w: int, h: int, origin: Vector2i) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(w * h)
	if origin.x < 0 or origin.y < 0 or origin.x >= w or origin.y >= h:
		return seen
	var queue := PackedInt32Array([origin.y * w + origin.x])
	seen[queue[0]] = 1
	var head: int = 0
	while head < queue.size():
		var i: int = queue[head]
		head += 1
		var x: int = i % w
		var y: int = i / w
		for d in DIRS:
			var nx: int = x + d.x
			var ny: int = y + d.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var n: int = ny * w + nx
			if seen[n] == 0 and grid[n] == 1:
				seen[n] = 1
				queue.append(n)
	return seen


## ¿Alguna de las 8 casillas alrededor de `p` (o la propia, si es transitable) está en `reach`?
static func touches(reach: PackedByteArray, w: int, h: int, p: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var q := p + Vector2i(dx, dy)
			if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and reach[q.y * w + q.x] == 1:
				return true
	return false


## Asegura que desde `origin` se llega a todos los recursos de `keep` (sus ids) y a todas las unidades.
## Los recursos que no están en `keep` se pueden borrar para abrir paso. Devuelve false si el terreno lo impide.
static func ensure(s: GameState, origin: Vector2i, keep: Dictionary) -> bool:
	var w: int = s.map.width
	var h: int = s.map.height
	for round_i in 40:
		s.rebuild_occupancy()
		var reach: PackedByteArray = field(s.map.walkable_grid(), w, h, origin)
		var missing: Vector2i = _first_unreached(s, reach, keep)
		if missing == Pathfinder.NO_CELL:
			return true
		if not _open_path(s, origin, missing, keep):
			return false
	return false


static func _first_unreached(s: GameState, reach: PackedByteArray, keep: Dictionary) -> Vector2i:
	var ids: Array = s.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = s.units[id]
		if reach[u.pos.y * s.map.width + u.pos.x] == 0:
			return u.pos
	ids = s.resources.keys()
	ids.sort()
	var w: int = s.map.width
	var inner: Array[Vector2i] = []
	for id in ids:
		if keep.has(id):
			var r: ResourceNode = s.resources[id]
			if not touches(reach, w, s.map.height, r.pos):
				inner.append(r.pos)
			else:
				reach[r.pos.y * w + r.pos.x] = 1
	# El de en medio de un bosque o una veta no está aislado: se llega a él al acabar los de alrededor. Sin contarlo así se tiraba el mapa
	# entero y se volvía a empezar, a veces decenas de veces.
	var found: bool = true
	while found and not inner.is_empty():
		found = false
		for i in range(inner.size() - 1, -1, -1):
			if touches(reach, w, s.map.height, inner[i]):
				reach[inner[i].y * w + inner[i].x] = 1
				inner.remove_at(i)
				found = true
	return Pathfinder.NO_CELL if inner.is_empty() else inner[0]


## Abre el camino más barato de `origin` a `target` (o a una casilla vecina) borrando recursos no garantizados.
static func _open_path(s: GameState, origin: Vector2i, target: Vector2i, keep: Dictionary) -> bool:
	var w: int = s.map.width
	var h: int = s.map.height
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, w, h)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	var by_cell: Dictionary = {}
	for id in s.resources:
		by_cell[s.resources[id].pos] = id
	for y in h:
		for x in w:
			var c := Vector2i(x, y)
			if not GameMap.terrain_walkable(s.map.get_terrain(c)):
				grid.set_point_solid(c, true)
			elif by_cell.has(c):
				if keep.has(by_cell[c]):
					grid.set_point_solid(c, true)
				else:
					grid.set_point_weight_scale(c, REMOVABLE_COST)
			elif s.map.blocked.has(c):
				grid.set_point_solid(c, true)
	# El destino puede ser un recurso garantizado (sólido): se llega a una casilla vecina.
	var goal: Vector2i = target
	if grid.is_point_solid(goal):
		goal = Pathfinder.NO_CELL
		for d in DIRS:
			var q: Vector2i = target + d
			if s.map.in_bounds(q) and not grid.is_point_solid(q):
				goal = q
				break
		if goal == Pathfinder.NO_CELL:
			return false
	var path: Array[Vector2i] = grid.get_id_path(origin, goal)
	if path.is_empty():
		return false
	var removed: bool = false
	for c in path:
		if by_cell.has(c):
			s.resources.erase(by_cell[c])
			removed = true
	return removed
