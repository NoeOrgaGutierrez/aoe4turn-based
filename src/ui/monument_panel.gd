class_name MonumentPanel
extends MenuLayer
## Ventana de avanzar de edad: los dos monumentos posibles, uno al lado del otro, con la ventaja que da cada uno, lo que
## cuestan y lo que tardan. Si aún no se puede pagar se ve igual, con «Construir» apagado y el motivo. Elegir uno emite `chosen` con el encargo de obra (`monument:<ventaja>`).

signal chosen(kind: String)

const CARD_WIDTH := 250.0
const MODEL_PX := 150


## `model`: dibujo del monumento de esa civilización y edad (null = sin dibujo). `icon_of`: clave de icono -> Texture2D.
func _init(state: GameState, data: GameData, who: String, model: Texture2D, icon_of: Callable) -> void:
	var target: int = Progress.next_age(state, data, who)
	var civ: String = state.civ_of(who)
	super._init("Avanzar a %s" % data.age_name(target), 0.6, CARD_WIDTH * 2.0 + 16.0)
	var intro: Label = add_label("Elige qué monumento construir. Su ventaja dura toda la partida.", 14)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var reason: String = OrderList.age_reason(Progress.can_advance(state, data, who))
	for id in data.monument_advantages(civ, target):
		row.add_child(_card(data, id, data.monument_name(civ, target), model, icon_of.call(data.advantage_icon(id)), reason == ""))
	var costs: PackedStringArray = []
	var cost: Dictionary = data.age_cost(target)
	for t: String in GameData.RESOURCE_TYPES:
		if int(cost.get(t, 0)) > 0:
			costs.append("%d de %s" % [int(cost[t]), String(Hud.BAR_NAMES[t]).to_lower()])
	var info: Label = add_label("Cuesta %s. Son %d turnos de trabajo de un aldeano; pueden ayudar hasta %d." % [
		" y ".join(costs), state.mods_of(who, data).age_effort(target), data.max_builders("monument")])
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if reason != "":
		var why: Label = add_label(reason, 14, OrderButton.BAD_COLOR)
		why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_button("Ahora no", closed.emit)


func _card(data: GameData, id: String, monument: String, model: Texture2D, icon: Texture2D, can_build: bool) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.13, 0.16)
	style.border_color = Color(ACCENT, 0.6)
	style.set_border_width_all(1)
	style.set_content_margin_all(12)
	frame.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	frame.add_child(col)
	col.add_child(_picture(model, MODEL_PX))
	col.add_child(_text(monument, 13, Color(0.75, 0.73, 0.68)))
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(_picture(icon, 28))
	var title: Label = _text(data.advantage_name(id), 18, ACCENT)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.add_child(title)
	col.add_child(head)
	var what: Label = _text(data.advantage_description(id), 15, Color(0.95, 0.93, 0.87))
	what.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(what)
	var b: Button = add_button("Construir", func() -> void: chosen.emit("monument:" + id), col)
	b.name = "Monumento_" + id
	b.disabled = not can_build
	return frame


func _picture(texture: Texture2D, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return r


func _text(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
