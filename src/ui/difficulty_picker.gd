class_name DifficultyPicker
extends CanvasLayer
## Selector de dificultad del rival (#222, parte 5) al empezar la partida: un botón por nivel de `data/ai.json`.

signal chosen(level: String)

const UI_THEME := preload("res://assets/ui/theme.tres")
const NAMES := {"easy": "Fácil", "normal": "Normal", "hard": "Difícil"}
const HINTS := {
	"easy": "Rival con menos aldeanos y tropas; ataca más tarde.",
	"normal": "Rival equilibrado.",
	"hard": "Rival con más aldeanos y tropas, ataca antes y recolecta un 15 % más.",
}


func _ready() -> void:
	layer = 100
	var data := GameData.new()
	data.load_all()
	var back := ColorRect.new()
	back.color = Color(0.05, 0.05, 0.07, 0.92)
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
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	var title := Label.new()
	title.text = "Dificultad del rival"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for level in data.ai_difficulties():
		var b := Button.new()
		b.text = String(NAMES.get(level, level))
		b.tooltip_text = String(HINTS.get(level, ""))
		b.custom_minimum_size = Vector2(240, 36)
		b.pressed.connect(func() -> void: chosen.emit(level))
		box.add_child(b)
		var hint := Label.new()
		hint.text = String(HINTS.get(level, ""))
		hint.add_theme_font_size_override("font_size", 10)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(hint)
		if level == data.ai_default_difficulty():
			b.grab_focus.call_deferred()
