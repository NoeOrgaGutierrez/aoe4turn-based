class_name Refuge
extends RefCounted
## Aldeanos a salvo: con el aviso dado (`GameState.sheltering`), todos los de un jugador van al centro urbano más cercano
## (`shelters` en `data/buildings.json`) y se meten dentro (`Building.inside`). Dentro no están en el mapa: ni se ven, ni
## trabajan, ni les pegan. Al quitar el aviso salen al resolver el turno y vuelven a lo suyo. Determinista.


## Edificios en pie de `who` donde caben aldeanos, por id.
static func places(state: GameState, data: GameData, who: String) -> Array[Building]:
	var out: Array[Building] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if b.owner == who and _open(data, b):
			out.append(b)
	return out


static func _open(data: GameData, b: Building) -> bool:
	return b.complete and not b.is_ruined() and data.shelters(b.kind)


## Aldeanos de `who` que están dentro de algún edificio.
static func count_inside(state: GameState, who: String) -> int:
	var n: int = 0
	for b: Building in state.buildings.values():
		if b.owner == who:
			n += b.inside.size()
	return n


## Manda a cada aldeano de `who` al refugio más cercano (empate: id menor) y apunta en `changed` los que cambian. Si no queda
## ninguno en pie, se acaba el aviso.
static func assign(state: GameState, data: GameData, who: String, changed: Array[int]) -> void:
	var open: Array[Building] = places(state, data, who)
	if open.is_empty():
		state.sheltering.erase(who)
		cancel(state, who)
		return
	for u in WorkSplit.villagers(state, who):
		var best: Building = open[0]
		for b in open:
			if Defensas.footprint_distance(u.pos, b) < Defensas.footprint_distance(u.pos, best):
				best = b
		if _going(u) and u.order.target_building_id == best.id:
			continue
		var o := Order.new()
		o.auto = true
		o.type = Order.TYPE_SHELTER
		o.target_building_id = best.id
		o.target_pos = best.origin
		HandWork.pause(state, u)
		u.order = o
		u.path.clear()
		u.state = Unit.State.MOVING_TO_TARGET
		changed.append(u.id)


## Los que iban de camino se quedan sin orden (el reparto les da trabajo).
static func cancel(state: GameState, who: String) -> void:
	for u in WorkSplit.villagers(state, who):
		if _going(u):
			WorkSplit._stop(u)


## Aldeanos de `who` que van de camino.
static func on_the_way(state: GameState, who: String) -> int:
	return WorkSplit.villagers(state, who).filter(_going).size()


static func _going(u: Unit) -> bool:
	return not u.is_idle() and u.order.type == Order.TYPE_SHELTER


## Tras los golpes: los que siguen vivos y han llegado a la puerta entran, y dejan lo que llevaran. Eventos: deposited, sheltered.
static func enter(state: GameState, data: GameData, occupied: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = state.units[id]
		if u.dead or not _going(u):
			continue
		var b: Building = state.buildings.get(u.order.target_building_id)
		if b == null or b.owner != u.owner or not _open(data, b) or not b.is_adjacent(u.pos):
			continue
		if u.carry_amount > 0 and state.mods_of(u.owner, data).accepts_type(b.kind, u.carry_type):
			var stocks: Dictionary = state.stocks_of(u.owner)
			stocks[u.carry_type] = int(stocks.get(u.carry_type, 0)) + u.carry_amount
			out.append({"type": "deposited", "unit_id": id, "resource_type": u.carry_type, "amount": u.carry_amount, "pos": u.pos})
			u.carry_amount = 0
			u.carry_type = ""
		WorkSplit._stop(u)
		state.units.erase(id)
		occupied[u.pos] = int(occupied.get(u.pos, 0)) - 1
		b.inside.append(u)
		out.append({"type": "sheltered", "unit_id": id, "building_id": b.id, "pos": u.pos, "kind": u.kind, "owner": u.owner})
	return out


## Salen los que ya no tienen por qué estar dentro: sin aviso (al empezar a resolver) o con el edificio en ruinas (tras los
## golpes). Quien no tiene hueco fuera lo intenta el turno siguiente. Eventos: came_out.
static func leave(state: GameState, occupied: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if state.sheltering.has(b.owner) and not b.is_ruined():
			continue
		while not b.inside.is_empty():
			var cell: Vector2i = TurnResolver._spawn_cell(state, b, occupied)
			if cell == Pathfinder.NO_CELL:
				break
			var u: Unit = b.inside.pop_front()
			u.pos = cell
			u.steps_moved_this_turn = 0
			state.units[u.id] = u
			occupied[cell] = int(occupied.get(cell, 0)) + 1
			out.append({"type": "came_out", "unit_id": u.id, "building_id": b.id, "pos": cell})
	return out
