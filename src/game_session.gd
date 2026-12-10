class_name GameSession
extends RefCounted
## Fachada entre la UI y la simulación (contracts/game-session.md).
## Los métodos de órdenes se añaden en US2–US3.

signal state_changed
signal turn_resolved(events: Array[Dictionary])
signal turn_started(turn: int)

var state: GameState = null
var is_resolving: bool = false
var data: GameData = null


## Genera mapa, centro urbano y aldeanos; turno 1.
func new_game(seed_value: int) -> void:
	if data == null:
		data = GameData.new()
		if not data.load_all():
			push_error("GameSession: datos inválidos: %s" % str(data.errors))
			return
	state = MapGenerator.generate(seed_value, data)
	is_resolving = false
	state_changed.emit()
	turn_started.emit(state.turn)
