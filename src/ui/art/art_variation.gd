class_name ArtVariation
extends RefCounted
## Variación determinista del arte por casilla (FR-009, SC-003). Presentación pura:
## depende solo de la semilla de la partida y de la casilla, nunca de un RNG global.

## Seis árboles por bioma (#210): `resource/tree_0..5` en la pradera y `resource/tree_<bioma>_0..5` en los demás.
const TREE_VARIANTS := 6

## Columna de la hoja de recurso para cada etapa (`VisualState.resource_stage`).
const STAGE_FRAME := {"full": 0, "half": 1, "low": 2, "depleted": 3, "stump": 3}

## Hash entero estable (no usa `hash()` de Godot, que puede cambiar entre versiones).
static func hash_cell(seed_value: int, x: int, y: int) -> int:
	var h: int = (seed_value * 73856093) ^ (x * 19349663) ^ (y * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return h & 0x7fffffff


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
	if ["ruins", "iron_vein", "cache", "deer", "mammoth"].has(kind):
		return "resource/" + kind
	match resource_type:
		"mountain":
			return "resource/mountain_peak"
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
