class_name PauseMenu
extends MenuLayer
## Menú de pausa (#225), con Esc en partida: Guardar, Cargar, Opciones y Salir al menú. Esc lo cierra.

signal save_pressed
signal load_pressed
signal options_pressed
signal menu_pressed


## Entradas: [{id, text, enabled}]. Guardar se desactiva con la partida acabada.
static func entries(game_over: bool) -> Array[Dictionary]:
	return [
		{"id": "resume", "text": "Seguir jugando", "enabled": true},
		{"id": "save", "text": "Guardar", "enabled": not game_over},
		{"id": "load", "text": "Cargar", "enabled": true},
		{"id": "options", "text": "Opciones", "enabled": true},
		{"id": "menu", "text": "Salir al menú", "enabled": true},
	]


func _init(game_over: bool = false) -> void:
	super._init("Pausa", 0.7, 260.0)
	var first: Button = null
	for e: Dictionary in entries(game_over):
		var id: String = String(e["id"])
		var b := add_button(String(e["text"]), _action(id))
		b.name = id.capitalize() + "Button"
		b.disabled = not bool(e["enabled"])
		if first == null:
			first = b
	first.grab_focus.call_deferred()


func _action(id: String) -> Callable:
	match id:
		"save":
			return func() -> void: save_pressed.emit()
		"load":
			return func() -> void: load_pressed.emit()
		"options":
			return func() -> void: options_pressed.emit()
		"menu":
			return func() -> void: menu_pressed.emit()
	return func() -> void: closed.emit()
