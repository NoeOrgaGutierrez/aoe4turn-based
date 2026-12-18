class_name GameState
extends RefCounted
## Estado completo de la partida. Serializable (principio II).

## Versión del formato de guardado. 3: unidades por casillas (#190). 4: vida, bando y combate (#220).
## 5: segundo jugador (#222): dueño de los edificios, reservas y niebla del rival. 6: ganador y estadísticas (#223).
## Los guardados anteriores no se cargan.
const SAVE_VERSION := 6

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
## Dificultad de la IA del rival (#222, parte 5): clave de `data/ai.json` (`difficulties`). Se guarda con la partida.
var ai_difficulty: String = "normal"
## Resultado de la partida (#223): "" = en juego, "player", "rival" o "draw" (los dos eliminados a la vez).
var winner: String = ""
## Estadísticas por jugador (#223): `gathered` (por tipo), `produced`, `lost` y `killed`. Se guardan con la partida.
var stats: Dictionary = {}


func _init() -> void:
	stats = {"player": GameState.new_stats(), "rival": GameState.new_stats()}


static func new_stats() -> Dictionary:
	return {"gathered": {"food": 0, "wood": 0, "gold": 0, "stone": 0}, "produced": 0, "lost": 0, "killed": 0}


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
	if not ai_memory.is_empty():
		out["ai_memory"] = ai_memory.duplicate(true)
	if vision != null:
		out["vision"] = vision.to_dict()
	if rival_vision != null:
		out["rival_vision"] = rival_vision.to_dict()
	return out


## `data` es opcional: si falta, se carga de res://data para recalcular la visión.
## Devuelve null si el guardado es de una versión anterior (movimiento libre).
static func from_dict(d: Dictionary, data: GameData = null) -> GameState:
	if int(d.get("version", 1)) != SAVE_VERSION:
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
	s.ai_difficulty = String(d.get("ai_difficulty", "normal"))
	s.winner = String(d.get("winner", ""))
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
	if d.has("vision"):
		s.vision = Vision.from_dict(d["vision"])
	else:
		s.vision = Vision.create(s.map.width, s.map.height)
	if d.has("rival_vision"):
		s.rival_vision = Vision.from_dict(d["rival_vision"])
	s.update_visions(data)
	return s


static func _sorted_ids(entities: Dictionary) -> Array:
	var ids: Array = entities.keys()
	ids.sort()
	return ids


static func _dicts(entities: Dictionary) -> Array:
	var out: Array = []
	for id in _sorted_ids(entities):
		out.append(entities[id].to_dict())
	return out
