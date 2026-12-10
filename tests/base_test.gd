extends RefCounted
## Base de los tests: acumula fallos que el runner comprueba tras cada método test_*.

var failures: Array[String] = []


func assert_true(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("assert_true falló. %s" % msg)


func assert_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if actual != expected:
		failures.append("esperado %s, obtenido %s. %s" % [str(expected), str(actual), msg])
