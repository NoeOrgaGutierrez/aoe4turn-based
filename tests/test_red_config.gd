extends "res://tests/base_test.gd"
## Configuración del servidor de salas (#230, parte 2).


func test_default_file_has_no_server() -> void:
	var c := RedConfig.new()
	var f := FileAccess.open(RedConfig.PATH, FileAccess.READ)
	assert_true(f != null, "falta data/red.json")
	c.apply(JSON.parse_string(f.get_as_text()))
	assert_eq(c.servidor, "", "en el repo no hay servidor: lo pone el workflow de la build web")
	assert_true(not c.disponible())


func test_ws_url_new_and_join() -> void:
	var c := RedConfig.new()
	c.apply({"servidor": "wss://aoe.example.workers.dev/", "prefijo": "pr-12", "version": "abc"})
	assert_true(c.disponible())
	assert_eq(c.ws_url(), "wss://aoe.example.workers.dev/ws/nueva?prefijo=pr-12")
	assert_eq(c.ws_url(" kmtrq "), "wss://aoe.example.workers.dev/ws/KMTRQ?prefijo=pr-12")
	assert_eq(c.version, "abc")


func test_only_websocket_addresses_count() -> void:
	var c := RedConfig.new()
	c.apply({"servidor": "https://aoe.example.workers.dev"})
	assert_true(not c.disponible())
	c.apply({"servidor": "ws://127.0.0.1:8787"})
	assert_true(c.disponible())
	assert_eq(c.ws_url("ABCDE"), "ws://127.0.0.1:8787/ws/ABCDE?prefijo=")
