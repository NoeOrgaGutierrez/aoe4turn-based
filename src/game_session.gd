class_name GameSession
extends RefCounted
## Fachada entre la UI y la simulación (contracts/game-session.md).
## Esqueleto: los métodos de órdenes se añaden en US1–US3.

signal state_changed
signal turn_resolved(events: Array[Dictionary])
signal turn_started(turn: int)

var state: GameState = null
var is_resolving: bool = false
