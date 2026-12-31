class_name RtsBar
extends HBoxContainer
## Mando del tiempo en una partida en tiempo real: parar o seguir. En línea se para para todos.

## El jugador pide parar o seguir.
signal pause_pressed

var session: RtsSession
var _pause: Button
var _shown: Array = []


func _init(for_session: RtsSession) -> void:
	name = "RtsBar"
	session = for_session
	add_theme_constant_override("separation", 6)
	_pause = _button()
	_pause.name = "PauseButton"
	_pause.pressed.connect(func() -> void: pause_pressed.emit())
	_pause.draw.connect(_draw_pause)
	refresh()


func _button() -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(42, 26)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	for look: String in ["normal", "hover", "pressed", "disabled"]:
		var box: StyleBoxFlat = (Hud.UI_THEME.get_stylebox(look, "Button") as StyleBoxFlat).duplicate()
		box.set_content_margin_all(2.0)
		b.add_theme_stylebox_override(look, box)
	add_child(b)
	return b


func refresh() -> void:
	var now: Array = [session.paused, session.is_over()]
	if now == _shown:
		return
	_shown = now
	_pause.tooltip_text = "Seguir (Espacio)" if session.paused else "Parar el tiempo (Espacio). Parado también puedes dar órdenes."
	_pause.disabled = session.is_over()
	_pause.queue_redraw()


func _draw_pause() -> void:
	var c: Vector2 = _pause.size / 2.0
	if session.paused:
		_pause.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -7), c + Vector2(7, 0), c + Vector2(-5, 7)]), EndTurnIcon.COLOR)
		return
	for x: float in [-6.0, 2.0]:
		_pause.draw_rect(Rect2(c + Vector2(x, -7), Vector2(4, 14)), EndTurnIcon.COLOR)
