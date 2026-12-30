class_name GameData
extends RefCounted
## Carga y valida los JSON de data/ (principio IV: contenido basado en datos).

const RESOURCE_TYPES: Array[String] = ["food", "wood", "gold", "stone"]

var units: Dictionary = {}
var resources: Dictionary = {}
var buildings: Dictionary = {}
var config: Dictionary = {}
## Órdenes de la interfaz (`data/orders.json`): nombre, icono y descripción de cada una.
var orders: Dictionary = {}
## Terrenos y biomas (`data/biomes.json`, #210).
var biomes_data: Dictionary = {}
var _terrain_pct: Dictionary = {}
## Jugadores (`data/players.json`, #222): id -> {name, color, start}. `start` es el índice en `start_positions`.
var players_data: Dictionary = {}
## Parámetros de la IA del rival (`data/ai.json`, #222).
var ai: Dictionary = {}
## Edades (`data/ages.json`), mejoras (`data/techs.json`) y civilizaciones (`data/civilizations.json`): ver `epocas.md`.
var ages_data: Dictionary = {}
var techs_data: Dictionary = {}
var _evolutions: Dictionary = {} # paso -> mejora que lleva a él (derivado de `techs_data`)
var civs_data: Dictionary = {}
## Monumentos por civilización y edad y sus ventajas (`data/monuments.json`).
var monuments_data: Dictionary = {}
## Tipos de mapa y tamaños elegibles (`data/map_types.json`).
var map_types_data: Dictionary = {}
## Caza (`data/fauna.json`).
var fauna_data: Dictionary = {}
## Descubrimientos neutrales que aparecen al avanzar de edad (`data/world.json`).
var world_data: Dictionary = {}
## Opciones que se eligen al crear la partida (`data/match_options.json`, `docs/diseño/opciones.md`).
var options_data: Dictionary = {}
## Las de la partida en curso, ya limpias (`use_options`), y lo que cambian.
var start_age: int = 1
var end_age: int = 0 # 0 = la última que haya
var _stocks_pct: int = 100
var _amount_pct: int = 100
var _gather_pct: int = 100
var _work_pct: int = 100
var errors: Array[String] = []
## Tamaño y zonas de inicio de `game_config.json`, para volver a ellos tras `use_map_size`.
var _base_layout: Dictionary = {}
var _size_overridden: bool = false


## Carga todos los archivos de `dir`. Devuelve true si no hubo errores.
func load_all(dir: String = "res://data") -> bool:
	errors.clear()
	units = _read(dir + "/units.json")
	resources = _read(dir + "/resources.json")
	buildings = _read(dir + "/buildings.json")
	config = _read(dir + "/game_config.json")
	orders = _read(dir + "/orders.json")
	biomes_data = _read(dir + "/biomes.json")
	players_data = _read(dir + "/players.json")
	ai = _read(dir + "/ai.json")
	ages_data = _read(dir + "/ages.json")
	techs_data = _read(dir + "/techs.json")
	_evolutions = {}
	civs_data = _read(dir + "/civilizations.json")
	monuments_data = _read(dir + "/monuments.json")
	map_types_data = _read(dir + "/map_types.json")
	fauna_data = _read(dir + "/fauna.json")
	world_data = _read(dir + "/world.json")
	options_data = _read(dir + "/match_options.json")
	_base_layout = {}
	_size_overridden = false
	use_options({})
	_validate()
	if errors.is_empty():
		_base_layout = {"map_width": config["map_width"], "map_height": config["map_height"],
			"start_positions": config.get("start_positions", []).duplicate(true), "start_radius": config.get("start_radius", 14)}
	return errors.is_empty()


func move_per_turn(kind: String) -> int:
	return int(units[kind]["move_per_turn"])


## Nombre para mostrar de una unidad o edificio (de `data/`); si falta, el propio tipo. El de un edificio cambia con la
## edad de su dueño, `age`, según lo que hace entonces (`age_names`); el de un edificio concreto, en `GameState.building_name`.
func display_name(kind: String, age: int = 1) -> String:
	var d: Dictionary = units.get(kind, buildings.get(kind, {}))
	var by_age: Dictionary = d.get("age_names", {})
	for a in range(age, 1, -1):
		if by_age.has(str(a)):
			return String(by_age[str(a)])
	if squad(kind) > 1:
		var plural: String = plural_name(kind)
		return plural.left(1).to_upper() + plural.substr(1)
	return String(d.get("name", kind))


## Nombre en plural de una unidad (para "3 aldeanos").
func plural_name(kind: String) -> String:
	return String(units.get(kind, {}).get("plural", units.get(kind, {}).get("name", kind)))


## Descripción corta de una unidad o edificio ("" si no tiene).
func description(kind: String) -> String:
	var d: Dictionary = units.get(kind, buildings.get(kind, {}))
	return String(d.get("description", ""))


## Tipo cuyo arte usa una unidad (`sprite` en `data/units.json`): una tropa sin dibujo propio todavía usa
## uno provisional de otra. Sin `sprite`, el suyo. Con `civ`, la versión de esa tropa que tiene la civilización.
func sprite_kind(kind: String, civ: String = "") -> String:
	var sprite: String = String(units.get(kind, buildings.get(kind, {})).get("sprite", kind))
	return version_of(sprite, civ) if civ != "" and sprite != kind else sprite


## Clave del catálogo de arte del retrato de una unidad o edificio ("" si no tiene).
func portrait_key(kind: String) -> String:
	var d: Dictionary = units.get(kind, buildings.get(kind, {}))
	return String(d.get("portrait", ""))


func carry_capacity(kind: String) -> int:
	return int(units[kind]["carry_capacity"])


func gather_rate(kind: String, resource_type: String) -> int:
	return int(units[kind]["gather_rate"][resource_type])


## Lo que trae un recurso nuevo, con la abundancia de la partida.
func resource_amount(resource_type: String, kind: String = "") -> int:
	var base: int = 0
	if kind != "" and fauna_data.get("animals", {}).has(kind):
		base = int(fauna_data["animals"][kind]["amount"])
	elif kind != "" and world_data.get("resources", {}).has(kind):
		base = int(world_data["resources"][kind]["amount"])
	else:
		base = int(resources[resource_type]["amount"])
	return base * _amount_pct / 100


## ¿No se acaba nunca? Los árboles y las minas; los hallazgos (`data/world.json`), solo si lo dicen.
func is_endless(resource_type: String, kind: String = "") -> bool:
	if kind != "":
		return bool(world_data.get("resources", {}).get(kind, {}).get("endless", false))
	return bool(resources.get(resource_type, {}).get("endless", false))


## ¿Tiene puestos contados (`WorkPosts`)? Los recursos que no se acaban.
func has_posts(resource_type: String) -> bool:
	return is_endless(resource_type)


## Aldeanos que caben en un depósito que cubre `count` árboles o minas de `resource_type`, con la abundancia de la partida.
func posts_for(resource_type: String, count: int) -> int:
	var rule: Dictionary = resources[resource_type]
	return mini(ceili(count * int(rule["posts_pct"]) * _amount_pct / 10000.0), int(rule["posts_max"]) * _amount_pct / 100)


## Aldeanos que caben en un hallazgo que se agota.
func find_posts() -> int:
	return int(work_split_rules()["per_resource"])


## Casillas que cubre un depósito alrededor (`WorkPosts`).
func gather_reach(kind: String) -> int:
	return int(buildings.get(kind, {}).get("gather_reach", work_split_rules()["around_radius"]))


## Definiciones de recursos neutrales que aparecen al avanzar de edad.
func world_resources() -> Dictionary:
	return world_data.get("resources", {})


## Eventos del mundo en orden de edad e id para no depender del orden interno del diccionario.
func world_events() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in world_data.get("events", []):
		out.append(item.duplicate(true))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["age"]) != int(b["age"]):
			return int(a["age"]) < int(b["age"])
		return String(a["id"]) < String(b["id"]))
	return out


## Ritmo de recolección de una pieza de caza respecto al de las bayas, en % (100 = igual); 100 si no es caza.
func fauna_rate_pct(kind: String) -> int:
	return int(fauna_data.get("animals", {}).get(kind, {}).get("rate_pct", 100))


## Coste (copia) de producir una unidad: el de toda la escuadra.
func unit_cost(kind: String) -> Dictionary:
	var out: Dictionary = {}
	for t in units[kind]["cost"]:
		out[t] = int(units[kind]["cost"][t]) * maxi(squad(kind), 1)
	return out


## Figuras de una escuadra de `kind` (`Squads`); 0 si no es una tropa. En `data/units.json`, la vida, el ataque, el coste y los turnos
## son los de una figura.
func squad(kind: String) -> int:
	return int(units[kind].get("squad", 1)) if is_military(kind) else 0


## Las figuras de una escuadra se entrenan juntas: cada una de más alarga el encargo solo `squad_extra_turns` de lo que tarda una.
func train_turns(kind: String) -> int:
	var extra: float = float(config.get("squad_extra_turns", 1.0)) * (maxi(squad(kind), 1) - 1)
	return paced(roundi(int(units[kind]["train_turns"]) * (1.0 + extra)))


func queue_capacity(building_kind: String) -> int:
	return int(buildings[building_kind].get("queue_capacity", 0))


func can_produce(building_kind: String, unit_kind: String) -> bool:
	return buildings.has(building_kind) and buildings[building_kind].has("produces") \
		and unit_kind in buildings[building_kind]["produces"]


func building_size(kind: String) -> Vector2i:
	var s: Array = buildings[kind]["size"]
	return Vector2i(int(s[0]), int(s[1]))


## Coste (copia) de construir un edificio; vacío si no tiene.
func building_cost(kind: String) -> Dictionary:
	var out: Dictionary = {}
	var c: Dictionary = buildings[kind].get("cost", {})
	for t in c:
		out[String(t)] = int(c[t])
	return out


## Esfuerzo total (aldeano-turnos) para construir el edificio.
func build_effort(kind: String) -> int:
	return paced(int(buildings[kind].get("effort", 0)))


## Población que aporta el edificio cuando está terminado.
func building_population(kind: String) -> int:
	return int(buildings[kind].get("population", 0))


## Máximo de constructores simultáneos: `max_builders` o, si no lo dice, los turnos que cuesta construir (`effort`).
func max_builders(kind: String) -> int:
	return int(buildings[kind].get("max_builders", build_effort(kind)))


func is_buildable(kind: String) -> bool:
	return buildings.has(kind) and bool(buildings[kind].get("buildable", false))


## Recursos que el edificio admite como depósito (vacío = no es depósito).
func accepts(kind: String) -> Array[String]:
	var out: Array[String] = []
	if buildings.has(kind):
		for t in buildings[kind].get("accepts", []):
			out.append(String(t))
	return out


## ¿Pueden ponerse a salvo dentro los aldeanos?
func shelters(kind: String) -> bool:
	return bool(buildings.get(kind, {}).get("shelters", false))


func accepts_type(kind: String, resource_type: String) -> bool:
	return resource_type in accepts(kind)


## Tipos de edificio terminado junto a los que debe colocarse (vacío = sin restricción).
func place_near(kind: String) -> Array[String]:
	var out: Array[String] = []
	if buildings.has(kind):
		for t in buildings[kind].get("place_near", []):
			out.append(String(t))
	return out


## Comida por turno del trabajador (0 si el edificio no es cultivable).
func food_rate(kind: String) -> int:
	return int(buildings.get(kind, {}).get("food_rate", 0))


## Trabajadores simultáneos del edificio cultivable (0 si no lo es).
func workers(kind: String) -> int:
	return int(buildings.get(kind, {}).get("workers", 0))


## Qué hace el constructor al terminar la obra: "farm", "gather" o "" (nada).
func auto_work(kind: String) -> String:
	return String(buildings.get(kind, {}).get("auto_work", ""))


## Alcance máximo (casillas) para elegir recurso al terminar un edificio con auto_work "gather".
func auto_work_range(kind: String) -> int:
	return int(buildings.get(kind, {}).get("auto_work_range", 10))


## true si los aldeanos pueden pisar la huella del edificio (granja).
func is_walkable_building(kind: String) -> bool:
	return bool(buildings.get(kind, {}).get("walkable", false))


## Defensa de un edificio que dispara solo (torre, centro urbano): `{range, attack, bonus}` (`defense` de `data/buildings.json`);
## `{}` si no dispara.
func defense(kind: String) -> Dictionary:
	var d: Variant = buildings.get(kind, {}).get("defense")
	return (d as Dictionary).duplicate(true) if d is Dictionary else {}


func is_defensive(kind: String) -> bool:
	return buildings.get(kind, {}).get("defense") is Dictionary


## true si las murallas vecinas se dibujan unidas a él (la torre; las barreras se unen siempre).
func joins_walls(kind: String) -> bool:
	return bool(buildings.get(kind, {}).get("joins_walls", false))


## Daño de un disparo del edificio `kind` a una unidad de tipo `target_kind` con armadura `armor_value`:
## `max(min_damage, floor(ataque × bonus de clase) − armadura)`, entero y sin azar.
func defense_damage(kind: String, target_kind: String, armor_value: int) -> int:
	var d: Dictionary = buildings.get(kind, {}).get("defense", {})
	var bonus: float = float(d.get("bonus", {}).get(unit_class(target_kind), 1.0))
	return damage(int(floor(float(d.get("attack", 0)) * bonus)), armor_value)


## Puntos de daño de más que recibe quien está rodeado (`Battleground`).
func flank_pct() -> int:
	return int(config.get("flank", {}).get("pct", 0))


## Casillas a las que salta quien está emboscado, y puntos de daño de más del turno en que salta.
func ambush_radius() -> int:
	return int(config.get("ambush", {}).get("radius", 3))


func ambush_pct() -> int:
	return int(config.get("ambush", {}).get("pct", 0))


## Tantos por ciento de vida entre los que se elige cuándo se retira una tropa.
func retreat_steps() -> Array[int]:
	var out: Array[int] = []
	for n in config.get("retreat_steps", []):
		out.append(int(n))
	return out


## Barrera de movimiento del edificio: "wall" (muralla, bloquea a todos), "gate" (puerta, solo pasa su dueño y
## aliados) o "" (no es una barrera).
func barrier(kind: String) -> String:
	return String(buildings.get(kind, {}).get("barrier", ""))


## true si el edificio forma parte de una muralla (muralla o puerta): se une a las vecinas.
func is_barrier(kind: String) -> bool:
	return barrier(kind) != ""


func is_farm(kind: String) -> bool:
	return buildings.has(kind) and buildings[kind].has("food_rate")


## Civilización a la que pertenece una unidad o edificio propio (`civ` en `data/`; "" si es común).
func kind_civ(kind: String) -> String:
	return String(units.get(kind, buildings.get(kind, {})).get("civ", ""))


## true si `civ` puede tener la unidad o el edificio: es suyo, o es común y no tiene una unidad propia que lo
## sustituya (`replaces`) ni está entre las que no lo necesitan (`not_for`).
func available_to(kind: String, civ: String) -> bool:
	if kind_civ(kind) != "":
		return kind_civ(kind) == civ
	if buildings.get(kind, {}).get("not_for", []).has(civ):
		return false
	if civ != "" and units.has(kind):
		for k in units:
			if String(units[k].get("replaces", "")) == kind and kind_civ(k) == civ:
				return false
	return true


## Postura con la que nace una tropa: la agresiva, salvo las que no conviene que persigan solas (el general).
func first_stance(kind: String) -> String:
	return String(units.get(kind, {}).get("stance", Unit.STANCE_AGGRESSIVE))


## Cuántos de este tipo puede tener a la vez un jugador, contando los que están en marcha (0 = sin límite).
func max_owned(kind: String) -> int:
	return int(units.get(kind, buildings.get(kind, {})).get("max_owned", 0))


## Tipos de edificio que puede construir `civ` (sin civilización, solo los comunes), en orden alfabético.
func buildable_kinds(civ: String = "") -> Array[String]:
	var out: Array[String] = []
	for k in buildings:
		if is_buildable(String(k)) and available_to(String(k), civ):
			out.append(String(k))
	out.sort()
	return out


## Edad mínima (1-6) para fabricar una unidad o construir un edificio (`age` en `data/`; 1 si no lo dice).
func kind_age(kind: String) -> int:
	if units.has(kind):
		return int(units[kind].get("age", 1))
	return int(buildings.get(kind, {}).get("age", 1))


## Unidad que sustituye a `kind` cuando se desbloquea (`replaced_by`); "" si no lo sustituye ninguna.
func replaced_by(kind: String) -> String:
	return String(units.get(kind, {}).get("replaced_by", ""))


## true si la unidad vuela: se mueve en línea recta por encima de terreno, edificios y recursos (`flying`).
func is_flying(kind: String) -> bool:
	return bool(units.get(kind, {}).get("flying", false))


## Multiplicador de daño de la unidad contra edificios (`building_bonus`; 1.0 si no tiene). Solo el asedio lo tiene.
func building_bonus(kind: String) -> float:
	return float(units.get(kind, {}).get("building_bonus", 1.0))


## true si el edificio es militar (`military`): lo afecta, p. ej., el bono de coste de una civilización.
func is_military_building(kind: String) -> bool:
	return bool(buildings.get(kind, {}).get("military", false))


## Nombre de la edad (1-6), p. ej. «Edad del Bronce».
func age_name(age: int) -> String:
	return String(ages_data.get("ages", {}).get(str(age), {}).get("name", "Edad %d" % age))


## Identificador de la edad (`stone`, `bronze`...; clave de arte `<clave>_age<N>`).
func age_id(age: int) -> String:
	return String(ages_data.get("ages", {}).get(str(age), {}).get("id", ""))


## Número de edades (6).
func age_count() -> int:
	return ages_data.get("ages", {}).size()


## Última edad a la que se puede llegar en esta partida (la era final elegida).
func last_age() -> int:
	return end_age if end_age > 0 else age_count()


## Coste (copia) de avanzar a la edad `age`; vacío para la 1.
func age_cost(age: int) -> Dictionary:
	var out: Dictionary = {}
	var c: Dictionary = ages_data.get("ages", {}).get(str(age), {}).get("cost", {})
	for t in c:
		out[String(t)] = int(c[t])
	return out


## Esfuerzo base (aldeano-turnos) del monumento que da paso a la edad `age`.
func age_effort(age: int) -> int:
	return paced(int(ages_data.get("ages", {}).get(str(age), {}).get("effort", 0)))


## Efectos que da alcanzar la edad `age` (se suman a los de la civilización y las mejoras).
func age_effects(age: int) -> Array:
	return ages_data.get("ages", {}).get(str(age), {}).get("effects", [])


## Texto de lo que falta para usar algo de la edad `age`: «Requiere Edad del Bronce».
func lock_text(age: int) -> String:
	return "Requiere %s" % age_name(age)


## Unidades que `building_kind` ofrece con la edad `age` y las mejoras `techs`: de cada línea, solo la tropa a la que ha
## llegado el jugador (`step_status`). En el orden de datos.
func producible_kinds(building_kind: String, age: int, civ: String = "", techs: Array = []) -> Array[String]:
	var out: Array[String] = []
	for k in buildings.get(building_kind, {}).get("produces", []):
		var kind: String = String(k)
		if kind_age(kind) <= age and available_to(kind, civ) and step_status(kind, age, techs) == "":
			out.append(kind)
	return out


# --- Evolución de tropas (`docs/diseño/evolucion.md`) ---

## Paso de la línea que ocupa `kind`: la tropa común a la que sustituye (`replaces`) o acompaña (`alongside`), o ella misma.
func step_of(kind: String) -> String:
	var d: Dictionary = units.get(kind, {})
	return String(d.get("replaces", d.get("alongside", kind)))


## Mejora que lleva la línea hasta el paso `step`; "" si se tiene sin investigar nada.
func evolution_to(step: String) -> String:
	if _evolutions.is_empty():
		for id in techs_data:
			if techs_data[id].has("unit"):
				_evolutions[String(techs_data[id]["unit"])] = String(id)
	return String(_evolutions.get(step, ""))


## "" si `kind` es la tropa que toca en su línea, "evolve" si aún falta su mejora o "superseded" si ya se ha pasado de ella.
## Lo que no tiene mejora (el ingeniero que releva al prelado) cambia solo con la edad.
func step_status(kind: String, age: int, techs: Array) -> String:
	var step: String = step_of(kind)
	var own: String = evolution_to(step)
	if own != "" and not techs.has(own):
		return "evolve"
	var next: String = replaced_by(step)
	if next == "":
		return ""
	var tech: String = evolution_to(next)
	return "superseded" if (techs.has(tech) if tech != "" else kind_age(next) <= age) else ""


## ¿Está `kind` en un paso anterior a `step` de su misma línea?
func is_before(kind: String, step: String) -> bool:
	var at: String = replaced_by(step_of(kind))
	var guard: int = 0
	while at != "" and guard < 16:
		if at == step:
			return true
		at = replaced_by(at)
		guard += 1
	return false


## La tropa del paso `step` en la civilización `civ`: la suya si lo sustituye (`replaces`) o la común.
func version_of(step: String, civ: String) -> String:
	for k: String in units:
		if String(units[k].get("replaces", "")) == step and kind_civ(k) == civ:
			return k
	return step


## Tropas de `civ` que comparten el paso `step`: la principal primero y las que la acompañan.
func kinds_at(step: String, civ: String) -> Array[String]:
	var out: Array[String] = [version_of(step, civ)]
	for k: String in units:
		if String(units[k].get("alongside", "")) == step and kind_civ(k) == civ:
			out.append(k)
	return out


## Paso al que lleva la mejora `id` ("" si no es una evolución).
func tech_unit(id: String) -> String:
	return String(techs_data.get(id, {}).get("unit", ""))


## Tipo de la mejora, según lo que hace: "troops" (evoluciona una tropa), "gather" (los aldeanos recogen más), "combat" (ataque,
## armadura, vida...) u "other" (lo demás).
func tech_group(id: String) -> String:
	if tech_unit(id) != "":
		return "troops"
	for e: Dictionary in techs_data.get(id, {}).get("effects", []):
		match String(e.get("type", "")):
			"gather_mult", "carry_add":
				return "gather"
			"stat_add", "stat_mult":
				return "combat"
	return "other"


## Ids de las mejoras, en el orden de `data/techs.json`.
func tech_ids() -> Array[String]:
	var out: Array[String] = []
	for k in techs_data:
		out.append(String(k))
	return out


func has_tech(id: String) -> bool:
	return techs_data.has(id)


## Nombre de la mejora; el de una evolución depende de la tropa de cada civilización.
func tech_name(id: String, civ: String = "") -> String:
	if tech_unit(id) != "":
		return "Evolución a %s" % display_name(version_of(tech_unit(id), civ)).to_lower()
	return String(techs_data.get(id, {}).get("name", id))


## Icono de la mejora, en el catálogo de arte.
func tech_icon(id: String) -> String:
	if tech_unit(id) != "":
		return "ui/" + sprite_kind(tech_unit(id))
	return String(techs_data.get(id, {}).get("icon", ""))


func tech_description(id: String, civ: String = "") -> String:
	var step: String = tech_unit(id)
	if step != "":
		var old: PackedStringArray = []
		for k: String in units:
			if replaced_by(step_of(k)) == step and available_to(k, civ):
				old.append(plural_name(k))
		var now: Array[String] = kinds_at(step, civ)
		var text: String = "Todos tus %s pasan a ser %s, estén donde estén, y ya solo entrenas esa tropa." % [" y ".join(old), plural_name(now[0])]
		for k in now.slice(1):
			text += " También podrás entrenar %s." % plural_name(k)
		return text
	return String(techs_data.get(id, {}).get("description", ""))


## Edificio que investiga la mejora.
func tech_building(id: String) -> String:
	return String(techs_data.get(id, {}).get("building", ""))


func tech_age(id: String) -> int:
	return int(techs_data.get(id, {}).get("age", 1))


func tech_turns(id: String) -> int:
	return paced(int(techs_data.get(id, {}).get("turns", 1)))


## Mejora que hay que tener investigada antes ("" si ninguna).
func tech_requires(id: String) -> String:
	return String(techs_data.get(id, {}).get("requires", ""))


## Coste (copia) de una mejora.
func tech_cost(id: String) -> Dictionary:
	var out: Dictionary = {}
	var c: Dictionary = techs_data.get(id, {}).get("cost", {})
	for t in c:
		out[String(t)] = int(c[t])
	return out


func tech_effects(id: String) -> Array:
	return techs_data.get(id, {}).get("effects", [])


## Mejoras que investiga un edificio de tipo `building_kind`, en el orden de datos.
func techs_of(building_kind: String) -> Array[String]:
	var out: Array[String] = []
	for k in techs_data:
		if String(techs_data[k].get("building", "")) == building_kind:
			out.append(String(k))
	return out


## Ids seleccionables en el orden de `data/civilizations.json`.
func civ_ids() -> Array[String]:
	var out: Array[String] = []
	for k in civs_data:
		if civs_data[k] is Dictionary and bool(civs_data[k].get("selectable", true)) \
				and not civs_data[k].has("alias"):
			out.append(String(k))
	return out


func has_civ(id: String) -> bool:
	return civ_ids().has(id)


func civ_name(id: String) -> String:
	return String(civs_data.get(id, {}).get("name", id))


func civ_description(id: String) -> String:
	return String(civs_data.get(id, {}).get("description", ""))


func civ_effects(id: String) -> Array:
	return civs_data.get(id, {}).get("effects", []) if civs_data.get(id) is Dictionary else []


## Dinastías o gobiernos que `civ_id` puede elegir al llegar a la edad `age` (0 = los de todas las edades).
func dynasty_choice_options(civ_id: String, age: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for effect in civ_effects(civ_id):
		if String(effect.get("type", "")) == "dynasty_choice":
			for choice in effect.get("choices", []):
				if age == 0 or int(choice.get("age", 0)) == age:
					out.append((choice as Dictionary).duplicate(true))
	return out


## Puntos de recompensa de caza que piden los niveles de `civ_id` (vacío si no los tiene).
func hunt_thresholds(civ_id: String) -> Array[int]:
	var out: Array[int] = []
	for effect in civ_effects(civ_id):
		if String(effect.get("type", "")) == "hunt_levels":
			for t in effect.get("thresholds", []):
				out.append(int(t))
	return out


## Nivel de recompensa de caza con `points` puntos (0 = ninguno).
func hunt_level(civ_id: String, points: int) -> int:
	var level: int = 0
	for t in hunt_thresholds(civ_id):
		if points >= t:
			level += 1
	return level


## Efectos del nivel de caza `level`: `value` más de recolección por nivel.
func hunt_level_effects(civ_id: String, level: int) -> Array:
	var out: Array = []
	for effect in civ_effects(civ_id):
		if String(effect.get("type", "")) == "hunt_levels":
			out.append({"type": "gather_mult", "target": effect["target"], "value": 1.0 + float(effect["value"]) * level})
	return out


func dynasty_choice_effects(civ_id: String, choice_id: String) -> Array:
	for choice in dynasty_choice_options(civ_id):
		if String(choice.get("id", "")) == choice_id:
			return choice.get("effects", []).duplicate(true)
	return []


## Efectos de una elección del jugador: la ventaja de un monumento, la dinastía de su civilización o su nivel de caza
## (`hunt_level:<n>`).
func choice_effects(civ_id: String, choice_id: String) -> Array:
	if choice_id.begins_with("hunt_level:"):
		return hunt_level_effects(civ_id, int(choice_id.get_slice(":", 1)))
	if choice_id.begins_with("rare:"):
		return buildings[choice_id.get_slice(":", 1)]["rare"]["effects"]
	var advantages: Dictionary = monuments_data.get("advantages", {})
	if advantages.has(choice_id):
		return advantages[choice_id].get("effects", [])
	for vizier in vizier_options(civ_id):
		if String(vizier["id"]) == choice_id:
			return vizier["effects"]
	return dynasty_choice_effects(civ_id, choice_id)


## Visires que puede nombrar `civ_id` (vacío si no tiene `viziers`).
func vizier_options(civ_id: String) -> Array:
	for effect in civ_effects(civ_id):
		if String(effect.get("type", "")) == "viziers":
			return effect["choices"]
	return []


## Tropas producidas que piden los visires de `civ_id`: el primero, el segundo... (vacío si no los tiene).
func vizier_thresholds(civ_id: String) -> Array:
	for effect in civ_effects(civ_id):
		if String(effect.get("type", "")) == "viziers":
			return effect["thresholds"]
	return []


# --- Monumentos (`data/monuments.json`) ---

## true si el edificio es un monumento: se elige con su ventaja (`monument:<ventaja>`) y al acabarlo se avanza de edad.
func is_monument(kind: String) -> bool:
	return bool(buildings.get(base_kind(kind), {}).get("monument", false))


## Tipo de edificio de un encargo de obra: `monument:<ventaja>` es un `monument`; el resto, él mismo.
static func base_kind(kind: String) -> String:
	return kind.get_slice(":", 0)


## Ventaja elegida en un encargo `monument:<ventaja>` ("" si no lleva).
static func kind_advantage(kind: String) -> String:
	return kind.get_slice(":", 1) if kind.contains(":") else ""


## Nombre del monumento con el que `civ_id` pasa a la edad `age`.
func monument_name(civ_id: String, age: int) -> String:
	return String(monuments_data.get("monuments", {}).get(civ_id, {}).get(str(age), {}).get("name", "Monumento"))


## Ids de las dos ventajas que ofrece el monumento de `civ_id` para la edad `age` (vacío si no tiene).
func monument_advantages(civ_id: String, age: int) -> Array[String]:
	var out: Array[String] = []
	for id in monuments_data.get("monuments", {}).get(civ_id, {}).get(str(age), {}).get("advantages", []):
		out.append(String(id))
	return out


func advantage_name(id: String) -> String:
	return String(monuments_data.get("advantages", {}).get(id, {}).get("name", id))


func advantage_description(id: String) -> String:
	return String(monuments_data.get("advantages", {}).get(id, {}).get("description", ""))


func advantage_icon(id: String) -> String:
	return String(monuments_data.get("advantages", {}).get(id, {}).get("icon", ""))


func has_dynasty_choice(civ_id: String) -> bool:
	return not dynasty_choice_options(civ_id).is_empty()


## Cultura histórica que se muestra para la civilización y edad actuales.
func civ_culture(id: String, age: int) -> String:
	var cultures: Array = civs_data.get(id, {}).get("cultures", [])
	if cultures.is_empty():
		return ""
	return String(cultures[clampi(age - 1, 0, cultures.size() - 1)])


## Convierte un id de guardado antiguo a su civilización actual; los ids desconocidos usan la predeterminada.
func migrate_civ_id(id: String) -> String:
	if id == "":
		return ""
	if has_civ(id):
		return id
	var legacy: Dictionary = civs_data.get(id, {})
	var alias: String = String(legacy.get("alias", ""))
	return alias if has_civ(alias) else default_player_civ()


## Civilización del jugador humano por defecto.
func default_player_civ() -> String:
	return String(civs_data.get("default_player", "inglaterra"))


func population_cap() -> int:
	return int(config["population_cap"])


## Color de equipo del jugador `owner` (`data/players.json`); blanco si no existe.
func player_color(owner: String) -> Color:
	return Color.html(String(players_data.get(owner, {}).get("color", "#ffffff")))


## Nombre del jugador `owner` si no se ha puesto otro.
func player_name(owner: String) -> String:
	return String(players_data.get(owner, {}).get("name", owner))


## Colores que se pueden elegir, en el orden de `data/players.json`.
func player_palette() -> Array[String]:
	var out: Array[String] = []
	for who in GameState.SEATS:
		out.append(String(players_data[who]["color"]))
	return out


## Índice en `start_positions` de la zona de inicio de `owner` (-1 si no tiene).
func player_start(owner: String) -> int:
	return int(players_data.get(owner, {}).get("start", -1))


func _validate_players() -> void:
	for owner in GameState.SEATS:
		var p: Dictionary = players_data.get(owner, {})
		if p.is_empty():
			errors.append("players.json: falta el jugador '%s'" % owner)
			continue
		if not String(p.get("color", "")).is_valid_html_color():
			errors.append("players.json: %s.color no es un color válido" % owner)
		if not _is_int(p.get("start", null)) or int(p["start"]) != GameState.SEATS.find(owner):
			errors.append("players.json: %s.start debe ser su plaza" % owner)


func map_size() -> Vector2i:
	return Vector2i(int(config["map_width"]), int(config["map_height"]))


## Centros de las zonas de inicio (la 0 es la del jugador; la 1 es su espejo por giro de 180°).
func start_positions() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p in config.get("start_positions", []):
		out.append(Vector2i(int(p[0]), int(p[1])))
	return out


## Radio (Chebyshev) de cada zona de inicio.
func start_radius() -> int:
	return int(config.get("start_radius", 14))


## Pasa la partida a un mapa cuadrado de `size` casillas (p. ej. 56, 72 o 96) con sitio para `count` jugadores: cambia en
## `config` el tamaño, el radio y las zonas de inicio, que con dos quedan en espejo de 180°. `size <= 0` (o el de
## `game_config.json`) vuelve a lo configurado.
func use_map_size(size: int, count: int = 2) -> void:
	if _base_layout.is_empty():
		return
	var base_w: int = int(_base_layout["map_width"])
	if size <= 0 or (size == base_w and size == int(_base_layout["map_height"])):
		if count <= 2:
			if _size_overridden:
				config["map_width"] = _base_layout["map_width"]
				config["map_height"] = _base_layout["map_height"]
				config["start_positions"] = _base_layout["start_positions"].duplicate(true)
				config["start_radius"] = _base_layout["start_radius"]
				_size_overridden = false
			return
		size = base_w
	var radius: int = int(_base_layout["start_radius"])
	var layout: Dictionary = MapTypes.layout(size, radius) if count <= 2 else MapTypes.ring(size, radius, count)
	config["map_width"] = size
	config["map_height"] = size
	config["start_positions"] = layout["start_positions"]
	config["start_radius"] = layout["start_radius"]
	_size_overridden = true


## Lado del mapa para `count` jugadores a partir del elegido (`player_scale` de `map_types.json`).
func map_size_for(size: int, count: int) -> int:
	return MapTypes.size_for(size, count, map_types_data.get("player_scale", {}))


## Tipos de mapa elegibles, en el orden del archivo (el primero es el de por defecto si `default` falta).
func map_type_ids() -> Array[String]:
	var out: Array[String] = []
	for id in map_types_data.get("types", {}):
		out.append(String(id))
	return out


func default_map_type() -> String:
	return String(map_types_data.get("default", "continental"))


## Datos de un tipo de mapa (vacío si no existe).
func map_type(id: String) -> Dictionary:
	return map_types_data.get("types", {}).get(id, {})


## Tamaños de mapa elegibles: [{id, name, size}] (pequeño, normal, grande).
func map_sizes() -> Array:
	return map_types_data.get("sizes", [])


func initial_villagers() -> int:
	return int(config["initial_villagers"])


## Unidades con las que empieza cada jugador, en orden: aldeanos, exploradores y tropas.
func initial_units() -> Array[String]:
	var out: Array[String] = []
	for _i in initial_villagers():
		out.append("villager")
	for _i in initial_scouts():
		out.append("scout")
	for kind: String in config.get("initial_troops", {}):
		for _i in int(config["initial_troops"][kind]):
			out.append(kind)
	return out


## Radio alrededor del centro urbano que ya se conoce al empezar (con sus recursos).
func start_explored() -> int:
	return int(config.get("start_explored", 0))


func initial_scouts() -> int:
	return int(config.get("initial_scouts", 0))


## Radio de visión de la obra en construcción.
func site_vision() -> int:
	return int(config.get("site_vision", 2))


## Vetas de oro y piedra repartidas por el mapa (`MineGenerator`): `count` en un mapa de 72×72, `vein` minas por veta y `spacing`
## casillas entre ellas.
func mine_rules() -> Dictionary:
	var out: Dictionary = {"count": 0, "vein": 1, "spacing": 12}
	out.merge(config.get("mines", {}), true)
	return out


## Tesoros del mapa (`Treasures`): pares sueltos, cantidades por recurso, distancias a las bases, separación, oro junto a
## cada reliquia y cuánto se desvía un explorador automático a por uno.
func treasure_rules() -> Dictionary:
	var out: Dictionary = {"pairs": 0, "amounts": {}, "min_start_distance": 14, "max_start_distance": 50, "spacing": 8,
		"relic_gold": 0, "detour": 8}
	out.merge(config.get("treasures", {}), true)
	return out


## Reliquias del mapa: pares espejados y distancias mínimas (Chebyshev) a las zonas de inicio y entre ellas.
func relic_rules() -> Dictionary:
	var out: Dictionary = {"pairs": 0, "min_start_distance": 20, "min_distance": 20}
	out.merge(config.get("relics", {}), true)
	return out


## Unidades que caben en una casilla al terminar el turno (#190).
## Casillas que persigue una unidad con postura defensiva desde su puesto (#243, parte 5).
## Aldeanos autónomos (`WorkSplit`): pesos de salida, aldeanos que trabajan holgados en un recurso (`per_resource`; cada uno de más
## cuesta `crowd_weight`), distancia a la que un enemigo a la vista lo hace
## peligroso (`danger_radius`), casillas de más que se alejan al huir (`flee_margin`, `Flee`) y lo que pesa cada cosa al elegir sitio: `distance_weight` por paso hasta el depósito, más los pasos del aldeano hasta
## allí, menos los recursos a `around_radius` del depósito (hasta `around_max`, menos que un paso: solo desempata). Con
## `move_gain` de ventaja se cambian, hasta `moves_per_turn`.
func work_split_rules() -> Dictionary:
	return config["work_split"]


## Casillas de frontera que da a su dueño un edificio de `kind` con la edad `age` (`Frontier`).
func frontier_radius(kind: String, age: int) -> int:
	var b: Dictionary = buildings.get(kind, {})
	return int(b.get("frontier", config["frontier"]["default"])) + int(b.get("frontier_per_age", 0)) * (age - 1)


## Vida (%) que pierde cada turno una tropa en la frontera de un enemigo (`Territory`).
func attrition_pct() -> int:
	return int(config["frontier"]["attrition_pct"])


## A cuántas casillas tiene que estar el enemigo para ir a marcha rápida (`FastMarch`). 0 = no la hay.
func fast_march_radius() -> int:
	return int(config["fast_march"]["enemy_radius"])


## Turnos para recuperar la capital antes de quedar fuera, según el ritmo de la partida (`Capital`).
func capital_turns() -> int:
	return paced(int(config["capital_turns"]))


## Vida (%) que recupera cada turno una tropa en su propia frontera.
func home_heal_pct() -> int:
	return int(config["frontier"]["home_heal_pct"])


## Casillas de territorio que dan 1 de oro por turno.
func territory_gold_cells() -> int:
	return int(config["frontier"]["gold_cells"])


## Tope de oro por turno que da el territorio.
func territory_gold_max() -> int:
	return int(config["frontier"]["gold_max"])


## Reparar unas ruinas (`Ruins`): parte del coste y del trabajo de construir el edificio.
func repair_cost_mult() -> float:
	return float(config["repair"]["cost_mult"])


func repair_effort_mult() -> float:
	return float(config["repair"]["effort_mult"])


func defensive_leash() -> int:
	return int(config.get("defensive_leash", 3))


func tile_capacity() -> int:
	return int(config.get("tile_capacity", 4))


## Vida máxima de una figura o edificio (de `data/`).
func max_hp(kind: String) -> int:
	if units.has(kind):
		return int(units[kind].get("hp", 1))
	return int(buildings.get(kind, {}).get("hp", 1))


## Armadura de una unidad o edificio (0 si no tiene).
func armor(kind: String) -> int:
	if units.has(kind):
		return int(units[kind].get("armor", 0))
	return int(buildings.get(kind, {}).get("armor", 0))


## Ataque de una unidad (0 = no ataca).
func attack(kind: String) -> int:
	return int(units.get(kind, {}).get("attack", 0))


## Alcance de ataque en casillas (1 = cuerpo a cuerpo; `range` en `data/units.json`).
func attack_range(kind: String) -> int:
	return maxi(int(units.get(kind, {}).get("range", 1)), 1)


## Alcance de ataque de una unidad concreta: el de su tipo más el extra de mejoras y civilización.
func unit_range(u: Unit) -> int:
	return attack_range(u.kind) + u.range_bonus


## ¿Un ataque a distancia exige que el bando vea el objetivo? (`ranged_needs_sight` de `game_config.json`; sí por defecto.)
func ranged_needs_sight() -> bool:
	return bool(config.get("ranged_needs_sight", true))


## true si la unidad es militar: ataca sola a los enemigos que ve estando inactiva (no el aldeano).
func is_military(kind: String) -> bool:
	return bool(units.get(kind, {}).get("military", false))


## Daño mínimo de un golpe (`min_damage` de `game_config.json`).
func min_damage() -> int:
	return int(config.get("min_damage", 1))


## Daño de un golpe: `max(min_damage, ataque − armadura)`, entero y sin azar.
func damage(attack_value: int, armor_value: int) -> int:
	return maxi(min_damage(), attack_value - armor_value)


## Clase de una unidad (`class` de `data/units.json`: `spear`, `archer`, `cavalry`; sin ella, `infantry`).
func unit_class(kind: String) -> String:
	return String(units.get(kind, {}).get("class", "infantry"))


## Multiplicador de ataque de `kind` contra la clase `target_class` (`bonus` de `data/units.json`; 1.0 si no hay).
func bonus_vs(kind: String, target_class: String) -> float:
	return float(units.get(kind, {}).get("bonus", {}).get(target_class, 1.0))


## Daño de un golpe de `attacker_kind` (con ataque `attack_value`) a una unidad de tipo `target_kind` con armadura
## `armor_value`: `max(min_damage, floor(ataque × bonus de clase) − armadura)`, entero y sin azar.
func damage_vs(attacker_kind: String, attack_value: int, target_kind: String, armor_value: int) -> int:
	var boosted: int = int(floor(float(attack_value) * bonus_vs(attacker_kind, unit_class(target_kind))))
	return damage(boosted, armor_value)


## ¿Puede `attacker` golpear a `target`? Todo lo que anda sí; a un volador (el caza) solo quien tiene alcance 2 o más o
## un `bonus` contra la clase `air` (el soldado).
func can_target(attacker: Unit, target: Unit) -> bool:
	return not target.flying or unit_range(attacker) >= 2 or bonus_vs(attacker.kind, "air") > 1.0


## Daño de un golpe de `attacker_kind` a un edificio con armadura `armor_value`: como `damage`, pero el ataque se
## multiplica por el `building_bonus` del atacante (el asedio, ×3).
func damage_vs_building(attacker_kind: String, attack_value: int, armor_value: int) -> int:
	return damage(int(floor(float(attack_value) * building_bonus(attacker_kind))), armor_value)

## Tipos de unidad contra los que `kind` tiene bonus (en orden de datos).
func strong_against(kind: String) -> Array[String]:
	return _by_class(units.get(kind, {}).get("bonus", {}).keys())


## Tipos de unidad que tienen bonus contra `kind` (su clase).
func weak_against(kind: String) -> Array[String]:
	var out: Array[String] = []
	var cls: String = unit_class(kind)
	for k: String in units:
		if units[k].get("bonus", {}).has(cls) and k != kind:
			out.append(k)
	return out


func _by_class(classes: Array) -> Array[String]:
	var out: Array[String] = []
	for k: String in units:
		if units[k].get("military", false) and unit_class(k) in classes:
			out.append(k)
	return out


## Radio de visión (casillas) de una unidad o edificio terminado.
func vision_radius(kind: String) -> int:
	if units.has(kind):
		return int(units[kind].get("vision", 1))
	return int(buildings.get(kind, {}).get("vision", 1))


## false si la unidad no recolecta, construye, trabaja ni deposita (explorador).
func can_work(kind: String) -> bool:
	return bool(units.get(kind, {}).get("can_work", true))


## true si la unidad puede recibir la orden de exploración automática (#187; solo el explorador).
func can_explore(kind: String) -> bool:
	return bool(units.get(kind, {}).get("can_explore", false))


## Ids de bioma en orden estable: el del bioma por defecto primero y luego los demás por nombre. El índice
## es lo que guarda cada casilla (`GameMap.biome`).
func biome_ids() -> Array[String]:
	var out: Array[String] = []
	var def: String = default_biome()
	out.append(def)
	var rest: Array = biomes_data.get("biomes", {}).keys()
	rest.sort()
	for id in rest:
		if id != def:
			out.append(String(id))
	return out


func default_biome() -> String:
	return String(biomes_data.get("default_biome", "meadow"))


## Datos de un bioma (nombre, peso, terrenos, densidad de árboles...).
func biome(id: String) -> Dictionary:
	return biomes_data.get("biomes", {}).get(id, {})


## Escala del ruido que reparte los biomas (casillas por mancha).
func biome_scale() -> int:
	return int(biomes_data.get("biome_scale", 36))


## Casillas de pradera obligada alrededor de cada zona de inicio (más allá del radio) y casillas de degradado.
func biome_start_margin() -> int:
	return int(biomes_data.get("start_margin", 8))


func biome_start_fade() -> int:
	return int(biomes_data.get("start_fade", 10))


## `tree_density` del bioma con ese índice de `biome_ids()`.
func biome_tree_density(index: int) -> float:
	var ids: Array[String] = biome_ids()
	return float(biome(ids[clampi(index, 0, ids.size() - 1)]).get("tree_density", 0.0))


## Parámetros de arboledas y bandas de paso (`data/biomes.json`, `trees`).
func tree_param(key: String, default_value: float) -> float:
	return float(biomes_data.get("trees", {}).get(key, default_value))


## Lo que cambia el daño a quien está en ese terreno: `hurt_pct` (todo) o `shot_pct` (solo disparos), en puntos.
func terrain_pct(id: int, key: String) -> int:
	if _terrain_pct.is_empty():
		for t: Dictionary in biomes_data.get("terrains", {}).values():
			_terrain_pct[[int(t["id"]), "hurt_pct"]] = int(t.get("hurt_pct", 0))
			_terrain_pct[[int(t["id"]), "shot_pct"]] = int(t.get("shot_pct", 0))
	return _terrain_pct.get([id, key], 0)


## Id numérico de un terreno por nombre (`data/biomes.json`, `terrains`); -1 si no existe.
func terrain_id(name: String) -> int:
	var t: Dictionary = biomes_data.get("terrains", {}).get(name, {})
	return int(t["id"]) if t.has("id") else -1


## Nombres de terreno por id.
func terrain_names() -> Dictionary:
	var out: Dictionary = {}
	for n in biomes_data.get("terrains", {}):
		out[int(biomes_data["terrains"][n]["id"])] = String(n)
	return out


## Parámetro numérico de la IA (`data/ai.json`).
## `level` ("easy", "normal", "hard"): si la dificultad define el parámetro, manda; si no, el valor común.
func ai_param(key: String, level: String = "normal") -> int:
	var over: Dictionary = ai.get("difficulties", {}).get(level, {})
	return int(over[key]) if over.has(key) else int(ai[key])


## Dificultades de la IA, en el orden del archivo (fácil, normal, difícil).
func ai_difficulties() -> Array[String]:
	var out: Array[String] = []
	for k in ai.get("difficulties", {}):
		out.append(String(k))
	return out


func ai_default_difficulty() -> String:
	return String(ai.get("default_difficulty", "normal"))


## Lo que recoge un aldeano del rival por turno con la dificultad `level`: `rate` × `gather_pct` / 100 (abajo, mínimo `rate`).
func ai_gather(rate: int, level: String) -> int:
	return maxi(rate, rate * ai_param("gather_pct", level) / 100)


## Reparto objetivo de aldeanos de la IA por recurso (porcentajes) con la edad `age`: el de `share_by_age` de la edad más
## alta que no pase de `age`, o `share` si no hay ninguno.
func ai_share(age: int = 1) -> Dictionary:
	var best: int = 0
	var by_age: Dictionary = ai.get("share_by_age", {})
	for k in by_age:
		var a: int = int(String(k))
		if a <= age and a > best:
			best = a
	return by_age[str(best)] if best > 0 else ai["share"]


## Peso de cada tipo de tropa en la composición de la IA con la edad `age`: `unit_weights` con lo que redefine cada edad
## de `unit_weights_by_age` hasta `age`. Tipo sin peso (o 0) = la IA no lo entrena.
func ai_unit_weights(age: int) -> Dictionary:
	var out: Dictionary = {}
	for k in ai.get("unit_weights", {}):
		out[String(k)] = int(ai["unit_weights"][k])
	var by_age: Dictionary = ai.get("unit_weights_by_age", {})
	var ages: Array[int] = []
	for k in by_age:
		if int(String(k)) <= age:
			ages.append(int(String(k)))
	ages.sort()
	for a in ages:
		for k in by_age[str(a)]:
			out[String(k)] = int(by_age[str(a)][k])
	return out


## Mejoras que la IA investiga, de más a menos prioritaria.
func ai_tech_priority() -> Array[String]:
	var out: Array[String] = []
	for k in ai.get("tech_priority", []):
		out.append(String(k))
	return out


## Edificios extra de la IA (forja, taller de asedio, aeródromo): tipo -> {after_pop, max, toward}.
func ai_extra_buildings() -> Dictionary:
	return ai.get("extra_buildings", {})


func initial_stocks() -> Dictionary:
	var out: Dictionary = {}
	for t in RESOURCE_TYPES:
		out[t] = int(config["initial_stocks"][t]) * _stocks_pct / 100
	return out


# --- Opciones de la partida (`data/match_options.json`) ---

## Pone las opciones de la partida: `resources` y `pace` (ids de sus `values`), `start_age` y `end_age` (1 a 6). Lo que falte o no
## valga queda como siempre. Devuelve las que cambian algo, que son las que se guardan con la partida.
func use_options(chosen: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for id: String in ["resources", "pace"]:
		var value: String = str(chosen.get(id, ""))
		if options_data.get(id, {}).get("values", {}).has(value) and value != option_default(id):
			out[id] = value
	start_age = clampi(int(chosen.get("start_age", 1)), 1, maxi(age_count(), 1))
	end_age = clampi(int(chosen.get("end_age", age_count())), start_age, maxi(age_count(), 1))
	if start_age > 1:
		out["start_age"] = start_age
	if end_age < age_count():
		out["end_age"] = end_age
	var resource_rules: Dictionary = _option_rules("resources", out)
	var pace_rules: Dictionary = _option_rules("pace", out)
	_amount_pct = int(resource_rules.get("amount_pct", 100))
	_stocks_pct = int(resource_rules.get("stocks_pct", 100)) \
		* (100 + int(options_data.get("start_age", {}).get("stocks_pct_per_age", 0)) * (start_age - 1)) / 100
	_gather_pct = int(pace_rules.get("gather_pct", 100))
	_work_pct = int(pace_rules.get("work_pct", 100))
	return out


func option_default(id: String) -> Variant:
	match id:
		"start_age":
			return 1
		"end_age":
			return age_count()
	return String(options_data.get(id, {}).get("default", ""))


func _option_rules(id: String, chosen: Dictionary) -> Dictionary:
	return options_data.get(id, {}).get("values", {}).get(chosen.get(id, option_default(id)), {})


## Opciones que se pueden elegir, en el orden del archivo.
func option_ids() -> Array[String]:
	var out: Array[String] = []
	for id in options_data:
		out.append(String(id))
	return out


func option_name(id: String) -> String:
	return String(options_data.get(id, {}).get("name", id))


## Lo que se puede elegir en la opción `id`: [{value, name, description}].
func option_values(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var option: Dictionary = options_data.get(id, {})
	if id in ["start_age", "end_age"]:
		for age in range(1, age_count() + 1):
			out.append({"value": age, "name": age_name(age), "description": String(option.get("description", ""))})
		return out
	for value: String in option.get("values", {}):
		out.append({"value": value, "name": option["values"][value]["name"], "description": option["values"][value]["description"]})
	return out


## Las opciones que no son las de siempre, para enseñarlas: «Ritmo: Rápido · Era final: Edad del Hierro»; "" si no hay ninguna.
func options_text(chosen: Dictionary) -> String:
	var out: PackedStringArray = []
	for id in option_ids():
		for v in option_values(id):
			if chosen.has(id) and str(v["value"]) == _plain(chosen[id]) and str(option_default(id)) != str(v["value"]):
				out.append("%s: %s" % [option_name(id), v["name"]])
	return " · ".join(out)


## El JSON de la red y de los guardados trae los números con decimales.
static func _plain(value: Variant) -> String:
	return str(int(value)) if value is float else str(value)


## `turns` turnos (o aldeano-turnos) de trabajo con el ritmo de la partida.
func paced(turns: int) -> int:
	return turns if _work_pct == 100 or turns <= 0 else maxi(roundi(turns * _work_pct / 100.0), 1)


## Multiplicador de recolección del ritmo de la partida.
func pace_gather_mult() -> float:
	return _gather_pct / 100.0


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		errors.append("No existe %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		errors.append("JSON inválido en %s" % path)
		return {}
	return parsed


## Vuelve a validar los datos ya cargados (útil en tests).
func validate() -> bool:
	errors.clear()
	_validate()
	return errors.is_empty()


func _validate_production() -> void:
	var v: Dictionary = units["villager"]
	var cost: Variant = v.get("cost")
	if typeof(cost) != TYPE_DICTIONARY or cost.is_empty():
		errors.append("units.json: villager.cost no puede estar vacío")
	else:
		for t in cost:
			if not RESOURCE_TYPES.has(String(t)):
				errors.append("units.json: villager.cost.%s no es un recurso conocido" % t)
			elif typeof(cost[t]) not in [TYPE_INT, TYPE_FLOAT] or int(cost[t]) <= 0:
				errors.append("units.json: villager.cost.%s debe ser > 0" % t)
	if not v.has("train_turns") or int(v["train_turns"]) <= 0:
		errors.append("units.json: villager.train_turns debe ser > 0")
	if buildings.has("town_center"):
		var tc: Dictionary = buildings["town_center"]
		if not tc.has("queue_capacity") or int(tc["queue_capacity"]) <= 0:
			errors.append("buildings.json: town_center.queue_capacity debe ser > 0")
		if not tc.has("produces") or typeof(tc["produces"]) != TYPE_ARRAY:
			errors.append("buildings.json: falta town_center.produces")
		else:
			for u in tc["produces"]:
				if not units.has(String(u)):
					errors.append("buildings.json: town_center.produces '%s' no existe en units.json" % u)


func _is_num(v: Variant) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT]


func _validate_buildings() -> void:
	for kind in buildings:
		var b: Dictionary = buildings[kind]
		var s: Variant = b.get("size")
		if typeof(s) != TYPE_ARRAY or s.size() != 2 or not _is_num(s[0]) or not _is_num(s[1]) \
				or int(s[0]) <= 0 or int(s[1]) <= 0:
			errors.append("buildings.json: %s.size debe ser [x, y] con valores > 0" % kind)
		if b.has("population") and (not _is_num(b["population"]) or int(b["population"]) < 0):
			errors.append("buildings.json: %s.population debe ser >= 0" % kind)
		if b.has("accepts"):
			_validate_accepts(kind, b["accepts"])
		if b.has("place_near"):
			_validate_place_near(kind, b["place_near"])
		_validate_farm_fields(kind, b)
		_validate_auto_work(kind, b)
		_validate_defense_fields(kind, b)
		_validate_age_names(kind, b)
		if not bool(b.get("buildable", false)):
			continue
		var cost: Variant = b.get("cost")
		if typeof(cost) != TYPE_DICTIONARY or cost.is_empty():
			errors.append("buildings.json: %s.cost no puede estar vacío" % kind)
		else:
			for t in cost:
				if not RESOURCE_TYPES.has(String(t)):
					errors.append("buildings.json: %s.cost.%s no es un recurso conocido" % [kind, t])
				elif not _is_num(cost[t]) or int(cost[t]) <= 0:
					errors.append("buildings.json: %s.cost.%s debe ser > 0" % [kind, t])
		if not b.has("effort") or not _is_num(b["effort"]) or int(b["effort"]) <= 0:
			errors.append("buildings.json: %s.effort debe ser > 0" % kind)


func _validate_age_names(kind: String, b: Dictionary) -> void:
	var names: Variant = b.get("age_names", {})
	if typeof(names) != TYPE_DICTIONARY:
		errors.append("buildings.json: %s.age_names debe ser un objeto {edad: nombre}" % kind)
		return
	for a in names:
		if not ages_data.get("ages", {}).has(String(a)) or int(a) <= kind_age(kind):
			errors.append("buildings.json: %s.age_names.%s debe ser una edad posterior a la del edificio" % [kind, a])
		elif typeof(names[a]) != TYPE_STRING or String(names[a]) == "":
			errors.append("buildings.json: %s.age_names.%s debe ser un nombre" % [kind, a])


func _validate_place_near(kind: String, pn: Variant) -> void:
	if typeof(pn) != TYPE_ARRAY:
		errors.append("buildings.json: %s.place_near debe ser un array" % kind)
		return
	var seen: Array[String] = []
	for t in pn:
		if typeof(t) != TYPE_STRING or not buildings.has(String(t)):
			errors.append("buildings.json: %s.place_near contiene un edificio desconocido (%s)" % [kind, str(t)])
		elif seen.has(String(t)):
			errors.append("buildings.json: %s.place_near repite '%s'" % [kind, t])
		else:
			seen.append(String(t))


func _validate_farm_fields(kind: String, b: Dictionary) -> void:
	if b.has("food_rate") != b.has("workers"):
		errors.append("buildings.json: %s.food_rate y workers deben aparecer juntos" % kind)
	for k in ["food_rate", "workers"]:
		if b.has(k) and (not _is_num(b[k]) or int(b[k]) < 1 or float(b[k]) != float(int(b[k]))):
			errors.append("buildings.json: %s.%s debe ser un entero >= 1" % [kind, k])


func _validate_auto_work(kind: String, b: Dictionary) -> void:
	if b.has("auto_work"):
		var m: Variant = b["auto_work"]
		if m != "farm" and m != "gather":
			errors.append("buildings.json: %s.auto_work debe ser 'farm' o 'gather'" % kind)
		elif m == "farm" and not b.has("food_rate"):
			errors.append("buildings.json: %s.auto_work 'farm' exige food_rate y workers" % kind)
		elif m == "gather" and not b.has("accepts"):
			errors.append("buildings.json: %s.auto_work 'gather' exige accepts" % kind)
	if b.has("auto_work_range") and (not _is_num(b["auto_work_range"]) or int(b["auto_work_range"]) < 1):
		errors.append("buildings.json: %s.auto_work_range debe ser >= 1" % kind)


func _validate_defense_fields(kind: String, b: Dictionary) -> void:
	if b.has("barrier"):
		if b["barrier"] != "wall" and b["barrier"] != "gate":
			errors.append("buildings.json: %s.barrier debe ser 'wall' o 'gate'" % kind)
		elif bool(b.get("walkable", false)):
			errors.append("buildings.json: %s.barrier no puede ser walkable" % kind)
		elif not _is_size_one(b.get("size")):
			errors.append("buildings.json: %s.barrier exige size [1, 1]" % kind)
	if not b.has("defense"):
		return
	var d: Variant = b["defense"]
	if typeof(d) != TYPE_DICTIONARY:
		errors.append("buildings.json: %s.defense debe ser un objeto" % kind)
		return
	for k in ["range", "attack"]:
		if not d.has(k) or not _is_int(d[k]) or int(d[k]) < 1:
			errors.append("buildings.json: %s.defense.%s debe ser un entero >= 1" % [kind, k])
	var bonus: Variant = d.get("bonus", {})
	if typeof(bonus) != TYPE_DICTIONARY:
		errors.append("buildings.json: %s.defense.bonus debe ser un objeto" % kind)
		return
	for c in bonus:
		if not _is_num(bonus[c]) or float(bonus[c]) <= 0.0:
			errors.append("buildings.json: %s.defense.bonus.%s debe ser un número > 0" % [kind, c])


func _validate_accepts(kind: String, acc: Variant) -> void:
	if typeof(acc) != TYPE_ARRAY:
		errors.append("buildings.json: %s.accepts debe ser un array" % kind)
		return
	var seen: Array[String] = []
	for t in acc:
		if typeof(t) != TYPE_STRING or not RESOURCE_TYPES.has(String(t)):
			errors.append("buildings.json: %s.accepts contiene un recurso desconocido (%s)" % [kind, str(t)])
		elif seen.has(String(t)):
			errors.append("buildings.json: %s.accepts repite '%s'" % [kind, t])
		else:
			seen.append(String(t))


func _validate_population() -> void:
	if not config.has("population_cap") or not _is_num(config["population_cap"]) \
			or int(config["population_cap"]) <= 0:
		errors.append("game_config.json: population_cap debe ser > 0")
		return
	if config.has("initial_villagers") and buildings.has("town_center"):
		var initial_max: int = mini(int(config["population_cap"]), building_population("town_center"))
		if int(config["initial_villagers"]) > initial_max:
			errors.append("game_config.json: initial_villagers supera la población máxima inicial")


func _is_int(v: Variant) -> bool:
	return _is_num(v) and float(v) == float(int(v))


func _is_size_one(v: Variant) -> bool:
	return typeof(v) == TYPE_ARRAY and v.size() == 2 and _is_num(v[0]) and _is_num(v[1]) \
		and int(v[0]) == 1 and int(v[1]) == 1


## Parámetros de la IA de defensas (#227): enteros >= 0 (la muralla se apaga con `wall_half_length` 0) y
## `wall_distance` >= 1, en el valor común y en cada dificultad que lo cambie.
func _validate_ai_defenses() -> void:
	for k in ["max_towers", "tower_after_pop", "wall_half_length", "wall_after_pop", "wall_distance", "stone_share"]:
		var min_value: int = 1 if k == "wall_distance" else 0
		if not ai.has(k) or not _is_int(ai[k]) or int(ai[k]) < min_value:
			errors.append("ai.json: falta el entero >= %d '%s'" % [min_value, k])
		for lv in ai.get("difficulties", {}):
			var over: Dictionary = ai["difficulties"][lv]
			if over.has(k) and (not _is_int(over[k]) or int(over[k]) < min_value):
				errors.append("ai.json: difficulties.%s.%s debe ser un entero >= %d" % [lv, k, min_value])


func _validate_vision() -> void:
	for kind in units:
		var u: Dictionary = units[kind]
		if not u.has("vision") or not _is_int(u["vision"]) or int(u["vision"]) < 1:
			errors.append("units.json: %s.vision debe ser un entero >= 1" % kind)
		if not u.has("can_work") or typeof(u["can_work"]) != TYPE_BOOL:
			errors.append("units.json: %s.can_work debe ser booleano" % kind)
	for kind in buildings:
		var b: Dictionary = buildings[kind]
		if not b.has("vision") or not _is_int(b["vision"]) or int(b["vision"]) < 1:
			errors.append("buildings.json: %s.vision debe ser un entero >= 1" % kind)
	_validate_start_zones()
	if config.has("site_vision") and (not _is_int(config["site_vision"]) or int(config["site_vision"]) < 1):
		errors.append("game_config.json: site_vision debe ser un entero >= 1")
	if config.has("tile_capacity") and (not _is_int(config["tile_capacity"]) or int(config["tile_capacity"]) < 1):
		errors.append("game_config.json: tile_capacity debe ser un entero >= 1")
	if config.has("initial_scouts") and (not _is_int(config["initial_scouts"]) or int(config["initial_scouts"]) < 0):
		errors.append("game_config.json: initial_scouts debe ser un entero >= 0")
	if units.has("scout") and units.has("villager"):
		var s: Dictionary = units["scout"]
		if int(s.get("move_per_turn", 0)) < 2 * int(units["villager"].get("move_per_turn", 0)):
			errors.append("units.json: scout.move_per_turn debe ser >= 2 x villager.move_per_turn")
		if int(s.get("carry_capacity", 0)) != 0:
			errors.append("units.json: scout.carry_capacity debe ser 0")
		if typeof(s.get("can_work", false)) == TYPE_BOOL and s.get("can_work", false):
			errors.append("units.json: scout.can_work debe ser false")
	elif config.has("initial_scouts") and int(config["initial_scouts"]) > 0:
		errors.append("game_config.json: initial_scouts > 0 requiere la unidad 'scout'")


func _validate_start_zones() -> void:
	if not config.has("start_positions"):
		return
	var sp: Variant = config["start_positions"]
	if typeof(sp) != TYPE_ARRAY or sp.size() != 2:
		errors.append("game_config.json: start_positions debe tener 2 posiciones")
		return
	var w: int = int(config["map_width"])
	var h: int = int(config["map_height"])
	var r: int = int(config.get("start_radius", 14))
	for p in sp:
		if typeof(p) != TYPE_ARRAY or p.size() != 2 or not _is_int(p[0]) or not _is_int(p[1]):
			errors.append("game_config.json: cada start_positions es [x, y] enteros")
			return
		if int(p[0]) - r < 0 or int(p[1]) - r < 0 or int(p[0]) + r >= w or int(p[1]) + r >= h:
			errors.append("game_config.json: una zona de inicio se sale del mapa")
	if int(sp[0][0]) + int(sp[1][0]) != w - 1 or int(sp[0][1]) + int(sp[1][1]) != h - 1:
		errors.append("game_config.json: start_positions deben ser espejo por giro de 180° del mapa")


func _validate() -> void:
	if not errors.is_empty():
		return
	_validate_biomes()
	errors.append_array(MapTypes.validate(map_types_data, fauna_data, biomes_data, units))
	_validate_world()
	_validate_options()
	for k in ["villager_target", "house_margin", "build_radius", "deposit_distance", "builders_per_site",
			"farm_after_turn", "farm_wait_turns", "max_farms", "gold_after_villagers", "barracks_after_pop",
			"max_barracks", "second_barracks_villagers", "barracks_queue", "archery_after_pop", "max_archery_ranges", "archery_queue", "stable_after_pop", "max_stables", "stable_queue", "stable_min_soldiers", "defend_radius", "rally_distance",
			"mill_max_distance", "army_pct", "max_soldiers", "army_food", "age_min_villagers", "age_reserve_pct", "age_patience", "hoard_limit",
			"support_after_villagers", "max_prelates", "support_min_men", "max_wagons", "max_lodges", "double_min_stock", "relic_party", "relic_max_distance"]:
		if not ai.has(k) or not _is_num(ai[k]):
			errors.append("ai.json: falta el número '%s'" % k)
	var diffs: Variant = ai.get("difficulties")
	if not diffs is Dictionary or diffs.is_empty():
		errors.append("ai.json: falta 'difficulties'")
	else:
		if not diffs.has(ai.get("default_difficulty", "")):
			errors.append("ai.json: default_difficulty no es una dificultad")
		for lv in diffs:
			for k in diffs[lv]:
				if not _is_num(diffs[lv][k]):
					errors.append("ai.json: difficulties.%s.%s debe ser un número" % [lv, k])
			if not diffs[lv].has("gather_pct") or int(diffs[lv]["gather_pct"]) < 100:
				errors.append("ai.json: difficulties.%s.gather_pct debe ser >= 100" % lv)
	if not ai.has("share") or not ai["share"] is Dictionary:
		errors.append("ai.json: falta 'share'")
	else:
		for t in RESOURCE_TYPES:
			if not ai["share"].has(t):
				errors.append("ai.json: share.%s falta" % t)
	if not units.has("villager"):
		errors.append("units.json: falta 'villager'")
	else:
		var v: Dictionary = units["villager"]
		for k in ["move_per_turn", "carry_capacity"]:
			if not v.has(k) or int(v[k]) <= 0:
				errors.append("units.json: villager.%s debe ser > 0" % k)
		if not v.has("gather_rate"):
			errors.append("units.json: falta villager.gather_rate")
		else:
			for t in RESOURCE_TYPES:
				if not v["gather_rate"].has(t) or int(v["gather_rate"][t]) <= 0:
					errors.append("units.json: gather_rate.%s debe ser > 0" % t)
		_validate_production()
	for t in RESOURCE_TYPES:
		if not resources.has(t) or int(resources[t].get("amount", 0)) <= 0:
			errors.append("resources.json: %s.amount debe ser > 0" % t)
		elif is_endless(t):
			for k in ["posts_pct", "posts_max"]:
				if int(resources[t].get(k, 0)) <= 0:
					errors.append("resources.json: %s.%s debe ser > 0" % [t, k])
	if not buildings.has("town_center") or not buildings["town_center"].has("size"):
		errors.append("buildings.json: falta town_center.size")
	for k in ["map_width", "map_height", "initial_villagers", "initial_stocks"]:
		if not config.has(k):
			errors.append("game_config.json: falta %s" % k)
	if config.has("initial_stocks"):
		for t in RESOURCE_TYPES:
			if not config["initial_stocks"].has(t):
				errors.append("game_config.json: falta initial_stocks.%s" % t)
	for k in units:
		if int(units[k].get("hp", 0)) <= 0:
			errors.append("units.json: %s.hp debe ser > 0" % k)
		if int(units[k].get("squad", 1)) < 1:
			errors.append("units.json: %s.squad debe ser >= 1" % k)
	for k in buildings:
		if int(buildings[k].get("hp", 0)) <= 0:
			errors.append("buildings.json: %s.hp debe ser > 0" % k)
	if errors.is_empty():
		_validate_buildings()
		_validate_population()
		_validate_vision()
		_validate_players()
		errors.append_array(ProgressData.validate(self))
		_validate_ai_defenses()


func _validate_options() -> void:
	for id: String in ["resources", "pace"]:
		var values: Dictionary = options_data.get(id, {}).get("values", {})
		if not values.has(option_default(id)):
			errors.append("match_options.json: %s.default no está en 'values'" % id)
		for value in values:
			for key: String in ["stocks_pct", "amount_pct"] if id == "resources" else ["gather_pct", "work_pct"]:
				if not _is_int(values[value].get(key)) or int(values[value][key]) <= 0:
					errors.append("match_options.json: %s.%s.%s debe ser un entero > 0" % [id, value, key])


func _validate_world() -> void:
	var resource_defs: Variant = world_data.get("resources")
	if typeof(resource_defs) != TYPE_DICTIONARY:
		errors.append("world.json: falta 'resources'")
		return
	for kind in resource_defs:
		var definition: Dictionary = resource_defs[kind]
		if not RESOURCE_TYPES.has(String(definition.get("type", ""))):
			errors.append("world.json: resources.%s.type no es un recurso válido" % kind)
		if not _is_int(definition.get("amount", 0)) or int(definition.get("amount", 0)) <= 0:
			errors.append("world.json: resources.%s.amount debe ser un entero > 0" % kind)
	var events: Variant = world_data.get("events")
	if typeof(events) != TYPE_ARRAY:
		errors.append("world.json: falta 'events'")
		return
	var seen: Array[String] = []
	for item in events:
		if typeof(item) != TYPE_DICTIONARY:
			errors.append("world.json: cada evento debe ser un objeto")
			continue
		var event: Dictionary = item
		var id: String = String(event.get("id", ""))
		if id == "" or seen.has(id):
			errors.append("world.json: id vacío o repetido '%s'" % id)
		else:
			seen.append(id)
		if not _is_int(event.get("age", 0)) or int(event.get("age", 0)) < 2 or int(event.get("age", 0)) > age_count():
			errors.append("world.json: %s.age debe estar entre 2 y %d" % [id, age_count()])
		if not _is_int(event.get("pairs", 0)) or int(event.get("pairs", 0)) < 1:
			errors.append("world.json: %s.pairs debe ser un entero > 0" % id)
		if not resource_defs.has(String(event.get("resource", ""))):
			errors.append("world.json: %s.resource no existe" % id)
		var types: Variant = event.get("resource_types", [])
		if typeof(types) != TYPE_ARRAY:
			errors.append("world.json: %s.resource_types debe ser una lista" % id)
		else:
			for resource_type in types:
				if not RESOURCE_TYPES.has(String(resource_type)):
					errors.append("world.json: %s.resource_types contiene '%s' no válido" % [id, resource_type])


func _validate_biomes() -> void:
	var terrains: Dictionary = biomes_data.get("terrains", {})
	var bio: Dictionary = biomes_data.get("biomes", {})
	if terrains.is_empty():
		errors.append("biomes.json: falta 'terrains'")
		return
	var ids: Dictionary = {}
	for n in terrains:
		var t: Dictionary = terrains[n]
		if not t.has("id") or not _is_num(t["id"]) or ids.has(int(t["id"])):
			errors.append("biomes.json: terrains.%s.id falta o está repetido" % n)
		else:
			ids[int(t["id"])] = true
			var tid: int = int(t["id"])
			if bool(t.get("walkable", true)) != GameMap.terrain_walkable(tid) \
					or bool(t.get("buildable", true)) != GameMap.terrain_buildable(tid):
				errors.append("biomes.json: terrains.%s: walkable/buildable no coinciden con GameMap" % n)
	if bio.is_empty() or not bio.has(default_biome()):
		errors.append("biomes.json: falta el bioma por defecto '%s'" % default_biome())
		return
	for b in bio:
		var d: Dictionary = bio[b]
		if not _is_num(d.get("tree_density", null)) or float(d["tree_density"]) < 0.0 or float(d["tree_density"]) > 1.0:
			errors.append("biomes.json: %s.tree_density debe estar entre 0 y 1" % b)
		var ts: Variant = d.get("terrains")
		if typeof(ts) != TYPE_DICTIONARY or ts.is_empty():
			errors.append("biomes.json: %s.terrains no puede estar vacío" % b)
			continue
		for t in ts:
			if not terrains.has(t):
				errors.append("biomes.json: %s.terrains usa un terreno desconocido (%s)" % [b, t])
			elif not bool(terrains[t].get("walkable", true)):
				errors.append("biomes.json: %s.terrains: '%s' no es transitable y no puede ser suelo de bioma" % [b, t])
			elif not _is_num(ts[t]) or float(ts[t]) <= 0.0:
				errors.append("biomes.json: %s.terrains.%s debe ser > 0" % [b, t])
	if biome_scale() < 4:
		errors.append("biomes.json: biome_scale debe ser >= 4")
	if tree_param("grove_scale", 9.0) < 2.0:
		errors.append("biomes.json: trees.grove_scale debe ser >= 2")
	if tree_param("band_spacing", 32.0) < 8.0 or tree_param("band_width", 2.0) < 2.0 \
			or tree_param("band_wobble", 4.0) < 0.0 or tree_param("band_wobble", 4.0) * 2.0 >= tree_param("band_spacing", 32.0):
		errors.append("biomes.json: trees.band_spacing >= 8, band_width >= 2 y band_wobble < band_spacing / 2")
