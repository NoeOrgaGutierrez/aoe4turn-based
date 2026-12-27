class_name OrderButton
extends Button
## Botón cuadrado solo con icono para una entrada de `OrderList`. Al pasar el ratón muestra un cuadro con el nombre
## (dorado), la descripción, el coste (en rojo lo que falta) y, si está desactivado, el motivo.

const SIZE := Vector2(44, 44)
## Lado del dibujo de la tropa o el edificio dentro del botón.
const PORTRAIT_PX := 40
const ACCENT_COLOR := Color(0.85, 0.72, 0.42)
const DIM_COLOR := Color(0.9, 0.87, 0.78, 0.75)
const BAD_COLOR := Color(1.0, 0.45, 0.4)
const TIP_WIDTH := 240.0

var order_id: String = ""
var entry: Dictionary = {}
var art: ArtCatalog = null
## Dibujo del modelo 3D, encima del botón para que no lo ensanche.
var _model := TextureRect.new()
## Encargo en cola: turnos que le faltan, en la esquina.
var _turns := Label.new()


func _init() -> void:
	custom_minimum_size = SIZE
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	expand_icon = false
	_model.set_anchors_preset(Control.PRESET_FULL_RECT)
	_model.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_model.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_model)
	_turns.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_turns.offset_right = -4.0
	_turns.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_turns.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_turns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turns.add_theme_font_size_override("font_size", 13)
	_turns.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.07))
	_turns.add_theme_constant_override("outline_size", 5)
	add_child(_turns)
	UiAnim.hook_press(self)


func set_entry(e: Dictionary, catalog: ArtCatalog) -> void:
	entry = e
	art = catalog
	order_id = String(e["id"])
	var key: String = String(e["icon"])
	icon = catalog.get_texture(key) if key != "" and catalog.has_entry(key) else null
	disabled = not bool(e["enabled"])
	_turns.text = str(e["turns"]) if e.has("turns") else ""
	_model.texture = null
	if String(e.get("kind", "")) != "":
		var model: String = VisualState.portrait_key(e["kind"], e["civ"], int(e["age"]), catalog, String(e.get("sprite", "")))
		if model != "":
			icon = null
			_model.texture = catalog.portrait_texture(model, e["color"], PORTRAIT_PX)
			_model.modulate = Color(1, 1, 1, 0.4) if disabled else Color.WHITE
	_apply_active(bool(e.get("active", false)))
	var hotkey: String = String(e.get("hotkey", ""))
	tooltip_text = "%s%s" % [String(e["name"]), " [%s]" % hotkey.to_upper() if hotkey != "" else ""]


## Aspecto de orden activada (#205): fondo resaltado y marco dorado; desactivada, el del tema.
func _apply_active(active: bool) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		if not active:
			remove_theme_stylebox_override(state)
			continue
		var base: StyleBox = get_theme_stylebox(state)
		var sb: StyleBoxFlat = base.duplicate() if base is StyleBoxFlat else StyleBoxFlat.new()
		sb.bg_color = Color(0.45, 0.36, 0.14)
		sb.set_border_width_all(2)
		sb.border_color = ACCENT_COLOR
		add_theme_stylebox_override(state, sb)


func _make_custom_tooltip(_for_text: String) -> Object:
	return build_tooltip(entry, art)


## Cuadro emergente de una entrada de `OrderList`.
static func build_tooltip(e: Dictionary, catalog: ArtCatalog) -> Control:
	var panel := PanelContainer.new()
	panel.theme = load("res://assets/ui/theme.tres")
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var title := Label.new()
	var hotkey: String = String(e.get("hotkey", ""))
	title.text = "%s%s" % [String(e.get("name", "")), " [%s]" % hotkey.to_upper() if hotkey != "" else ""]
	title.add_theme_color_override("font_color", ACCENT_COLOR)
	box.add_child(title)
	var description := String(e.get("description", ""))
	if description != "":
		var d := Label.new()
		d.text = description
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(TIP_WIDTH, 0)
		d.add_theme_color_override("font_color", DIM_COLOR)
		box.add_child(d)
	var cost: Dictionary = e.get("cost", {})
	if not cost.is_empty():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var missing: Array = e.get("missing", [])
		for t: String in cost:
			var key := "ui/" + t
			if catalog != null and catalog.has_entry(key):
				var ic := TextureRect.new()
				ic.texture = catalog.get_texture(key)
				ic.custom_minimum_size = Vector2(24, 24)
				ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
				row.add_child(ic)
			var n := Label.new()
			n.text = "%d" % int(cost[t])
			if t in missing:
				n.add_theme_color_override("font_color", BAD_COLOR)
			row.add_child(n)
		box.add_child(row)
	var reason := String(e.get("reason", ""))
	if reason != "":
		var r := Label.new()
		r.text = reason
		r.add_theme_color_override("font_color", BAD_COLOR)
		box.add_child(r)
	return panel
