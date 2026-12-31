class_name HudStyle
extends RefCounted
## Aspecto común de los recuadros que flotan sobre el mapa (ejército, producción, grupos, jugadores) y sus piezas pequeñas.

const GOOD := Color(0.55, 0.83, 0.45)
const BAD := Color(1.0, 0.45, 0.4)
const DIM := Color(0.65, 0.63, 0.58)


## Recuadro oscuro con filete dorado.
static func plate() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.09, 0.11, 0.86)
	style.border_color = Color(0.45, 0.38, 0.24)
	style.set_border_width_all(1)
	style.set_content_margin_all(6.0)
	return style


## Botón sin marco: solo se aclara al pasar el ratón.
static func flat_button(node_name: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1, 1, 1, 0.12 if st == "hover" else 0.2 if st == "pressed" else 0.0)
		b.add_theme_stylebox_override(st, style)
	return b


## Barra fina sin texto; se pinta con `fill_bar`.
static func bar(height: float) -> ProgressBar:
	var out := ProgressBar.new()
	out.custom_minimum_size = Vector2(0, height)
	out.show_percentage = false
	out.max_value = 1.0
	out.step = 0.01
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["background", "fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0.7)
		out.add_theme_stylebox_override(side, style)
	return out


static func fill_bar(to: ProgressBar, part: float, color: Color) -> void:
	to.value = part
	(to.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = color


## De rojo (casi sin vida) a verde (entera).
static func life_color(part: float) -> Color:
	return Color(0.85, 0.25, 0.2).lerp(Color(0.35, 0.8, 0.35), part)
