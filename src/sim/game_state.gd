class_name GameState
extends RefCounted
## Estado completo de la partida. Serializable (principio II).

## Versión del formato de guardado. 2: posiciones continuas (spec 165).
const SAVE_VERSION := 2

var turn: int = 1
var seed: int = 0
var map: GameMap = null
## Reservas del jugador por tipo (solo cambian al depositar, FR-012).
var stocks: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
var next_id: int = 1
# Entidades por id.
var units: Dictionary = {}
var buildings: Dictionary = {}
var resources: Dictionary = {}
## Niebla de guerra y memoria de lo visto (spec 007). null en estados armados a mano.
var vision: Vision = null


func new_id() -> int:
	var i: int = next_id
	next_id += 1
	return i


func rebuild_occupancy() -> void:
	map.rebuild_occupancy(resources, buildings)
	_push_out_units()


## Un edificio nuevo sobre una unidad la aparta al punto libre más cercano (spec 165, FR-009); su
## ruta cacheada se descarta. Orden de id ascendente; las demás unidades cuentan como círculos.
func _push_out_units() -> void:
	var ids: Array = units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = units[id]
		var nav: NavGrid = map.nav(u.radius)
		if nav.point_clear(u.pos):
			continue
		var others: Array = []
		for oid in ids:
			if oid != id:
				var o: Unit = units[oid]
				others.append(Vector3(o.pos.x, o.pos.y, o.radius))
		var p: Vector2 = nav.nearest_free(u.pos, others)
		if p != NavGrid.NO_POINT:
			u.pos = p
			u.path.clear()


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
		"next_id": next_id,
		"units": _dicts(units),
		"buildings": _dicts(buildings),
		"resources": _dicts(resources),
	}
	if vision != null:
		out["vision"] = vision.to_dict()
	return out


## `data` es opcional: si falta, se carga de res://data para recalcular la visión.
static func from_dict(d: Dictionary, data: GameData = null) -> GameState:
	if int(d.get("version", 1)) < 2:
		d = _migrate_v1(d)
	var s := GameState.new()
	s.turn = int(d["turn"])
	s.seed = int(d["seed"])
	s.map = GameMap.from_dict(d["map"])
	if data == null:
		data = GameData.new()
		data.load_all()
	s.map.apply_config(data)
	for t in d["player"]["stocks"]:
		s.stocks[t] = int(d["player"]["stocks"][t])
	s.next_id = int(d["next_id"])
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
	if d.has("vision"):
		s.vision = Vision.from_dict(d["vision"])
	else:
		s.vision = Vision.create(s.map.width, s.map.height)
	s.vision.update(s, data)
	return s


## Guardado v1 (casillas enteras) → v2 (posiciones continuas, FR-018): `pos` y el destino de
## las órdenes de mover pasan al centro de la casilla y las rutas se recalculan.
static func _migrate_v1(d: Dictionary) -> Dictionary:
	var out: Dictionary = d.duplicate(true)
	for u: Dictionary in out["units"]:
		u["pos"] = [float(u["pos"][0]) + 0.5, float(u["pos"][1]) + 0.5]
		u["path"] = []
		var o: Variant = u["order"]
		if o != null and String(o["type"]) == Order.TYPE_MOVE:
			o["target_pos"] = [float(o["target_pos"][0]) + 0.5, float(o["target_pos"][1]) + 0.5]
	out["version"] = SAVE_VERSION
	return out


static func _sorted_ids(entities: Dictionary) -> Array:
	var ids: Array = entities.keys()
	ids.sort()
	return ids


static func _dicts(entities: Dictionary) -> Array:
	var out: Array = []
	for id in _sorted_ids(entities):
		out.append(entities[id].to_dict())
	return out
