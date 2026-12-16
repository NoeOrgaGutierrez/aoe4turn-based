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
## Altura de cada casilla (#210): 0 llano, 1 colina. Es solo visual (el paso y la construcción la ignoran). En una rampa es la
## altura de su lado bajo (0).
var elevation: PackedInt32Array = PackedInt32Array()
## Rampas (#210): 0 = casilla normal; 1..14 = suelo inclinado, la máscara de sus esquinas altas (`RAMP_NW` | `RAMP_NE` | `RAMP_SE` |
## `RAMP_SW`; ni vacía ni completa). Las esquinas altas están una altura más arriba que la elevación de la casilla y el suelo las une
## en pendiente (interpolación bilineal): 2 esquinas contiguas = rampa recta en 4 sentidos, 1 esquina = esquina que sobresale
## en 4 diagonales, 3 esquinas = esquina entrante, y 2 opuestas = silla. Así el suelo enlaza con el de las casillas vecinas.
var ramp: PackedByteArray = PackedByteArray()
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
	m.elevation.resize(w * h)
	m.elevation.fill(0)
	m.ramp.resize(w * h)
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


func get_elevation(p: Vector2i) -> int:
	return elevation[p.y * width + p.x]


func set_elevation(p: Vector2i, e: int) -> void:
	elevation[p.y * width + p.x] = e


## Bits de las esquinas altas de una rampa: noroeste (x, y), noreste (x + 1, y), sureste (x + 1, y + 1) y suroeste (x, y + 1) de la casilla.
const RAMP_NW := 1
const RAMP_NE := 2
const RAMP_SE := 4
const RAMP_SW := 8
## Máscaras de las 8 direcciones de subida: +x, +x+y, +y, -x+y, -x, -x-y, -y, +x-y (las cuatro rectas y las cuatro esquinas).
const RAMP_8: Array[int] = [RAMP_NE | RAMP_SE, RAMP_SE, RAMP_SE | RAMP_SW, RAMP_SW, RAMP_SW | RAMP_NW, RAMP_NW, RAMP_NW | RAMP_NE, RAMP_NE]


func get_ramp(p: Vector2i) -> int:
	return ramp[p.y * width + p.x] if in_bounds(p) else 0


func set_ramp(p: Vector2i, r: int) -> void:
	ramp[p.y * width + p.x] = r


## Altura continua en un punto del mapa en casillas (el centro de la casilla (x, y) es (x + 0.5, y + 0.5)): la de la casilla, más
## lo que sube una rampa (interpolación bilineal de las esquinas altas: 0 en las bajas, 1 en las altas). Fuera del mapa, 0.
func height_at(pt: Vector2) -> float:
	var c := Vector2i(floori(pt.x), floori(pt.y))
	if not in_bounds(c):
		return 0.0
	var h: float = float(get_elevation(c))
	var r: int = get_ramp(c)
	if r > 0:
		h += ramp_rise(r, clampf(pt.x - c.x, 0.0, 1.0), clampf(pt.y - c.y, 0.0, 1.0))
	return h


## Lo que sube (0..1) una rampa de máscara `r` en el punto (fx, fy) de su casilla (0..1 en cada eje).
static func ramp_rise(r: int, fx: float, fy: float) -> float:
	return float(r & RAMP_NW) * (1.0 - fx) * (1.0 - fy) + float((r & RAMP_NE) >> 1) * fx * (1.0 - fy) \
		+ float((r & RAMP_SE) >> 2) * fx * fy + float((r & RAMP_SW) >> 3) * (1.0 - fx) * fy


## Altura de la casilla, o 0 fuera del mapa.
func elevation_or_flat(p: Vector2i) -> int:
	return elevation[p.y * width + p.x] if in_bounds(p) else 0


## Altura máxima del mapa (0 si es llano).
func max_elevation() -> int:
	var m: int = 0
	for e in elevation:
		m = maxi(m, e)
	return m


## Transitable = dentro del mapa, terreno transitable y sin recurso ni edificio.
func is_walkable(p: Vector2i) -> bool:
	return in_bounds(p) and get_terrain(p) != TERRAIN_WATER and not blocked.has(p)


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
	return {"width": width, "height": height, "terrain": Array(terrain), "biome": Array(biome), "elevation": Array(elevation), "ramp": Array(ramp)}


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
	# Un guardado anterior a la parte 3 de #210 no trae alturas: todo llano.
	m.elevation.resize(m.width * m.height)
	m.elevation.fill(0)
	var el: Array = d.get("elevation", [])
	for i in mini(el.size(), m.elevation.size()):
		m.elevation[i] = int(el[i])
	m.ramp.resize(m.width * m.height)
	var rp: Array = d.get("ramp", [])
	for i in mini(rp.size(), m.ramp.size()):
		m.ramp[i] = int(rp[i])
	return m
