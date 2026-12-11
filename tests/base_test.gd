extends RefCounted
## Base de los tests: acumula fallos que el runner comprueba tras cada método test_*.

var failures: Array[String] = []


## Añade `count` casas terminadas al estado de prueba (cada una suma población máxima).
func add_finished_houses(state: GameState, count: int) -> void:
	for i in count:
		var h := Building.new()
		h.id = state.new_id()
		h.kind = "house"
		h.size = Vector2i(2, 2)
		h.origin = Vector2i(-10 - 3 * i, -10) # fuera del mapa: no ocupa casillas
		state.buildings[h.id] = h


func assert_true(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("assert_true falló. %s" % msg)


func assert_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if actual != expected:
		failures.append("esperado %s, obtenido %s. %s" % [str(expected), str(actual), msg])
