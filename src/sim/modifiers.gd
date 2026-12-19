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
## colocan), `population_add` (por edificio terminado del tipo del target) y `age_time_mult` (turnos de avanzar de edad).
## Un target de unidad es un tipo (`villager`), una clase (`infantry`, `spear`...; solo tropas), `land` (tropas que no
## vuelan) o `all`. Uno de edificio, un tipo, `buildings`, `military_buildings` o `all`.

const NEUTRAL_CIV := ""

var civ: String = ""
var age: int = 1
var tech_count: int = 0
var _data: GameData
var _effects: Dictionary = {}
var _gather_permille: Dictionary = {}


static func build(data: GameData, p_civ: String, p_age: int, techs: Array) -> Modifiers:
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
	for a in range(2, p_age + 1):
		all.append_array(data.age_effects(a))
	for e in all:
		var type: String = String(e.get("type", ""))
		if not m._effects.has(type):
			m._effects[type] = []
		m._effects[type].append(e)
	for t in GameData.RESOURCE_TYPES:
		var mult: float = 1.0
		for e in m._effects.get("gather_mult", []):
			if String(e.get("target", "all")) in [t, "all"]:
				mult *= float(e["value"])
		m._gather_permille[t] = int(round(mult * 1000.0))
	return m


## ¿Este agregado sigue siendo el de estos datos, civilización, edad y nº de mejoras? Si no, hay que reconstruirlo.
func is_for(p_data: GameData, p_civ: String, p_age: int, p_tech_count: int) -> bool:
	return _data == p_data and civ == p_civ and age == p_age and tech_count == p_tech_count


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


## Pone en `u` sus estadísticas finales (base de `data/` + efectos). La vida actual sube o baja lo mismo que la máxima
## (una unidad herida sigue igual de herida). Idempotente: siempre parte de la base.
func apply_to_unit(u: Unit) -> void:
	var d: GameData = _data
	u.move_per_turn = unit_stat(u.kind, "move", d.move_per_turn(u.kind))
	u.carry_capacity = d.carry_capacity(u.kind)
	if u.carry_capacity > 0:
		u.carry_capacity += carry_add(u.kind)
	var new_max: int = unit_stat(u.kind, "hp", d.max_hp(u.kind))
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


## Turnos de avanzar a la edad `to_age` con `age_time_mult`.
func age_turns(to_age: int) -> int:
	var mult: float = 1.0
	for e in _effects.get("age_time_mult", []):
		mult *= float(e["value"])
	return maxi(int(round(float(_data.age_turns(to_age)) * mult)), 1)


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
