class_name Squads
extends RefCounted
## Escuadras (`docs/diseño/unidades.md`): las tropas se reclutan, se mueven y luchan de `squad` en `squad` figuras (`data/units.json`)
## como una sola unidad con una vida común, y cabe una por casilla. Los aldeanos, exploradores y comerciantes van sueltos, hasta
## `tile_capacity` por casilla, y no estorban a las tropas ni las tropas a ellos.

## Lo que suma una escuadra al recuento de su casilla (casilla -> total); un civil suma 1.
const LOAD := 1000


## ¿Está llena una casilla con recuento `n` para quien pide `room`? `LOAD`: una escuadra; si no, un civil y cuántos caben.
static func full(n: int, room: int) -> bool:
	return n >= LOAD if room == LOAD else n % LOAD >= room


## Hueco que pide una unidad de tipo `kind`.
static func room_of(data: GameData, kind: String) -> int:
	return LOAD if data.is_military(kind) else data.tile_capacity()


## Soldados (figuras en pie) que suman `units`; un civil cuenta como uno.
static func men(units: Array[Unit]) -> int:
	var n: int = 0
	for u in units:
		n += u.figures()
	return n


## Guardados de antes de las escuadras: junta las tropas sueltas iguales, las más cercanas, sumando su vida; si no llegan, queda una
## escuadra a medias. Lo que estaba en cola se devuelve, porque pagó una sola figura.
static func gather(state: GameState, data: GameData) -> void:
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var lead: Unit = state.units.get(id)
		if lead == null or not data.is_military(lead.kind) or lead.dead:
			continue
		var size: int = data.squad(lead.kind)
		var mates: Array = ids.filter(func(o: int) -> bool:
			var u: Unit = state.units.get(o)
			return o > id and u != null and not u.dead and u.kind == lead.kind and u.owner == lead.owner)
		mates.sort_custom(func(a: int, b: int) -> bool:
			var da: int = TurnResolver._cheb(state.units[a].pos, lead.pos)
			var db: int = TurnResolver._cheb(state.units[b].pos, lead.pos)
			return da < db or (da == db and a < b))
		var hp: int = lead.hp
		for o in mates.slice(0, size - 1):
			hp += state.units[o].hp
			state.units.erase(o)
		lead.squad = size
		state.mods_of(lead.owner, data).apply_to_unit(lead)
		lead.hp = clampi(hp, 1, lead.max_hp)
	var taken: Dictionary = {}
	for id in ids:
		var u: Unit = state.units.get(id)
		if u == null or u.dead:
			continue
		var cell: Vector2i = u.pos
		if u.squad > 0 and full(int(taken.get(cell, 0)), LOAD) and not u.flying:
			cell = Pathfinder.nearest_with_room(state.map, u.pos, taken, LOAD, u.owner)
			if cell == Pathfinder.NO_CELL:
				cell = u.pos
			u.path.clear()
		u.pos = cell
		taken[cell] = int(taken.get(cell, 0)) + u.load()
	for b: Building in state.buildings.values():
		for i in range(b.queue.size() - 1, -1, -1):
			if b.queue[i].has("unit_kind") and data.squad(String(b.queue[i]["unit_kind"])) > 1:
				Building.cancel(state, b, i)
