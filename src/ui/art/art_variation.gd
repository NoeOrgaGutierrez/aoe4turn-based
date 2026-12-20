class_name ArtVariation
extends RefCounted
## Variación determinista del arte por casilla (FR-009, SC-003). Presentación pura:
## depende solo de la semilla de la partida y de la casilla, nunca de un RNG global.

const GRASS_VARIANTS := 3
## Seis árboles por bioma (#210): `resource/tree_0..5` en la pradera y `resource/tree_<bioma>_0..5` en los demás.
const TREE_VARIANTS := 6

## Columna de la hoja de recurso para cada etapa (`VisualState.resource_stage`).
const STAGE_FRAME := {"full": 0, "half": 1, "low": 2, "depleted": 3, "stump": 3}

## Bits de la máscara de orilla: casilla vecina de tierra en cada dirección lógica.
const SHORE_SE := 1 # +x
const SHORE_SW := 2 # +y
const SHORE_NW := 4 # -x
const SHORE_NE := 8 # -y


## Hash entero estable (no usa `hash()` de Godot, que puede cambiar entre versiones).
static func hash_cell(seed_value: int, x: int, y: int) -> int:
	var h: int = (seed_value * 73856093) ^ (x * 19349663) ^ (y * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return h & 0x7fffffff


static func grass_variant(seed_value: int, p: Vector2i) -> int:
	return hash_cell(seed_value, p.x, p.y) % GRASS_VARIANTS


## Variante (0..count-1) del suelo de una casilla de arena, nieve u hojarasca.
static func ground_variant(seed_value: int, p: Vector2i, count: int) -> int:
	return hash_cell(seed_value + 211, p.x, p.y) % count


static func tree_variant(seed_value: int, p: Vector2i) -> int:
	return hash_cell(seed_value + 101, p.x, p.y) % TREE_VARIANTS


## Clave de catálogo del árbol de una casilla según su bioma (`meadow` es la pradera).
static func tree_art_key(seed_value: int, p: Vector2i, biome: String = "meadow") -> String:
	var v: int = tree_variant(seed_value, p)
	if biome == "meadow":
		return "resource/tree_%d" % v
	return "resource/tree_%s_%d" % [biome, v]


## Clave de catálogo del sprite de un recurso (`wood` usa una de las variantes de árbol de su bioma).
static func resource_art_key(resource_type: String, seed_value: int, p: Vector2i, biome: String = "meadow",
		kind: String = "") -> String:
	if ["ruins", "iron_vein", "cache"].has(kind):
		return "resource/" + kind
	match resource_type:
		"wood":
			return tree_art_key(seed_value, p, biome)
		"food":
			return "resource/berry_bush"
		"gold":
			return "resource/gold_mine"
		_:
			return "resource/stone_mine"


## Nombre de la clase de recurso en `data/visual_states.json` (árbol o genérico).
static func resource_stage_kind(resource_type: String) -> String:
	return "tree" if resource_type == "wood" else "default"


## Máscara de orilla de una casilla de agua: bit activo por cada vecino lógico que es tierra.
## Los vecinos fuera del mapa cuentan como agua (sin orilla en el borde). Con `explored` (índice `y * ancho + x`,
## 1 = explorada) solo cuentan los vecinos explorados: lo que el jugador no ha visto no se dibuja ni se insinúa.
static func shore_mask(map: GameMap, p: Vector2i, explored: PackedByteArray = PackedByteArray()) -> int:
	var mask: int = 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	for i in dirs.size():
		var q: Vector2i = p + dirs[i]
		if map.in_bounds(q) and map.get_terrain(q) != GameMap.TERRAIN_WATER \
				and (explored.is_empty() or explored[q.y * map.width + q.x] == 1):
			mask |= 1 << i
	return mask
