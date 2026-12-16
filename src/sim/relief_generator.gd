class_name ReliefGenerator
extends RefCounted
## Alturas del mapa (#210, parte 3): 0 llano y 1 colina, unidas por rampas. Determinista por semilla y sin RNG global (hash
## entero de semilla y casilla, como `BiomeGenerator`).
##
## Las colinas salen de un ruido de valores en manchas de `relief.scale` casillas. Las zonas de inicio (con `relief.start_margin`
## casillas de más) son siempre llanas, con un degradado de `relief.start_fade` casillas hacia fuera.
##
## El suelo se define por las **esquinas** de las casillas: una esquina es alta si las 4 casillas que la tocan son de colina. Una
## casilla con sus 4 esquinas altas es colina llana; con alguna alta y no todas, es una rampa cuya máscara (`GameMap.ramp`) son
## sus esquinas altas, y el suelo sube en pendiente hasta ellas. Así el suelo es continuo, sin escalones ni paredes: toda colina
## está rodeada de rampas (rectas por los lados y en esquina por las diagonales) y las colinas sin ninguna casilla llana (de menos de 3×3) desaparecen.


## Casillas que son siempre llanas: la zona de inicio más su margen (`relief.start_margin`).
static func flat_radius(data: GameData) -> int:
	return data.start_radius() + int(data.relief("start_margin"))


static func fill(map: GameMap, seed_value: int, data: GameData) -> void:
	var scale: int = int(data.relief("scale"))
	var hill_t: float = data.relief("hill_threshold")
	var starts: Array[Vector2i] = data.start_positions()
	var flat: int = flat_radius(data)
	var fade: float = maxf(data.relief("start_fade"), 1.0)
	var w: int = map.width
	var hill: PackedByteArray = PackedByteArray()
	hill.resize(w * map.height)
	for y in map.height:
		for x in w:
			var d: int = 1000000
			for s in starts:
				d = mini(d, maxi(absi(x - s.x), absi(y - s.y)))
			var f: float = clampf(float(d - flat) / fade, 0.0, 1.0)
			var p := Vector2i(x, y)
			if f > 0.0 and map.get_terrain(p) != GameMap.TERRAIN_WATER:
				var n1: float = 0.7 * BiomeGenerator._noise(seed_value + 7001, p, scale) \
					+ 0.3 * BiomeGenerator._noise(seed_value + 7002, p, maxi(scale / 3, 2))
				if n1 * f > hill_t:
					hill[y * w + x] = 1
	set_ground(map, hill)


## Eleva las casillas con sus 4 esquinas altas y pone rampa en las que tienen alguna. Una esquina (i, j) es la de arriba a la
## izquierda de la casilla (i, j) y es alta si las 4 casillas que la tocan son de colina (fuera del mapa cuenta como llano).
static func set_ground(map: GameMap, hill: PackedByteArray) -> void:
	var w: int = map.width
	var h: int = map.height
	var high: PackedByteArray = PackedByteArray()
	high.resize((w + 1) * (h + 1))
	for j in h + 1:
		for i in w + 1:
			var all: bool = true
			for q in [Vector2i(i - 1, j - 1), Vector2i(i, j - 1), Vector2i(i - 1, j), Vector2i(i, j)]:
				if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or hill[q.y * w + q.x] == 0:
					all = false
					break
			high[j * (w + 1) + i] = 1 if all else 0
	# Una esquina alta suelta (sin ninguna casilla de colina llana a su alrededor) sería un pico: se baja. Quitar estas no rompe
	# ninguna casilla llana, porque cada una conserva sus 4 esquinas.
	var keep: PackedByteArray = PackedByteArray()
	keep.resize(high.size())
	for y in h:
		for x in w:
			var i: int = y * (w + 1) + x
			if high[i] != 0 and high[i + 1] != 0 and high[i + w + 1] != 0 and high[i + w + 2] != 0:
				keep[i] = 1
				keep[i + 1] = 1
				keep[i + w + 1] = 1
				keep[i + w + 2] = 1
	high = keep
	for y in h:
		for x in w:
			var mask: int = 0
			mask |= GameMap.RAMP_NW if high[y * (w + 1) + x] != 0 else 0
			mask |= GameMap.RAMP_NE if high[y * (w + 1) + x + 1] != 0 else 0
			mask |= GameMap.RAMP_SE if high[(y + 1) * (w + 1) + x + 1] != 0 else 0
			mask |= GameMap.RAMP_SW if high[(y + 1) * (w + 1) + x] != 0 else 0
			var p := Vector2i(x, y)
			if mask == 15:
				map.set_elevation(p, 1)
				map.set_ramp(p, 0)
			else:
				map.set_elevation(p, 0)
				map.set_ramp(p, mask)
