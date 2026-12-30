class_name TechPanel
extends MenuLayer
## Panel «Mejoras»: todas las que se investigan en los edificios, separadas por tipo en pestañas (recolección, combate, tropas).
## En cada una, una fila por línea de mejoras y una columna por la edad que las desbloquea, con su edificio, lo que hacen, lo que
## cuestan y cómo las lleva el jugador. Las que ya puede pedir llevan un botón que las encarga en el edificio que antes la
## acabaría; las que están en cola, uno para cancelarlas.

## Tipos de `GameData.tech_group`, en el orden de sus pestañas: `[nombre, icono, color]`.
const GROUPS := {
	"gather": ["Recolección", "ui/villager", Color(0.55, 0.78, 0.42)],
	"combat": ["Ataque y armadura", "ui/attack", Color(0.88, 0.45, 0.36)],
	"troops": ["Evolución de tropas", "ui/army_form", Color(0.45, 0.66, 0.9)],
	"other": ["Otras", "ui/age", Color(0.75, 0.6, 0.85)],
}
const COLUMN_WIDTH := 200.0
const GAP := 12
const MODEL_PX := 40
const MIN_SIZE := Vector2(1048, 400) ## para que la ventana no cambie de tamaño entre pestañas
const DONE_COLOR := Color(0.55, 0.85, 0.5)
const TEXT_COLOR := Color(0.95, 0.93, 0.87)
const WORST_LAST: Array[String] = ["", "no_resources", "queue_full", "relocating"]
const MUTED_COLOR := Color(0.66, 0.64, 0.6)

var _scroll: ScrollContainer
var _tabs: HBoxContainer
var _rows: VBoxContainer
var _stock: HBoxContainer
var _session: GameSession
var _state: GameState
var _data: GameData
var _who: String
var _model_of: Callable
var _icon_of: Callable

static var _group: String = "gather" # la pestaña abierta; se recuerda al volver a abrir el panel


## Las mejoras que se pueden llegar a pedir en la partida: las de después de la era final no salen.
static func shown_ids(data: GameData) -> Array[String]:
	var out: Array[String] = []
	for id in data.tech_ids():
		if data.tech_age(id) <= data.last_age():
			out.append(id)
	return out


## Tipos que tienen alguna mejora, en el orden de sus pestañas.
static func groups(data: GameData) -> Array[String]:
	var out: Array[String] = []
	for group: String in GROUPS:
		if shown_ids(data).any(func(id: String) -> bool: return data.tech_group(id) == group):
			out.append(group)
	return out


## Edades que desbloquean alguna mejora del tipo: las columnas de su pestaña.
static func ages(data: GameData, group: String) -> Array[int]:
	var out: Array[int] = []
	for id in shown_ids(data):
		if data.tech_group(id) == group and not out.has(data.tech_age(id)):
			out.append(data.tech_age(id))
	out.sort()
	return out


## Las mejoras del tipo en filas, una por línea (cada mejora con las que la siguen): `[{edad: [{id, status, text}]}]`.
static func lines(state: GameState, data: GameData, who: String, group: String) -> Array[Dictionary]:
	var by_first: Dictionary = {}
	for id in shown_ids(data):
		if data.tech_group(id) != group:
			continue
		var first: String = id
		while data.tech_requires(first) != "" and data.tech_group(data.tech_requires(first)) == group:
			first = data.tech_requires(first)
		var line: Dictionary = by_first.get_or_add(first, {})
		line.get_or_add(data.tech_age(id), []).append(status(state, data, who, id))
	var out: Array[Dictionary] = []
	out.assign(by_first.values())
	return out


## Cuántas del tipo podría pedir ya `who` (tiene la edad, la previa y el edificio).
static func available_count(state: GameState, data: GameData, who: String, group: String) -> int:
	var n: int = 0
	for id in shown_ids(data):
		if data.tech_group(id) == group and status(state, data, who, id)["status"] == "available":
			n += 1
	return n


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
					text = "Investigando: %d {turn}" % int(b.queue[0]["remaining"])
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


## Edificios que puede construir `who` para investigar la mejora: el suyo y los que hacen su trabajo en esa civilización.
static func places(state: GameState, data: GameData, who: String, id: String) -> Array[String]:
	var out: Array[String] = []
	if data.available_to(data.tech_building(id), state.civ_of(who)):
		out.append(data.tech_building(id))
	for kind: String in data.buildings:
		if not out.has(kind) and data.available_to(kind, state.civ_of(who)) and _researches(state, data, who, kind, id):
			out.append(kind)
	return out


## ¿Se investiga la mejora en `kind`? También vale un edificio que `who` no puede construir, pero tiene (de una partida guardada).
static func _researches(state: GameState, data: GameData, who: String, kind: String, id: String) -> bool:
	return data.queue_capacity(kind) > 0 and state.mods_of(who, data).roles(kind).has(data.tech_building(id))


static func _has_place(state: GameState, data: GameData, who: String, id: String) -> bool:
	for b: Building in state.buildings.values():
		if b.owner == who and b.complete and not b.is_ruined() and _researches(state, data, who, b.kind, id):
			return true
	return false


## Dónde encargaría `who` la mejora: `{building, reason}`, con `reason` como en `Progress.can_research` ("" si se puede) o
## "relocating". De los que pueden, el que tiene menos turnos en cola (a igualdad, el más antiguo). `building` es -1 si no
## tiene ningún edificio que la investigue.
static func place_for(state: GameState, data: GameData, who: String, id: String, resolving: bool = false) -> Dictionary:
	var out: Dictionary = {"building": -1, "reason": "no_building"}
	var least: int = 0
	for b: Building in state.buildings.values():
		if b.owner != who or not b.complete or b.is_ruined() or not _researches(state, data, who, b.kind, id):
			continue
		var reason: String = Progress.can_research(state, data, b, id, resolving)
		if b.relocate_remaining > 0 and not resolving:
			reason = "relocating"
		var wait: int = 0
		for job in b.queue:
			wait += int(job["remaining"])
		# Si ninguno puede, cuenta el motivo del que está más cerca de poder: «Cola llena» solo si lo están todas.
		var rank: int = WORST_LAST.find(reason)
		var best: int = WORST_LAST.find(out["reason"])
		if out["building"] == -1 or rank < best or (rank == best and wait < least):
			out = {"building": b.id, "reason": reason}
			least = wait
	return out


## Dónde está en cola la mejora: `{building, index}`, o vacío si no lo está.
static func queued_at(state: GameState, who: String, id: String) -> Dictionary:
	for b: Building in state.buildings.values():
		if b.owner == who:
			for i in b.queue.size():
				if String(b.queue[i].get("tech", "")) == id:
					return {"building": b.id, "index": i}
	return {}


## `model_of`: tipo de edificio -> Texture2D. `icon_of`: clave de icono -> Texture2D (null = sin dibujo).
func _init(session: GameSession, model_of: Callable, icon_of: Callable) -> void:
	_session = session
	_state = session.state
	_data = session.data
	_who = session.me
	_model_of = model_of
	_icon_of = icon_of
	super._init("Mejoras", 0.6, 0.0)
	_stock = HBoxContainer.new()
	_stock.alignment = BoxContainer.ALIGNMENT_CENTER
	_stock.add_theme_constant_override("separation", 4)
	box.add_child(_stock)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", GAP)
	box.add_child(_tabs)
	_scroll = ScrollContainer.new()
	box.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 8)
	_scroll.add_child(_rows)
	refresh()
	add_button("Cerrar", closed.emit)
	# Al encargar algo y, con la ventana abierta mientras pasa el turno, al resolverse y al poder dar órdenes otra vez.
	session.state_changed.connect(refresh)
	session.turn_started.connect(func(_turn: int) -> void: refresh())


## Vuelve a pintar tus reservas y las mejoras de la pestaña abierta.
func refresh() -> void:
	for holder: Node in [_stock, _tabs, _rows]:
		for c in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
	for t: String in GameData.RESOURCE_TYPES:
		_stock.add_child(_picture(_icon_of.call("ui/" + t), 20))
		_stock.add_child(_word(str(int(_state.stocks_of(_who).get(t, 0)))))
	for group in groups(_data):
		_tabs.add_child(_tab(group))
	_rows.add_child(_ages_row())
	for line in lines(_state, _data, _who, _group):
		_rows.add_child(_rule())
		_rows.add_child(_line_row(line))
	if is_inside_tree():
		_fit()


## Abre la pestaña de ese tipo.
func show_group(group: String) -> void:
	_group = group
	_scroll.scroll_vertical = 0
	refresh()


func _ready() -> void:
	_fit()
	get_viewport().size_changed.connect(_fit)
	_rows.minimum_size_changed.connect(_fit) # los textos con iconos saben lo que ocupan al colocarse


## La lista ocupa lo que necesita; si no cabe en la ventana, se desplaza.
func _fit() -> void:
	var need: Vector2 = _rows.get_combined_minimum_size().max(MIN_SIZE)
	var room: Vector2 = get_viewport().get_visible_rect().size - Vector2(80, 230)
	_scroll.custom_minimum_size = Vector2(minf(need.x + (10.0 if need.y > room.y else 0.0), room.x),
		minf(need.y + (10.0 if need.x > room.x else 0.0), room.y))


## Pestaña de un tipo: su icono, su nombre y cuántas se pueden pedir ya.
func _tab(group: String) -> Button:
	var b := Button.new()
	b.name = "Tipo_" + group
	var n: int = available_count(_state, _data, _who, group)
	b.text = String(GROUPS[group][0]) + (" (%d)" % n if n > 0 else "")
	b.tooltip_text = "Puedes pedir %d" % n if n > 0 else "Ahora no puedes pedir ninguna"
	b.icon = _icon_of.call(String(GROUPS[group][1]))
	b.add_theme_constant_override("icon_max_width", 22)
	b.custom_minimum_size = Vector2(0, 36)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var color: Color = GROUPS[group][2]
	var open: bool = group == _group
	for state_name: String in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(color.darkened(0.55), 0.9 if open else 0.45 if state_name == "hover" else 0.2)
		style.border_color = color if open else Color(color, 0.35)
		style.border_width_bottom = 3
		style.set_content_margin_all(6)
		b.add_theme_stylebox_override(state_name, style)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(key, Color.WHITE if open else color.lightened(0.3))
	b.pressed.connect(show_group.bind(group))
	return b


func _ages_row() -> Control:
	var row: HBoxContainer = _row()
	for age in ages(_data, _group):
		var reached: bool = age <= _state.age_of(_who)
		var head: Label = _text(_data.age_name(age), 16, ACCENT if reached else MUTED_COLOR)
		head.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.tooltip_text = "Tu edad" if age == _state.age_of(_who) else "Ya desbloqueada" if reached else "Sin desbloquear"
		head.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(head)
	return row


## Una línea de mejoras, cada una bajo su edad.
func _line_row(line: Dictionary) -> Control:
	var row: HBoxContainer = _row()
	for age in ages(_data, _group):
		var cell := VBoxContainer.new()
		cell.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
		for tech: Dictionary in line.get(age, []):
			cell.add_child(_card(tech))
		row.add_child(cell)
	return row


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", GAP)
	return row


## Raya del color del tipo entre una línea y la siguiente.
func _rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.color = Color(GROUPS[_group][2], 0.3)
	rule.custom_minimum_size = Vector2(0, 1)
	return rule


func _card(tech: Dictionary) -> Control:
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
	var kinds: Array[String] = places(_state, _data, _who, id)
	var place: TextureRect = _picture(_model_of.call(kinds[0]), MODEL_PX)
	head.add_child(place)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 0)
	head.add_child(names)
	names.add_child(_text(_data.tech_name(id, _state.civ_of(_who)), 15, ACCENT))
	var where: PackedStringArray = []
	for kind in kinds:
		where.append(_data.display_name(kind, _state.age_of(_who)))
	place.tooltip_text = "Se investiga en: %s" % " o ".join(where)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(_rich(IconText.iconize(_data.tech_description(id, _state.civ_of(_who))), TEXT_COLOR))
	col.add_child(_rich("%s  {turn} %d" % [IconText.cost(_data.tech_cost(id)), _data.tech_turns(id)], TEXT_COLOR))
	if tech["text"] != "" and code != "available": # la disponible lo dice con su botón
		col.add_child(_rich(String(tech["text"]),
			DONE_COLOR if code == "researched" else ACCENT if open else MUTED_COLOR))
	if not open:
		head.modulate.a = 0.75
	elif code == "available":
		col.add_child(_order_button(id))
	elif code == "researching":
		var at: Dictionary = queued_at(_state, _who, id)
		var cancel: Button = add_button("Cancelar", func() -> void:
			_session.cancel_queued(int(at["building"]), int(at["index"])), col)
		cancel.name = "Cancelar_" + id
		cancel.tooltip_text = "Recuperas lo que costó"
		cancel.disabled = _session.is_resolving
	return frame


## Botón que encarga la mejora; apagado y con el motivo si ahora no se puede.
func _order_button(id: String) -> Button:
	var place: Dictionary = place_for(_state, _data, _who, id, _session.is_resolving)
	var reason: String = place["reason"]
	var text: String = "Evolucionar" if _data.tech_unit(id) != "" else "Investigar"
	if reason != "":
		text = String(OrderList.REASONS.get(reason, reason))
	var b := Button.new()
	b.name = "Pedir_" + id
	b.text = text
	b.disabled = reason != ""
	b.custom_minimum_size = Vector2(0, 30)
	b.pressed.connect(func() -> void: _session.research_tech(int(place["building"]), id))
	return b


func _picture(texture: Texture2D, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return r


## Texto con iconos, partido en líneas al ancho de la tarjeta.
func _rich(text: String, color: Color) -> IconText:
	var l := IconText.new(13, COLUMN_WIDTH - 18.0)
	l.show_text(text, color)
	return l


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
