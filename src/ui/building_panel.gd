class_name BuildingPanel
extends PanelContainer
## Panel del edificio seleccionado: retrato, nombre, estado, botón de encargo con icono y coste,
## punto de reunión, cola y cancelación (US1, US5). Solo lee el estado y llama a la fachada (principio II).

const UNIT_KIND := "villager"
const UNIT_NAME := "Aldeano"
const TYPE_NAMES := {"food": "comida", "wood": "madera", "gold": "oro", "stone": "piedra"}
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

var _box: HBoxContainer
var _train_button: Button
var _queue_box: HBoxContainer
var _site_box: HBoxContainer
var _cancel_site_button: Button
var _rally_row: HBoxContainer
var _rally_label: Control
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


func _icon_button(key: String, tooltip: String) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(44, 44)
	btn.icon = _icon(key)
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.tooltip_text = tooltip
	UiAnim.hook_press(btn)
	return btn


## Acciones solo con icono (el desglose sale al pasar el ratón); el estado lo da el panel de selección.
func _ready() -> void:
	_box = HBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	add_child(_box)
	_train_button = _icon_button("ui/villager", "")
	_train_button.pressed.connect(_on_train_pressed)
	_box.add_child(_train_button)
	_rally_row = HBoxContainer.new()
	var rally_icon := TextureRect.new()
	rally_icon.texture = _icon("ui/rally")
	rally_icon.custom_minimum_size = Vector2(44, 44)
	rally_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	rally_icon.mouse_filter = Control.MOUSE_FILTER_PASS
	_rally_row.add_child(rally_icon)
	_rally_label = rally_icon # el texto del punto de reunión va en su tooltip
	_box.add_child(_rally_row)
	_queue_box = HBoxContainer.new()
	_queue_box.add_theme_constant_override("separation", 4)
	_box.add_child(_queue_box)
	_site_box = HBoxContainer.new()
	_cancel_site_button = _icon_button("ui/cancel", "Cancelar obra")
	_cancel_site_button.pressed.connect(func() -> void: session.cancel_construction(building_id))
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
	_rally_row.visible = b.complete and produces
	_rally_label.tooltip_text = rally_text(b)
	_site_box.visible = not b.complete
	if not b.complete:
		# Obra en construcción: progreso y cancelación (FR-010).
		_show_animated()
		_train_button.visible = false
		_queue_box.visible = false
		_cancel_site_button.tooltip_text = "Cancelar obra" if b.progress > 0 else "Cancelar obra (reembolso)"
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
	_train_button.tooltip_text = text
	for c in _queue_box.get_children():
		_queue_box.remove_child(c)
		c.queue_free()
	# Un icono por encargo en cola; pulsarlo lo cancela.
	for i in b.queue.size():
		var cancel := _icon_button(_unit_icon_key(), "%s — %d turnos (clic para cancelar)" % [UNIT_NAME, b.queue[i]["remaining"]])
		cancel.disabled = session.is_resolving
		var index: int = i
		cancel.pressed.connect(func() -> void: session.cancel_queued(building_id, index))
		_queue_box.add_child(cancel)


func _unit_icon_key() -> String:
	return "ui/villager"


## Muestra el panel con una aparición breve solo al pasar de oculto a visible (no en cada refresco).
func _show_animated() -> void:
	visible = true
	if not _was_visible:
		_was_visible = true
		UiAnim.pop_in(self)


func _on_train_pressed() -> void:
	session.queue_unit(building_id, UNIT_KIND)
