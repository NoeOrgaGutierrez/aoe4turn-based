class_name Population
extends RefCounted
## Población derivada del estado (no se persiste).


## Cada unidad viva cuenta 1, sea una escuadra entera o un civil (también quien está a salvo dentro de un edificio), más las encargadas en
## la cola de los edificios de `owner` (las mejoras y los avances de edad en cola no ocupan población).
static func current(state: GameState, owner: String = Unit.OWNER_PLAYER) -> int:
	var n: int = 0
	for u: Unit in state.units.values():
		if u.owner == owner and not u.dead:
			n += 1
	for b: Building in state.buildings.values():
		if b.owner == owner:
			n += b.inside.size()
			for e in b.queue:
				if e.has("unit_kind"):
					n += int(e.get("count", 1))
	return n


## Las que ya han salido: `current` sin lo que está en cola.
static func alive(state: GameState, owner: String = Unit.OWNER_PLAYER) -> int:
	var n: int = 0
	for u: Unit in state.units.values():
		if u.owner == owner and not u.dead:
			n += 1
	for b: Building in state.buildings.values():
		if b.owner == owner:
			n += b.inside.size()
	return n


## Suma de `population` de los edificios terminados del jugador `owner` (más el `population_add` de su civilización y
## mejoras por cada edificio de ese tipo), limitada por `population_cap`. Con `soon`, también las obras que se acaban al
## cerrar este turno: con ellas se puede encargar ya, pero la unidad no sale hasta que quepa de verdad.
static func maximum(state: GameState, data: GameData, owner: String = Unit.OWNER_PLAYER, soon: bool = false) -> int:
	var total: int = 0
	var mods: Modifiers = state.mods_of(owner, data)
	for b: Building in state.buildings.values():
		if b.owner != owner or b.is_ruined():
			continue
		var gives: int = data.building_population(b.kind) + mods.population_add(b.kind)
		if gives > 0 and (b.complete or soon and _ends_now(state, data, b)):
			total += gives
	return mini(data.population_cap(), total)


## true si la obra `site` tiene quien la haga y se acaba al cerrar este turno.
static func _ends_now(state: GameState, data: GameData, site: Building) -> bool:
	return not WorkSplit.builders(state, site.owner, site.id).is_empty() and WorkSplit.turns_left(state, data, site) <= 1


## true si a `owner` le cabe una unidad más de las que ya han salido.
static func has_room(state: GameState, data: GameData, owner: String) -> bool:
	return alive(state, owner) < maximum(state, data, owner)
