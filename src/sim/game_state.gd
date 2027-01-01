class_name GameState
extends RefCounted
## Estado completo de la partida. Serializable (principio II).

## Versión del formato de guardado. 3: unidades por casillas (#190). 4: vida, bando y combate (#220).
## 5: segundo jugador (#222). 6: ganador y estadísticas (#223). 7: civilizaciones históricas (#273).
const SAVE_VERSION := 11
const MIGRATABLE_SAVE_VERSIONS: Array[int] = [6, 7, 8, 9, 10, SAVE_VERSION]

var turn: int = 1
var seed: int = 0
var map: GameMap = null
## Bandos posibles, por orden de plaza. El primero es quien crea la partida; `rival` se llama así desde que solo había dos.
const SEATS: Array[String] = [Unit.OWNER_PLAYER, Unit.OWNER_RIVAL, "p3", "p4", "p5", "p6", "p7", "p8"]
## Bandos de esta partida (de 1 a 8), por orden de plaza.
var players: Array[String] = [Unit.OWNER_PLAYER, Unit.OWNER_RIVAL]
## Los que ya han perdido, en el orden en que cayeron.
var eliminated: Array[String] = []
## Equipo (1 a 8) de cada bando; vacío = todos contra todos. Los del mismo número son aliados. Se asigna entero, no por partes.
var teams: Dictionary = {}:
	set(v):
		teams = v
		sides = {}
		var first: Dictionary = {} # equipo -> su primer bando
		for who in SEATS: # por orden de plaza, no el del diccionario: un guardado lo cambia
			if teams.has(who):
				sides[who] = first.get_or_add(teams[who], who)
		if map != null:
			map.sides = sides
## Bando -> el primero de su equipo (derivado de `teams`, no se guarda).
var sides: Dictionary = {}
## Bandos que lleva la máquina -> dificultad (clave de `data/ai.json`, `difficulties`).
var ai: Dictionary = {Unit.OWNER_RIVAL: "normal"}
## Color (html) y nombre elegidos por bando; sin entrada, los de `data/players.json`.
var colors: Dictionary = {}
var names: Dictionary = {}
## Reservas de cada bando por tipo (solo cambian al depositar, FR-012).
var stocks_by: Dictionary = {Unit.OWNER_PLAYER: _no_stock(), Unit.OWNER_RIVAL: _no_stock()}
## Las de los dos primeros bandos, con nombre propio.
var stocks: Dictionary:
	get: return stocks_by[Unit.OWNER_PLAYER]
	set(v): stocks_by[Unit.OWNER_PLAYER] = v
var rival_stocks: Dictionary:
	get: return stocks_by.get(Unit.OWNER_RIVAL, {})
	set(v): stocks_by[Unit.OWNER_RIVAL] = v
var next_id: int = 1
# Entidades por id.
var units: Dictionary = {}
var buildings: Dictionary = {}
var resources: Dictionary = {}
## Niebla de guerra y memoria de lo visto por cada bando (spec 007): lo que ve y recuerda él, nunca lo que ven los demás.
## Sin entrada en estados armados a mano.
var visions: Dictionary = {}
var vision: Vision:
	get: return visions.get(Unit.OWNER_PLAYER)
	set(v): _set_vision(Unit.OWNER_PLAYER, v)
var rival_vision: Vision:
	get: return visions.get(Unit.OWNER_RIVAL)
	set(v): _set_vision(Unit.OWNER_RIVAL, v)
## Memoria de cada IA (#222, parte 4): oleada en marcha (`wave_active`, `wave_ids`, `wave_start`) y cuántas ha lanzado
## (`wave_number`). Sin entrada = ninguna. Se guarda con la partida.
var ai_memories: Dictionary = {}
var ai_memory: Dictionary:
	get: return memory_of(Unit.OWNER_RIVAL)
	set(v): ai_memories[Unit.OWNER_RIVAL] = v
## Eventos de mundo ya materializados por edad; evita que reaparezcan tras guardar/cargar.
var world_events: Array[String] = []
## Opciones elegidas al crear la partida (`GameData.use_options`); vacío = las de siempre.
var options: Dictionary = {}
## Dificultad de la IA del segundo bando.
var ai_difficulty: String:
	get: return String(ai.get(Unit.OWNER_RIVAL, "normal"))
	set(v): ai[Unit.OWNER_RIVAL] = v
## Resultado de la partida (#223): "" = en juego, el bando que gana o "draw" (caen a la vez los últimos).
var winner: String = ""
## Estadísticas por jugador (#223): `gathered` (por tipo), `produced`, `lost` y `killed`. Se guardan con la partida.
var stats: Dictionary = {}
## Cómo iba cada jugador al acabar cada turno (`MatchHistory`), para el tablero final. Opcional al cargar.
var history: Dictionary = {}
## Solo en las partidas en tiempo real: el reloj y lo que hace cada unidad entre casilla y casilla. null = por turnos.
var rts: Rts = null
## Edad de cada jugador (1-6), civilización ("" = ninguna), mejoras investigadas (ids) y resto de recolección en
## milésimas por recurso (un multiplicador fraccionario no pierde cantidades). Ver `epocas.md`. Opcionales al
## cargar: un guardado sin ellos arranca en la edad 1, sin civilización ni mejoras.
var ages: Dictionary = {"player": 1, "rival": 1}
var civs: Dictionary = {"player": "", "rival": ""}
var techs: Dictionary = {"player": [], "rival": []}
## Aldeanos que cada jugador quiere en cada recurso (`WorkSplit`): bando -> {recurso: peso}. Sin entrada = sin reparto.
var work_split: Dictionary = {}
## Bandos que han mandado a sus aldeanos ponerse a salvo (`Refuge`): bando -> true.
var sheltering: Dictionary = {}
## Quien ha perdido un centro urbano que ya no está a su nombre (true): cuenta como que lo tuvo.
var lost_center: Dictionary = {}
## Elecciones de dinastía de China, indexadas por edad; una elección queda fijada por era.
var dynasty_choices: Dictionary = {"player": {}, "rival": {}}
## Edad que espera elección manual, si la hubiera.
var pending_dynasty: Dictionary = {}
## Ventajas de los monumentos terminados: jugador -> {"<edad>": id de `data/monuments.json`}.
var advantages: Dictionary = {"player": {}, "rival": {}}
## Oro ganado cazando: jugador -> puntos de su contador de recompensa (`hunt_levels`).
var hunt_points: Dictionary = {"player": 0, "rival": 0}
## Centro de la zona de inicio de cada jugador, en el orden de `players`, y su radio (vacío en guardados antiguos).
var starts: Array[Vector2i] = []
var start_radius: int = 0
## Casillas del mapa donde aún hay una reliquia.
var relics: Array[Vector2i] = []
## Centros de los lugares sagrados (`HolySites`). Se asigna entero, no por partes: reserva sus casillas en el mapa.
var holy_sites: Array[Vector2i] = []:
	set(v):
		holy_sites = v
		if map != null:
			map.reserved = {}
			for i in v.size():
				for c in HolySites.cells(v[i]):
					map.reserved[c] = i
## Tesoros por recoger (`Treasures`): {pos, type, amount}.
var treasures: Array[Dictionary] = []
## Envíos a aliados que esperan en un mercado a que los cargue un comerciante (`Trade`): {market, to, type, amount}.
var shipments: Array[Dictionary] = []
## Precios del mercado de cada jugador que no son los normales (`Exchange`): jugador -> recurso -> oro por lote.
var market_prices: Dictionary = {}
## Reliquias recogidas por cada jugador.
var relics_held: Dictionary = {"player": 0, "rival": 0}
## Tropas producidas por cada jugador: puntos para nombrar visires (`viziers`).
var troops_made: Dictionary = {"player": 0, "rival": 0}
## Visires nombrados por cada jugador, en orden.
var viziers: Dictionary = {"player": [], "rival": []}
var gather_frac: Dictionary = {"player": {}, "rival": {}}
## Caché de `Modifiers` por jugador (no se guarda): se reconstruye al cambiar civilización, edad o nº de mejoras.
var _mods: Dictionary = {}
## Lo que miraba cada uno al calcularse (`_mods_seen`): si no ha cambiado, no hace falta ni preguntarle.
var _mods_from: Dictionary = {}
var _neutral_mods: Modifiers = null

func _init() -> void:
	stats = {"player": GameState.new_stats(), "rival": GameState.new_stats()}


## Deja la partida con los `count` primeros bandos, sin nada hecho.
func set_player_count(count: int) -> void:
	players = SEATS.slice(0, clampi(count, 1, SEATS.size()))
	for table: Dictionary in [stocks_by, visions, ai_memories, ai, colors, names, ages, civs, techs, work_split, dynasty_choices,
			pending_dynasty, advantages, hunt_points, relics_held, troops_made, viziers, gather_frac, stats, history, _mods, sheltering, lost_center]:
		table.clear()
	eliminated.clear()
	teams = {}
	for who in players:
		stocks_by[who] = _no_stock()
		ages[who] = 1
		civs[who] = ""
		techs[who] = []
		dynasty_choices[who] = {}
		advantages[who] = {}
		hunt_points[who] = 0
		relics_held[who] = 0
		troops_made[who] = 0
		viziers[who] = []
		gather_frac[who] = {}
		stats[who] = GameState.new_stats()


## Bandos que siguen en juego.
func active_players() -> Array[String]:
	return players.filter(func(who: String) -> bool: return not eliminated.has(who))


## Quien representa al equipo de `who`: el primero de sus bandos, o él mismo si va solo.
func side_of(who: String) -> String:
	return sides.get(who, who)


## ¿Son el mismo bando o del mismo equipo? Los aliados no se atacan, comparten lo que ven y ganan juntos.
func allied(a: String, b: String) -> bool:
	return a == b or (not sides.is_empty() and sides.get(a, a) == sides.get(b, b))


## Equipos (bandos sueltos incluidos) que siguen en juego, cada uno por su representante.
func active_sides() -> Array[String]:
	var out: Array[String] = []
	for who in active_players():
		if not out.has(side_of(who)):
			out.append(side_of(who))
	return out


## El resultado visto por `me`: si gana un aliado, gana él.
func winner_for(me: String) -> String:
	return me if winner != "" and allied(winner, me) else winner


func color_of(who: String, data: GameData) -> Color:
	return Color.html(colors[who]) if colors.has(who) else data.player_color(who)


## Nombre que se enseña de un bando; con solo dos y sin nombre, «el rival».
func name_of(who: String, data: GameData) -> String:
	return String(names.get(who, data.player_name(who)))


## Final de un nombre para decir de quién es algo ajeno: «arquero del rival», «arquero de los franceses», «arquero de Ana».
func of_whom(who: String, data: GameData) -> String:
	if not players.has(who):
		return ""
	if not names.has(who):
		return " del rival"
	return " de los " + name_of(who, data).to_lower() if named_after_civ(who, data) else " de " + name_of(who, data)


## ¿Se llama como su pueblo («Franceses», «Franceses 2»)?
func named_after_civ(who: String, data: GameData) -> bool:
	return name_of(who, data).begins_with(data.civ_name(civ_of(who)))


func memory_of(who: String) -> Dictionary:
	if not ai_memories.has(who):
		ai_memories[who] = {}
	return ai_memories[who]


func _set_vision(who: String, v: Vision) -> void:
	if v == null:
		visions.erase(who)
	else:
		visions[who] = v


static func _no_stock() -> Dictionary:
	return {"food": 0, "wood": 0, "gold": 0, "stone": 0}


static func new_stats() -> Dictionary:
	return {"gathered": {"food": 0, "wood": 0, "gold": 0, "stone": 0}, "produced": 0, "lost": 0, "killed": 0}


static func supports_save_version(version: int) -> bool:
	return MIGRATABLE_SAVE_VERSIONS.has(version)


func new_id() -> int:
	var i: int = next_id
	next_id += 1
	return i


## Reservas del jugador `owner`; vacías para quien no es jugador (neutrales).
func stocks_of(owner: String) -> Dictionary:
	return stocks_by.get(owner, {})


## Niebla del jugador `owner`; null si no tiene (neutrales o estados sin niebla).
func vision_of(owner: String) -> Vision:
	return visions.get(owner)


## Recalcula la niebla de cada jugador que la tiene.
func update_visions(data: GameData) -> void:
	for v: Vision in visions.values():
		v.update(self, data)


func rebuild_occupancy() -> void:
	map.sides = sides
	map.rebuild_occupancy(resources, buildings)


## Edad (1-6) del jugador `owner`; 1 para quien no es jugador.
func age_of(owner: String) -> int:
	return int(ages.get(owner, 1))


## Nombre de un edificio en la edad de su dueño («Establo», «Base de blindados»).
func building_name(b: Building, data: GameData) -> String:
	return data.display_name(b.kind, age_of(b.owner))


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
	if m != null and m._data == data and _mods_seen(owner):
		return m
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
	_mods_from[owner] = [m, civ, age, n, hunt_points.get(owner, 0), dynasty_choices.get(owner, {}).duplicate(),
		advantages.get(owner, {}).duplicate(), viziers.get(owner, []).duplicate()]
	return m


## ¿Sigue todo como cuando se calcularon los efectos de `owner`? Es lo mismo que comprueba `Modifiers.is_for`, sin montar la lista de elecciones:
## se pregunta decenas de miles de veces por turno.
func _mods_seen(owner: String) -> bool:
	var seen: Array = _mods_from.get(owner, [])
	return not seen.is_empty() and seen[0] == _mods[owner] and seen[2] == ages[owner] and seen[3] == techs_of(owner).size() \
		and seen[1] == civ_of(owner) and seen[4] == hunt_points.get(owner, 0) and seen[5] == dynasty_choices.get(owner, {}) \
		and seen[6] == advantages.get(owner, {}) and seen[7] == viziers.get(owner, [])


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
	for b: Building in buildings.values():
		if b.owner == owner:
			for u in b.inside:
				m.apply_to_unit(u)


func progress_to_dict() -> Dictionary:
	var out: Dictionary = {}
	for who in players:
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
		if sheltering.has(who):
			p["sheltering"] = true
		if lost_center.has(who):
			p["lost_center"] = true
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
	for who in players:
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
		sheltering.erase(who)
		if bool(p.get("sheltering", false)):
			sheltering[who] = true
		lost_center.erase(who)
		if p.get("lost_center", false):
			lost_center[who] = true
		if p.has("pending_dynasty"):
			pending_dynasty[who] = int(p["pending_dynasty"])
		else:
			pending_dynasty.erase(who)
		var frac: Dictionary = {}
		for t in p.get("gather_frac", {}):
			frac[String(t)] = int(p["gather_frac"][t])
		gather_frac[who] = frac
	_mods.clear()


## Copia quién juega (y la niebla, compartida: los planes solo la leen).
func copy_players_to(other: GameState) -> void:
	other.players = players
	other.eliminated = eliminated
	other.teams = teams
	other.options = options
	other.ai = ai
	other.ai_memories = ai_memories
	other.stocks_by = stocks_by.duplicate(true)
	other.visions = visions.duplicate()
	other.shipments = shipments.duplicate(true)
	other.market_prices = market_prices.duplicate(true)


## Copia profunda del progreso de los jugadores (para el plan de resolución).
func copy_progress_to(other: GameState) -> void:
	copy_players_to(other)
	other.ages = ages.duplicate()
	other.civs = civs.duplicate()
	other.techs = techs.duplicate(true)
	other.work_split = work_split.duplicate(true)
	other.sheltering = sheltering.duplicate()
	other.lost_center = lost_center.duplicate()
	other.dynasty_choices = dynasty_choices.duplicate(true)
	other.advantages = advantages.duplicate(true)
	other.hunt_points = hunt_points.duplicate()
	other.relics = relics.duplicate()
	other.holy_sites = holy_sites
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
	if not history.is_empty():
		out["history"] = history.duplicate(true)
	if rts != null:
		out["rts"] = rts.to_dict()
	if not starts.is_empty():
		out["starts"] = starts.map(func(p: Vector2i) -> Array: return [p.x, p.y])
		out["start_radius"] = start_radius
	if not relics.is_empty():
		out["relics"] = relics.map(func(p: Vector2i) -> Array: return [p.x, p.y])
	if not holy_sites.is_empty():
		out["holy_sites"] = holy_sites.map(func(p: Vector2i) -> Array: return [p.x, p.y])
	if not treasures.is_empty():
		out["treasures"] = treasures.map(func(t: Dictionary) -> Array: return [t["pos"].x, t["pos"].y, t["type"], t["amount"]] + t.get("taken", []))
	if not market_prices.is_empty():
		out["market_prices"] = market_prices.duplicate(true)
	if not shipments.is_empty():
		out["shipments"] = shipments.duplicate(true)
	if not memory_of(Unit.OWNER_RIVAL).is_empty():
		out["ai_memory"] = ai_memory.duplicate(true)
	if players != ([Unit.OWNER_PLAYER, Unit.OWNER_RIVAL] as Array[String]):
		out["players"] = players.duplicate()
	if not eliminated.is_empty():
		out["eliminated"] = eliminated.duplicate()
	if not options.is_empty():
		out["options"] = options.duplicate()
	if not teams.is_empty():
		out["teams"] = teams.duplicate()
	if ai.keys() != [Unit.OWNER_RIVAL]:
		out["ai"] = ai.duplicate()
	if not colors.is_empty():
		out["colors"] = colors.duplicate()
	if not names.is_empty():
		out["names"] = names.duplicate()
	var more: Dictionary = {} # del tercero en adelante
	for who in players.slice(2):
		more[who] = {"stocks": stocks_by[who].duplicate(), "ai_memory": memory_of(who).duplicate(true)}
		if visions.has(who):
			more[who]["vision"] = visions[who].to_dict()
	if not more.is_empty():
		out["more_players"] = more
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
	if d.has("players"):
		s.set_player_count((d["players"] as Array).size())
	for who in d.get("eliminated", []):
		s.eliminated.append(String(who))
	var saved_teams: Dictionary = {}
	for who in d.get("teams", {}):
		saved_teams[String(who)] = int(d["teams"][who])
	s.teams = saved_teams
	for who in d.get("colors", {}):
		s.colors[String(who)] = String(d["colors"][who])
	for who in d.get("names", {}):
		s.names[String(who)] = String(d["names"][who])
	var more: Dictionary = d.get("more_players", {})
	var stocks_saved: Dictionary = {Unit.OWNER_PLAYER: d["player"], Unit.OWNER_RIVAL: d.get("rival", {})}
	stocks_saved.merge(more)
	for who in s.players:
		for t in stocks_saved.get(who, {}).get("stocks", {}):
			s.stocks_by[who][t] = int(stocks_saved[who]["stocks"][t])
	s.next_id = int(d["next_id"])
	for p in d.get("starts", []):
		s.starts.append(Vector2i(int(p[0]), int(p[1])))
	s.start_radius = int(d.get("start_radius", 0))
	for p in d.get("relics", []):
		s.relics.append(Vector2i(int(p[0]), int(p[1])))
	var holy: Array[Vector2i] = []
	for p in d.get("holy_sites", []):
		holy.append(Vector2i(int(p[0]), int(p[1])))
	s.holy_sites = holy
	for t in d.get("treasures", []):
		s.treasures.append({"pos": Vector2i(int(t[0]), int(t[1])), "type": String(t[2]), "amount": int(t[3])})
		if t.size() > 4:
			s.treasures[-1]["taken"] = (t as Array).slice(4)
	for who: String in d.get("market_prices", {}):
		s.market_prices[who] = {}
		for type: String in d["market_prices"][who]:
			s.market_prices[who][type] = int(d["market_prices"][who][type])
	for e in d.get("shipments", []):
		s.shipments.append({"market": int(e["market"]), "to": String(e["to"]), "type": String(e["type"]), "amount": int(e["amount"])})
	if d.has("ai"):
		s.ai.clear()
		for who in d["ai"]:
			s.ai[String(who)] = String(d["ai"][who])
	else:
		s.ai_difficulty = String(d.get("ai_difficulty", "normal"))
	s.winner = String(d.get("winner", ""))
	s.progress_from_dict(d.get("progress", {}))
	for who in s.players:
		var st: Dictionary = d.get("stats", {}).get(who, {})
		for k in ["produced", "lost", "killed"]:
			s.stats[who][k] = int(st.get(k, 0))
		for t in st.get("gathered", {}):
			s.stats[who]["gathered"][t] = int(st["gathered"][t])
		if d.get("history", {}).has(who):
			s.history[who] = MatchHistory.from_saved(d["history"][who])
	var memories: Dictionary = {Unit.OWNER_RIVAL: d.get("ai_memory", {})}
	for who in more:
		memories[who] = more[who].get("ai_memory", {})
	for who in memories:
		if not memories[who].is_empty():
			s.ai_memories[who] = _memory_from(memories[who])
	for event_id in d.get("world_events", []):
		s.world_events.append(String(event_id))
	if data == null:
		data = GameData.new()
		data.load_all()
	for u in d["units"]:
		if String(u["owner"]) == Unit.OWNER_NEUTRAL: # saqueadores y lobos de partidas anteriores: ya no existen
			continue
		if not data.units.has(String(u["kind"])): # general y carro de suministros, igual
			continue
		var unit: Unit = Unit.from_dict(u)
		s.units[unit.id] = unit
	for b in d["buildings"]:
		if not data.buildings.has(String(b["kind"])): # recursos raros de partidas anteriores
			continue
		var building: Building = Building.from_dict(b)
		s.buildings[building.id] = building
	for r in d["resources"]:
		var node: ResourceNode = ResourceNode.from_dict(r)
		s.resources[node.id] = node
	s.rebuild_occupancy()
	s.options = data.use_options(d.get("options", {}))
	s._refund_queued_ages()
	s._migrate_civilizations(data, save_version < 11) # hasta la 10 había armadura y menos vida
	if save_version < 8:
		s._grant_evolutions(data)
	if save_version < 10: # aldeanos sueltos y con reparto automático, que ahora solo usa la máquina
		Squads.gather(s, data, save_version < 9)
		for who: String in s.work_split.keys():
			if not s.ai.has(who):
				s.work_split.erase(who)
	if d.has("vision"):
		s.vision = Vision.from_dict(d["vision"])
	else:
		s.vision = Vision.create(s.map.width, s.map.height)
	if d.has("rival_vision"):
		s.rival_vision = Vision.from_dict(d["rival_vision"])
	for who in more:
		if more[who].has("vision"):
			s.visions[who] = Vision.from_dict(more[who]["vision"])
	for who in s.players:
		var known: Vision = s.vision_of(who)
		if known != null:
			for id: int in known.seen_buildings.keys():
				if not data.buildings.has(String(known.seen_buildings[id]["kind"])): # recursos raros
					known.seen_buildings.erase(id)
	s.update_visions(data)
	if d.has("rts"):
		s.rts = Rts.from_dict(d["rts"], s, data)
	return s


## La memoria de la IA leída de un guardado: JSON devuelve decimales y aquí todos los números son enteros.
static func _memory_from(value: Variant) -> Variant:
	match typeof(value):
		TYPE_FLOAT:
			return int(value)
		TYPE_ARRAY:
			return (value as Array).map(_memory_from)
		TYPE_DICTIONARY:
			var out: Dictionary = {}
			for key in value:
				out[key] = _memory_from(value[key])
			return out
	return value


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


## Convierte civilizaciones antiguas/desconocidas y recalcula sus bonos sin alterar la proporción de daño. Con `all`, la vida de todos.
func _migrate_civilizations(data: GameData, all: bool = false) -> void:
	var changed: Array[String] = []
	for who in players:
		var old_id: String = civ_of(who)
		var new_id: String = data.migrate_civ_id(old_id)
		if old_id != new_id:
			civs[who] = new_id
		if all or old_id != new_id:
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


## Los guardados de antes de las evoluciones daban cada tropa solo con la edad: se dan por hechas las de su edad.
func _grant_evolutions(data: GameData) -> void:
	for who in players:
		for id in data.tech_ids():
			if data.tech_unit(id) != "" and data.tech_age(id) <= age_of(who) and not has_tech(who, id):
				techs[who].append(id)
				Progress.evolve(self, data, who, data.tech_unit(id))


static func _sorted_ids(entities: Dictionary) -> Array:
	var ids: Array = entities.keys()
	ids.sort()
	return ids


static func _dicts(entities: Dictionary) -> Array:
	var out: Array = []
	for id in _sorted_ids(entities):
		out.append(entities[id].to_dict())
	return out
