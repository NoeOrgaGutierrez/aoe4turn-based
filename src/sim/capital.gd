class_name Capital
extends RefCounted
## La capital de cada jugador es su primer centro urbano y no cambia. Quien la pierde tiene `capital_turns` turnos (`data/game_config.json`)
## para tenerla otra vez en pie; si no, queda fuera de la partida aunque le queden otros centros urbanos, aldeanos o tropas.


## El edificio que es la capital de `who` (en pie, en obras o en ruinas), o null.
static func of(state: GameState, who: String) -> Building:
	if state.capitals.has(who):
		return state.buildings.get(int(state.capitals[who]))
	var best: Building = null
	for b: Building in state.buildings.values():
		if b.owner == who and b.kind == "town_center" and (b.complete or b.repairing) and (best == null or b.id < best.id):
			best = b
	return best


static func is_capital(state: GameState, b: Building) -> bool:
	return b != null and b.kind == "town_center" and of(state, b.owner) == b


## Turnos que le quedan a `who` para recuperar su capital, o -1 si la tiene en pie.
static func turns_left(state: GameState, data: GameData, who: String) -> int:
	if not state.capital_lost.has(who) or state.eliminated.has(who):
		return -1
	return maxi(int(state.capital_lost[who]) + data.capital_turns() - state.turn, 0)


## Al acabar el turno: apunta quién pierde o recupera su capital. Eventos `capital_lost` (con los turnos que quedan) y `capital_recovered`.
static func update(state: GameState, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for who in state.active_players():
		var b: Building = of(state, who)
		if b == null and not state.capitals.has(who):
			continue
		if b != null:
			state.capitals[who] = b.id
		var standing: bool = b != null and b.complete and not b.is_ruined()
		if standing and state.capital_lost.has(who):
			state.capital_lost.erase(who)
			out.append({"type": "capital_recovered", "owner": who, "building_id": b.id})
		elif not standing and not state.capital_lost.has(who):
			state.capital_lost[who] = state.turn
			out.append({"type": "capital_lost", "owner": who, "turns": data.capital_turns()})
	return out


## ¿Se le ha acabado el plazo a `who`?
static func expired(state: GameState, data: GameData, who: String) -> bool:
	return turns_left(state, data, who) == 0
