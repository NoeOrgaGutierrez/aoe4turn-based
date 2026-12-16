class_name GameMap
extends RefCounted
## Cuadrícula lógica: tamaño, terreno y ocupación derivada.

const TERRAIN_GRASS := 0
const TERRAIN_WATER := 1
const TERRAIN_SAND := 2
const TERRAIN_SNOW := 3
const TERRAIN_LEAF := 4

var width: int = 0
var height: int = 0
var terrain: PackedInt32Array = PackedInt32Array()
## Bioma de cada casilla: índice en `GameData.biome_ids()` (0 = pradera). Solo visual y de reparto (#210).
var biome: PackedInt32Array = PackedInt32Array()
## Casillas bloqueadas por recursos y edificios (derivado, no se serializa).
var blocked: Dictionary = {}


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


## Transitable = dentro del mapa, terreno transitable y sin recurso ni edificio.
func is_walkable(p: Vector2i) -> bool:
	return in_bounds(p) and get_terrain(p) != TERRAIN_WATER and not blocked.has(p)


## Rejilla de transitabilidad (índice `y * width + x`; 1 = `is_walkable`). Se calcula en cada llamada,
## así siempre refleja `terrain` y `blocked` aunque se cambien directamente.
func walkable_grid() -> PackedByteArray:
	var grid := PackedByteArray()
	grid.resize(width * height)
	for i in grid.size():
		if terrain[i] != TERRAIN_WATER:
			grid[i] = 1
	for c in blocked:
		if c is Vector2i and in_bounds(c):
			grid[c.y * width + c.x] = 0
	return grid


## Recalcula la ocupación a partir de recursos y edificios.
func rebuild_occupancy(resources: Dictionary, buildings: Dictionary) -> void:
	blocked.clear()
	for r: ResourceNode in resources.values():
		blocked[r.pos] = true
	for b: Building in buildings.values():
		if b.walkable:
			continue
		for c in b.cells():
			blocked[c] = true


func to_dict() -> Dictionary:
	return {"width": width, "height": height, "terrain": Array(terrain), "biome": Array(biome)}


static func from_dict(d: Dictionary) -> GameMap:
	var m := GameMap.new()
	m.width = int(d["width"])
	m.height = int(d["height"])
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
