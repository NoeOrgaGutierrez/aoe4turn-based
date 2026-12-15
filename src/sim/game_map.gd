class_name GameMap
extends RefCounted
## Cuadrícula lógica: tamaño, terreno y ocupación derivada.

const TERRAIN_GRASS := 0
const TERRAIN_WATER := 1

var width: int = 0
var height: int = 0
var terrain: PackedInt32Array = PackedInt32Array()
## Casillas bloqueadas por recursos y edificios (derivado, no se serializa).
var blocked: Dictionary = {}
## Navegación (derivada, no se serializa). Valores por defecto = data/game_config.json.
var obstacle_inset: float = 0.25
var resource_radius: float = 0.3
var nav_subdivision: int = 2
## Sube cada vez que cambian los obstáculos (las unidades revalidan su ruta).
var nav_version: int = 0
var _shaped: Array = []
var _shaped_cells: Dictionary = {}
var _nav: NavGrid = null
var _nav_radius: float = 0.0
var _nav_blocked: int = -1


static func create(w: int, h: int) -> GameMap:
	var m := GameMap.new()
	m.width = w
	m.height = h
	m.terrain.resize(w * h)
	m.terrain.fill(TERRAIN_GRASS)
	return m


func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height


func get_terrain(p: Vector2i) -> int:
	return terrain[p.y * width + p.x]


func set_terrain(p: Vector2i, t: int) -> void:
	terrain[p.y * width + p.x] = t
	invalidate_nav()


## Transitable = dentro del mapa, terreno transitable y sin recurso ni edificio.
func is_walkable(p: Vector2i) -> bool:
	return in_bounds(p) and get_terrain(p) == TERRAIN_GRASS and not blocked.has(p)


## Recalcula la ocupación a partir de recursos y edificios, y los obstáculos reales de la
## navegación (edificio = huella reducida `obstacle_inset` por lado; recurso = círculo).
func rebuild_occupancy(resources: Dictionary, buildings: Dictionary) -> void:
	blocked.clear()
	_shaped.clear()
	_shaped_cells.clear()
	var rids: Array = resources.keys()
	rids.sort()
	for id in rids:
		var r: ResourceNode = resources[id]
		blocked[r.pos] = true
		_shaped_cells[r.pos] = true
		_shaped.append(NavGrid.circle_obstacle(Vector2(r.pos) + Vector2(0.5, 0.5), resource_radius,
			NavGrid.OWNER_RESOURCE, r.id))
	var bids: Array = buildings.keys()
	bids.sort()
	for id in bids:
		var b: Building = buildings[id]
		if b.walkable:
			continue
		for c in b.cells():
			blocked[c] = true
			_shaped_cells[c] = true
		_shaped.append(NavGrid.rect_obstacle(Rect2(Vector2(b.origin) + Vector2(obstacle_inset, obstacle_inset),
			Vector2(b.size) - Vector2(obstacle_inset, obstacle_inset) * 2.0), NavGrid.OWNER_BUILDING, b.id))
	invalidate_nav()


## Un recurso agotado deja de bloquear su casilla y su círculo.
func release_resource(p: Vector2i) -> void:
	blocked.erase(p)
	_shaped_cells.erase(p)
	for i in range(_shaped.size() - 1, -1, -1):
		var o: Dictionary = _shaped[i]
		if o["owner"] == NavGrid.OWNER_RESOURCE and Vector2i(floori(o["center"].x), floori(o["center"].y)) == p:
			_shaped.remove_at(i)
	invalidate_nav()


func invalidate_nav() -> void:
	nav_version += 1
	_nav = null


## Parámetros de navegación de los datos (inset, radio de recurso, subdivisión).
func apply_config(data: GameData) -> void:
	obstacle_inset = data.obstacle_inset()
	resource_radius = data.resource_radius()
	nav_subdivision = data.nav_subdivision()


## Obstáculos actuales: formas de edificios y recursos, agua y, para casillas bloqueadas a mano sin
## forma propia, la casilla completa.
func obstacles() -> Array:
	var out: Array = _shaped.duplicate()
	for y in height:
		for x in width:
			var c := Vector2i(x, y)
			if terrain[y * width + x] == TERRAIN_WATER or (blocked.has(c) and not _shaped_cells.has(c)):
				out.append(NavGrid.rect_obstacle(Rect2(Vector2(c), Vector2.ONE), NavGrid.OWNER_TERRAIN))
	return out


## Rejilla de navegación para unidades de `radius` (derivada y en caché).
func nav(radius: float) -> NavGrid:
	if _nav == null or _nav_radius != radius or _nav_blocked != blocked.size():
		_nav = NavGrid.build(self, obstacles(), radius, nav_subdivision)
		_nav_radius = radius
		_nav_blocked = blocked.size()
	return _nav


func to_dict() -> Dictionary:
	return {"width": width, "height": height, "terrain": Array(terrain)}


static func from_dict(d: Dictionary) -> GameMap:
	var m := GameMap.new()
	m.width = int(d["width"])
	m.height = int(d["height"])
	m.terrain.resize(m.width * m.height)
	var arr: Array = d["terrain"]
	for i in arr.size():
		m.terrain[i] = int(arr[i])
	return m
