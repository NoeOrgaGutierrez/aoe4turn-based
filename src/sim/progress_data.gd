class_name ProgressData
extends RefCounted
## Validación de edades, mejoras, civilizaciones y de lo que las usa en `units.json`/`buildings.json` (`epocas.md`).

const EFFECT_TYPES: Array[String] = ["gather_mult", "carry_add", "stat_mult", "stat_add", "cost_mult", "train_mult",
	"build_hp_mult", "population_add", "age_time_mult", "vision_add", "production_slot", "charge",
	"hunt_bounty", "trade_route", "relocate", "dynasty_choice", "hunt_levels",
	"queue_haste", "double_production", "farm_ring", "works_as", "alarm", "relics", "viziers"]
const STATS: Array[String] = ["hp", "attack", "armor", "move", "range"]


static func validate(d: GameData) -> Array[String]:
	var errs: Array[String] = []
	_validate_ages(d, errs)
	_validate_units(d, errs)
	_validate_buildings(d, errs)
	_validate_techs(d, errs)
	_validate_civs(d, errs)
	_validate_rares(d, errs)
	_validate_monuments(d, errs)
	_validate_own_kinds(d, errs)
	_validate_ai(d, errs)
	return errs


const AI_INT_KEYS: Array[String] = ["age2_turn", "age3_turn", "age4_turn", "age5_turn", "age6_turn", "max_age",
	"villager_per_age", "monument_builders", "max_techs", "siege_queue", "factory_queue", "airfield_queue"]


## Plan de la IA por edades (`data/ai.json`): turnos, reparto, composición, mejoras y edificios extra.
static func _validate_ai(d: GameData, errs: Array[String]) -> void:
	var ai: Dictionary = d.ai
	for k in AI_INT_KEYS:
		if not ai.has(k) or not _is_int(ai[k]) or int(ai[k]) < 0:
			errs.append("ai.json: '%s' debe ser un entero >= 0" % k)
	var diffs: Dictionary = ai.get("difficulties", {})
	for lv in diffs:
		for k in diffs[lv]:
			if k in AI_INT_KEYS and not _is_int(diffs[lv][k]):
				errs.append("ai.json: difficulties.%s.%s debe ser un entero" % [lv, k])
	var by_age: Variant = ai.get("share_by_age", {})
	if not by_age is Dictionary:
		errs.append("ai.json: share_by_age debe ser un diccionario")
	else:
		for a in by_age:
			if not String(a).is_valid_int() or int(String(a)) < 2 or int(String(a)) > d.age_count():
				errs.append("ai.json: share_by_age.%s no es una edad" % a)
				continue
			for t in GameData.RESOURCE_TYPES:
				if not by_age[a] is Dictionary or not (by_age[a] as Dictionary).has(t) or not _is_int(by_age[a][t]):
					errs.append("ai.json: share_by_age.%s.%s falta o no es entero" % [a, t])
	_validate_ai_weights(d, ai.get("unit_weights", {}), "unit_weights", errs)
	var w_age: Variant = ai.get("unit_weights_by_age", {})
	if not w_age is Dictionary:
		errs.append("ai.json: unit_weights_by_age debe ser un diccionario")
	else:
		for a in w_age:
			if not String(a).is_valid_int() or int(String(a)) < 1 or int(String(a)) > d.age_count():
				errs.append("ai.json: unit_weights_by_age.%s no es una edad" % a)
			else:
				_validate_ai_weights(d, w_age[a], "unit_weights_by_age.%s" % a, errs)
	for id in ai.get("tech_priority", []):
		if not d.has_tech(String(id)):
			errs.append("ai.json: tech_priority.%s no es una mejora" % id)
	var extra: Variant = ai.get("extra_buildings", {})
	if not extra is Dictionary:
		errs.append("ai.json: extra_buildings debe ser un diccionario")
	else:
		for kind in extra:
			if not d.buildings.has(String(kind)) or not d.is_buildable(String(kind)):
				errs.append("ai.json: extra_buildings.%s no es un edificio construible" % kind)
				continue
			for k in ["after_pop", "max", "toward"]:
				if not extra[kind] is Dictionary or not _is_int(extra[kind].get(k)):
					errs.append("ai.json: extra_buildings.%s.%s debe ser un entero" % [kind, k])


static func _validate_ai_weights(d: GameData, w: Variant, where: String, errs: Array[String]) -> void:
	if not w is Dictionary:
		errs.append("ai.json: %s debe ser un diccionario" % where)
		return
	for kind in w:
		if not d.units.has(String(kind)) or not d.is_military(String(kind)):
			errs.append("ai.json: %s.%s no es una unidad militar" % [where, kind])
		elif not _is_int(w[kind]) or int(w[kind]) < 0:
			errs.append("ai.json: %s.%s debe ser un entero >= 0" % [where, kind])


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
		if not _is_int(a.get("effort", 0)) or int(a.get("effort", 0)) <= 0:
			errs.append("ages.json: la edad %d necesita effort > 0" % i)
		for e in a.get("effects", []):
			_validate_effect(d, "ages.json: edad %d" % i, e, errs)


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


## Unidades y edificios propios de una civilización y sus ingresos por turno (`CivIncome`).
static func _validate_own_kinds(d: GameData, errs: Array[String]) -> void:
	var rules: Dictionary = {"tax": ["radius", "gold", "max"], "tree_income": ["radius", "per_trees", "max"],
		"extract": ["radius", "amount"], "charge": ["value", "min_steps"], "splash": ["radius", "value"], "aura": ["radius"], "pair": ["radius"],
		"gather_aura": ["radius", "value"], "heal": ["radius", "hp"], "supply": ["radius"], "school": ["every"]}
	for table: Dictionary in [d.units, d.buildings]:
		for kind in table:
			var entry: Dictionary = table[kind]
			if entry.has("civ") and not d.civ_ids().has(String(entry["civ"])):
				errs.append("%s.civ no es una civilización" % kind)
			if entry.has("not_for") and (not d.buildings.has(kind) or not entry["not_for"] is Array \
					or entry["not_for"].any(func(c: Variant) -> bool: return not d.civ_ids().has(str(c)))):
				errs.append("%s.not_for debe ser una lista de civilizaciones de un edificio" % kind)
			if entry.has("max_owned") and (not _is_int(entry["max_owned"]) or int(entry["max_owned"]) <= 0):
				errs.append("%s.max_owned debe ser un entero > 0" % kind)
			for rule in rules:
				if not entry.has(rule):
					continue
				for key in rules[rule]:
					var ok: bool = entry[rule] is Dictionary and _is_num(entry[rule].get(key)) and float(entry[rule][key]) > 0.0
					if not ok or (key != "value" and not _is_int(entry[rule][key])):
						errs.append("%s.%s.%s debe ser un %s > 0" % [kind, rule, key, "número" if key == "value" else "entero"])
			if entry.has("replaces") and (not d.units.has(String(entry["replaces"])) or not entry.has("civ")):
				errs.append("%s.replaces debe ser una unidad común y %s tener civ" % [kind, kind])
			if entry.has("alongside") and (not d.units.has(String(entry["alongside"])) or not entry.has("civ")):
				errs.append("%s.alongside debe ser una unidad común y %s tener civ" % [kind, kind])
			if entry.has("deflect") and (not _is_num(entry["deflect"]) or float(entry["deflect"]) <= 0.0 or float(entry["deflect"]) >= 1.0):
				errs.append("%s.deflect debe ser un número entre 0 y 1" % kind)
			if entry.has("shots") and (not _is_int(entry["shots"]) or int(entry["shots"]) < 2):
				errs.append("%s.shots debe ser un entero >= 2" % kind)
			if entry.has("extract") and not GameData.RESOURCE_TYPES.has(String(entry["extract"].get("type", ""))):
				errs.append("%s.extract.type no es un recurso" % kind)


static func _validate_effect(d: GameData, where: String, e: Variant, errs: Array[String], depth: int = 0) -> void:
	if not e is Dictionary:
		errs.append("%s: un efecto debe ser un objeto" % where)
		return
	var type: String = String(e.get("type", ""))
	if not EFFECT_TYPES.has(type):
		errs.append("%s: tipo de efecto desconocido '%s'" % [where, type])
		return
	if not _is_num(e.get("value")) and not type in ["farm_ring", "works_as"]:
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
	match type:
		"vision_add":
			if not _unit_target_exists(d, String(e.get("target", ""))):
				errs.append("%s: vision_add.target debe ser una unidad o clase conocida" % where)
			if not _is_int(e.get("value")) or int(e["value"]) < 0:
				errs.append("%s: vision_add.value debe ser un entero >= 0" % where)
		"production_slot":
			var target: String = String(e.get("target", ""))
			if not d.buildings.has(target) or d.queue_capacity(target) <= 0:
				errs.append("%s: production_slot.target debe ser un edificio con cola" % where)
			if not _is_int(e.get("value")) or int(e["value"]) <= 0:
				errs.append("%s: production_slot.value debe ser un entero > 0" % where)
			if not _is_int(e.get("from_age", 1)) or int(e.get("from_age", 1)) < 1 \
					or int(e.get("from_age", 1)) > d.age_count():
				errs.append("%s: production_slot.from_age debe ser una edad válida" % where)
		"charge":
			if not _unit_target_exists(d, String(e.get("target", ""))):
				errs.append("%s: charge.target debe ser una unidad o clase conocida" % where)
			if not _is_num(e.get("value")) or float(e["value"]) < 1.0:
				errs.append("%s: charge.value debe ser un multiplicador >= 1" % where)
			if not _is_int(e.get("min_steps")) or int(e.get("min_steps", 0)) <= 0:
				errs.append("%s: charge.min_steps debe ser un entero > 0" % where)
		"hunt_bounty":
			if not d.fauna_data.get("animals", {}).has(String(e.get("target", ""))):
				errs.append("%s: hunt_bounty.target debe ser una especie de fauna" % where)
			if not _is_int(e.get("value")) or int(e["value"]) <= 0:
				errs.append("%s: hunt_bounty.value debe ser un entero > 0" % where)
		"trade_route":
			if String(e.get("target", "")) != "all":
				errs.append("%s: trade_route.target debe ser 'all'" % where)
			for key in ["min_distance", "max_villagers"]:
				if not _is_int(e.get(key)) or int(e.get(key, 0)) <= 0:
					errs.append("%s: trade_route.%s debe ser un entero > 0" % [where, key])
			if not _is_int(e.get("value")) or int(e["value"]) <= 0:
				errs.append("%s: trade_route.value debe ser un entero > 0" % where)
		"relocate":
			var target: String = String(e.get("target", ""))
			if target != "all" and not d.is_buildable(target):
				errs.append("%s: relocate.target debe ser construible o all" % where)
			if not _is_num(e.get("value")) or float(e["value"]) <= 0.0 or float(e["value"]) > 1.0:
				errs.append("%s: relocate.value debe estar entre 0 y 1" % where)
			if not _is_int(e.get("turns")) or int(e.get("turns", 0)) <= 0:
				errs.append("%s: relocate.turns debe ser un entero > 0" % where)
		"farm_ring":
			var by_age: Variant = e.get("value")
			if not d.buildings.has(String(e.get("target", ""))) or not _is_int(e.get("radius")) or int(e["radius"]) <= 0:
				errs.append("%s: farm_ring necesita un edificio y un radius > 0" % where)
			if not by_age is Array or by_age.size() != d.age_count() \
					or by_age.any(func(v: Variant) -> bool: return not _is_num(v) or float(v) <= 0.0):
				errs.append("%s: farm_ring.value necesita un número > 0 por edad" % where)
		"works_as":
			if not d.buildings.has(String(e.get("target", ""))) or not d.buildings.has(str(e.get("value", ""))):
				errs.append("%s: works_as necesita dos edificios" % where)
			if typeof(e.get("note", "")) != TYPE_STRING:
				errs.append("%s: works_as.note debe ser un texto" % where)
		"relics":
			if not d.is_defensive(String(e.get("target", ""))):
				errs.append("%s: relics.target debe ser un edificio que dispare" % where)
			for key in ["value", "gold"]:
				if not _is_int(e.get(key)) or int(e[key]) < 0:
					errs.append("%s: relics.%s debe ser un entero >= 0" % [where, key])
		"viziers":
			var options: Variant = e.get("choices")
			if not e.get("thresholds") is Array or not options is Array or not _ascending(e["thresholds"]) \
					or options.size() < e["thresholds"].size():
				errs.append("%s: viziers necesita thresholds crecientes y al menos tantas choices" % where)
			else:
				for option in options:
					if String(option.get("id", "")) == "" or String(option.get("name", "")) == "" or not option.get("effects") is Array:
						errs.append("%s: cada visir necesita id, name y effects" % where)
						continue
					for nested in option["effects"]:
						_validate_effect(d, "%s: %s" % [where, option["id"]], nested, errs, depth + 1)
		"alarm":
			if not _is_int(e.get("value")) or int(e["value"]) <= 0 or not _is_int(e.get("radius")) or int(e["radius"]) <= 0:
				errs.append("%s: alarm necesita value y radius enteros > 0" % where)
			if not e.get("buildings") is Array or e["buildings"].any(func(k: Variant) -> bool: return not d.buildings.has(str(k))):
				errs.append("%s: alarm.buildings debe ser una lista de edificios" % where)
		"hunt_levels":
			var thresholds: Variant = e.get("thresholds")
			if not GameData.RESOURCE_TYPES.has(String(e.get("target", ""))) or float(e.get("value", 0)) <= 0.0:
				errs.append("%s: hunt_levels necesita un recurso y un value > 0" % where)
			if not thresholds is Array or thresholds.is_empty() or not _ascending(thresholds):
				errs.append("%s: hunt_levels.thresholds debe ser una lista creciente de enteros > 0" % where)
		"queue_haste":
			var every: Variant = e.get("every")
			var kind: String = String(e.get("target", ""))
			if not d.buildings.has(kind) or d.queue_capacity(kind) <= 0:
				errs.append("%s: queue_haste.target debe ser un edificio con cola" % where)
			if not every is Array or every.size() != d.age_count() \
					or every.any(func(v: Variant) -> bool: return not _is_int(v) or int(v) < 2):
				errs.append("%s: queue_haste.every necesita un entero >= 2 por edad" % where)
		"double_production":
			if not d.is_buildable(String(e.get("target", ""))):
				errs.append("%s: double_production.target debe ser construible" % where)
			if not _is_int(e.get("value")) or int(e["value"]) <= 0:
				errs.append("%s: double_production.value (piedra) debe ser un entero > 0" % where)
		"dynasty_choice":
			var choices: Variant = e.get("choices")
			if depth > 0 or not choices is Array:
				errs.append("%s: dynasty_choice necesita una lista de opciones" % where)
			else:
				var choice_ids: Dictionary = {}
				for age in range(2, d.age_count() + 1):
					if choices.filter(func(c: Variant) -> bool: return c is Dictionary and int(c.get("age", 0)) == age).size() != 2:
						errs.append("%s: dynasty_choice necesita dos opciones en la edad %d" % [where, age])
				for choice in choices:
					if not choice is Dictionary or String(choice.get("id", "")) == "" \
							or choice_ids.has(String(choice.get("id", ""))):
						errs.append("%s: dynasty_choice contiene un id vacío o repetido" % where)
						continue
					var choice_id: String = String(choice["id"])
					choice_ids[choice_id] = true
					if String(choice.get("name", "")) == "" or String(choice.get("description", "")) == "":
						errs.append("%s: dynasty_choice.%s necesita name y description" % [where, choice_id])
					var nested: Variant = choice.get("effects")
					if not nested is Array or nested.is_empty():
						errs.append("%s: dynasty_choice.%s necesita efectos" % [where, choice_id])
						continue
					for nested_effect in nested:
						_validate_effect(d, "%s: dynasty_choice.%s" % [where, choice_id], nested_effect, errs, depth + 1)


static func _ascending(values: Array) -> bool:
	var last: int = 0
	for v in values:
		if not _is_int(v) or int(v) <= last:
			return false
		last = int(v)
	return true


static func _unit_target_exists(d: GameData, target: String) -> bool:
	if target in ["all", "land"]:
		return true
	if d.units.has(target):
		return true
	for kind in d.units:
		if d.unit_class(String(kind)) == target:
			return true
	return false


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
		elif int(d.buildings[String(t["building"])].get("queue_capacity", 0)) <= 0:
			errs.append("%s: el edificio %s necesita queue_capacity > 0 para investigarla" % [w, t["building"]])
		if not _is_int(t.get("age", 1)) or int(t.get("age", 1)) < 1 or int(t.get("age", 1)) > n:
			errs.append("%s.age debe ser un entero entre 1 y %d" % [w, n])
		_validate_cost("techs.json", String(id), t.get("cost"), errs)
		if not _is_int(t.get("turns", 0)) or int(t.get("turns", 0)) <= 0:
			errs.append("%s.turns debe ser un entero > 0" % w)
		if t.has("requires") and not d.techs_data.has(String(t["requires"])):
			errs.append("%s.requires no es una mejora" % w)
		var effects: Variant = t.get("effects")
		if t.has("unit"):
			var step: String = String(t["unit"])
			if not d.units.has(step) or not d.units.keys().any(func(k: String) -> bool: return d.replaced_by(k) == step):
				errs.append("%s.unit debe ser una unidad que releve a otra (`replaced_by`)" % w)
			elif int(t.get("age", 1)) != d.kind_age(step):
				errs.append("%s.age debe ser la edad de %s" % [w, step])
		elif not effects is Array or effects.is_empty():
			errs.append("%s necesita al menos un efecto" % w)
		else:
			for e in effects:
				_validate_effect(d, w, e, errs)


## Recursos raros: cada uno, con su texto, lo que da cada turno y sus efectos (puede no tener).
static func _validate_rares(d: GameData, errs: Array[String]) -> void:
	for kind in Rares.kinds(d):
		var w: String = "buildings.json: %s.rare" % kind
		var rare: Dictionary = d.buildings[kind]["rare"]
		if String(rare.get("text", "")) == "" or not rare.get("effects") is Array:
			errs.append("%s necesita text y effects" % w)
			continue
		for type in rare.get("income", {}):
			if not GameData.RESOURCE_TYPES.has(String(type)) or not _is_int(rare["income"][type]) or int(rare["income"][type]) <= 0:
				errs.append("%s.income.%s debe ser un recurso con un entero > 0" % [w, type])
		for e in rare["effects"]:
			_validate_effect(d, w, e, errs)


static func _validate_civs(d: GameData, errs: Array[String]) -> void:
	if d.civ_ids().is_empty():
		errs.append("civilizations.json: no hay ninguna civilización")
	if not d.civ_ids().has(d.default_player_civ()):
		errs.append("civilizations.json: default_player no es una civilización")
	for id in d.civs_data:
		if id == "default_player":
			continue
		var c: Dictionary = d.civs_data[id]
		if c.has("alias"):
			if bool(c.get("selectable", true)):
				errs.append("civilizations.json: %s con alias no puede ser seleccionable" % id)
			if not d.civ_ids().has(String(c["alias"])):
				errs.append("civilizations.json: %s.alias debe apuntar a una civilización seleccionable" % id)
			continue
		if not bool(c.get("selectable", true)):
			continue
		if String(c.get("name", "")) == "":
			errs.append("civilizations.json: %s necesita name" % id)
		var cultures: Variant = c.get("cultures", [])
		if not cultures is Array or cultures.size() != d.age_count():
			errs.append("civilizations.json: %s necesita una cultura por cada edad" % id)
		else:
			for culture in cultures:
				if typeof(culture) != TYPE_STRING or String(culture).strip_edges() == "":
					errs.append("civilizations.json: %s tiene una cultura vacía o inválida" % id)
		for e in c.get("effects", []):
			_validate_effect(d, "civilizations.json: %s" % id, e, errs)


## Monumentos: cada civilización elegible tiene uno por edad (desde la 2) con dos ventajas distintas que no repite.
static func _validate_monuments(d: GameData, errs: Array[String]) -> void:
	var advantages: Dictionary = d.monuments_data.get("advantages", {})
	for id in advantages:
		var w: String = "monuments.json: %s" % id
		var a: Dictionary = advantages[id]
		if String(a.get("name", "")) == "" or String(a.get("description", "")) == "":
			errs.append("%s necesita name y description" % w)
		var effects: Variant = a.get("effects")
		if not effects is Array or effects.is_empty():
			errs.append("%s necesita al menos un efecto" % w)
			continue
		for e in effects:
			_validate_effect(d, w, e, errs)
	for civ in d.civ_ids():
		var used: Dictionary = {}
		for age in range(2, d.age_count() + 1):
			var entry: Dictionary = d.monuments_data.get("monuments", {}).get(civ, {}).get(str(age), {})
			var options: Array[String] = d.monument_advantages(civ, age)
			if String(entry.get("name", "")) == "" or options.size() != 2:
				errs.append("monuments.json: %s necesita en la edad %d un monumento con nombre y dos ventajas" % [civ, age])
			for id in options:
				if not advantages.has(id):
					errs.append("monuments.json: %s usa la ventaja desconocida '%s'" % [civ, id])
				elif used.has(id):
					errs.append("monuments.json: %s repite la ventaja '%s'" % [civ, id])
				used[id] = true
