class_name FightReport
extends MenuLayer
## Parte de los combates del último turno: cada uno con su resultado y sus golpes, uno por línea.


func _init(fights: Array[Dictionary]) -> void:
	super._init("Combates del turno", 0.6, 560.0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	scroll.add_child(col)
	for fight in fights:
		_line(col, String(fight["title"]), 16, ACCENT)
		for l: Dictionary in fight["lines"]:
			_line(col, String(l["text"]), 13, l["color"])
		col.add_child(HSeparator.new())
	var fit := func() -> void: scroll.custom_minimum_size = Vector2(560, clampf(col.get_combined_minimum_size().y + 8.0, 60.0, 380.0))
	col.minimum_size_changed.connect(fit) # los textos con iconos saben lo que ocupan al colocarse
	fit.call()
	add_button("Cerrar", closed.emit)


func _line(col: VBoxContainer, text: String, font_size: int, color: Color) -> void:
	var l := IconText.new(font_size, 540.0)
	l.show_text(text, color)
	col.add_child(l)
