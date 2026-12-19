class_name ProgressData
extends RefCounted
## Validación de edades, mejoras, civilizaciones y de lo que las usa en `units.json`/`buildings.json` (`epocas.md`).

const EFFECT_TYPES: Array[String] = ["gather_mult", "carry_add", "stat_mult", "stat_add", "cost_mult", "train_mult",
	"build_hp_mult", "population_add", "age_time_mult"]
const STATS: Array[String] = ["hp", "attack", "armor", "move", "range"]


static func validate(d: GameData) -> Array[String]:
	var errs: Array[String] = []
	_validate_ages(d, errs)
	_validate_units(d, errs)
	_validate_buildings(d, errs)
	_validate_techs(d, errs)
	_validate_civs(d, errs)
	return errs


static func _is_num(v: Variant) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT]


static func _is_int(v: Variant) -> bool:
	return _is_num(v) and float(v) == float(int(v))


static func _validate_cost(file: String, key: String, cost: Variant, errs: Array[String]) -> void:
	if typeof(cost) != TYPE_DICTIONARY or cost.is_empty():
		errs.append("%s: %s.cost no puede estar vacío" % [file, key])
		return
	for t in cost:
		if not GameData.RESOURCE_TYPES.has(String(t)):
			errs.append("%s: %s.cost.%s no es un recurso conocido" % [file, key, t])
		elif not _is_int(cost[t]) or int(cost[t]) <= 0:
			errs.append("%s: %s.cost.%s debe ser un entero > 0" % [file, key, t])


static func _validate_ages(d: GameData, errs: Array[String]) -> void:
	var ages: Variant = d.ages_data.get("ages")
	if not ages is Dictionary or ages.is_empty():
		errs.append("ages.json: falta 'ages'")
		return
	for i in range(1, ages.size() + 1):
		if not ages.has(str(i)) or not ages[str(i)] is Dictionary:
			errs.append("ages.json: faltan edades consecutivas (falta la %d)" % i)
			return
		var a: Dictionary = ages[str(i)]
		if String(a.get("id", "")) == "" or String(a.get("name", "")) == "":
			errs.append("ages.json: la edad %d necesita id y name" % i)
		if i == 1:
			continue
		_validate_cost("ages.json", str(i), a.get("cost"), errs)
		if not _is_int(a.get("turns", 0)) or int(a.get("turns", 0)) <= 0:
			errs.append("ages.json: la edad %d necesita turns > 0" % i)
		var r: Variant = a.get("requires")
		if not r is Dictionary or not _is_int(r.get("buildings", -1)) or int(r["buildings"]) < 0 \
				or not _is_int(r.get("min_age", -1)) or int(r["min_age"]) < 1 or int(r["min_age"]) >= i:
			errs.append("ages.json: la edad %d necesita requires {buildings, min_age} con min_age < la edad" % i)
		for e in a.get("effects", []):
			_validate_effect("ages.json: edad %d" % i, e, errs)
	for k in d.ages_data.get("exclude_from_requirements", []):
		if typeof(k) != TYPE_STRING:
			errs.append("ages.json: exclude_from_requirements debe ser una lista de textos")


static func _validate_units(d: GameData, errs: Array[String]) -> void:
	var n: int = d.age_count()
	for k in d.units:
		var u: Dictionary = d.units[k]
		if u.has("age") and (not _is_int(u["age"]) or int(u["age"]) < 1 or int(u["age"]) > n):
			errs.append("units.json: %s.age debe ser un entero entre 1 y %d" % [k, n])
		if u.has("replaced_by") and (typeof(u["replaced_by"]) != TYPE_STRING or not d.units.has(String(u["replaced_by"]))):
			errs.append("units.json: %s.replaced_by no es una unidad" % k)
		if u.has("flying") and typeof(u["flying"]) != TYPE_BOOL:
			errs.append("units.json: %s.flying debe ser booleano" % k)
		if u.has("building_bonus") and (not _is_num(u["building_bonus"]) or float(u["building_bonus"]) <= 0.0):
			errs.append("units.json: %s.building_bonus debe ser > 0" % k)
		if u.has("range") and (not _is_int(u["range"]) or int(u["range"]) < 1):
			errs.append("units.json: %s.range debe ser un entero >= 1" % k)
		var bonus: Variant = u.get("bonus", {})
		if not bonus is Dictionary:
			errs.append("units.json: %s.bonus debe ser un objeto clase -> multiplicador" % k)
		else:
			for c in bonus:
				if not _is_num(bonus[c]) or float(bonus[c]) <= 0.0:
					errs.append("units.json: %s.bonus.%s debe ser un número > 0" % [k, c])
		if u.has("cost") and bool(u.get("military", false)):
			_validate_cost("units.json", String(k), u["cost"], errs)
			if not u.has("train_turns") or int(u["train_turns"]) <= 0:
				errs.append("units.json: %s.train_turns debe ser > 0" % k)


static func _validate_buildings(d: GameData, errs: Array[String]) -> void:
	var n: int = d.age_count()
	for k in d.buildings:
		var b: Dictionary = d.buildings[k]
		if b.has("age") and (not _is_int(b["age"]) or int(b["age"]) < 1 or int(b["age"]) > n):
			errs.append("buildings.json: %s.age debe ser un entero entre 1 y %d" % [k, n])
		if b.has("military") and typeof(b["military"]) != TYPE_BOOL:
			errs.append("buildings.json: %s.military debe ser booleano" % k)
		for u in b.get("produces", []):
			var uk: String = String(u)
			if not d.units.has(uk):
				errs.append("buildings.json: %s produce '%s', que no existe en units.json" % [k, uk])
			elif uk != "villager" or k != "town_center":
				if not d.units[uk].has("cost") or not d.units[uk].has("train_turns"):
					errs.append("buildings.json: %s produce '%s', que no tiene coste ni train_turns" % [k, uk])


static func _validate_effect(where: String, e: Variant, errs: Array[String]) -> void:
	if not e is Dictionary:
		errs.append("%s: un efecto debe ser un objeto" % where)
		return
	var type: String = String(e.get("type", ""))
	if not EFFECT_TYPES.has(type):
		errs.append("%s: tipo de efecto desconocido '%s'" % [where, type])
		return
	if not _is_num(e.get("value")):
		errs.append("%s: el efecto %s necesita un 'value' numérico" % [where, type])
	if typeof(e.get("target", "")) != TYPE_STRING:
		errs.append("%s: el efecto %s necesita un 'target' de texto" % [where, type])
	if type == "gather_mult" and String(e.get("target", "all")) != "all" \
			and not GameData.RESOURCE_TYPES.has(String(e.get("target", "all"))):
		errs.append("%s: gather_mult.target debe ser un recurso o 'all'" % where)
	if type in ["stat_mult", "stat_add"] and not STATS.has(String(e.get("stat", ""))):
		errs.append("%s: %s.stat debe ser uno de %s" % [where, type, str(STATS)])
	if e.has("resource") and not GameData.RESOURCE_TYPES.has(String(e["resource"])):
		errs.append("%s: resource '%s' no es un recurso conocido" % [where, str(e["resource"])])
	if type.ends_with("_mult") and float(e.get("value", 1.0)) <= 0.0:
		errs.append("%s: el multiplicador de %s debe ser > 0" % [where, type])


static func _validate_techs(d: GameData, errs: Array[String]) -> void:
	var n: int = d.age_count()
	for id in d.techs_data:
		var t: Variant = d.techs_data[id]
		var w: String = "techs.json: %s" % id
		if not t is Dictionary:
			errs.append("%s debe ser un objeto" % w)
			continue
		if not d.buildings.has(String(t.get("building", ""))):
			errs.append("%s.building no es un edificio" % w)
		if not _is_int(t.get("age", 1)) or int(t.get("age", 1)) < 1 or int(t.get("age", 1)) > n:
			errs.append("%s.age debe ser un entero entre 1 y %d" % [w, n])
		_validate_cost("techs.json", String(id), t.get("cost"), errs)
		if not _is_int(t.get("turns", 0)) or int(t.get("turns", 0)) <= 0:
			errs.append("%s.turns debe ser un entero > 0" % w)
		if t.has("requires") and not d.techs_data.has(String(t["requires"])):
			errs.append("%s.requires no es una mejora" % w)
		var effects: Variant = t.get("effects")
		if not effects is Array or effects.is_empty():
			errs.append("%s necesita al menos un efecto" % w)
		else:
			for e in effects:
				_validate_effect(w, e, errs)


static func _validate_civs(d: GameData, errs: Array[String]) -> void:
	if d.civ_ids().is_empty():
		errs.append("civilizations.json: no hay ninguna civilización")
	if not d.has_civ(d.default_player_civ()):
		errs.append("civilizations.json: default_player no es una civilización")
	for id in d.civ_ids():
		var c: Dictionary = d.civs_data[id]
		if String(c.get("name", "")) == "":
			errs.append("civilizations.json: %s necesita name" % id)
		for e in c.get("effects", []):
			_validate_effect("civilizations.json: %s" % id, e, errs)
