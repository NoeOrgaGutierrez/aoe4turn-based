class_name BuildingPanel
extends PanelContainer
## Panel del edificio seleccionado: retrato, nombre, estado, botón de encargo con icono y coste,
## punto de reunión, cola y cancelación (US1, US5). Solo lee el estado y llama a la fachada (principio II).

const UNIT_KIND := "villager"
const UNIT_NAME := "Aldeano"
const TYPE_NAMES := {"food": "comida", "wood": "madera", "gold": "oro", "stone": "piedra"}
const BUILDING_NAMES := {
	"town_center": "Centro urbano", "house": "Casa", "lumber_camp": "Campamento maderero",
	"mill": "Molino", "farm": "Granja", "mining_camp": "Campamento minero",
}
const REASONS := {
	"no_resources": "sin comida",
	"queue_full": "cola llena",
	"population_cap": "Población al máximo – construye casas",
	"resolving": "resolviendo turno",
	"not_producible": "no disponible",
}

var session: GameSession = null
var building_id: int = -1
var art: ArtCatalog = ArtCatalog.load_default()

var _box: VBoxContainer
var _train_button: Button
var _queue_box: VBoxContainer
var _site_box: VBoxContainer
var _site_label: Label
var _cancel_site_button: Button
var _portrait: TextureRect
var _name_label: Label
var _state_label: Label
var _rally_row: HBoxContainer
var _rally_label: Label
var _was_visible: bool = false


## Texto de coste "50 comida, 20 madera".
static func cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for t in cost:
		parts.append("%d %s" % [cost[t], TYPE_NAMES.get(t, t)])
	return ", ".join(parts)


## Estado del edificio: avance de la obra o cola de producción (FR-031).
static func status_text(b: Building, queue_capacity: int) -> String:
	if not b.complete:
		return "En obras %d/%d" % [b.progress, b.effort]
	if b.queue.is_empty():
		return "Inactivo"
	return "Produciendo (cola %d/%d)" % [b.queue.size(), queue_capacity]


## Texto del punto de reunión actual o la indicación de cómo fijarlo.
static func rally_text(b: Building) -> String:
	if b.rally.is_empty():
		return "Punto de reunión: clic derecho en el mapa"
	return "Punto de reunión: (%d, %d)" % [int(b.rally["pos"][0]), int(b.rally["pos"][1])]


func _icon(key: String) -> Texture2D:
	return art.get_texture(key) if art.has_entry(key) else null


func _ready() -> void:
	_box = VBoxContainer.new()
	add_child(_box)
	var header := HBoxContainer.new()
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(48, 48)
	header.add_child(_portrait)
	var titles := VBoxContainer.new()
	_name_label = Label.new()
	_state_label = Label.new()
	titles.add_child(_name_label)
	titles.add_child(_state_label)
	header.add_child(titles)
	_box.add_child(header)
	_train_button = Button.new()
	_train_button.icon = _icon("ui/villager")
	_train_button.pressed.connect(_on_train_pressed)
	UiAnim.hook_press(_train_button)
	_box.add_child(_train_button)
	_rally_row = HBoxContainer.new()
	var rally_icon := TextureRect.new()
	rally_icon.texture = _icon("ui/rally")
	_rally_row.add_child(rally_icon)
	_rally_label = Label.new()
	_rally_row.add_child(_rally_label)
	_box.add_child(_rally_row)
	_queue_box = VBoxContainer.new()
	_box.add_child(_queue_box)
	_site_box = VBoxContainer.new()
	_site_label = Label.new()
	_site_box.add_child(_site_label)
	_cancel_site_button = Button.new()
	_cancel_site_button.text = "Cancelar obra"
	_cancel_site_button.icon = _icon("ui/cancel")
	_cancel_site_button.pressed.connect(func() -> void: session.cancel_construction(building_id))
	UiAnim.hook_press(_cancel_site_button)
	_site_box.add_child(_cancel_site_button)
	_box.add_child(_site_box)
	visible = false


func bind(game_session: GameSession) -> void:
	session = game_session
	session.state_changed.connect(refresh)
	session.turn_started.connect(func(_t: int) -> void: refresh())


## Muestra el panel del edificio `id`, o lo oculta con -1.
func set_building(id: int) -> void:
	building_id = id
	refresh()


func refresh() -> void:
	if session == null or session.state == null or not session.state.buildings.has(building_id):
		visible = false
		_was_visible = false
		return
	var b: Building = session.state.buildings[building_id]
	var produces: bool = session.data.buildings[b.kind].has("produces")
	_portrait.texture = _icon("ui/portrait_" + b.kind)
	_name_label.text = BUILDING_NAMES.get(b.kind, b.kind)
	_state_label.text = status_text(b, session.data.queue_capacity(b.kind) if produces else 0)
	_rally_row.visible = b.complete and produces
	_rally_label.text = rally_text(b)
	_site_box.visible = not b.complete
	if not b.complete:
		# Obra en construcción: progreso y cancelación (FR-010).
		_show_animated()
		_train_button.visible = false
		_queue_box.visible = false
		_site_label.text = "Obra: %d/%d" % [b.progress, b.effort]
		_cancel_site_button.text = "Cancelar obra" if b.progress > 0 else "Cancelar obra (reembolso)"
		_cancel_site_button.disabled = session.is_resolving
		return
	_train_button.visible = true
	_queue_box.visible = true
	if not produces:
		visible = false
		_was_visible = false
		return
	_show_animated()
	var text: String = "%s — %s" % [UNIT_NAME, cost_text(session.data.unit_cost(UNIT_KIND))]
	var check: Dictionary = session.can_queue(building_id, UNIT_KIND)
	_train_button.disabled = not check["ok"]
	if check["reason"] == "population_cap":
		text = REASONS["population_cap"]
	elif not check["ok"]:
		text += " (%s)" % REASONS.get(check["reason"], check["reason"])
	_train_button.text = text
	for c in _queue_box.get_children():
		_queue_box.remove_child(c)
		c.queue_free()
	var title := Label.new()
	title.text = "Cola (%d/%d)" % [b.queue.size(), session.data.queue_capacity(b.kind)]
	_queue_box.add_child(title)
	for i in b.queue.size():
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = "%s — %d turnos" % [UNIT_NAME, b.queue[i]["remaining"]]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var cancel := Button.new()
		cancel.text = "Cancelar"
		cancel.icon = _icon("ui/cancel")
		cancel.disabled = session.is_resolving
		UiAnim.hook_press(cancel)
		var index: int = i
		cancel.pressed.connect(func() -> void: session.cancel_queued(building_id, index))
		row.add_child(cancel)
		_queue_box.add_child(row)


## Muestra el panel con una aparición breve solo al pasar de oculto a visible (no en cada refresco).
func _show_animated() -> void:
	visible = true
	if not _was_visible:
		_was_visible = true
		UiAnim.pop_in(self)


func _on_train_pressed() -> void:
	session.queue_unit(building_id, UNIT_KIND)
