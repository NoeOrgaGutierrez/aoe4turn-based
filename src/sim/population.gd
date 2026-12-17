class_name Population
extends RefCounted
## Población derivada del estado (no se persiste).


## Unidades vivas + encargos en cola de los edificios del jugador `owner`.
static func current(state: GameState, owner: String = Unit.OWNER_PLAYER) -> int:
	var n: int = 0
	for u: Unit in state.units.values():
		if u.owner == owner and not u.dead:
			n += 1
	for b: Building in state.buildings.values():
		if b.owner == owner:
			n += b.queue.size()
	return n


## Suma de `population` de los edificios terminados del jugador `owner`, limitada por `population_cap`.
static func maximum(state: GameState, data: GameData, owner: String = Unit.OWNER_PLAYER) -> int:
	var total: int = 0
	for b: Building in state.buildings.values():
		if b.owner == owner and b.complete and not b.is_ruined():
			total += data.building_population(b.kind)
	return mini(data.population_cap(), total)
