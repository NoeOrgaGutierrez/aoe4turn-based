class_name TechPanel
extends MenuLayer
## Panel «Mejoras»: todas las que se investigan en los edificios, en una columna por la edad que las desbloquea, con su
## edificio, lo que hacen, lo que cuestan y cómo las lleva el jugador. Las que ya puede pedir llevan un botón que las encarga
## en el edificio que antes la acabaría; las que están en cola, uno para cancelarlas.

const COLUMN_WIDTH := 236.0
const GAP := 12
const MODEL_PX := 40
const DONE_COLOR := Color(0.55, 0.85, 0.5)
const TEXT_COLOR := Color(0.95, 0.93, 0.87)
const WORST_LAST: Array[String] = ["", "no_resources", "queue_full", "relocating"]
const MUTED_COLOR := Color(0.66, 0.64, 0.6)

var _scroll: ScrollContainer
var _columns: HBoxContainer
var _stock: HBoxContainer
var _session: GameSession
var _state: GameState
var _data: GameData
var _who: String
var _model_of: Callable
var _icon_of: Callable


## Una columna por edad, hasta la última con mejoras: `{age, reached, techs: [{id, status, text}]}`. Arriba, lo que se puede
## pedir o está en cola (juntas, para que no salte de sitio al pedirla); al final, lo ya investigado.
static func columns(state: GameState, data: GameData, who: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for age in range(1, last_age(data) + 1):
		var groups: Array[Array] = [[], [], []]
		for id in data.tech_ids():
			if data.tech_age(id) == age:
				var tech: Dictionary = status(state, data, who, id)
				groups[0 if tech["status"] in ["available", "researching"] else 2 if tech["status"] == "researched" else 1].append(tech)
		var techs: Array[Dictionary] = []
		for group in groups:
			techs.append_array(group)
		out.append({"age": age, "reached": age <= state.age_of(who), "techs": techs})
	return out


## Última edad de la partida que desbloquea alguna mejora.
static func last_age(data: GameData) -> int:
	var last: int = 0
	for id in data.tech_ids():
		last = maxi(last, data.tech_age(id))
	return mini(last, data.last_age())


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


## ¿Se investiga la mejora en `kind`? También vale un edificio que `who` no puede construir, pero tiene (conquistado).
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
	_scroll = ScrollContainer.new()
	box.add_child(_scroll)
	_columns = HBoxContainer.new()
	_columns.add_theme_constant_override("separation", GAP)
	_scroll.add_child(_columns)
	refresh()
	if last_age(_data) < _data.last_age():
		var rest: PackedStringArray = []
		for age in range(last_age(_data) + 1, _data.last_age() + 1):
			rest.append(_data.age_name(age))
		var note: Label = add_label("Sin mejoras nuevas: %s." % ", ".join(rest), 12, MUTED_COLOR)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_button("Cerrar", closed.emit)
	# Al encargar algo y, con la ventana abierta mientras pasa el turno, al resolverse y al poder dar órdenes otra vez.
	session.state_changed.connect(refresh)
	session.turn_started.connect(func(_turn: int) -> void: refresh())


## Vuelve a pintar tus reservas y las columnas.
func refresh() -> void:
	for holder: Node in [_stock, _columns]:
		for c in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
	for t: String in GameData.RESOURCE_TYPES:
		_stock.add_child(_picture(_icon_of.call("ui/" + t), 20))
		_stock.add_child(_word(str(int(_state.stocks_of(_who).get(t, 0)))))
	for column in columns(_state, _data, _who):
		_columns.add_child(_column(column))
	if is_inside_tree():
		_fit()


func _ready() -> void:
	_fit()
	get_viewport().size_changed.connect(_fit)
	_columns.minimum_size_changed.connect(_fit) # los textos con iconos saben lo que ocupan al colocarse


## La lista ocupa lo que necesita; si no cabe en la ventana, se desplaza.
func _fit() -> void:
	var need: Vector2 = _columns.get_combined_minimum_size()
	var room: Vector2 = get_viewport().get_visible_rect().size - Vector2(80, 185)
	_scroll.custom_minimum_size = Vector2(minf(need.x + (10.0 if need.y > room.y else 0.0), room.x),
		minf(need.y + (10.0 if need.x > room.x else 0.0), room.y))


func _column(column: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	col.add_theme_constant_override("separation", 8)
	var age: int = int(column["age"])
	var head: Label = _text(_data.age_name(age), 16, ACCENT if column["reached"] else MUTED_COLOR)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	head.tooltip_text = "Tu edad" if age == _state.age_of(_who) else "Ya desbloqueada" if column["reached"] else "Sin desbloquear"
	head.mouse_filter = Control.MOUSE_FILTER_PASS
	for tech: Dictionary in column["techs"]:
		col.add_child(_card(tech))
	return col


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
