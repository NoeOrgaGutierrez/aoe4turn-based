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
	var den: Dictionary = fauna.get("wolf_den", {})
	if not units.has(String(den.get("unit", ""))):
		errs.append("fauna.json: wolf_den.unit no existe en units.json")
	if not _num(den.get("units")) or int(den["units"]) < 1:
		errs.append("fauna.json: wolf_den.units debe ser >= 1")
	if not _range_ok(den.get("distance"), 1):
		errs.append("fauna.json: wolf_den.distance debe ser [mín, máx] con mín >= 1")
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
	for id in types:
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
		if not _num(lakes.get("count")) or int(lakes["count"]) < 0 or not _range_ok(lakes.get("radius"), 1) \
				or not _num(lakes.get("stretch")) or float(lakes["stretch"]) < 1.0 \
				or not _num(lakes.get("ford_chance")) or float(lakes["ford_chance"]) < 0.0 or float(lakes["ford_chance"]) > 1.0:
			errs.append("%s.lakes: count >= 0, radius [mín, máx], stretch >= 1 y ford_chance entre 0 y 1" % p)
	var river: Dictionary = t.get("river", {})
	if not river.is_empty():
		if not _range_ok(river.get("width"), 1) or not _num(river.get("meander")) or float(river["meander"]) < 0.0 \
				or not _num(river.get("fords")) or int(river["fords"]) < 1 \
				or not _num(river.get("ford_length")) or int(river["ford_length"]) < 1:
			errs.append("%s.river: width [mín, máx], meander >= 0, fords >= 1 y ford_length >= 1" % p)
	var mt: Dictionary = t.get("mountains", {})
	if not mt.is_empty():
		if not _range_ok(mt.get("central_width"), 1) or not _range_ok(mt.get("range_length"), 1) \
				or not _range_ok(mt.get("range_width"), 1) or not _range_ok(mt.get("ore_size"), 1):
			errs.append("%s.mountains: central_width, range_length, range_width y ore_size son [mín, máx]" % p)
		for k in ["central_meander", "central_passes", "pass_width", "ranges", "range_passes", "ore_veins"]:
			if not _num(mt.get(k)) or int(mt[k]) < 0:
				errs.append("%s.mountains.%s debe ser >= 0" % [p, k])
		if bool(mt.get("central", false)) and int(mt.get("central_passes", 0)) < 1:
			errs.append("%s.mountains: la cordillera central necesita al menos 1 paso" % p)
		if int(mt.get("ranges", 0)) > 0 and int(mt.get("range_passes", 0)) < 1:
			errs.append("%s.mountains: cada cadena necesita al menos 1 paso" % p)
		if not _num(mt.get("ore_gold_chance")) or float(mt["ore_gold_chance"]) < 0.0 or float(mt["ore_gold_chance"]) > 1.0:
			errs.append("%s.mountains.ore_gold_chance debe estar entre 0 y 1" % p)
	var oases: Dictionary = t.get("oases", {})
	if not oases.is_empty():
		if not _num(oases.get("count")) or int(oases["count"]) < 0 or not _range_ok(oases.get("radius"), 1):
			errs.append("%s.oases: count >= 0 y radius [mín, máx]" % p)
	var f: Dictionary = t.get("fauna", {})
	for k in ["mammoth", "deer", "wolf_den"]:
		if not _num(f.get(k)) or int(f[k]) < 0:
			errs.append("%s.fauna.%s debe ser >= 0" % [p, k])
	for k in f:
		if k != "wolf_den" and not animals.has(String(k)):
			errs.append("%s.fauna.%s no es un animal de fauna.json" % [p, k])


static func _num(v: Variant) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT]


## ¿Es [mín, máx] de números con mín >= `lo` y mín <= máx?
static func _range_ok(v: Variant, lo: int) -> bool:
	return typeof(v) == TYPE_ARRAY and v.size() == 2 and _num(v[0]) and _num(v[1]) and int(v[0]) >= lo and int(v[0]) <= int(v[1])
