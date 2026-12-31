class_name OrderGrid
extends GridContainer
## Cuadrícula de botones de órdenes (#182, parte 4): pinta la lista de `OrderList`. Si los ids no cambian solo
## actualiza los botones (así el cuadro emergente no parpadea); si cambian, los recrea.

## El jugador pulsó la orden `id` (el punto de reunión solo informa y no la emite).
signal order_pressed(id: String)

var art: ArtCatalog = ArtCatalog.load_default()


func _init() -> void:
	columns = 5
	add_theme_constant_override("h_separation", 4)
	add_theme_constant_override("v_separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func same_ids(entries: Array[Dictionary], buttons: Array) -> bool:
	if entries.size() != buttons.size():
		return false
	for i in entries.size():
		if String(entries[i]["id"]) != (buttons[i] as OrderButton).order_id:
			return false
	return true


func show_orders(entries: Array[Dictionary]) -> void:
	visible = not entries.is_empty()
	var buttons: Array = get_children()
	if not same_ids(entries, buttons):
		for c in buttons:
			remove_child(c)
			c.queue_free()
		buttons = []
		for e in entries:
			var btn := OrderButton.new()
			btn.pressed.connect(_on_pressed.bind(btn))
			btn.repeat_pressed.connect(func() -> void: order_pressed.emit(btn.order_id.replace("train:", "repeat:")))
			add_child(btn)
			buttons.append(btn)
	for i in entries.size():
		(buttons[i] as OrderButton).set_entry(entries[i], art)


func activate_hotkey(hotkey: String) -> bool:
	var key: String = hotkey.to_lower()
	for child in get_children():
		var button: OrderButton = child as OrderButton
		if button != null and not button.disabled and String(button.entry.get("hotkey", "")) == key:
			_on_pressed(button)
			return true
	return false


func shortcuts_text() -> String:
	var lines: Array[String] = []
	for child in get_children():
		var button: OrderButton = child as OrderButton
		if button != null and String(button.entry.get("hotkey", "")) != "":
			lines.append("%s — %s" % [String(button.entry["hotkey"]).to_upper(), String(button.entry["name"])])
	return "\n".join(lines)


func _on_pressed(btn: OrderButton) -> void:
	if btn.order_id != "rally":
		order_pressed.emit(btn.order_id)
