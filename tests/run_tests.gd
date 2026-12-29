extends SceneTree
## Runner de tests headless: godot --headless --script tests/run_tests.gd
## Descubre tests/test_*.gd, ejecuta los métodos test_* y sale con código != 0 si falla alguno.

const TESTS_DIR := "res://tests"


func _init() -> void:
	var passed: int = 0
	var failed: int = 0
	for file_name in _discover():
		var script: Script = load("%s/%s" % [TESTS_DIR, file_name]) as Script
		if script == null or not script.can_instantiate():
			printerr("FALLO  %s: no se pudo cargar el script" % file_name)
			failed += 1
			continue
		var methods: Array[String] = []
		for m in script.get_script_method_list():
			if String(m["name"]).begins_with("test_"):
				methods.append(String(m["name"]))
		methods.sort()
		for method in methods:
			var instance: Object = script.new()
			instance.call(method)
			var failures: Array = instance.get("failures")
			if failures.is_empty():
				passed += 1
				print("OK     %s::%s" % [file_name, method])
			else:
				failed += 1
				printerr("FALLO  %s::%s" % [file_name, method])
				for f in failures:
					printerr("         %s" % f)
	print("Tests: %d correctos, %d fallidos" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _discover() -> Array[String]:
	var found: Array[String] = []
	var dir: DirAccess = DirAccess.open(TESTS_DIR)
	if dir == null:
		return found
	# TESTS=texto ejecuta solo los archivos cuyo nombre lo contiene (para probar rápido en local).
	var only: String = OS.get_environment("TESTS")
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd") and (only.is_empty() or f.contains(only)):
			found.append(f)
	found.sort()
	return found
