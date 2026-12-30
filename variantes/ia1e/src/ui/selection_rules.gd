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


## De lo que abarca un arrastre, las tropas si hay alguna: a los aldeanos se les coge aparte, para no llevárselos a la guerra.
static func troops_first(state: GameState, data: GameData, ids: Array[int]) -> Array[int]:
	var troops: Array[int] = ids.filter(func(id: int) -> bool: return not data.can_work(state.units[id].kind))
	return ids if troops.is_empty() else troops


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


## ¿Se dibuja hasta dónde llegan `ids`? Una tropa o un explorador solo, o un ejército (van al mismo paso).
static func moves_as_one(state: GameState, data: GameData, ids: Array[int], owner: String) -> bool:
	var army: int = -1
	for id in ids:
		var u: Unit = state.units.get(id)
		if u == null or u.dead or u.owner != owner or not (data.is_military(u.kind) or data.can_explore(u.kind)) \
				or (army >= 0 and (u.army == 0 or u.army != army)):
			return false
		army = u.army
	return not ids.is_empty()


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
