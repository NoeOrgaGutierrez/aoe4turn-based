class_name MainMenu
extends MenuLayer
## Menú principal (#225): Nueva partida, Continuar, Cargar, Opciones y Salir (Salir no se muestra en la web).

signal new_game_pressed
signal continue_pressed
signal load_pressed
signal options_pressed
signal friend_pressed


## Entradas del menú: [{id, text, enabled}]. Continuar se desactiva sin guardados; Salir no existe en la web.
## «Jugar con un amigo» (#230) sale siempre; sin servidor el panel lo explica.
static func entries(is_web: bool, has_saves: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = [
		{"id": "new", "text": "Nueva partida", "enabled": true},
		{"id": "friend", "text": "Jugar con un amigo", "enabled": true},
		{"id": "continue", "text": "Continuar", "enabled": has_saves},
		{"id": "load", "text": "Cargar", "enabled": has_saves},
		{"id": "options", "text": "Opciones", "enabled": true},
	]
	if not is_web:
		out.append({"id": "quit", "text": "Salir", "enabled": true})
	return out


func _init() -> void:
	super._init("Estrategia por turnos", 0.55, 260.0)
	closable = false
	var has_saves: bool = SaveManager.latest() >= 0
	var first: Button = null
	for e: Dictionary in entries(OS.has_feature("web"), has_saves):
		var b := add_button(String(e["text"]), _action(String(e["id"])))
		b.name = String(e["id"]).capitalize() + "Button"
		b.disabled = not bool(e["enabled"])
		if first == null and not b.disabled:
			first = b
	if first != null:
		first.grab_focus.call_deferred()


func _action(id: String) -> Callable:
	match id:
		"new":
			return func() -> void: new_game_pressed.emit()
		"continue":
			return func() -> void: continue_pressed.emit()
		"load":
			return func() -> void: load_pressed.emit()
		"options":
			return func() -> void: options_pressed.emit()
		"friend":
			return func() -> void: friend_pressed.emit()
	return func() -> void: get_tree().quit()
