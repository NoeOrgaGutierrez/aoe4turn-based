class_name Modifiers
extends RefCounted
## Efectos agregados de un jugador (`epocas.md`): civilización + mejoras investigadas + efectos de las edades
## alcanzadas. Es una función de (civilización, edad, mejoras): se construye al cambiar alguna y `GameState.mods_of`
## la cachea, así que las consultas de cada turno no recorren el estado. Los multiplicadores se apilan multiplicando
## y los sumandos sumando.
##
## Efectos (`type`): `gather_mult` (target = recurso o `all`), `carry_add` (target = unidad), `stat_mult` y
## `stat_add` (target = unidad/clase, `stat` = hp, attack, armor, move o range), `cost_mult` (unidades y edificios;
## `resource` opcional), `train_mult` (turnos de entrenamiento), `build_hp_mult` (vida de los edificios que se
## colocan), `population_add` (por edificio terminado del tipo del target) y `age_time_mult` (esfuerzo del monumento para avanzar de edad).
## Un target de unidad es un tipo (`villager`), una clase (`infantry`, `spear`...; solo tropas), `land` (tropas que no
## vuelan) o `all`. Uno de edificio, un tipo, `buildings`, `military_buildings` o `all`.

const NEUTRAL_CIV := ""

var civ: String = ""
var age: int = 1
var tech_count: int = 0
var choice_count: int = 0
var choice_signature: int = 0
var _data: GameData
var _effects: Dictionary = {}
var _gather_permille: Dictionary = {}


static func build(data: GameData, p_civ: String, p_age: int, techs: Array, choices: Array = []) -> Modifiers:
	var m := Modifiers.new()
	m._data = data
	m.civ = p_civ
	m.age = p_age
	m.tech_count = techs.size()
	var all: Array = []
	if p_civ != "" and data.has_civ(p_civ):
		all.append_array(data.civ_effects(p_civ))
	for t in techs:
		all.append_array(data.tech_effects(String(t)))
	for choice_id in choices:
		all.append_array(data.choice_effects(p_civ, choice_id))
	m.choice_count = choices.size()
	m.choice_signature = JSON.stringify(choices).hash()
	for a in range(2, p_age + 1):
		all.append_array(data.age_effects(a))
	for e in all:
		var type: String = String(e.get("type", ""))
		if not m._effects.has(type):
			m._effects[type] = []
		m._effects[type].append(e)
	for t in GameData.RESOURCE_TYPES:
		var mult: float = data.pace_gather_mult()
		for e in m._effects.get("gather_mult", []):
			if String(e.get("target", "all")) in [t, "all"]:
				mult *= float(e["value"])
		m._gather_permille[t] = int(round(mult * 1000.0))
	return m


## ¿Este agregado sigue siendo el de estos datos, civilización, edad y nº de mejoras? Si no, hay que reconstruirlo.
func is_for(p_data: GameData, p_civ: String, p_age: int, p_tech_count: int, choices: Array = []) -> bool:
	return _data == p_data and civ == p_civ and age == p_age and tech_count == p_tech_count \
			and choice_count == choices.size() and choice_signature == JSON.stringify(choices).hash()


func is_empty() -> bool:
	return _effects.is_empty()


# --- Objetivos ---

func _unit_matches(target: String, kind: String) -> bool:
	if target == "all" or target == kind:
		return true
	if not _data.is_military(kind):
		return false
	if target == "land":
		return not _data.is_flying(kind)
	return _data.unit_class(kind) == target


func _building_matches(target: String, kind: String) -> bool:
	if target == "all" or target == "buildings" or target == kind:
		return true
	return target == "military_buildings" and _data.is_military_building(kind)


# --- Recolección y carga ---

## Multiplicador de recolección del recurso, en milésimas (1000 = sin cambio).
func gather_permille(resource: String) -> int:
	return int(_gather_permille.get(resource, 1000))


func carry_add(kind: String) -> int:
	var n: int = 0
	for e in _effects.get("carry_add", []):
		if _unit_matches(String(e.get("target", "")), kind):
			n += int(e["value"])
	return n


# --- Estadísticas de unidades ---

## Valor final de `stat` (hp, attack, armor, move, range) de una unidad `kind` con valor base `base`:
## `round(base × multiplicadores) + sumandos`; el ataque de quien no ataca sigue en 0 y el resto no baja de 1
## (la armadura, de 0).
func unit_stat(kind: String, stat: String, base: int) -> int:
	var mult: float = 1.0
	var add: int = 0
	for e in _effects.get("stat_mult", []):
		if String(e.get("stat", "")) == stat and _unit_matches(String(e.get("target", "")), kind):
			mult *= float(e["value"])
	for e in _effects.get("stat_add", []):
		if String(e.get("stat", "")) == stat and _unit_matches(String(e.get("target", "")), kind):
			add += int(e["value"])
	var v: int = int(round(float(base) * mult)) + add
	if stat == "attack" and base <= 0:
		return 0
	return maxi(v, 0 if stat in ["armor", "attack"] else 1)


func vision_radius(kind: String, base: int) -> int:
	var bonus: int = 0
	for e in _effects.get("vision_add", []):
		if _unit_matches(String(e.get("target", "")), kind):
			bonus += int(e["value"])
	return maxi(base + bonus, 1)


func charge_multiplier(kind: String, steps: int) -> float:
	var mult: float = 1.0
	for e in _effects.get("charge", []):
		if steps >= int(e.get("min_steps", 1)) and _unit_matches(String(e.get("target", "")), kind):
			mult *= float(e["value"])
	var own: Dictionary = _data.units.get(kind, {}).get("charge", {}) # carga propia de la unidad, además de la civilización
	if not own.is_empty() and steps >= int(own["min_steps"]):
		mult *= float(own["value"])
	return mult


func charged_damage(kind: String, steps: int, base_damage: int, min_damage: int) -> int:
	return maxi(int(floor(float(base_damage) * charge_multiplier(kind, steps))), min_damage)


func hunt_bounty(kind: String) -> int:
	var amount: int = 0
	for e in _effects.get("hunt_bounty", []):
		if String(e.get("target", "")) == kind:
			amount += int(e["value"])
	return amount


func trade_route_rules() -> Dictionary:
	var out: Dictionary = {}
	for e in _effects.get("trade_route", []):
		out["gold_per_villager"] = int(out.get("gold_per_villager", 0)) + int(e["value"])
		out["min_distance"] = maxi(int(out.get("min_distance", 0)), int(e["min_distance"]))
		out["max_villagers"] = maxi(int(out.get("max_villagers", 0)), int(e["max_villagers"]))
	return out


## ¿El efecto `relocate` con `target` sirve para `kind`? "all" son todos menos murallas, puertas y granjas.
func _relocates(target: String, kind: String) -> bool:
	return target == kind or (target == "all" and _data.barrier(kind) == "" and not _data.is_walkable_building(kind))


func relocation_cost_mult(kind: String) -> float:
	var mult: float = 1.0
	for e in _effects.get("relocate", []):
		if _relocates(String(e.get("target", "")), kind):
			mult *= float(e["value"])
	return mult


func relocation_turns(kind: String) -> int:
	var turns: int = 0
	for e in _effects.get("relocate", []):
		if _relocates(String(e.get("target", "")), kind):
			turns = maxi(turns, int(e.get("turns", 1)))
	return turns


## Cada cuántos turnos la cola de `kind` avanza un paso de más con la edad actual (0 = nunca).
func queue_haste_every(kind: String) -> int:
	for e in _effects.get("queue_haste", []):
		if String(e.get("target", "")) == kind:
			return int(e["every"][clampi(age, 1, e["every"].size()) - 1])
	return 0


## Pasos que avanza la cola de `kind` en el turno `turn`.
func queue_steps(kind: String, turn: int) -> int:
	var every: int = queue_haste_every(kind)
	return 2 if every > 0 and turn % every == 0 else 1


## Tipos de edificio cuyo trabajo hace `kind`: el suyo y los que le suma la civilización (`works_as`).
func roles(kind: String) -> Array[String]:
	var out: Array[String] = [kind]
	for e in _effects.get("works_as", []):
		if String(e["target"]) == kind:
			out.append(String(e["value"]))
	return out


## Lo que cuenta la civilización del trabajo de más de `kind` (`works_as.note`), o "".
func roles_note(kind: String) -> String:
	var out: PackedStringArray = []
	for e in _effects.get("works_as", []):
		if String(e["target"]) == kind and e.has("note"):
			out.append(String(e["note"]))
	return " ".join(out)


## ¿Se puede dejar en `kind` el recurso `type`?
func accepts_type(kind: String, type: String) -> bool:
	return roles(kind).any(func(role: String) -> bool: return _data.accepts_type(role, type))


## Reliquias (`relics`): {building, attack, gold} por cada reliquia guardada, o vacío si la civilización no las usa.
func relics() -> Dictionary:
	for e in _effects.get("relics", []):
		return {"building": String(e["target"]), "attack": int(e["value"]), "gold": int(e["gold"])}
	return {}


## Granjas mejores cerca de un edificio (`farm_ring`): {building, radius, value} con el valor de la edad, o vacío.
func farm_ring() -> Dictionary:
	for e in _effects.get("farm_ring", []):
		return {"building": String(e["target"]), "radius": int(e["radius"]),
			"value": float(e["value"][clampi(age, 1, e["value"].size()) - 1])}
	return {}


## Alarma (`alarm`) que vale para la tropa `kind`: {buildings, radius, attack}, o vacío.
func alarm(kind: String) -> Dictionary:
	for e in _effects.get("alarm", []):
		if _unit_matches(String(e["target"]), kind):
			return {"buildings": e["buildings"], "radius": int(e["radius"]), "attack": int(e["value"])}
	return {}


## Edificio que permite la producción doble ("" si la civilización no la tiene) y piedra que cuesta cada vez.
func double_production() -> Dictionary:
	for e in _effects.get("double_production", []):
		return {"building": String(e["target"]), "stone": int(e["value"])}
	return {}


func queue_capacity(kind: String, base: int) -> int:
	var extra: int = 0
	for e in _effects.get("production_slot", []):
		if String(e.get("target", "")) == kind and age >= int(e.get("from_age", 1)):
			extra += int(e["value"])
	return base + extra


## Pone en `u` sus estadísticas finales (base de `data/` + efectos). La vida actual sube o baja lo mismo que la máxima
## (una unidad herida sigue igual de herida). Idempotente: siempre parte de la base.
func apply_to_unit(u: Unit) -> void:
	var d: GameData = _data
	u.move_per_turn = unit_stat(u.kind, "move", d.move_per_turn(u.kind))
	u.vision_bonus = vision_radius(u.kind, d.vision_radius(u.kind)) - d.vision_radius(u.kind)
	u.carry_capacity = d.carry_capacity(u.kind)
	if u.carry_capacity > 0:
		u.carry_capacity = (u.carry_capacity + carry_add(u.kind)) * u.men()
	var new_max: int = unit_stat(u.kind, "hp", d.max_hp(u.kind)) * u.men()
	if new_max != u.max_hp:
		u.hp = clampi(u.hp + (new_max - u.max_hp), 1, new_max) if u.hp > 0 else u.hp
		u.max_hp = new_max
	u.armor = unit_stat(u.kind, "armor", d.armor(u.kind))
	u.attack = unit_stat(u.kind, "attack", d.attack(u.kind))
	var base_range: int = d.attack_range(u.kind)
	u.range_bonus = unit_stat(u.kind, "range", base_range) - base_range


# --- Costes y tiempos ---

## Coste final de una unidad (`building` falso) o de un edificio (`building` verdadero) con los `cost_mult`
## aplicables. Cada recurso se redondea y no baja de 1 si el base era positivo.
func scaled_cost(kind: String, base: Dictionary, building: bool) -> Dictionary:
	var out: Dictionary = {}
	var effects: Array = _effects.get("cost_mult", [])
	for t in base:
		var mult: float = 1.0
		for e in effects:
			var target: String = String(e.get("target", ""))
			var hit: bool = _building_matches(target, kind) if building else _unit_matches(target, kind)
			if hit and String(e.get("resource", String(t))) == String(t):
				mult *= float(e["value"])
		var amount: int = int(base[t])
		out[String(t)] = maxi(int(round(float(amount) * mult)), 1) if amount > 0 else amount
	return out


func unit_cost(kind: String) -> Dictionary:
	return scaled_cost(kind, _data.unit_cost(kind), false)


func building_cost(kind: String) -> Dictionary:
	return scaled_cost(kind, _data.building_cost(kind), true)


## Turnos de entrenar una unidad con `train_mult`.
func train_turns(kind: String) -> int:
	var mult: float = 1.0
	for e in _effects.get("train_mult", []):
		if _unit_matches(String(e.get("target", "")), kind):
			mult *= float(e["value"])
	return maxi(int(round(float(_data.train_turns(kind)) * mult)), 1)


## Esfuerzo (aldeano-turnos) del monumento que da paso a la edad `to_age`, con `age_time_mult`.
func age_effort(to_age: int) -> int:
	var mult: float = 1.0
	for e in _effects.get("age_time_mult", []):
		mult *= float(e["value"])
	return maxi(int(round(float(_data.age_effort(to_age)) * mult)), 1)


# --- Edificios ---

## Vida máxima de un edificio nuevo de `kind` con `base` de vida.
func building_hp(kind: String, base: int) -> int:
	var mult: float = 1.0
	for e in _effects.get("build_hp_mult", []):
		if _building_matches(String(e.get("target", "")), kind):
			mult *= float(e["value"])
	return maxi(int(round(float(base) * mult)), 1)


## Población extra que da cada edificio terminado de `kind`.
func population_add(kind: String) -> int:
	var n: int = 0
	for e in _effects.get("population_add", []):
		if _building_matches(String(e.get("target", "")), kind):
			n += int(e["value"])
	return n
