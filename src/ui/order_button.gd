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
## En la producción del imperio: cuántos van, arriba, y el avance del primero, abajo.
var _count := Label.new()
var _progress: ProgressBar = null


func _init() -> void:
	custom_minimum_size = SIZE
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	expand_icon = false
	_model.set_anchors_preset(Control.PRESET_FULL_RECT)
	_model.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_model.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_model)
	for l: Label in [_turns, _count]:
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.offset_left = 4.0
		l.offset_right = -4.0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if l == _turns else HORIZONTAL_ALIGNMENT_LEFT
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if l == _turns else VERTICAL_ALIGNMENT_TOP
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.07))
		l.add_theme_constant_override("outline_size", 5)
		add_child(l)
	UiAnim.hook_press(self)


func set_entry(e: Dictionary, catalog: ArtCatalog) -> void:
	entry = e
	art = catalog
	order_id = String(e["id"])
	var key: String = String(e["icon"])
	icon = catalog.get_texture(key) if key != "" and catalog.has_entry(key) else null
	disabled = not bool(e["enabled"])
	_turns.text = str(e["turns"]) if e.has("turns") else String(e.get("badge", ""))
	_count.text = "×%d" % int(e["count"]) if int(e.get("count", 1)) > 1 else ""
	if e.has("progress"):
		_show_progress(float(e["progress"]))
		if int(e["turns"]) == 0:
			_turns.text = "–"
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


func _show_progress(part: float) -> void:
	if _progress == null:
		_progress = HudStyle.bar(4)
		_progress.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_progress.offset_top = -4.0
		add_child(_progress)
		_turns.offset_bottom = -3.0
	HudStyle.fill_bar(_progress, part, HudStyle.GOOD)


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
	return build_tooltip(entry)


## Cuadro emergente de una entrada de `OrderList`.
static func build_tooltip(e: Dictionary) -> Control:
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
	var stats := String(e.get("stats", ""))
	if stats != "":
		var s := IconText.new(15)
		s.show_text(stats)
		box.add_child(s)
	var description := IconText.iconize(String(e.get("description", "")))
	if description != "":
		var d := IconText.new(15, TIP_WIDTH)
		d.show_text(description, DIM_COLOR)
		box.add_child(d)
	var cost: Dictionary = e.get("cost", {})
	if not cost.is_empty() or e.has("takes"):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var missing: Array = e.get("missing", [])
		for t: String in cost:
			var n := IconText.new()
			n.show_text("{%s} %d" % [t, int(cost[t])], BAD_COLOR if t in missing else IconText.DEFAULT_COLOR)
			row.add_child(n)
		if e.has("takes"):
			var turns := IconText.new()
			turns.show_text("{turn} %d" % int(e["takes"]))
			row.add_child(turns)
		box.add_child(row)
	var reason := String(e.get("reason", ""))
	if reason != "":
		var r := Label.new()
		r.text = reason
		r.add_theme_color_override("font_color", BAD_COLOR)
		box.add_child(r)
	return panel
