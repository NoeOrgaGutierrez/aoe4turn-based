class_name Retreat
extends RefCounted
## Retirarse sola (`docs/diseño/combate.md`): la tropa con `Unit.retreat` a la que han pegado este turno y a la que le queda menos de ese tanto
## por ciento de vida deja lo que hacía y se va al centro urbano propio más cercano. Es una orden de mover como otra: se ve y se cambia.

## Casillas alrededor de un centro urbano en las que ya se está a salvo.
const HOME := 5


## Da la orden a quien le toque, con los eventos del turno ya resuelto. Un evento `retreat` por tropa (`owner`, `unit_id`).
static func apply(state: GameState, data: GameData, events: Array[Dictionary]) -> Array[Dictionary]:
	var hurt: Dictionary = {}
	for ev in events:
		if ev["type"] in ["attacked", "defense_shot"] and ev.has("victim_id"):
			hurt[int(ev["victim_id"])] = true
	var ids: Array = hurt.keys()
	ids.sort()
	var out: Array[Dictionary] = []
	var taken: Dictionary = {}
	for id in ids:
		var u: Unit = state.units.get(id)
		if u == null or u.dead or u.hp <= 0 or u.retreat <= 0 or u.hp * 100 >= u.max_hp * u.retreat:
			continue
		var home: Building = shelter_of(state, u)
		if home == null or Defensas.footprint_distance(u.pos, home) <= HOME:
			continue
		if taken.is_empty():
			taken = TurnResolver._loads(state.units)
		var cell: Vector2i = Pathfinder.nearest_with_room(state.map, home.origin + Vector2i(home.size.x / 2, home.size.y), taken, u.room(data.tile_capacity()), u.owner)
		if cell == Pathfinder.NO_CELL:
			continue
		taken[cell] = int(taken.get(cell, 0)) + u.load()
		u.order = Order.new()
		u.order.type = Order.TYPE_MOVE
		u.order.target_pos = cell
		u.queue.clear()
		u.path.clear()
		u.guard = ""
		u.state = Unit.State.MOVING_TO_TARGET
		out.append({"type": "retreat", "owner": u.owner, "unit_id": u.id})
	return out


## Centro urbano propio en pie más cercano (empate: id menor), o null.
static func shelter_of(state: GameState, u: Unit) -> Building:
	var best: Building = null
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if b.kind == "town_center" and b.owner == u.owner and b.complete and not b.is_ruined() \
				and (best == null or Defensas.footprint_distance(u.pos, b) < Defensas.footprint_distance(u.pos, best)):
			best = b
	return best
