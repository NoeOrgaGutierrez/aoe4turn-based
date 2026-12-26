class_name SelectionRules
extends RefCounted
## Transformaciones puras de selección; las escenas solo deciden qué unidades están bajo el ratón o en pantalla.


static func toggle(selected: Array[int], affected: Array[int]) -> Array[int]:
	var result: Array[int] = selected.duplicate()
	for id in affected:
		if result.has(id):
			result.erase(id)
		else:
			result.append(id)
	result.sort()
	return result


## La unidad pulsada y, si es propia y va en un ejército, todo su ejército.
static func with_army(state: GameState, clicked_id: int, owner: String) -> Array[int]:
	var clicked: Unit = state.units.get(clicked_id)
	var result: Array[int] = [clicked_id]
	if clicked == null or clicked.owner != owner or clicked.army == 0:
		return result
	for u: Unit in state.units.values():
		if u.army == clicked.army and u.owner == owner and not u.dead and u.id != clicked_id:
			result.append(u.id)
	result.sort()
	return result


static func same_kind(state: GameState, visible_ids: Array[int], clicked_id: int, owner: String) -> Array[int]:
	var clicked: Unit = state.units.get(clicked_id)
	if clicked == null or clicked.owner != owner or clicked.dead:
		return []
	var result: Array[int] = []
	for id in visible_ids:
		var unit: Unit = state.units.get(id)
		if unit != null and unit.owner == owner and not unit.dead and unit.kind == clicked.kind:
			result.append(id)
	result.sort()
	return result
