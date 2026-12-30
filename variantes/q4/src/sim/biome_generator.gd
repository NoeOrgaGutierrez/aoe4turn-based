class_name BiomeGenerator
extends RefCounted
## Reparto de biomas y terreno del suelo. Determinista por semilla y sin RNG global: todo sale de un hash entero de
## (semilla, casilla), así que no cambia la secuencia aleatoria del resto del generador.
##
## Los biomas siguen el clima (campo `climate` de cada bioma en `biomes.json`): una temperatura que baja hacia una
## esquina (nieve, `cold`) y sube hacia la opuesta (desierto, `hot`), más ruido de baja frecuencia, y una humedad
## (`wet`: bosque) por ruido. Lo demás es pradera (`mild`). Las zonas de inicio quedan siempre en pradera: la
## temperatura y la humedad se multiplican por 0..1 a lo largo de `start_fade` casillas desde su borde. Los parámetros
## (gradiente, ruido, sesgo y umbrales) salen del tipo de mapa (`map_types.json`, `climate`).

const COARSE_WEIGHT: float = 0.65
const FINE_DIVISOR: int = 3
## Variación por casilla del umbral de cada clima: las fronteras entre biomas salen deshilachadas, no rectas.
const EDGE_JITTER: float = 0.05
## Cuánto sube el umbral de humedad (bosque) pegado a las zonas de inicio, que se mantienen en pradera.
const WET_START_PENALTY: float = 0.4
const DEFAULT_CLIMATE: Dictionary = {"gradient": 0.8, "noise": 0.4, "bias": 0.0, "cold": 0.5, "hot": 0.5, "forest": 0.52}


static func fill(map: GameMap, seed_value: int, data: GameData, map_type: String = "") -> void:
	var ids: Array[String] = data.biome_ids()
	var starts: Array[Vector2i] = data.start_positions()
	var radius: int = data.start_radius()
	var margin: int = data.biome_start_margin()
	var fade: float = float(maxi(data.biome_start_fade(), 1))
	var scale: int = data.biome_scale()
	var cfg: Dictionary = DEFAULT_CLIMATE.duplicate()
	cfg.merge(data.map_type(map_type).get("climate", {}), true)
	var by_climate: Dictionary = climate_index(ids, data)
	var mild: int = int(by_climate.get("mild", 0))
	var terrain_ids: Array = []
	for id in ids:
		terrain_ids.append(_terrain_table(id, data))
	var gradient: float = float(cfg["gradient"])
	var noise_amp: float = float(cfg["noise"])
	var bias: float = float(cfg["bias"])
	var cold: float = float(cfg["cold"])
	var hot: float = float(cfg["hot"])
	var wet: float = float(cfg["forest"])
	var wmax: float = float(maxi(map.width - 1, 1))
	var hmax: float = float(maxi(map.height - 1, 1))
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			var d: int = 1000000
			for s in starts:
				d = mini(d, maxi(absi(x - s.x), absi(y - s.y)))
			var factor: float = clampf(float(d - radius - margin) / fade, 0.0, 1.0)
			var k: int = mild
			if factor > 0.0:
				# Temperatura: latitud (NE frío, SO cálido; las dos bases quedan en el eje templado) + ruido lento.
				var lat: float = float(y) / hmax - float(x) / wmax
				var nt: float = COARSE_WEIGHT * _noise(seed_value + 977, p, scale) \
					+ (1.0 - COARSE_WEIGHT) * _noise(seed_value + 1008, p, maxi(scale / FINE_DIVISOR, 2))
				var t: float = (gradient * lat + noise_amp * (2.0 * nt - 1.0) + bias) * factor
				var jitter: float = (_unit(seed_value, x, y, 41) - 0.5) * EDGE_JITTER
				if t < -cold + jitter:
					k = int(by_climate.get("cold", mild))
				elif t > hot + jitter:
					k = int(by_climate.get("hot", mild))
				else:
					var nm: float = COARSE_WEIGHT * _noise(seed_value + 1954, p, maxi(scale * 2 / 3, 2)) \
						+ (1.0 - COARSE_WEIGHT) * _noise(seed_value + 1985, p, maxi(scale / FINE_DIVISOR, 2))
					if nm - (1.0 - factor) * WET_START_PENALTY > wet + jitter:
						k = int(by_climate.get("wet", mild))
			map.set_biome(p, k)
			if GameMap.terrain_walkable(map.get_terrain(p)):
				map.set_terrain(p, _pick_terrain(terrain_ids[k], seed_value, p))


## Índice (en `ids`) del primer bioma de cada clima: {"mild": 0, "cold": 3, ...}.
static func climate_index(ids: Array[String], data: GameData) -> Dictionary:
	var out: Dictionary = {}
	for i in ids.size():
		var c: String = String(data.biome(ids[i]).get("climate", "mild"))
		if not out.has(c):
			out[c] = i
	return out


## Tabla acumulada [(peso acumulado, id de terreno)] de un bioma, con los terrenos en orden estable.
static func _terrain_table(biome_id: String, data: GameData) -> Array:
	var ts: Dictionary = data.biome(biome_id).get("terrains", {})
	var names: Array = ts.keys()
	names.sort()
	var total: float = 0.0
	for n in names:
		total += float(ts[n])
	var rows: Array = []
	var acc: float = 0.0
	for n in names:
		acc += float(ts[n]) / total
		rows.append([acc, data.terrain_id(String(n))])
	return rows


## Terreno de una casilla: mezcla manchas suaves con azar por casilla para que los terrenos de un bioma se vean en
## parches y no casilla a casilla.
static func _pick_terrain(table: Array, seed_value: int, p: Vector2i) -> int:
	if table.size() == 1:
		return int(table[0][1])
	var v: float = 0.65 * _noise(seed_value + 5003, p, 4) + 0.35 * _unit(seed_value, p.x, p.y, 11)
	# El ruido de valores se concentra hacia el centro: se reabre el rango para respetar las proporciones.
	v = clampf((v - 0.25) / 0.5, 0.0, 0.9999)
	for row in table:
		if v < float(row[0]):
			return int(row[1])
	return int(table[table.size() - 1][1])


## Ruido de valores suave 0..1 con celdas de `scale` casillas.
static func _noise(seed_value: int, p: Vector2i, scale: int) -> float:
	var fx: float = float(p.x) / float(scale)
	var fy: float = float(p.y) / float(scale)
	var x0: int = floori(fx)
	var y0: int = floori(fy)
	var tx: float = smoothstep(0.0, 1.0, fx - x0)
	var ty: float = smoothstep(0.0, 1.0, fy - y0)
	var a: float = _unit(seed_value, x0, y0, 1)
	var b: float = _unit(seed_value, x0 + 1, y0, 1)
	var c: float = _unit(seed_value, x0, y0 + 1, 1)
	var d: float = _unit(seed_value, x0 + 1, y0 + 1, 1)
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)


## Hash entero estable de (semilla, x, y, sal) a 0..1. No usa `hash()` de Godot (puede cambiar entre versiones).
static func _unit(seed_value: int, x: int, y: int, salt: int) -> float:
	var h: int = (seed_value * 73856093) ^ (x * 19349663) ^ (y * 83492791) ^ (salt * 2654435761)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xffffff) / float(0x1000000)
