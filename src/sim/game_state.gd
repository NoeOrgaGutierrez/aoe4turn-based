class_name GameState
extends RefCounted
## Estado completo de la partida. Serializable (principio II).

## Versión del formato de guardado. 3: unidades por casillas (#190). 4: vida, bando y combate (#220).
## 5: segundo jugador (#222). 6: ganador y estadísticas (#223). 7: civilizaciones históricas (#273).
const SAVE_VERSION := 7
const MIGRATABLE_SAVE_VERSIONS: Array[int] = [6, SAVE_VERSION]

var turn: int = 1
var seed: int = 0
var map: GameMap = null
## Reservas del jugador por tipo (solo cambian al depositar, FR-012).
var stocks: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
## Reservas del rival (#222), con las mismas reglas.
var rival_stocks: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
var next_id: int = 1
# Entidades por id.
var units: Dictionary = {}
var buildings: Dictionary = {}
var resources: Dictionary = {}
## Niebla de guerra y memoria de lo visto (spec 007). null en estados armados a mano.
var vision: Vision = null
## Niebla del rival (#222): lo que ve y recuerda él, nunca lo que ve el jugador. null en estados armados a mano.
var rival_vision: Vision = null
## Memoria de la IA del rival (#222, parte 4): oleada en marcha (`wave_active`, `wave_ids`, `wave_start`) y cuántas
## ha lanzado (`wave_number`). Vacío = ninguna. Se guarda con la partida.
var ai_memory: Dictionary = {}
## Eventos de mundo ya materializados por edad; evita que reaparezcan tras guardar/cargar.
var world_events: Array[String] = []
## Dificultad de la IA del rival (#222, parte 5): clave de `data/ai.json` (`difficulties`). Se guarda con la partida.
var ai_difficulty: String = "normal"
## Resultado de la partida (#223): "" = en juego, "player", "rival" o "draw" (los dos eliminados a la vez).
var winner: String = ""
## Estadísticas por jugador (#223): `gathered` (por tipo), `produced`, `lost` y `killed`. Se guardan con la partida.
var stats: Dictionary = {}
## Edad de cada jugador (1-6), civilización ("" = ninguna), mejoras investigadas (ids) y resto de recolección en
## milésimas por recurso (un multiplicador fraccionario no pierde cantidades). Ver `epocas.md`. Opcionales al
## cargar: un guardado sin ellos arranca en la edad 1, sin civilización ni mejoras.
var ages: Dictionary = {"player": 1, "rival": 1}
var civs: Dictionary = {"player": "", "rival": ""}
var techs: Dictionary = {"player": [], "rival": []}
## Aldeanos que cada jugador quiere en cada recurso (`WorkSplit`): bando -> {recurso: peso}. Sin entrada = sin reparto.
var work_split: Dictionary = {}
## Golpes dados este turno al ordenarlos (`TurnResolver.strike_now`), que se aplican al resolver.
var strikes: Array[Dictionary] = []
## Elecciones de dinastía de China, indexadas por edad; una elección queda fijada por era.
var dynasty_choices: Dictionary = {"player": {}, "rival": {}}
## Edad que espera elección manual, si la hubiera.
var pending_dynasty: Dictionary = {}
## Ventajas de los monumentos terminados: jugador -> {"<edad>": id de `data/monuments.json`}.
var advantages: Dictionary = {"player": {}, "rival": {}}
## Oro ganado cazando: jugador -> puntos de su contador de recompensa (`hunt_levels`).
var hunt_points: Dictionary = {"player": 0, "rival": 0}
## Casillas de los campamentos de saqueadores que aún guardan una reliquia (`relics`).
var relics: Array[Vector2i] = []
## Tesoros por recoger (`Treasures`): {pos, type, amount}.
var treasures: Array[Dictionary] = []
## Reliquias recogidas por cada jugador.
var relics_held: Dictionary = {"player": 0, "rival": 0}
## Tropas producidas por cada jugador: puntos para nombrar visires (`viziers`).
var troops_made: Dictionary = {"player": 0, "rival": 0}
## Visires nombrados por cada jugador, en orden.
var viziers: Dictionary = {"player": [], "rival": []}
var gather_frac: Dictionary = {"player": {}, "rival": {}}
## Caché de `Modifiers` por jugador (no se guarda): se reconstruye al cambiar civilización, edad o nº de mejoras.
var _mods: Dictionary = {}
var _neutral_mods: Modifiers = null

func _init() -> void:
	stats = {"player": GameState.new_stats(), "rival": GameState.new_stats()}


static func new_stats() -> Dictionary:
	return {"gathered": {"food": 0, "wood": 0, "gold": 0, "stone": 0}, "produced": 0, "lost": 0, "killed": 0}


static func supports_save_version(version: int) -> bool:
	return MIGRATABLE_SAVE_VERSIONS.has(version)


func new_id() -> int:
	var i: int = next_id
	next_id += 1
	return i


## Reservas del jugador `owner` ("player" o "rival"); vacías para quien no es jugador (neutrales).
func stocks_of(owner: String) -> Dictionary:
	if owner == Unit.OWNER_PLAYER:
		return stocks
	if owner == Unit.OWNER_RIVAL:
		return rival_stocks
	return {}


## Niebla del jugador `owner`; null si no tiene (neutrales o estados sin niebla).
func vision_of(owner: String) -> Vision:
	if owner == Unit.OWNER_PLAYER:
		return vision
	if owner == Unit.OWNER_RIVAL:
		return rival_vision
	return null


## Recalcula la niebla de cada jugador que la tiene.
func update_visions(data: GameData) -> void:
	if vision != null:
		vision.update(self, data)
	if rival_vision != null:
		rival_vision.update(self, data)


func rebuild_occupancy() -> void:
	map.rebuild_occupancy(resources, buildings)


## Edad (1-6) del jugador `owner`; 1 para quien no es jugador.
func age_of(owner: String) -> int:
	return int(ages.get(owner, 1))


## Civilización del jugador `owner` ("" = ninguna).
func civ_of(owner: String) -> String:
	return String(civs.get(owner, ""))


## Ids de las mejoras que ha investigado `owner`.
func techs_of(owner: String) -> Array:
	return techs.get(owner, [])


func has_tech(owner: String, tech_id: String) -> bool:
	return techs_of(owner).has(tech_id)


## Efectos agregados del jugador `owner` (civilización + mejoras + edad), cacheados hasta que cambien. Quien no es
## jugador (neutrales) no tiene ninguno.
func mods_of(owner: String, data: GameData) -> Modifiers:
	if not ages.has(owner):
		if _neutral_mods == null or not _neutral_mods.is_for(data, "", 1, 0):
			_neutral_mods = Modifiers.build(data, "", 1, [])
		return _neutral_mods
	var m: Modifiers = _mods.get(owner)
	var civ: String = civ_of(owner)
	var age: int = age_of(owner)
	var n: int = techs_of(owner).size()
	var choices: Array[String] = choice_ids(owner)
	var hunt_level: int = data.hunt_level(civ, int(hunt_points.get(owner, 0)))
	if hunt_level > 0:
		choices.append("hunt_level:%d" % hunt_level)
	if m == null or not m.is_for(data, civ, age, n, choices):
		m = Modifiers.build(data, civ, age, techs_of(owner), choices)
		_mods[owner] = m
	return m


## Elecciones que dan efectos a `owner`, por edad: dinastías y ventajas de sus monumentos.
func choice_ids(owner: String) -> Array[String]:
	var out: Array[String] = []
	for choices: Dictionary in [dynasty_choices.get(owner, {}), advantages.get(owner, {})]:
		var by_age: Array = choices.keys()
		by_age.sort()
		for age in by_age:
			out.append(String(choices[age]))
	for id in viziers.get(owner, []):
		out.append(String(id))
	return out


## Pone las estadísticas finales (civilización, mejoras y edad) a todas las unidades vivas de `owner`.
func refresh_units(owner: String, data: GameData) -> void:
	var m: Modifiers = mods_of(owner, data)
	for u: Unit in units.values():
		if u.owner == owner and not u.dead:
			m.apply_to_unit(u)


func progress_to_dict() -> Dictionary:
	var out: Dictionary = {}
	for who in ["player", "rival"]:
		var p: Dictionary = {}
		if age_of(who) != 1:
			p["age"] = age_of(who)
		if civ_of(who) != "":
			p["civ"] = civ_of(who)
		if not techs_of(who).is_empty():
			p["techs"] = techs_of(who).duplicate()
		if not dynasty_choices.get(who, {}).is_empty():
			p["dynasty_choices"] = dynasty_choices[who].duplicate()
		if not advantages.get(who, {}).is_empty():
			p["advantages"] = advantages[who].duplicate()
		if int(hunt_points.get(who, 0)) > 0:
			p["hunt_points"] = int(hunt_points[who])
		if int(relics_held.get(who, 0)) > 0:
			p["relics_held"] = int(relics_held[who])
		if int(troops_made.get(who, 0)) > 0:
			p["troops_made"] = int(troops_made[who])
		if not viziers.get(who, []).is_empty():
			p["viziers"] = viziers[who].duplicate()
		if work_split.has(who):
			p["work_split"] = work_split[who].duplicate()
		if pending_dynasty.has(who):
			p["pending_dynasty"] = int(pending_dynasty[who])
		var frac: Dictionary = gather_frac.get(who, {})
		var nonzero: Dictionary = {}
		for t in frac:
			if int(frac[t]) != 0:
				nonzero[t] = int(frac[t])
		if not nonzero.is_empty():
			p["gather_frac"] = nonzero
		if not p.is_empty():
			out[who] = p
	return out


func progress_from_dict(d: Dictionary) -> void:
	for who in ["player", "rival"]:
		var p: Dictionary = d.get(who, {})
		ages[who] = int(p.get("age", 1))
		civs[who] = String(p.get("civ", ""))
		var list: Array = []
		for t in p.get("techs", []):
			list.append(String(t))
		techs[who] = list
		dynasty_choices[who] = p.get("dynasty_choices", {}).duplicate()
		advantages[who] = p.get("advantages", {}).duplicate()
		hunt_points[who] = int(p.get("hunt_points", 0))
		relics_held[who] = int(p.get("relics_held", 0))
		troops_made[who] = int(p.get("troops_made", 0))
		viziers[who] = p.get("viziers", []).duplicate()
		work_split.erase(who)
		if p.has("work_split"):
			work_split[who] = {}
			for t in p["work_split"]:
				work_split[who][String(t)] = int(p["work_split"][t])
		if p.has("pending_dynasty"):
			pending_dynasty[who] = int(p["pending_dynasty"])
		else:
			pending_dynasty.erase(who)
		var frac: Dictionary = {}
		for t in p.get("gather_frac", {}):
			frac[String(t)] = int(p["gather_frac"][t])
		gather_frac[who] = frac
	_mods.clear()


## Copia profunda del progreso de los jugadores (para el plan de resolución).
func copy_progress_to(other: GameState) -> void:
	other.ages = ages.duplicate()
	other.civs = civs.duplicate()
	other.techs = techs.duplicate(true)
	other.work_split = work_split.duplicate(true)
	other.dynasty_choices = dynasty_choices.duplicate(true)
	other.advantages = advantages.duplicate(true)
	other.hunt_points = hunt_points.duplicate()
	other.relics = relics.duplicate()
	other.treasures = treasures.duplicate(true)
	other.relics_held = relics_held.duplicate()
	other.troops_made = troops_made.duplicate()
	other.viziers = viziers.duplicate(true)
	other.pending_dynasty = pending_dynasty.duplicate()
	other.gather_frac = gather_frac.duplicate(true)
	other._mods.clear()


func to_dict() -> Dictionary:
	var out: Dictionary = {
		"version": SAVE_VERSION,
		"turn": turn,
		"seed": seed,
		"map": map.to_dict(),
		"player": {
			"stocks": stocks.duplicate(),
			"unit_ids": _sorted_ids(units),
			"building_ids": _sorted_ids(buildings),
		},
		"rival": {"stocks": rival_stocks.duplicate()},
		"next_id": next_id,
		"units": _dicts(units),
		"buildings": _dicts(buildings),
		"resources": _dicts(resources),
	}
	out["ai_difficulty"] = ai_difficulty
	out["winner"] = winner
	out["stats"] = stats.duplicate(true)
	if not relics.is_empty():
		out["relics"] = relics.map(func(p: Vector2i) -> Array: return [p.x, p.y])
	if not treasures.is_empty():
		out["treasures"] = treasures.map(func(t: Dictionary) -> Array: return [t["pos"].x, t["pos"].y, t["type"], t["amount"]] + t.get("taken", []))
	if not strikes.is_empty():
		out["strikes"] = strikes.map(func(ev: Dictionary) -> Dictionary:
			return ev.merged({"from": [ev["from"].x, ev["from"].y], "to": [ev["to"].x, ev["to"].y]}, true))
	if not ai_memory.is_empty():
		out["ai_memory"] = ai_memory.duplicate(true)
	if not world_events.is_empty():
		out["world_events"] = world_events.duplicate()
	var progress: Dictionary = progress_to_dict()
	if not progress.is_empty():
		out["progress"] = progress
	if vision != null:
		out["vision"] = vision.to_dict()
	if rival_vision != null:
		out["rival_vision"] = rival_vision.to_dict()
	return out


## `data` es opcional: si falta, se carga de res://data para recalcular visión y migrar ids de civilización.
## Devuelve null si el guardado es incompatible.
static func from_dict(d: Dictionary, data: GameData = null) -> GameState:
	var save_version: int = int(d.get("version", 1))
	if not supports_save_version(save_version):
		return null
	var s := GameState.new()
	s.turn = int(d["turn"])
	s.seed = int(d["seed"])
	s.map = GameMap.from_dict(d["map"])
	for t in d["player"]["stocks"]:
		s.stocks[t] = int(d["player"]["stocks"][t])
	for t in d.get("rival", {}).get("stocks", {}):
		s.rival_stocks[t] = int(d["rival"]["stocks"][t])
	s.next_id = int(d["next_id"])
	for p in d.get("relics", []):
		s.relics.append(Vector2i(int(p[0]), int(p[1])))
	for t in d.get("treasures", []):
		s.treasures.append({"pos": Vector2i(int(t[0]), int(t[1])), "type": String(t[2]), "amount": int(t[3])})
		if t.size() > 4:
			s.treasures[-1]["taken"] = (t as Array).slice(4)
	for e: Dictionary in d.get("strikes", []):
		var ev: Dictionary = e.duplicate()
		for key in ["from", "to"]:
			ev[key] = Vector2i(int(e[key][0]), int(e[key][1]))
		for key in ["attacker_id", "victim_id", "building_id", "damage", "step"]:
			if e.has(key):
				ev[key] = int(e[key])
		s.strikes.append(ev)
	s.ai_difficulty = String(d.get("ai_difficulty", "normal"))
	s.winner = String(d.get("winner", ""))
	s.progress_from_dict(d.get("progress", {}))
	for who in ["player", "rival"]:
		var st: Dictionary = d.get("stats", {}).get(who, {})
		for k in ["produced", "lost", "killed"]:
			s.stats[who][k] = int(st.get(k, 0))
		for t in st.get("gathered", {}):
			s.stats[who]["gathered"][t] = int(st["gathered"][t])
	var mem: Dictionary = d.get("ai_memory", {})
	if not mem.is_empty():
		var ids: Array = []
		for i in mem.get("wave_ids", []):
			ids.append(int(i))
		s.ai_memory = {"wave_active": bool(mem.get("wave_active", false)), "wave_ids": ids,
			"wave_start": int(mem.get("wave_start", 0)), "wave_number": int(mem.get("wave_number", 0))}
		if mem.has("threat_since"):
			s.ai_memory["threat_since"] = int(mem["threat_since"])
	for event_id in d.get("world_events", []):
		s.world_events.append(String(event_id))
	for u in d["units"]:
		var unit: Unit = Unit.from_dict(u)
		s.units[unit.id] = unit
	for b in d["buildings"]:
		var building: Building = Building.from_dict(b)
		s.buildings[building.id] = building
	for r in d["resources"]:
		var node: ResourceNode = ResourceNode.from_dict(r)
		s.resources[node.id] = node
	s.rebuild_occupancy()
	if data == null:
		data = GameData.new()
		data.load_all()
	s._refund_queued_ages()
	s._migrate_civilizations(data)
	if d.has("vision"):
		s.vision = Vision.from_dict(d["vision"])
	else:
		s.vision = Vision.create(s.map.width, s.map.height)
	if d.has("rival_vision"):
		s.rival_vision = Vision.from_dict(d["rival_vision"])
	s.update_visions(data)
	return s


## Los guardados de antes de los monumentos pueden traer un avance de edad en la cola del centro urbano: se devuelve lo
## pagado para que el jugador levante el monumento.
func _refund_queued_ages() -> void:
	for b: Building in buildings.values():
		for i in range(b.queue.size() - 1, -1, -1):
			if not b.queue[i].has("age"):
				continue
			var stock: Dictionary = stocks_of(b.owner)
			for t in b.queue[i]["cost"]:
				stock[t] = int(stock.get(t, 0)) + int(b.queue[i]["cost"][t])
			b.queue.remove_at(i)


## Convierte civilizaciones antiguas/desconocidas y recalcula sus bonos sin alterar la proporción de daño.
func _migrate_civilizations(data: GameData) -> void:
	var changed: Array[String] = []
	for who in ["player", "rival"]:
		var old_id: String = civ_of(who)
		var new_id: String = data.migrate_civ_id(old_id)
		if old_id != new_id:
			civs[who] = new_id
			changed.append(who)
	if changed.is_empty():
		return
	_mods.clear()
	for who in changed:
		var mods: Modifiers = mods_of(who, data)
		for building: Building in buildings.values():
			if building.owner != who:
				continue
			var old_max: int = maxi(building.max_hp, 1)
			var health_ratio: float = float(building.hp) / float(old_max)
			building.max_hp = mods.building_hp(building.kind, data.max_hp(building.kind))
			building.hp = clampi(int(round(health_ratio * building.max_hp)), 0, building.max_hp)
		refresh_units(who, data)


static func _sorted_ids(entities: Dictionary) -> Array:
	var ids: Array = entities.keys()
	ids.sort()
	return ids


static func _dicts(entities: Dictionary) -> Array:
	var out: Array = []
	for id in _sorted_ids(entities):
		out.append(entities[id].to_dict())
	return out
