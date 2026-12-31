class_name RtsBar
extends HBoxContainer
## Mandos del tiempo en una partida en tiempo real: parar o seguir y a qué velocidad va. En línea solo se puede parar (para todos).

## El jugador pide parar o seguir.
signal pause_pressed

var session: RtsSession
var _pause: Button
var _speed: Button
var _shown: Array = []


func _init(for_session: RtsSession) -> void:
	name = "RtsBar"
	session = for_session
	add_theme_constant_override("separation", 6)
	_pause = _button()
	_pause.name = "PauseButton"
	_pause.pressed.connect(func() -> void: pause_pressed.emit())
	_pause.draw.connect(_draw_pause)
	_speed = _button()
	_speed.name = "SpeedButton"
	_speed.pressed.connect(change_speed.bind(1))
	_speed.visible = not session.net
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


## Pasa a la velocidad siguiente (o a la anterior, con -1); después de la última vuelve a la primera.
func change_speed(by: int) -> void:
	if session.net:
		return
	var all: Array = session.data.rts["speeds"]
	var at: int = 0
	for i in all.size():
		if is_equal_approx(float(all[i]), session.speed):
			at = i
	session.speed = float(all[posmod(at + by, all.size())])
	refresh()


func refresh() -> void:
	var now: Array = [session.paused, session.speed, session.is_over()]
	if now == _shown:
		return
	_shown = now
	_pause.tooltip_text = "Seguir (Espacio)" if session.paused else "Parar el tiempo (Espacio). Parado también puedes dar órdenes."
	_pause.disabled = session.is_over()
	_speed.disabled = session.is_over()
	_speed.text = "×%s" % String.num(session.speed, 1).trim_suffix(".0")
	_speed.tooltip_text = "Velocidad de la partida (+ y -)"
	_pause.queue_redraw()


func _draw_pause() -> void:
	var c: Vector2 = _pause.size / 2.0
	if session.paused:
		_pause.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -7), c + Vector2(7, 0), c + Vector2(-5, 7)]), EndTurnIcon.COLOR)
		return
	for x: float in [-6.0, 2.0]:
		_pause.draw_rect(Rect2(c + Vector2(x, -7), Vector2(4, 14)), EndTurnIcon.COLOR)
