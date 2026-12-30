class_name SelectionPanel
extends PanelContainer
## Panel de selección (#182, parte 3), abajo en el centro: retrato, nombre, estado y, según el caso, el avance
## de la obra o de la producción, o un icono con la cantidad por cada tipo de unidad. Sin selección se oculta.
## Solo pinta lo que calcula `SelectionSummary`.

## Lado del retrato y de los iconos de cada tipo de unidad del grupo.
const PORTRAIT_PX := 84
const GROUP_PX := 32
const ACCENT_COLOR := Color(0.85, 0.72, 0.42)
## Ancho en el que se parten los textos largos (la ventaja de un monumento).
const WRAP := 220.0
const LONG_TEXT := 40
const DIM_COLOR := Color(0.9, 0.87, 0.78, 0.75)

## El jugador ha pulsado un tipo de tropa de las seleccionadas: se queda solo con ellas.
signal troops_picked(ids: Array[int])

var session: GameSession = null
var art: ArtCatalog = ArtCatalog.load_default()
var selected_ids: Array[int] = []
var selected_building: int = -1
var summary: Dictionary = SelectionSummary.empty()

var _portrait: TextureRect
var _title: IconText
var _detail: IconText
var _bar: ProgressBar
var _life: ProgressBar
var _groups: HBoxContainer
var _shown: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(48, 48)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := VBoxContainer.new()
	face.alignment = BoxContainer.ALIGNMENT_CENTER
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(face)
	face.add_child(_portrait)
	_life = HudStyle.bar(6)
	face.add_child(_life)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_title = IconText.new()
	col.add_child(_title)
	_detail = IconText.new(13)
	col.add_child(_detail)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 8)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_bar)
	_groups = HBoxContainer.new()
	_groups.add_theme_constant_override("separation", 10)
	_groups.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_groups)
	visible = false


func bind(game_session: GameSession) -> void:
	session = game_session
	session.state_changed.connect(refresh)
	refresh()


func set_units(ids: Array[int]) -> void:
	selected_ids = ids.duplicate()
	refresh()


func set_building(id: int) -> void:
	selected_building = id
	refresh()


func refresh() -> void:
	if session == null or session.state == null:
		return
	summary = SelectionSummary.summarize(session.state, session.data, selected_ids, selected_building, _viewer())
	if summary["mode"] == "empty":
		visible = false
		_shown = false
		return
	_refresh_portrait(String(summary["portrait"]))
	var hp: Dictionary = summary["hp"]
	_life.visible = not hp.is_empty()
	if _life.visible:
		var part: float = float(hp["current"]) / maxi(int(hp["max"]), 1)
		HudStyle.fill_bar(_life, part, HudStyle.life_color(part))
	# Lo que hace una unidad, si es solo un icono, va junto al nombre.
	var doing: String = String(summary["detail"])
	var beside: bool = summary["mode"] == "unit" and IconText.length(doing) <= 2
	_title.show_text(String(summary["title"]) + ("  " + doing if beside else ""), ACCENT_COLOR)
	var lines: PackedStringArray = []
	if session.watching and session.state.buildings.has(selected_building):
		var whose: String = session.state.of_whom((session.state.buildings[selected_building] as Building).owner, session.data).strip_edges()
		if whose != "":
			lines.append(whose.left(1).to_upper() + whose.substr(1))
	for line: String in ["" if beside else doing, summary.get("posts", ""), summary.get("life", ""), summary.get("place", "")]:
		if line != "":
			lines.append(line)
	_detail.visible = not lines.is_empty()
	var long: bool = Array(lines).any(func(l: String) -> bool: return IconText.length(l) > LONG_TEXT)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
	_detail.custom_minimum_size.x = WRAP if long else 0.0
	_detail.show_text("\n".join(lines), DIM_COLOR)
	var progress: Dictionary = summary["progress"]
	_bar.visible = not progress.is_empty()
	if not progress.is_empty():
		_bar.max_value = maxi(int(progress["max"]), 1)
		_bar.value = int(progress["current"])
	_refresh_groups()
	visible = true
	if not _shown:
		_shown = true
		UiAnim.pop_in(self)


## Desde quién se mira lo seleccionado: quien solo mira la partida ve cada edificio como su dueño, con lo que hace.
func _viewer() -> String:
	var b: Building = session.state.buildings.get(selected_building)
	return b.owner if session.watching and b != null else session.me


## Retrato de lo seleccionado: el modelo 3D de esa tropa o edificio, con la civilización, la edad y el color de su dueño; si no lo
## hay, el retrato común del catálogo.
func _refresh_portrait(key: String) -> void:
	var model: Texture2D = null
	if summary["mode"] == "building":
		var b: Building = session.state.buildings[selected_building]
		model = _model(b.kind, b.owner, b.monument_age, PORTRAIT_PX)
	elif not (summary["groups"] as Array).is_empty():
		model = _model(String(summary["groups"][0]["kind"]), _owner(), 0, PORTRAIT_PX)
	var side: int = PORTRAIT_PX if model != null else 48
	_portrait.custom_minimum_size = Vector2(side, side)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_portrait.texture = model if model != null else (art.get_texture(key) if key != "" and art.has_entry(key) else null)


## Dibujo 3D de `kind` a `px` píxeles, o null si solo tiene arte común. `age` 0: la de su dueño.
func _model(kind: String, who: String, age: int, px: int) -> Texture2D:
	var key: String = VisualState.portrait_key(kind, session.state.civ_of(who), age if age > 0 else session.state.age_of(who), art,
		session.data.sprite_kind(kind, session.state.civ_of(who)))
	return art.portrait_texture(key, session.state.color_of(who, session.data), px) if key != "" else null


## El monumento con el que el jugador pasa a la edad siguiente.
func monument_model() -> Texture2D:
	return _model("monument", session.me, Progress.next_age(session.state, session.data, session.me), MonumentPanel.MODEL_PX)


## Un edificio del jugador, tal como lo tiene en su edad, para el panel de mejoras.
func building_model(kind: String) -> Texture2D:
	var model: Texture2D = _model(kind, session.me, 0, TechPanel.MODEL_PX)
	var key: String = String(session.data.buildings[kind].get("portrait", ""))
	return model if model != null else (art.get_texture(key) if art.has_entry(key) else null)


## Dueño de las unidades seleccionadas.
func _owner() -> String:
	for id in selected_ids:
		if session.state.units.has(id):
			return (session.state.units[id] as Unit).owner
	return session.me


## Un icono con su cantidad por cada tipo de unidad, solo cuando hay varias.
func _refresh_groups() -> void:
	for c in _groups.get_children():
		_groups.remove_child(c)
		c.queue_free()
	var groups: Array = summary["groups"]
	_groups.visible = summary["mode"] == "units"
	if not _groups.visible:
		return
	for g: Dictionary in groups:
		var kind: String = String(g["kind"])
		var item := HBoxContainer.new()
		item.mouse_filter = Control.MOUSE_FILTER_STOP
		item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		item.tooltip_text = "%s: clic para quedarte solo con ellas" % String(g["name"])
		item.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				item.accept_event()
				_pick.call_deferred(kind))
		var key: String = String(g["portrait"])
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(GROUP_PX, GROUP_PX)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = _model(String(g["kind"]), _owner(), 0, GROUP_PX)
		if icon.texture == null and key != "" and art.has_entry(key):
			icon.texture = art.get_texture(key)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(icon)
		var n := Label.new()
		n.text = "×%d" % int(g["count"])
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(n)
		_groups.add_child(item)


func _pick(kind: String) -> void:
	troops_picked.emit(selected_ids.filter(func(id: int) -> bool:
		return session.state.units.has(id) and (session.state.units[id] as Unit).kind == kind))
