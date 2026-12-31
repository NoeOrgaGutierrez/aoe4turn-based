class_name MapTypes
extends RefCounted
## Tipos de mapa, tamaños y fauna (`data/map_types.json`, `data/fauna.json`): validación y reparto de zonas de inicio.

## Tamaño de referencia de los recuentos por mapa de `map_types.json` (casillas²).
const REF_AREA: float = 72.0 * 72.0
const MIN_SIZE: int = 40
const MAX_SIZE: int = 160
const CLIMATES: Array[String] = ["mild", "wet", "hot", "cold"]


## Zonas de inicio de un mapa cuadrado de `size` casillas: espejo exacto (giro de 180°) una de otra.
## `base_radius` es el radio de `game_config.json`; en mapas pequeños se reduce para que quepan las dos zonas.
static func layout(size: int, base_radius: int) -> Dictionary:
	var radius: int = mini(base_radius, maxi(8, int(size * 0.2)))
	var start: int = radius + 1
	return {"start_radius": radius, "start_positions": [[start, start], [size - 1 - start, size - 1 - start]]}


## Lado del mapa para `count` jugadores a partir del elegido para dos: crece para que todos tengan sitio.
static func size_for(size: int, count: int, scale: Dictionary) -> int:
	return mini(roundi(float(size) * float(scale.get(str(count), 1.0))), MAX_SIZE)


## Zonas de inicio de tres o más jugadores: repartidas en círculo, a la misma distancia del centro y de sus vecinos. Con
## 4 y 8 el círculo se gira para que ninguna caiga en la diagonal por la que van el río y la cordillera.
static func ring(size: int, base_radius: int, count: int) -> Dictionary:
	var step: float = TAU / float(count)
	var first: float = -PI * 0.75 + (step * 0.5 if count % 4 == 0 else 0.0)
	var radius: int = mini(base_radius, maxi(8, int(size * 0.2)))
	while radius > 8 and (float(size - 1) * 0.5 - radius - 1.0) * 2.0 * sin(step * 0.5) / sqrt(2.0) < 2.0 * radius + 3.0:
		radius -= 1
	var middle: float = float(size - 1) * 0.5
	var far: float = middle - radius - 1.0
	var out: Array = []
	for i in count:
		var a: float = first + step * i
		out.append([roundi(middle + cos(a) * far), roundi(middle + sin(a) * far)])
	return {"start_radius": radius, "start_positions": out}


## Zonas de inicio al azar: `count` centros en cualquier sitio de un mapa de `size` casillas, sin salirse ni pisarse. `rules` es
## `starts` de `map_types.json`: `radius` de la zona y `min_gap`, la separación mínima (del lado del mapa) con dos jugadores; con
## más se reparte el sitio y, si no caben, se va conformando con menos.
static func scatter(rng: RandomNumberGenerator, size: int, count: int, rules: Dictionary) -> Dictionary:
	var radius: int = mini(int(rules["radius"]), maxi(8, int(size * 0.2)))
	var lo: int = radius + 1
	var hi: int = size - 2 - radius
	var wanted: float = float(size) * float(rules["min_gap"]) * sqrt(2.0 / float(maxi(count, 2)))
	var out: Array[Vector2i] = []
	for attempt in 400:
		var gap: float = wanted * (1.0 - float(attempt) / 400.0)
		out = []
		for i in maxi(count, 2):
			for k in 30:
				var c := Vector2i(rng.randi_range(lo, hi), rng.randi_range(lo, hi))
				if out.all(func(o: Vector2i) -> bool:
						return c.distance_to(o) >= gap and maxi(absi(c.x - o.x), absi(c.y - o.y)) > 2 * radius + 2):
					out.append(c)
					break
			if out.size() <= i:
				break
		if out.size() == maxi(count, 2):
			return {"start_radius": radius, "start_positions": out.map(func(c: Vector2i) -> Array: return [c.x, c.y])}
	return {} # no caben al azar: quien llama se queda con las de `layout` o `ring`


## El mapa concreto que sale de un tipo: los números con holgura (`spread`) se sortean y, en los tipos `mix`, también el clima y
## qué relieve lleva, cogidos de los demás tipos, y si tiene un solo bioma, dos o los que dé el clima (`biome_odds`). Devuelve un tipo completo, sin `mix`.
static func variant(types_data: Dictionary, id: String, rng: RandomNumberGenerator) -> Dictionary:
	var types: Dictionary = types_data.get("types", {})
	var out: Dictionary = (types.get(id, {}) as Dictionary).duplicate(true)
	if out.has("mix"):
		var plain: Array = types.keys().filter(func(k: String) -> bool: return not types[k].has("mix"))
		plain.sort()
		var base: Dictionary = types[plain[rng.randi_range(0, plain.size() - 1)]]
		for k in ["climate", "trees", "fauna"]:
			out[k] = base[k].duplicate(true) if typeof(base[k]) == TYPE_DICTIONARY else base[k]
		for k in ["lakes", "river", "mountains", "oases"]:
			var from: Array = plain.filter(func(t: String) -> bool: return types[t].has(k))
			if not from.is_empty() and rng.randf() < float(out["mix"].get(k, 0.0)):
				out[k] = (types[from[rng.randi_range(0, from.size() - 1)]][k] as Dictionary).duplicate(true)
		out.erase("mix")
		var odds: Dictionary = out.get("biome_odds", {})
		var roll: float = rng.randf()
		var one: float = float(odds.get("one", 0.0))
		if roll < one + float(odds.get("two", 0.0)):
			var left: Array[String] = CLIMATES.duplicate()
			var only: Array[String] = []
			for i in 1 if roll < one else 2:
				only.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
			out["climate"]["only"] = only
	var spread: Dictionary = types_data.get("spread", {})
	var climate: Dictionary = out.get("climate", {})
	climate["angle"] = rng.randf_range(0.0, 360.0)
	climate["patch"] = _roll(rng, spread.get("patch", [1.0, 1.0]))
	climate["bias"] = float(climate.get("bias", 0.0)) + _roll(rng, spread.get("bias", [0.0, 0.0]))
	climate["forest"] = float(climate.get("forest", 0.5)) + _roll(rng, spread.get("forest", [0.0, 0.0]))
	out["climate"] = climate
	out["trees"] = float(out.get("trees", 1.0)) * _roll(rng, spread.get("trees", [1.0, 1.0]))
	return out


static func _roll(rng: RandomNumberGenerator, between: Array) -> float:
	return rng.randf_range(float(between[0]), float(between[1]))


## Recuento pensado para dos jugadores, con `count`.
static func per_players(base: int, count: int) -> int:
	return base if count <= 2 else roundi(float(base) * float(count) * 0.5)


## Recuento de elementos de un mapa de `w`×`h` a partir del de referencia (72×72): al menos 1 si `base` > 0.
static func scaled(base: int, w: int, h: int) -> int:
	if base <= 0:
		return 0
	return maxi(1, roundi(float(base) * float(w * h) / REF_AREA))


## Errores de `map_types.json` y `fauna.json` (vacío = válidos). `biomes` es `biomes.json` y `units` `units.json`.
static func validate(types_data: Dictionary, fauna: Dictionary, biomes: Dictionary, units: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	var types: Dictionary = types_data.get("types", {})
	if types.is_empty():
		errs.append("map_types.json: falta 'types'")
		return errs
	if not types.has(String(types_data.get("default", ""))):
		errs.append("map_types.json: 'default' no es un tipo de mapa")
	var sizes: Variant = types_data.get("sizes")
	if typeof(sizes) != TYPE_ARRAY or sizes.is_empty():
		errs.append("map_types.json: falta 'sizes'")
	else:
		for s in sizes:
			if typeof(s) != TYPE_DICTIONARY or not _num(s.get("size")) or int(s["size"]) < MIN_SIZE or int(s["size"]) > MAX_SIZE \
					or String(s.get("name", "")) == "":
				errs.append("map_types.json: cada tamaño es {id, name, size} con size entre %d y %d" % [MIN_SIZE, MAX_SIZE])
	var animals: Dictionary = fauna.get("animals", {})
	for kind in animals:
		var a: Dictionary = animals[kind]
		if not GameData.RESOURCE_TYPES.has(String(a.get("type", ""))):
			errs.append("fauna.json: %s.type no es un recurso conocido" % kind)
		if not _num(a.get("amount")) or int(a["amount"]) <= 0:
			errs.append("fauna.json: %s.amount debe ser > 0" % kind)
		if not _num(a.get("rate_pct")) or int(a["rate_pct"]) <= 0:
			errs.append("fauna.json: %s.rate_pct debe ser > 0" % kind)
		if not _range_ok(a.get("herd"), 1):
			errs.append("fauna.json: %s.herd debe ser [mín, máx] con mín >= 1" % kind)
		var bs: Variant = a.get("biomes")
		if typeof(bs) != TYPE_ARRAY or bs.is_empty():
			errs.append("fauna.json: %s.biomes no puede estar vacío" % kind)
		else:
			for b in bs:
				if not biomes.get("biomes", {}).has(String(b)):
					errs.append("fauna.json: %s.biomes usa un bioma desconocido (%s)" % [kind, b])
	var herds: Dictionary = fauna.get("herds", {})
	for k in ["start_margin", "near_start_max", "min_herd_distance", "spread"]:
		if not _num(herds.get(k)) or int(herds[k]) < 0:
			errs.append("fauna.json: herds.%s debe ser >= 0" % k)
	var found: Dictionary = {}
	for b in biomes.get("biomes", {}):
		found[String(biomes["biomes"][b].get("climate", "mild"))] = true
	for c in CLIMATES:
		if not found.has(c):
			errs.append("biomes.json: ningún bioma con clima '%s'" % c)
	var st: Dictionary = types_data.get("starts", {})
	if not _num(st.get("radius")) or int(st["radius"]) < 8 or not _num(st.get("min_gap")) or float(st["min_gap"]) < 0.0 or float(st["min_gap"]) > 1.0:
		errs.append("map_types.json: starts necesita radius >= 8 y min_gap entre 0 y 1")
	for k in ["patch", "bias", "forest", "trees"]:
		var r: Variant = types_data.get("spread", {}).get(k)
		if typeof(r) != TYPE_ARRAY or r.size() != 2 or not _num(r[0]) or not _num(r[1]) or float(r[0]) > float(r[1]):
			errs.append("map_types.json: spread.%s debe ser [mín, máx]" % k)
	if not types.has(String(types_data.get("menu_default", ""))):
		errs.append("map_types.json: 'menu_default' no es un tipo de mapa")
	for id in types:
		if types[id].has("mix"):
			if String(types[id].get("name", "")) == "" or String(types[id].get("description", "")) == "":
				errs.append("map_types.json: %s: faltan name y description" % id)
			for k in types[id]["mix"]:
				if not k in ["lakes", "river", "mountains", "oases"] or not _num(types[id]["mix"][k]):
					errs.append("map_types.json: %s.mix.%s debe ser la probabilidad de un relieve" % [id, k])
			var odds: Dictionary = types[id].get("biome_odds", {})
			var sum: float = 0.0
			for k in ["one", "two"]:
				if not _num(odds.get(k, 0.0)) or float(odds.get(k, 0.0)) < 0.0:
					errs.append("map_types.json: %s.biome_odds.%s debe ser una probabilidad" % [id, k])
				else:
					sum += float(odds.get(k, 0.0))
			if sum > 1.0:
				errs.append("map_types.json: %s.biome_odds no puede sumar más de 1" % id)
			continue
		_validate_type(String(id), types[id], animals, errs)
	return errs


static func _validate_type(id: String, t: Dictionary, animals: Dictionary, errs: Array[String]) -> void:
	var p: String = "map_types.json: %s" % id
	if String(t.get("name", "")) == "" or String(t.get("description", "")) == "":
		errs.append("%s: faltan name y description" % p)
	var c: Dictionary = t.get("climate", {})
	for k in ["gradient", "noise", "bias", "cold", "hot", "forest"]:
		if not _num(c.get(k)):
			errs.append("%s.climate.%s debe ser un número" % [p, k])
	if _num(c.get("cold")) and float(c["cold"]) <= 0.0 or _num(c.get("hot")) and float(c["hot"]) <= 0.0:
		errs.append("%s.climate: cold y hot deben ser > 0" % p)
	if not _num(t.get("trees")) or float(t["trees"]) < 0.0:
		errs.append("%s.trees debe ser >= 0" % p)
	var lakes: Dictionary = t.get("lakes", {})
	if not lakes.is_empty():
		if not _count_ok(lakes.get("count"), 0) or not _range_ok(lakes.get("radius"), 1) \
				or not _num(lakes.get("stretch")) or float(lakes["stretch"]) < 1.0 \
				or not _num(lakes.get("ford_chance")) or float(lakes["ford_chance"]) < 0.0 or float(lakes["ford_chance"]) > 1.0:
			errs.append("%s.lakes: count >= 0, radius [mín, máx], stretch >= 1 y ford_chance entre 0 y 1" % p)
	var river: Dictionary = t.get("river", {})
	if not river.is_empty():
		if not _range_ok(river.get("width"), 1) or not _num(river.get("meander")) or float(river["meander"]) < 0.0 \
				or not _count_ok(river.get("fords"), 1) \
				or not _num(river.get("ford_length")) or int(river["ford_length"]) < 1:
			errs.append("%s.river: width [mín, máx], meander >= 0, fords >= 1 y ford_length >= 1" % p)
	var mt: Dictionary = t.get("mountains", {})
	if not mt.is_empty():
		if not _range_ok(mt.get("central_width"), 1) or not _range_ok(mt.get("range_length"), 1) \
				or not _range_ok(mt.get("range_width"), 1) or not _range_ok(mt.get("ore_size"), 1):
			errs.append("%s.mountains: central_width, range_length, range_width y ore_size son [mín, máx]" % p)
		for k in ["central_passes", "ranges"]:
			if not _count_ok(mt.get(k), 0):
				errs.append("%s.mountains.%s debe ser >= 0 o [mín, máx]" % [p, k])
		for k in ["central_meander", "pass_width", "range_passes", "ore_veins"]:
			if not _num(mt.get(k)) or int(mt[k]) < 0:
				errs.append("%s.mountains.%s debe ser >= 0" % [p, k])
		if bool(mt.get("central", false)) and not _count_ok(mt.get("central_passes"), 1):
			errs.append("%s.mountains: la cordillera central necesita al menos 1 paso" % p)
		if int(mt.get("range_passes", 0)) < 1:
			errs.append("%s.mountains: cada cadena necesita al menos 1 paso" % p)
		if not _num(mt.get("ore_gold_chance")) or float(mt["ore_gold_chance"]) < 0.0 or float(mt["ore_gold_chance"]) > 1.0:
			errs.append("%s.mountains.ore_gold_chance debe estar entre 0 y 1" % p)
	var oases: Dictionary = t.get("oases", {})
	if not oases.is_empty():
		if not _count_ok(oases.get("count"), 0) or not _range_ok(oases.get("radius"), 1):
			errs.append("%s.oases: count >= 0 y radius [mín, máx]" % p)
	var f: Dictionary = t.get("fauna", {})
	for k in ["bison", "deer"]:
		if not _num(f.get(k)) or int(f[k]) < 0:
			errs.append("%s.fauna.%s debe ser >= 0" % [p, k])
	for k in f:
		if not animals.has(String(k)):
			errs.append("%s.fauna.%s no es un animal de fauna.json" % [p, k])


static func _num(v: Variant) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT]


## ¿Es un número >= `lo` o un [mín, máx] desde `lo`?
static func _count_ok(v: Variant, lo: int) -> bool:
	return int(v) >= lo if _num(v) else _range_ok(v, lo)


## ¿Es [mín, máx] de números con mín >= `lo` y mín <= máx?
static func _range_ok(v: Variant, lo: int) -> bool:
	return typeof(v) == TYPE_ARRAY and v.size() == 2 and _num(v[0]) and _num(v[1]) and int(v[0]) >= lo and int(v[0]) <= int(v[1])
