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


## Junta las escuadras a medias de cada ejército de `who`: las de la misma tropa que caben en una y están a `merge_steps` pasos o menos.
## Solo las que aún no han hecho nada este turno, para que nadie pegue ni ande dos veces. Se queda la que tiene más soldados, en su casilla;
## la otra desaparece y deja libres la suya y su población. Los soldados se suman siempre: si con la vida sumada faltara uno, se completa
## la justa para que siga en pie. Devuelve `{unit_id, owner, kind, pos, from}` por cada una que crece (`from`: las que ya no están).
static func merge(state: GameState, data: GameData, who: String, army: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for men: Array[Unit] in TroopTurns.armies(state, who):
		if army != 0 and men[0].army != army:
			continue
		var weak: Array[Unit] = men.filter(func(u: Unit) -> bool:
			return u.squad > 1 and not u.flying and u.spent == 0 and u.acted == Unit.ACT_FREE and u.figures() < u.men())
		weak.sort_custom(func(a: Unit, b: Unit) -> bool:
			if a.figures() != b.figures():
				return a.figures() > b.figures()
			return a.hp > b.hp or (a.hp == b.hp and a.id < b.id))
		while not weak.is_empty():
			var lead: Unit = weak.pop_front()
			var gone: Array[int] = []
			for u: Unit in weak.duplicate():
				if u.kind != lead.kind or u.figures() + lead.figures() > lead.men() or not _near(state, data, u, lead):
					continue
				_absorb(state, lead, u)
				weak.erase(u)
				gone.append(u.id)
			if not gone.is_empty():
				out.append({"unit_id": lead.id, "owner": who, "kind": lead.kind, "pos": lead.pos, "from": gone})
	return out


static func _near(state: GameState, data: GameData, u: Unit, lead: Unit) -> bool:
	var steps: int = int(data.army_rules()["merge_steps"])
	if TurnResolver._cheb(u.pos, lead.pos) > steps:
		return false
	var path: Array[Vector2i] = Pathfinder.find_path(state.map, u.pos, lead.pos, {}, u.owner)
	return not path.is_empty() and path.size() <= steps


## `lead` se queda con los soldados y la vida de `u`, y con sus órdenes si no tenía. Quien iba a por `u` va a por ella.
static func _absorb(state: GameState, lead: Unit, u: Unit) -> void:
	var n: int = lead.figures() + u.figures()
	lead.hp = mini(lead.hp + u.hp, lead.max_hp)
	while lead.figures() < n:
		lead.hp += 1
	if lead.is_idle() and not u.is_idle():
		lead.order = u.order
		lead.queue = u.queue
		lead.path.clear()
		lead.state = u.state
	state.units.erase(u.id)
	for other: Unit in state.units.values():
		for o: Order in [other.order] + other.queue:
			if o != null and o.target_unit_id == u.id:
				o.target_unit_id = lead.id
