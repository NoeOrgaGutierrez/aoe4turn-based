class_name Population
extends RefCounted
## Población derivada del estado (no se persiste).


## Figuras de las unidades vivas, con las escuadras completas (las caídas vuelven al curarse) (también las que están a salvo dentro de un edificio) + unidades encargadas en la cola de los edificios del jugador `owner` (las mejoras y los avances de
## edad en cola no ocupan población).
static func current(state: GameState, owner: String = Unit.OWNER_PLAYER) -> int:
	var n: int = 0
	for u: Unit in state.units.values():
		if u.owner == owner and not u.dead:
			n += u.men()
	for b: Building in state.buildings.values():
		if b.owner == owner:
			n += b.inside.size()
			for e in b.queue:
				if e.has("unit_kind"):
					n += int(e.get("count", 1)) * int(e.get("men", 1))
	return n


## Suma de `population` de los edificios terminados del jugador `owner` (más el `population_add` de su civilización y
## mejoras por cada edificio de ese tipo), limitada por `population_cap`.
static func maximum(state: GameState, data: GameData, owner: String = Unit.OWNER_PLAYER) -> int:
	var total: int = 0
	var mods: Modifiers = state.mods_of(owner, data)
	for b: Building in state.buildings.values():
		if b.owner == owner and b.complete and not b.is_ruined():
			total += data.building_population(b.kind) + mods.population_add(b.kind)
	return mini(data.population_cap(), total)
