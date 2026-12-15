class_name EndTurnIcon
extends Control
## Icono de "Terminar turno": triángulo con barra (avanzar), dibujado con código en el dorado del acento.

const COLOR := Color(0.85, 0.72, 0.42)


func _draw() -> void:
	var c := size / 2.0
	var h := minf(size.x, size.y) * 0.32
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-h, -h), c + Vector2(h * 0.5, 0.0), c + Vector2(-h, h)]), COLOR)
	draw_rect(Rect2(c + Vector2(h * 0.6, -h), Vector2(h * 0.4, h * 2.0)), COLOR)
