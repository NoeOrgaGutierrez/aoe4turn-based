class_name PauseMenu
extends MenuLayer
## Menú de pausa (#225), con Esc en partida: Guardar, Cargar, Opciones y Salir al menú. Esc lo cierra.

signal save_pressed
signal load_pressed
signal options_pressed
signal menu_pressed
signal link_pressed


## Entradas: [{id, text, enabled, hint}]. Guardar se desactiva con la partida acabada. En red (#230) Guardar y Cargar
## no se usan (la partida vive en el servidor) y está «Enlace para volver».
static func entries(game_over: bool, online: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = [
		{"id": "resume", "text": "Seguir jugando", "enabled": true},
		{"id": "save", "text": "Guardar", "enabled": not game_over and not online},
		{"id": "load", "text": "Cargar", "enabled": not online},
		{"id": "options", "text": "Opciones", "enabled": true},
		{"id": "menu", "text": "Salir al menú", "enabled": true},
	]
	if online:
		out[1]["hint"] = "En red la partida se guarda sola en el servidor."
		out[2]["hint"] = out[1]["hint"]
		out.insert(3, {"id": "link", "text": "Enlace para volver", "enabled": true,
				"hint": "Copia tu enlace personal para seguir desde otro navegador. Quien lo tenga juega por ti."})
	return out


func _init(game_over: bool = false, online: bool = false) -> void:
	super._init("Pausa", 0.7, 260.0)
	var first: Button = null
	for e: Dictionary in entries(game_over, online):
		var id: String = String(e["id"])
		var b := add_button(String(e["text"]), _action(id))
		b.name = id.capitalize() + "Button"
		b.disabled = not bool(e["enabled"])
		b.tooltip_text = String(e.get("hint", ""))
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
		"link":
			return func() -> void: link_pressed.emit()
	return func() -> void: closed.emit()
