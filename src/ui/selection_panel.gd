class_name SelectionPanel
extends PanelContainer
## Panel de selección (#182, parte 3), abajo en el centro: retrato, nombre, estado y, según el caso, el avance
## de la obra o de la producción, o un icono con la cantidad por cada tipo de unidad. Sin selección se oculta.
## Solo pinta lo que calcula `SelectionSummary`.

const ACCENT_COLOR := Color(0.85, 0.72, 0.42)
const DIM_COLOR := Color(0.9, 0.87, 0.78, 0.75)

var session: GameSession = null
var art: ArtCatalog = ArtCatalog.load_default()
var selected_ids: Array[int] = []
var selected_building: int = -1
var summary: Dictionary = SelectionSummary.empty()

var _portrait: TextureRect
var _title: Label
var _detail: Label
var _bar: ProgressBar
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
	row.add_child(_portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_title = Label.new()
	_title.add_theme_color_override("font_color", ACCENT_COLOR)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_title)
	_detail = Label.new()
	_detail.add_theme_color_override("font_color", DIM_COLOR)
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	summary = SelectionSummary.summarize(session.state, session.data, selected_ids, selected_building, session.me)
	if summary["mode"] == "empty":
		visible = false
		_shown = false
		return
	_refresh_portrait(String(summary["portrait"]))
	_title.text = String(summary["title"])
	_detail.text = String(summary["detail"])
	if summary.has("life"):
		_detail.text += ("\n" if _detail.text != "" else "") + String(summary["life"])
	_detail.visible = _detail.text != ""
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


## Retrato de lo seleccionado. Un edificio modelado en 3D enseña su propio dibujo del mapa, con su civilización, su edad
## y el color de su dueño; el resto, el retrato común del catálogo.
func _refresh_portrait(key: String) -> void:
	_portrait.custom_minimum_size = Vector2(48, 48)
	_portrait.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
	_portrait.texture = art.get_texture(key) if key != "" and art.has_entry(key) else null
	if summary["mode"] != "building":
		return
	var b: Building = session.state.buildings[selected_building]
	var age: int = b.monument_age if b.monument_age > 0 else session.state.age_of(b.owner)
	var sheet: String = VisualState.building_sheet(b.kind, age, false, art, session.state.civ_of(b.owner))
	var entry: Dictionary = art.get_entry(sheet)
	if entry.get("render", "") != "3d":
		return
	var size_px := Vector2(entry["frame_size"][0], entry["frame_size"][1])
	var portrait := AtlasTexture.new()
	portrait.atlas = art.team_texture(sheet, session.data.player_color(b.owner))
	var last := Vector2((int(entry["frames"]) - 1) * size_px.x, 0)
	portrait.region = Rect2(last + Vector2(0, size_px.y - size_px.x), Vector2(size_px.x, size_px.x)) # sin el cielo de arriba
	_portrait.custom_minimum_size = Vector2(84, 84)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_portrait.texture = portrait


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
		var item := HBoxContainer.new()
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var key: String = String(g["portrait"])
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(24, 24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = art.get_texture(key) if key != "" and art.has_entry(key) else null
		icon.tooltip_text = String(g["name"])
		icon.mouse_filter = Control.MOUSE_FILTER_PASS
		item.add_child(icon)
		var n := Label.new()
		n.text = "×%d" % int(g["count"])
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(n)
		_groups.add_child(item)
