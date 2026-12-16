class_name BiomeGenerator
extends RefCounted
## Reparto de biomas y terreno del suelo (#210, parte 2). Determinista por semilla y sin RNG global: todo sale de un hash
## entero de (semilla, casilla), así que no cambia la secuencia aleatoria del resto del generador.
##
## Cada bioma distinto del de por defecto (pradera) tiene su propio campo de ruido de valores en manchas grandes
## (`biome_scale` casillas); gana el de mayor puntuación (ruido × peso) si supera UMBRAL, y si no, pradera. Alrededor de las
## zonas de inicio la pradera es obligatoria y se desvanece a lo largo de `start_fade` casillas.

## Puntuación mínima para que un bioma distinto de la pradera gane una casilla.
const THRESHOLD: float = 0.54
## Reparto del ruido: manchas grandes + irregularidad de las fronteras.
const COARSE_WEIGHT: float = 0.72
const FINE_DIVISOR: int = 3


static func fill(map: GameMap, seed_value: int, data: GameData) -> void:
	var ids: Array[String] = data.biome_ids()
	var starts: Array[Vector2i] = data.start_positions()
	var radius: int = data.start_radius()
	var margin: int = data.biome_start_margin()
	var fade: float = float(maxi(data.biome_start_fade(), 1))
	var scale: int = data.biome_scale()
	var terrain_ids: Array = []
	for id in ids:
		terrain_ids.append(_terrain_table(id, data))
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			# Pradera obligada junto a las zonas de inicio, con degradado suave hacia fuera: la puntuación de los
			# demás biomas se multiplica por 0..1, así sus manchas crecen poco a poco y no salen motas sueltas.
			var d: int = 1000000
			for s in starts:
				d = mini(d, maxi(absi(x - s.x), absi(y - s.y)))
			var factor: float = clampf(float(d - radius - margin) / fade, 0.0, 1.0)
			var k: int = _biome_at(p, seed_value, ids, data, scale, factor)
			map.set_biome(p, k)
			if map.get_terrain(p) != GameMap.TERRAIN_WATER:
				map.set_terrain(p, _pick_terrain(terrain_ids[k], seed_value, p))


## Índice del bioma "natural" de una casilla, sin tener en cuenta las zonas de inicio.
static func _biome_at(p: Vector2i, seed_value: int, ids: Array[String], data: GameData, scale: int, factor: float) -> int:
	var best: int = 0
	var best_score: float = THRESHOLD
	for i in range(1, ids.size()):
		var w: float = float(data.biome(ids[i]).get("weight", 1.0))
		var n: float = COARSE_WEIGHT * _noise(seed_value + i * 977, p, scale) \
			+ (1.0 - COARSE_WEIGHT) * _noise(seed_value + i * 977 + 31, p, maxi(scale / FINE_DIVISOR, 2))
		var score: float = n * w * factor
		if score > best_score:
			best_score = score
			best = i
	return best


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
