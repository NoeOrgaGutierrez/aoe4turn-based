class_name ControlGroups
extends RefCounted
## Grupos de control locales del jugador. No forman parte del estado de simulación ni de la partida en red.

const FIRST_GROUP := 1
const LAST_GROUP := 9

var _groups: Dictionary = {}


func assign(group: int, ids: Array[int], state: GameState, owner: String) -> bool:
	if group < FIRST_GROUP or group > LAST_GROUP or state == null:
		return false
	var valid: Array[int] = []
	for id in ids:
		var unit: Unit = state.units.get(id)
		if unit != null and unit.owner == owner and not unit.fallen_for(owner):
			valid.append(id)
	valid.sort()
	if valid.is_empty():
		_groups.erase(group)
	else:
		_groups[group] = valid
	return true


func members(group: int, state: GameState, owner: String) -> Array[int]:
	var valid: Array[int] = []
	for id in _groups.get(group, []):
		var unit: Unit = state.units.get(id)
		if unit != null and unit.owner == owner and not unit.fallen_for(owner):
			valid.append(id)
	valid.sort()
	if valid.is_empty():
		_groups.erase(group)
	else:
		_groups[group] = valid
	return valid


func to_dict() -> Dictionary:
	var saved: Dictionary = {}
	for group: int in _groups:
		saved[str(group)] = (_groups[group] as Array).duplicate()
	return saved


func from_dict(saved: Dictionary, state: GameState, owner: String) -> void:
	_groups.clear()
	for group_text: String in saved:
		if not group_text.is_valid_int():
			continue
		var group: int = int(group_text)
		if group < FIRST_GROUP or group > LAST_GROUP or not saved[group_text] is Array:
			continue
		var ids: Array[int] = []
		for value in saved[group_text]:
			if value is int or value is float:
				ids.append(int(value))
		assign(group, ids, state, owner)
