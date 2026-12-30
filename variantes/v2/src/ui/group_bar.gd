class_name GroupBar
extends HBoxContainer
## Grupos de control que hay hechos (`ControlGroups`): su número, el retrato de su tropa más numerosa, cuántas son y su vida.
## Clic: los selecciona (doble clic: lleva la cámara), como las teclas 1 a 9.

signal group_pressed(group: int)

const PORTRAIT_PX := 28

var groups: ControlGroups = null
var _shown: Array = []


## `{group, kind, count, hp}` de cada grupo con alguien vivo.
static func rows(made: ControlGroups, state: GameState, who: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for group in range(ControlGroups.FIRST_GROUP, ControlGroups.LAST_GROUP + 1):
		var by_kind: Dictionary = {}
		var hp: int = 0
		var most: int = 0
		var ids: Array[int] = made.members(group, state, who)
		for id in ids:
			var u: Unit = state.units[id]
			by_kind[u.kind] = int(by_kind.get(u.kind, 0)) + 1
			hp += u.hp
			most += u.max_hp
		if ids.is_empty():
			continue
		var kinds: Array = by_kind.keys()
		kinds.sort_custom(func(a: String, b: String) -> bool: return by_kind[a] > by_kind[b] if by_kind[a] != by_kind[b] else a < b)
		out.append({"group": group, "kind": kinds[0], "count": ids.size(), "hp": float(hp) / maxi(most, 1)})
	return out


func _init() -> void:
	name = "Groups"
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `portrait`: del tipo de tropa a su retrato.
func refresh(session: GameSession, portrait: Callable) -> void:
	if groups == null:
		return
	var list: Array[Dictionary] = rows(groups, session.state, session.me)
	var look: Array = [list, session.age_of()]
	if look == _shown:
		return
	_shown = look
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for r in list:
		add_child(_tab(r, portrait.call(r["kind"])))


func _tab(r: Dictionary, picture: Texture2D) -> Button:
	var b: Button = HudStyle.flat_button("Group_%d" % int(r["group"]))
	for st: String in ["normal", "hover", "pressed"]:
		var style: StyleBoxFlat = HudStyle.plate()
		if st != "normal":
			style.border_color = Color(0.85, 0.72, 0.42)
		b.add_theme_stylebox_override(st, style)
	b.custom_minimum_size = Vector2(72, 40)
	b.tooltip_text = "Grupo %d: %d. Tecla %d o clic para seleccionarlo; dos veces, para ir.\nMayús+%d lo cambia por lo que tengas seleccionado." \
		% [r["group"], r["count"], r["group"], r["group"]]
	b.pressed.connect(func() -> void: group_pressed.emit(int(r["group"])))
	var line := HBoxContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 3)
	b.add_child(line)
	line.add_child(_label(str(r["group"]), 13, Color(0.85, 0.72, 0.42)))
	var icon := TextureRect.new()
	icon.texture = picture
	icon.custom_minimum_size = Vector2(PORTRAIT_PX, PORTRAIT_PX)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(icon)
	line.add_child(_label(str(r["count"]), 14, IconText.DEFAULT_COLOR))
	var life: ProgressBar = HudStyle.bar(3)
	life.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 2)
	HudStyle.fill_bar(life, float(r["hp"]), HudStyle.life_color(float(r["hp"])))
	b.add_child(life)
	return b


func _label(text: String, font: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	return l
