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
## Puertas completas y vivas: casilla -> dueño (derivado, no se serializa). Su casilla está también en `blocked`
## (cerrada para todos); `is_walkable_for` y `walkable_grid_for` la abren para el dueño y sus aliados.
var gates: Dictionary = {}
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


## ¿Pueden pasar las unidades de `who` por la puerta de `gate_owner`? Su dueño y sus aliados (por ahora solo el
## propio dueño; punto único para los equipos). Los neutrales nunca.
static func gate_allows(gate_owner: String, who: String) -> bool:
	return who != "" and who != Unit.OWNER_NEUTRAL and gate_owner == who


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
	var copied: bool = false
	for c in gates:
		if c is Vector2i and in_bounds(c) and gate_allows(String(gates[c]), who) and get_terrain(c) != TERRAIN_WATER:
			if not copied:
				grid = grid.duplicate()
				copied = true
			grid[c.y * width + c.x] = 1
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
