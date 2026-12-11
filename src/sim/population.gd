class_name Population
extends RefCounted
## Población derivada del estado (no se persiste).


## Unidades vivas + encargos en cola de todos los edificios.
static func current(state: GameState) -> int:
	var n: int = state.units.size()
	for b: Building in state.buildings.values():
		n += b.queue.size()
	return n


## Suma de `population` de los edificios terminados, limitada por `population_cap`.
static func maximum(state: GameState, data: GameData) -> int:
	var total: int = 0
	for b: Building in state.buildings.values():
		if b.complete:
			total += data.building_population(b.kind)
	return mini(data.population_cap(), total)
