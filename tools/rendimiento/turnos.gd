extends SceneTree
## Mide lo que tarda en resolverse cada turno de una partida guardada y saca la huella del estado. Dos versiones del código que dan
## las mismas huellas juegan igual: sirve para comprobar que una optimización no cambia nada.
##   godot --headless --script tools/rendimiento/turnos.gd -- partida.json 3
## La partida es un `GameState.to_dict()` en JSON o un guardado del juego. Para ver qué función tarda: `godot -d --profiling --headless ...`


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Falta la partida")
		quit(1)
		return
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var session := GameSession.new()
	session._load_data()
	session.load_game(GameState.from_dict(saved.get("state", saved), session.data))
	for i in int(args[1]) if args.size() > 1 else 1:
		var t: int = Time.get_ticks_usec()
		session.end_turn()
		print("turno %d: %d ms, %s" % [session.state.turn, (Time.get_ticks_usec() - t) / 1000,
			JSON.stringify(session.state.to_dict()).md5_text()])
	quit()
