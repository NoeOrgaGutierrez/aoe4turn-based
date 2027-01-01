class_name GameMap
extends RefCounted
## Cuadrícula lógica: tamaño, terreno y ocupación derivada.

const TERRAIN_GRASS := 0
## Agua profunda (`deep_water`): no se anda, no se construye ni se recolecta; deja pasar la visión.
const TERRAIN_DEEP_WATER := 1
const TERRAIN_WATER := TERRAIN_DEEP_WATER
const TERRAIN_SAND := 2
const TERRAIN_SNOW := 3
const TERRAIN_LEAF := 4
## Vado (`ford`): agua poco profunda. Se cruza como el suelo, pero no se construye ni hay recursos.
const TERRAIN_FORD := 5
## Montaña (`mountain`): no se anda ni se construye; bloquea el paso pero no la visión.
const TERRAIN_MOUNTAIN := 6
## Tipo de mapa por defecto de un guardado anterior a los tipos de mapa.
const DEFAULT_TYPE := "continental"

var width: int = 0
var height: int = 0
## Tipo de mapa con el que se generó (`data/map_types.json`). Solo informa y reparte árboles/fauna al generar.
var map_type: String = DEFAULT_TYPE
var terrain: PackedInt32Array = PackedInt32Array()
## Bioma de cada casilla: índice en `GameData.biome_ids()` (0 = pradera). Solo visual y de reparto (#210).
var biome: PackedInt32Array = PackedInt32Array()
## Casillas bloqueadas por recursos y edificios (derivado, no se serializa).
var blocked: Dictionary = {}
## Última rejilla de `walkable_grid` y la instantánea de `terrain` y `blocked` con la que se calculó (caché).
var _grid: PackedByteArray = PackedByteArray()
var _grid_width: int = -1
var _grid_terrain: PackedInt32Array = PackedInt32Array()
## Casillas ocupadas y versión con que se hizo la rejilla: fuera de `rebuild_occupancy` solo se añaden o se quitan casillas,
## así que basta el número (comparar el diccionario entero en cada ruta era lo más lento del turno).
var _grid_blocked: int = -1
var _grid_version: int = -1
## Las rejillas de `walkable_grid_for` de la última rejilla: bando -> rejilla, y cuántas puertas había.
var _grids_for: Dictionary = {}
var _grid_gates: int = -1
## Puertas completas y vivas: casilla -> dueño (derivado, no se serializa). Su casilla está también en `blocked`
## (cerrada para todos); `is_walkable_for` y `walkable_grid_for` la abren para el dueño y sus aliados.
var gates: Dictionary = {}
## Casillas de los lugares sagrados -> su número (derivado de `GameState.holy_sites`, no se serializa): se pisan, pero no se construye.
var reserved: Dictionary = {}
## Bando -> el primero de su equipo (`GameState.sides`; no se serializa): las puertas se abren también a los aliados.
var sides: Dictionary = {}:
	set(v):
		sides = v
		_grids_for = {}
## Contador de cambios de la ocupación (cada `rebuild_occupancy`; derivado, no se serializa): quien guarda rutas
## lo compara para saber si debe volver a comprobarlas.
var version: int = 0


static func create(w: int, h: int) -> GameMap:
	var m := GameMap.new()
	m.width = w
	m.height = h
	m.terrain.resize(w * h)
	m.terrain.fill(TERRAIN_GRASS)
	m.biome.resize(w * h)
	m.biome.fill(0)
	return m


func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height


func get_terrain(p: Vector2i) -> int:
	return terrain[p.y * width + p.x]


func set_terrain(p: Vector2i, t: int) -> void:
	terrain[p.y * width + p.x] = t


func get_biome(p: Vector2i) -> int:
	return biome[p.y * width + p.x]


func set_biome(p: Vector2i, b: int) -> void:
	biome[p.y * width + p.x] = b


## ¿Se puede pisar este terreno? (el agua profunda y la montaña no; el vado sí).
static func terrain_walkable(t: int) -> bool:
	return t != TERRAIN_DEEP_WATER and t != TERRAIN_MOUNTAIN


## ¿Se puede construir (o poner un recurso) sobre este terreno? Solo el suelo firme: ni vado, ni agua, ni montaña.
static func terrain_buildable(t: int) -> bool:
	return t != TERRAIN_DEEP_WATER and t != TERRAIN_MOUNTAIN and t != TERRAIN_FORD


## Transitable = dentro del mapa, terreno transitable y sin recurso ni edificio.
func is_walkable(p: Vector2i) -> bool:
	return in_bounds(p) and terrain_walkable(get_terrain(p)) and not blocked.has(p)


## Suelo firme, fuera de los lugares sagrados, en el que se puede construir o poner un recurso (no mira recursos ni edificios).
func is_buildable_ground(p: Vector2i) -> bool:
	return in_bounds(p) and terrain_buildable(get_terrain(p)) and not reserved.has(p)


## Rejilla de transitabilidad (índice `y * width + x`; 1 = `is_walkable`). Siempre refleja `terrain` y `blocked`
## aunque se cambien directamente: la última rejilla se guarda con una instantánea de ambos y solo se recalcula
## si han cambiado (comparar es mucho más barato que recorrer el mapa, y A* la pide cientos de veces por turno).
func walkable_grid() -> PackedByteArray:
	if _grid.size() == terrain.size() and _grid_width == width and _grid_terrain == terrain \
			and _grid_version == version and _grid_blocked == blocked.size():
		return _grid
	var grid := PackedByteArray()
	grid.resize(width * height)
	for i in grid.size():
		var t: int = terrain[i]
		if t != TERRAIN_DEEP_WATER and t != TERRAIN_MOUNTAIN:
			grid[i] = 1
	for c in blocked:
		if c is Vector2i and in_bounds(c):
			grid[c.y * width + c.x] = 0
	_grid = grid
	_grid_width = width
	_grid_terrain = terrain
	_grid_version = version
	_grid_blocked = blocked.size()
	_grids_for = {}
	return grid


## Da a `other`, copia de este mapa sin cambios, la rejilla ya calculada.
func share_grid(other: GameMap) -> void:
	other._grid = walkable_grid()
	other._grid_width = width
	other._grid_terrain = _grid_terrain
	other._grid_version = _grid_version
	other._grid_blocked = _grid_blocked


## ¿Pueden pasar las unidades de `who` por la puerta de `gate_owner`? Su dueño y sus aliados. Los neutrales nunca.
func gate_allows(gate_owner: String, who: String) -> bool:
	return who != "" and who != Unit.OWNER_NEUTRAL \
		and (gate_owner == who or (not sides.is_empty() and sides.get(gate_owner, gate_owner) == sides.get(who, who)))


## Como `is_walkable`, pero las puertas completas de `who` (o de sus aliados) cuentan como transitables.
func is_walkable_for(p: Vector2i, who: String) -> bool:
	if is_walkable(p):
		return true
	return gates.has(p) and gate_allows(String(gates[p]), who) and in_bounds(p) and get_terrain(p) != TERRAIN_WATER


## Como `walkable_grid`, con las puertas de `who` abiertas. Sin puertas o sin dueño, es la misma rejilla;
## si no, una copia (la de `walkable_grid` nunca se modifica).
func walkable_grid_for(who: String) -> PackedByteArray:
	var grid: PackedByteArray = walkable_grid()
	if who == "" or gates.is_empty():
		return grid
	if _grid_gates != gates.size():
		_grids_for = {}
		_grid_gates = gates.size()
	if _grids_for.has(who):
		return _grids_for[who]
	var copied: bool = false
	for c in gates:
		if c is Vector2i and in_bounds(c) and gate_allows(String(gates[c]), who) and get_terrain(c) != TERRAIN_WATER:
			if not copied:
				grid = grid.duplicate()
				copied = true
			grid[c.y * width + c.x] = 1
	_grids_for[who] = grid
	return grid


## Casillas de puerta (completa y viva) que `who` puede cruzar.
func gate_cells_for(who: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in gates:
		if gate_allows(String(gates[c]), who):
			out.append(c)
	return out


## Recalcula la ocupación a partir de recursos y edificios.
func rebuild_occupancy(resources: Dictionary, buildings: Dictionary) -> void:
	blocked.clear()
	gates.clear()
	version += 1
	for r: ResourceNode in resources.values():
		blocked[r.pos] = true
	for b: Building in buildings.values():
		if b.walkable:
			continue
		for c in b.cells():
			blocked[c] = true
		if b.barrier == "gate" and b.complete and not b.is_ruined():
			gates[b.origin] = b.owner


func to_dict() -> Dictionary:
	return {"width": width, "height": height, "type": map_type, "terrain": Array(terrain), "biome": Array(biome)}


static func from_dict(d: Dictionary) -> GameMap:
	var m := GameMap.new()
	m.width = int(d["width"])
	m.height = int(d["height"])
	# Un guardado anterior a los tipos de mapa no trae tipo (ni terrenos nuevos): continental, todo tierra.
	m.map_type = String(d.get("type", DEFAULT_TYPE))
	m.terrain.resize(m.width * m.height)
	var arr: Array = d["terrain"]
	for i in arr.size():
		m.terrain[i] = int(arr[i])
	# Un guardado anterior a #210 no trae biomas: todo pradera.
	m.biome.resize(m.width * m.height)
	m.biome.fill(0)
	var bio: Array = d.get("biome", [])
	for i in mini(bio.size(), m.biome.size()):
		m.biome[i] = int(bio[i])
	return m
