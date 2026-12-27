class_name TechPanel
extends MenuLayer
## Panel «Mejoras»: todas las que se investigan en los edificios, en una columna por la edad que las desbloquea, con su
## edificio, lo que hacen, lo que cuestan y cómo las lleva el jugador. Solo se consulta: se encargan en su edificio.

const COLUMN_WIDTH := 236.0
const GAP := 12
const MODEL_PX := 40
const DONE_COLOR := Color(0.55, 0.85, 0.5)
const TEXT_COLOR := Color(0.95, 0.93, 0.87)
const MUTED_COLOR := Color(0.66, 0.64, 0.6)

var _scroll: ScrollContainer
var _columns: HBoxContainer
var _state: GameState
var _data: GameData
var _who: String


## Una columna por edad, hasta la última con mejoras: `{age, reached, techs: [{id, status, text}]}`.
static func columns(state: GameState, data: GameData, who: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for age in range(1, last_age(data) + 1):
		var techs: Array[Dictionary] = []
		for id in data.tech_ids():
			if data.tech_age(id) == age:
				techs.append(status(state, data, who, id))
		out.append({"age": age, "reached": age <= state.age_of(who), "techs": techs})
	return out


## Última edad que desbloquea alguna mejora.
static func last_age(data: GameData) -> int:
	var last: int = 0
	for id in data.tech_ids():
		last = maxi(last, data.tech_age(id))
	return last


## Cómo lleva `who` la mejora: `{id, status, text}`. `status` es el de `Progress.tech_state` o "no_building" (podría
## investigarla, pero no tiene dónde).
static func status(state: GameState, data: GameData, who: String, id: String) -> Dictionary:
	var code: String = Progress.tech_state(state, data, who, id)
	var text: String = ""
	match code:
		"researched":
			text = "Investigada"
		"researching":
			text = "En cola"
			for b: Building in state.buildings.values():
				if b.owner == who and not b.queue.is_empty() and String(b.queue[0].get("tech", "")) == id:
					text = "Investigando: %s" % CombatTip._turns(int(b.queue[0]["remaining"]))
		"locked_age":
			text = "" # ya lo dice la cabecera de su columna
		"locked_requires":
			text = "Antes: %s" % data.tech_name(data.tech_requires(id), state.civ_of(who))
		"available":
			text = "Disponible"
			if not _has_place(state, data, who, id):
				code = "no_building"
				text = "Te falta el edificio"
	return {"id": id, "status": code, "text": text}


## Edificios donde `who` investiga la mejora: el suyo y los que hacen su trabajo en esa civilización.
static func places(state: GameState, data: GameData, who: String, id: String) -> Array[String]:
	var out: Array[String] = [data.tech_building(id)]
	for kind: String in data.buildings:
		if not out.has(kind) and data.queue_capacity(kind) > 0 \
				and state.mods_of(who, data).roles(kind).has(data.tech_building(id)):
			out.append(kind)
	return out


static func _has_place(state: GameState, data: GameData, who: String, id: String) -> bool:
	var kinds: Array[String] = places(state, data, who, id)
	for b: Building in state.buildings.values():
		if b.owner == who and b.complete and not b.is_ruined() and kinds.has(b.kind):
			return true
	return false


## `model_of`: tipo de edificio -> Texture2D. `icon_of`: clave de icono -> Texture2D (null = sin dibujo).
func _init(state: GameState, data: GameData, who: String, model_of: Callable, icon_of: Callable) -> void:
	_state = state
	_data = data
	_who = who
	super._init("Mejoras", 0.6, 0.0)
	_scroll = ScrollContainer.new()
	box.add_child(_scroll)
	_columns = HBoxContainer.new()
	_columns.add_theme_constant_override("separation", GAP)
	_scroll.add_child(_columns)
	for column in columns(state, data, who):
		_columns.add_child(_column(column, model_of, icon_of))
	if last_age(data) < data.age_count():
		var rest: PackedStringArray = []
		for age in range(last_age(data) + 1, data.age_count() + 1):
			rest.append(data.age_name(age))
		var note: Label = add_label("Sin mejoras nuevas: %s." % ", ".join(rest), 12, MUTED_COLOR)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_button("Cerrar", closed.emit)


func _ready() -> void:
	_fit()
	get_viewport().size_changed.connect(_fit)


## La lista ocupa lo que necesita; si no cabe en la ventana, se desplaza.
func _fit() -> void:
	var need: Vector2 = _columns.get_combined_minimum_size()
	var room: Vector2 = get_viewport().get_visible_rect().size - Vector2(80, 185)
	_scroll.custom_minimum_size = Vector2(minf(need.x + (10.0 if need.y > room.y else 0.0), room.x),
		minf(need.y + (10.0 if need.x > room.x else 0.0), room.y))


func _column(column: Dictionary, model_of: Callable, icon_of: Callable) -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	col.add_theme_constant_override("separation", 8)
	var age: int = int(column["age"])
	var head: Label = _text(_data.age_name(age), 16, ACCENT if column["reached"] else MUTED_COLOR)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var when: String = "Tu edad" if age == _state.age_of(_who) else "Ya desbloqueada" if column["reached"] else "Sin desbloquear"
	var sub: Label = _text(when, 12, TEXT_COLOR if column["reached"] else MUTED_COLOR)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	for tech: Dictionary in column["techs"]:
		col.add_child(_card(tech, model_of, icon_of))
	return col


func _card(tech: Dictionary, model_of: Callable, icon_of: Callable) -> Control:
	var id: String = tech["id"]
	var code: String = tech["status"]
	var open: bool = code in ["available", "researching", "researched"]
	var frame := PanelContainer.new()
	frame.name = "Mejora_" + id
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.13, 0.16)
	style.border_color = DONE_COLOR.darkened(0.3) if code == "researched" else Color(ACCENT, 0.7 if open else 0.2)
	style.set_border_width_all(1)
	style.set_content_margin_all(8)
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	frame.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	frame.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	head.add_child(_picture(model_of.call(_data.tech_building(id)), MODEL_PX))
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 0)
	head.add_child(names)
	names.add_child(_text(_data.tech_name(id, _state.civ_of(_who)), 15, ACCENT))
	var where: PackedStringArray = []
	for kind in places(_state, _data, _who, id):
		where.append(_data.display_name(kind))
	names.add_child(_text(" o ".join(where), 12, MUTED_COLOR))
	col.add_child(_text(_data.tech_description(id, _state.civ_of(_who)), 13, TEXT_COLOR))
	var price := HBoxContainer.new()
	price.add_theme_constant_override("separation", 4)
	col.add_child(price)
	var cost: Dictionary = _data.tech_cost(id)
	for t: String in GameData.RESOURCE_TYPES:
		if int(cost.get(t, 0)) > 0:
			price.add_child(_picture(icon_of.call("ui/" + t), 18))
			price.add_child(_word(str(int(cost[t]))))
	price.add_child(_word("· %s" % CombatTip._turns(_data.tech_turns(id))))
	if tech["text"] != "":
		col.add_child(_text(String(tech["text"]), 13,
			DONE_COLOR if code == "researched" else ACCENT if open else MUTED_COLOR))
	if not open:
		head.modulate.a = 0.75
	return frame


func _picture(texture: Texture2D, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return r


## Texto corto de una sola línea, para ir en fila con otros.
func _word(text: String) -> Label:
	var l: Label = _text(text, 13, TEXT_COLOR)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


func _text(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -2)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
