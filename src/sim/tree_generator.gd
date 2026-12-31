class_name TreeGenerator
extends RefCounted
## Árboles sueltos y arboledas por bioma (#210, parte 5). Determinista por semilla y sin RNG global (hash de la
## semilla y la casilla), así no cambia la secuencia aleatoria del resto del generador.
##
## - Arboledas: un ruido en manchas de `trees.grove_scale` casillas; solo dentro de las manchas (>= `grove_threshold`)
##   hay árboles, con probabilidad `tree_density` del bioma / fracción de casillas en mancha (el total ronda la densidad).
## - Bandas de paso: cada `band_spacing` casillas hay una banda de `band_width` casillas, vertical y horizontal, que ondula
##   hasta `band_wobble` casillas, sin árboles (ni bosques extra). Forman una rejilla conectada: siempre quedan pasos.
## - Nunca en las zonas de inicio (radio `start_radius` + 2), ni en la casilla de centro urbano reservada, ni donde ya hay algo.

## Fracción aproximada de casillas con ruido >= 0,5 (el ruido de valores suavizado se concentra al centro).
const GROVE_FRACTION: float = 0.5


## Pone árboles (recursos de madera) en casillas libres. `used`: casillas ocupadas (se actualiza).
## `multiplier`: factor de densidad del tipo de mapa (`map_types.json`, `trees`).
static func fill(s: GameState, data: GameData, used: Dictionary, multiplier: float = 1.0) -> void:
	var starts: Array[Vector2i] = data.start_positions()
	var radius: int = zone_radius(data)
	var ids: Array[String] = data.biome_ids()
	var scale: int = maxi(int(data.tree_param("grove_scale", 9.0)), 2)
	var threshold: float = data.tree_param("grove_threshold", 0.5)
	var amount: int = data.resource_amount("wood")
	var bands: PackedByteArray = band_grid(s.map.width, s.map.height, s.seed, data)
	var densities: Array[float] = []
	for id in ids:
		densities.append(float(data.biome(id).get("tree_density", 0.0)) * multiplier)
	for y in s.map.height:
		for x in s.map.width:
			var p := Vector2i(x, y)
			if used.has(p) or not s.map.is_walkable(p) or not s.map.is_buildable_ground(p) or bands[y * s.map.width + x] == 1:
				continue
			if _near_start(p, starts, radius):
				continue
			var density: float = densities[s.map.get_biome(p)]
			if density <= 0.0:
				continue
			if BiomeGenerator._noise(s.seed + 7001, p, scale) < threshold:
				continue
			if BiomeGenerator._unit(s.seed + 7002, x, y, 3) >= minf(density / GROVE_FRACTION, 1.0):
				continue
			var r := ResourceNode.new()
			r.id = s.new_id()
			r.type = "wood"
			r.pos = p
			r.remaining = amount
			s.resources[r.id] = r
			used[p] = true


## Radio de la zona de inicio libre de árboles y bandas: `start_radius` más 2 casillas de margen.
static func zone_radius(data: GameData) -> int:
	return data.start_radius() + 2


static func _near_start(p: Vector2i, starts: Array[Vector2i], radius: int) -> bool:
	for z in starts:
		if maxi(absi(p.x - z.x), absi(p.y - z.y)) <= radius:
			return true
	return false


## Centro (en casillas) de la banda `k` de un eje, en la posición `along` del otro eje: ondula suavemente.
static func band_center(k: int, along: int, axis_salt: int, seed_value: int, data: GameData) -> int:
	var spacing: int = int(data.tree_param("band_spacing", 32.0))
	var wobble: float = data.tree_param("band_wobble", 4.0)
	var n: float = BiomeGenerator._noise(seed_value + 7100 + axis_salt * 13 + k * 17, Vector2i(along, k * 3), 24)
	return k * spacing + spacing / 2 + roundi((n * 2.0 - 1.0) * wobble)


## Todas las casillas de `in_band` de una vez (1 = banda; `y * ancho + x`): preguntar casilla a casilla era casi todo lo que tardaba el mapa.
static func band_grid(w: int, h: int, seed_value: int, data: GameData) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w * h)
	var spacing: int = int(data.tree_param("band_spacing", 32.0))
	var width: int = int(data.tree_param("band_width", 2.0))
	for axis in 2:
		var across: int = w if axis == 0 else h
		for k in across / spacing + 2:
			for along in (h if axis == 0 else w):
				var c: int = band_center(k, along, axis, seed_value, data)
				for i in range(maxi(c, 0), mini(c + width, across)):
					out[along * w + i if axis == 0 else i * w + along] = 1
	var radius: int = zone_radius(data)
	for z in data.start_positions():
		for y in range(maxi(z.y - radius, 0), mini(z.y + radius, h - 1) + 1):
			for x in range(maxi(z.x - radius, 0), mini(z.x + radius, w - 1) + 1):
				out[y * w + x] = 0
	return out


## ¿La casilla está en una banda de paso libre de árboles?
## Dentro de las zonas de inicio no hay banda: ya son terreno abierto.
static func in_band(p: Vector2i, seed_value: int, data: GameData) -> bool:
	if _near_start(p, data.start_positions(), zone_radius(data)):
		return false
	var spacing: int = int(data.tree_param("band_spacing", 32.0))
	var width: int = int(data.tree_param("band_width", 2.0))
	# Bandas verticales (x casi constante) y horizontales (y casi constante).
	for axis in 2:
		var across: int = p.x if axis == 0 else p.y
		var along: int = p.y if axis == 0 else p.x
		var wob: int = int(ceil(data.tree_param("band_wobble", 4.0)))
		var k0: int = (across - spacing / 2 - wob) / spacing
		for k in range(maxi(k0, 0), k0 + 3):
			var c: int = band_center(k, along, axis, seed_value, data)
			if across >= c and across < c + width:
				return true
	return false
