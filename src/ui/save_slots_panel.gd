class_name SaveSlotsPanel
extends MenuLayer
## Ranuras de guardado (#225), en modo "save" (Guardar) o "load" (Cargar). Sobrescribir y borrar piden confirmación.
## Un guardado ilegible o de otra versión sale como "incompatible" y no se puede cargar.

signal saved(slot: int)
signal load_requested(slot: int)

var mode: String
var state: GameState
var ui_state: Dictionary = {}
var name_edit: LineEdit
var _rows: VBoxContainer
var _notice: Label


## Texto de una ranura para la lista.
static func describe(slot: int, info: Dictionary) -> String:
	var label: String = "Auto" if slot == SaveManager.AUTO_SLOT else str(slot)
	match String(info["status"]):
		"ok":
			return "%s · %s · %s · %s" % [label, info["name"], format_time(int(info["time"])),
				"Tiempo real, " + String(info["clock"]) if info.has("clock") else "Turno %d" % int(info["turn"])]
		"incompatible":
			return "%s · incompatible (guardado ilegible o de otra versión)" % label
	return "%s · vacía" % label


static func format_time(unix: int) -> String:
	var local: int = unix + int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	return Time.get_datetime_string_from_unix_time(local, true).substr(0, 16)


func _init(panel_mode: String = "load", game_state: GameState = null, saved_ui_state: Dictionary = {}) -> void:
	super._init("Guardar partida" if panel_mode == "save" else "Cargar partida", 0.75, 640.0)
	layer = 110
	mode = panel_mode
	state = game_state
	ui_state = saved_ui_state.duplicate(true)
	if mode == "save":
		add_label("Nombre de la partida")
		name_edit = LineEdit.new()
		name_edit.name = "NameEdit"
		name_edit.text = SaveManager.default_name(state) if state != null else ""
		name_edit.max_length = 40
		box.add_child(name_edit)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	box.add_child(_rows)
	_notice = add_label("", 12, Color(1.0, 0.45, 0.4))
	add_button("Atrás", func() -> void: closed.emit())
	_refresh()


func _refresh() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var any_bad: bool = false
	var slots: Array[int] = SaveManager.slots()
	if mode == "save":
		slots.erase(SaveManager.AUTO_SLOT)
	for slot in slots:
		var info: Dictionary = SaveManager.slot_info(slot)
		any_bad = any_bad or info["status"] == "incompatible"
		var row := HBoxContainer.new()
		row.name = "Slot%d" % slot
		row.add_theme_constant_override("separation", 6)
		_rows.add_child(row)
		var l := Label.new()
		l.text = describe(slot, info)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		if info["status"] != "ok":
			l.add_theme_color_override("font_color", Color(0.6, 0.58, 0.55) if info["status"] == "empty" else Color(1.0, 0.45, 0.4))
		row.add_child(l)
		var act := Button.new()
		act.name = "ActionButton"
		if mode == "save":
			act.text = "Guardar" if info["status"] == "empty" else "Sobrescribir"
			act.pressed.connect(func() -> void: _on_save(slot, info["status"] != "empty"))
		else:
			act.text = "Cargar"
			act.disabled = info["status"] != "ok"
			act.pressed.connect(func() -> void: load_requested.emit(slot))
		act.tooltip_text = "%s ranura %d" % ["Guardar en" if mode == "save" else "Cargar", slot]
		row.add_child(act)
		var del := Button.new()
		del.name = "DeleteButton"
		del.text = "Borrar"
		del.disabled = info["status"] == "empty"
		del.tooltip_text = "Borrar ranura %d" % slot
		del.pressed.connect(func() -> void: _on_delete(slot))
		row.add_child(del)
	_notice.text = "Hay guardados incompatibles (de otra versión): no se pueden cargar; bórralos si quieres." if any_bad else ""


func _on_save(slot: int, occupied: bool) -> void:
	if not occupied:
		_do_save(slot)
		return
	_ask("¿Sobrescribir la ranura %d?" % slot, "Sobrescribir", func() -> void: _do_save(slot))


func _do_save(slot: int) -> void:
	if state != null and SaveManager.save(slot, state, name_edit.text.strip_edges(), -1, ui_state):
		saved.emit(slot)
	else:
		_notice.text = "No se ha podido guardar la partida."
		_refresh()


func _on_delete(slot: int) -> void:
	_ask("¿Borrar la ranura %s?" % ("automática" if slot == SaveManager.AUTO_SLOT else str(slot)), "Borrar", func() -> void:
		SaveManager.delete(slot)
		_refresh())


func _ask(message: String, yes: String, on_yes: Callable) -> void:
	var d := ConfirmDialog.new(message, [[yes, "yes"], ["Cancelar", "no"]])
	add_child(d)
	d.answered.connect(func(id: String) -> void:
		d.queue_free()
		if id == "yes":
			on_yes.call())
