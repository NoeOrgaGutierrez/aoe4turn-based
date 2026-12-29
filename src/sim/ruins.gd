class_name Ruins
extends RefCounted
## Ruinas propias: se reparan o se quitan. Repararlas las vuelve una obra con el coste y el trabajo de `repair`
## (`data/game_config.json`), que sigue las reglas de cualquier obra; quitarlas deja libre el terreno en el momento.


## Lo que cuesta reparar `b` a su dueño: su parte del coste de construirlo, redondeada hacia arriba.
static func repair_cost(state: GameState, data: GameData, b: Building) -> Dictionary:
	var cost: Dictionary = state.mods_of(b.owner, data).building_cost(b.kind)
	for t in cost:
		cost[t] = ceili(float(cost[t]) * data.repair_cost_mult())
	return cost


## Turnos de trabajo de un aldeano que cuesta reparar un edificio de `kind`.
static func repair_effort(data: GameData, kind: String) -> int:
	return maxi(ceili(float(data.build_effort(kind)) * data.repair_effort_mult()), 1)


## Motivo por el que no se puede reparar `b`: "" si se puede, o "resolving", "not_ruined", "monument", "max_owned", "enemies_near",
## "sheltering", "cannot_work", "no_resources".
static func can_repair(state: GameState, data: GameData, b: Building, resolving: bool = false) -> String:
	if resolving:
		return "resolving"
	if not b.is_ruined():
		return "not_ruined"
	if data.is_monument(b.kind):
		return "monument" # terminado ya dio su ventaja; a medias, se levanta otro
	if data.max_owned(b.kind) > 0 and Building.owned_count(state, b.owner, b.kind) >= data.max_owned(b.kind):
		return "max_owned"
	if enemies_near(state, data, b.owner, func(p: Vector2i) -> int: return Defensas.footprint_distance(p, b)):
		return "enemies_near"
	if state.sheltering.has(b.owner):
		return "sheltering"
	if WorkSplit.villagers(state, b.owner).is_empty():
		return "cannot_work"
	var cost: Dictionary = repair_cost(state, data, b)
	var stocks: Dictionary = state.stocks_of(b.owner)
	for t in cost:
		if int(stocks.get(t, 0)) < int(cost[t]):
			return "no_resources"
	return ""


## ¿Hay tropas enemigas de `who` a `repair_enemy_radius` o menos? `distance` mide desde la casilla de cada una. Cuentan aunque no las
## vea: quien ha tirado un edificio suele quedarse encima, y al caer se deja de ver.
static func enemies_near(state: GameState, data: GameData, who: String, distance: Callable) -> bool:
	for u: Unit in state.units.values():
		if not u.dead and data.is_military(u.kind) and u.owner != Unit.OWNER_NEUTRAL and not state.allied(u.owner, who) \
				and int(distance.call(u.pos)) <= data.repair_enemy_radius():
			return true
	return false


## Paga y convierte las ruinas en obra. false si `can_repair` lo rechaza.
static func repair(state: GameState, data: GameData, b: Building, resolving: bool = false) -> bool:
	if can_repair(state, data, b, resolving) != "":
		return false
	var cost: Dictionary = repair_cost(state, data, b)
	var stocks: Dictionary = state.stocks_of(b.owner)
	for t in cost:
		stocks[t] = int(stocks.get(t, 0)) - int(cost[t])
	b.paid = cost
	b.repairing = true
	b.complete = false
	b.effort = repair_effort(data, b.kind)
	b.progress = 0
	b.waiting.clear()
	b.relocate_remaining = 0
	b.init_hp(data, state.mods_of(b.owner, data))
	return true


## Deja de reparar: vuelve a ser ruinas.
static func stop_repair(b: Building) -> void:
	b.repairing = false
	b.complete = true
	b.hp = 0
	b.progress = 0
	b.crew = -1


## Quita las ruinas del mapa y libera su terreno. No devuelve nada. false si no son ruinas.
static func clear(state: GameState, b: Building, resolving: bool = false) -> bool:
	if resolving or not b.is_ruined():
		return false
	if b.kind == "town_center":
		state.lost_center[b.owner] = true
	state.buildings.erase(b.id)
	var vision: Vision = state.vision_of(b.owner)
	if vision != null:
		vision.seen_buildings.erase(b.id)
	state.rebuild_occupancy()
	Defensas.reset_paths(state)
	return true
