class_name Squads
extends RefCounted
## Escuadras (`docs/diseño/unidades.md`): las tropas se reclutan, se mueven y luchan de `squad` en `squad` figuras (`data/units.json`)
## como una sola unidad con una vida común, y los aldeanos trabajan en grupos de cuatro. En una casilla cabe una sola unidad, sea la
## que sea; las propias se atraviesan al andar.

## ¿Está llena una casilla con `n` unidades?
static func full(n: int) -> bool:
	return n >= 1


## Figuras en pie que suman `units`.
static func men(units: Array[Unit]) -> int:
	var n: int = 0
	for u in units:
		n += u.figures()
	return n


## Guardados de antes de los grupos: junta las unidades sueltas iguales, las más cercanas, sumando su vida; si no llegan, queda un
## grupo a medias. Lo que estaba en cola se devuelve, porque pagó una sola figura. `troops`: también las tropas (si no, solo aldeanos).
static func gather(state: GameState, data: GameData, troops: bool) -> void:
	var fits := func(kind: String) -> bool: return data.can_work(kind) or (troops and data.is_military(kind))
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var lead: Unit = state.units.get(id)
		if lead == null or lead.dead or not fits.call(lead.kind):
			continue
		var mates: Array = ids.filter(func(o: int) -> bool:
			var u: Unit = state.units.get(o)
			return o > id and u != null and not u.dead and u.kind == lead.kind and u.owner == lead.owner)
		mates.sort_custom(func(a: int, b: int) -> bool:
			var da: int = TurnResolver._cheb(state.units[a].pos, lead.pos)
			var db: int = TurnResolver._cheb(state.units[b].pos, lead.pos)
			return da < db or (da == db and a < b))
		var joined: Array[Unit] = []
		for o in mates.slice(0, data.squad(lead.kind) - 1):
			joined.append(state.units[o])
			state.units.erase(o)
		_join(state, data, lead, joined)
	for b: Building in state.buildings.values(): # los que estaban a salvo dentro
		var groups: Array[Unit] = []
		while not b.inside.is_empty():
			var lead: Unit = b.inside.pop_front()
			var size: int = data.squad(lead.kind) - 1
			_join(state, data, lead, b.inside.slice(0, size))
			b.inside = b.inside.slice(size)
			groups.append(lead)
		b.inside = groups
	var taken: Dictionary = {}
	for id in ids:
		var u: Unit = state.units.get(id)
		if u == null or u.dead:
			continue
		var cell: Vector2i = u.pos
		if full(int(taken.get(cell, 0))) and not u.flying:
			cell = Pathfinder.nearest_with_room(state.map, u.pos, taken, u.owner)
			if cell == Pathfinder.NO_CELL:
				cell = u.pos
			u.path.clear()
		u.pos = cell
		taken[cell] = int(taken.get(cell, 0)) + 1
	for b: Building in state.buildings.values():
		for i in range(b.queue.size() - 1, -1, -1):
			var kind: String = String(b.queue[i].get("unit_kind", ""))
			if kind != "" and fits.call(kind) and data.squad(kind) > 1:
				Building.cancel(state, b, i)


## Suma a `lead` la vida y la carga de los demás.
static func _join(state: GameState, data: GameData, lead: Unit, others: Array[Unit]) -> void:
	var hp: int = lead.hp
	for u in others:
		hp += u.hp
		if u.carry_amount > 0 and (lead.carry_amount == 0 or lead.carry_type == u.carry_type):
			lead.carry_type = u.carry_type
			lead.carry_amount += u.carry_amount
	lead.squad = data.squad(lead.kind)
	state.mods_of(lead.owner, data).apply_to_unit(lead)
	lead.hp = clampi(hp, 1, lead.max_hp)
