class_name MenuLayer
extends CanvasLayer
## Base de los menús (#225): fondo oscuro, panel centrado con el tema plano (`assets/ui/theme.tres`) y una columna.
## Esc cierra el menú de más arriba (`closed`) y mientras hay uno abierto las teclas no llegan al juego.

signal closed

const UI_THEME := preload("res://assets/ui/theme.tres")
const ACCENT := Color(0.85, 0.72, 0.42)

var box: VBoxContainer
var title_label: Label
## Si es false, Esc no cierra el menú (el principal).
var closable: bool = true


func _init(title: String = "", dim: float = 0.88, min_width: float = 320.0) -> void:
	layer = 100
	var back := ColorRect.new()
	back.color = Color(0.05, 0.05, 0.07, dim)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme = UI_THEME
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	box = VBoxContainer.new()
	box.custom_minimum_size = Vector2(min_width, 0)
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	title_label = Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 22)
	title_label.add_theme_color_override("font_color", ACCENT)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.visible = title != ""
	box.add_child(title_label)


func add_button(text: String, action: Callable, target: Node = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 34)
	b.pressed.connect(action)
	(target if target != null else box).add_child(b)
	return b


func add_label(text: String, size: int = 12, color: Color = Color(0.9, 0.87, 0.78)) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null:
		return
	if k.pressed and not k.echo and k.keycode == KEY_ESCAPE and closable:
		closed.emit()
	get_viewport().set_input_as_handled()
