class_name MatchHistory
extends RefCounted
## Cómo iba cada jugador al acabar cada turno, para el tablero final. Solo informa: ninguna regla lo mira.
## Se guarda en `GameState.history` como una sola lista de números por jugador, `FIELDS.size()` por turno.

## Lo que se apunta. `turn` son los turnos ya jugados (0 = antes de empezar).
const FIELDS: Array[String] = ["turn", "age", "economy", "army", "empire", "villagers", "troops",
	"food", "wood", "gold", "stone", "produced", "killed", "lost"]
## Lo que se va sumando desde el principio: en el desglose por turnos se enseña lo de ese turno.
const RUNNING: Array[String] = ["food", "wood", "gold", "stone", "produced", "killed", "lost"]


## Apunta a todos los jugadores tal como están. Otra vez en el mismo turno corrige lo apuntado.
static func record(state: GameState, data: GameData) -> void:
	for who in state.players:
		var past: PackedInt32Array = state.history.get(who, PackedInt32Array())
		state.history[who] = _with_now(past, state, data, who)


## Todos los turnos de `who`, del primero apuntado al estado actual: `{campo: valor}` y `score`, la suma de los puntos.
static func rows(state: GameState, data: GameData, who: String) -> Array[Dictionary]:
	var flat: PackedInt32Array = _with_now(state.history.get(who, PackedInt32Array()), state, data, who)
	var out: Array[Dictionary] = []
	for at in range(0, flat.size(), FIELDS.size()):
		var row: Dictionary = {}
		for i in FIELDS.size():
			row[FIELDS[i]] = flat[at + i]
		row["score"] = int(row["economy"]) + int(row["army"]) + int(row["empire"])
		out.append(row)
	return out


## Como `rows`, pero lo que se va sumando (`RUNNING`) es solo lo de cada turno. El primero apuntado solo sirve para restar y no sale.
static func per_turn(state: GameState, data: GameData, who: String) -> Array[Dictionary]:
	var all: Array[Dictionary] = rows(state, data, who)
	var out: Array[Dictionary] = []
	for i in range(1, all.size()):
		var row: Dictionary = all[i].duplicate()
		for key in RUNNING:
			row[key] = int(row[key]) - int(all[i - 1][key])
		out.append(row)
	return out


## Lee lo guardado; lo que no cuadre con `FIELDS` se descarta.
static func from_saved(value: Variant) -> PackedInt32Array:
	var out := PackedInt32Array(value)
	return out if out.size() % FIELDS.size() == 0 else PackedInt32Array()


static func _with_now(past: PackedInt32Array, state: GameState, data: GameData, who: String) -> PackedInt32Array:
	var now: PackedInt32Array = _snapshot(state, data, who)
	var last: int = past.size() - FIELDS.size()
	var out: PackedInt32Array = past.slice(0, last) if last >= 0 and past[last] == now[0] else past.duplicate()
	out.append_array(now)
	return out


static func _snapshot(state: GameState, data: GameData, who: String) -> PackedInt32Array:
	var points: Dictionary = Score.of(state, data, who)
	var stats: Dictionary = state.stats.get(who, GameState.new_stats())
	var villagers: int = 0
	var troops: int = 0
	for u: Unit in state.units.values():
		if u.owner != who or u.dead:
			continue
		if u.kind == "villager":
			villagers += u.men()
		elif data.is_military(u.kind):
			troops += u.men()
	var got: Dictionary = stats["gathered"]
	return PackedInt32Array([maxi(state.turn - 1, 0), state.age_of(who), points["economy"], points["army"], points["empire"], villagers, troops,
		got["food"], got["wood"], got["gold"], got["stone"], stats["produced"], stats["killed"], stats["lost"]])
