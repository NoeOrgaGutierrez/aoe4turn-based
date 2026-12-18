class_name ConfirmDialog
extends MenuLayer
## Pregunta con varias respuestas (#225): sobrescribir, borrar, salir sin guardar. Esc = la última (cancelar).

signal answered(id: String)


## `options`: [[texto, id], ...]; la última es la de cancelar.
func _init(message: String = "", options: Array = []) -> void:
	super._init("", 0.6, 300.0)
	layer = 120
	add_label(message, 14)
	for o: Array in options:
		var id: String = String(o[1])
		add_button(String(o[0]), func() -> void: answered.emit(id))
	closed.connect(func() -> void:
		if not options.is_empty():
			answered.emit(String(options[options.size() - 1][1])))
	if box.get_child_count() > 1:
		(box.get_child(box.get_child_count() - 1) as Control).grab_focus.call_deferred()
