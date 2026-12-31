class_name EndTurnIcon
extends Control
## Icono de "Terminar turno": triángulo con barra (avanzar), dibujado con código en el dorado del acento.

const COLOR := Color(0.85, 0.72, 0.42)
const PENDING_COLOR := Color(1.0, 0.62, 0.25)

## Queda algo por ordenar: en vez de avanzar, una exclamación.
var pending: bool = false:
	set(value):
		if pending != value:
			pending = value
			queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var h := minf(size.x, size.y) * 0.32
	if pending:
		draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.32, -h * 1.1), c + Vector2(h * 0.32, -h * 1.1),
			c + Vector2(h * 0.18, h * 0.4), c + Vector2(-h * 0.18, h * 0.4)]), PENDING_COLOR)
		draw_circle(c + Vector2(0, h * 0.85), h * 0.26, PENDING_COLOR)
		return
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-h, -h), c + Vector2(h * 0.5, 0.0), c + Vector2(-h, h)]), COLOR)
	draw_rect(Rect2(c + Vector2(h * 0.6, -h), Vector2(h * 0.4, h * 2.0)), COLOR)
