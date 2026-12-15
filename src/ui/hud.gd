class_name Hud
extends CanvasLayer
## HUD: reservas, trabajadores por recurso y población (FR-015). Solo lee el estado.

signal end_turn_pressed
## El jugador pulsó "Mover" (las unidades seleccionadas esperan un destino en el mapa).
signal move_requested

@onready var resources_box: VBoxContainer = $Resources
@onready var end_turn_button: Button = $EndTurnButton
@onready var minimap: Minimap = $Minimap
@onready var selection_panel: SelectionPanel = $SelectionPanel

const TYPE_NAMES := {"food": "comida", "wood": "madera", "gold": "oro", "stone": "piedra"}

var selected_ids: Array[int] = []

var session: GameSession = null


signal build_requested(kind: String)

const BUILD_NAMES := {
	"house": "casa",
	"lumber_camp": "campamento maderero",
	"mill": "molino",
	"farm": "granja",
	"mining_camp": "campamento minero",
}

var build_buttons: Dictionary = {} # kind -> Button
var build_box: GridContainer
var orders_box: VBoxContainer
var selected_building: int = -1
var orders_panel: PanelContainer
var move_button: Button
var message_label: Label

const UI_THEME := preload("res://assets/ui/theme.tres")
const ACCENT_COLOR := Color(0.85, 0.72, 0.42)
const FULL_COLOR := Color(1.0, 0.45, 0.4)
const NORMAL_COLOR := Color(0.9, 0.87, 0.78)
const BAR_NAMES := {"food": "Comida", "wood": "Madera", "gold": "Oro", "stone": "Piedra", "population": "Población"}
const STOCK_KEYS: Array[String] = ["food", "wood", "gold", "stone"]

var food_label: Label
var wood_label: Label
var gold_label: Label
var stone_label: Label
var population_label: Label
var idle_label: Label
var _worker_labels: Dictionary = {} # tipo -> Label con los trabajadores que lo recogen
var art: ArtCatalog = ArtCatalog.load_default()
var _last_stocks: Dictionary = {}
var _population_full: bool = false


## True si la población actual alcanzó el máximo (aviso visual de la barra, FR-030).
static func is_population_full(current: int, maximum: int) -> bool:
	return maximum > 0 and current >= maximum


## Recursos cuyo valor cambió entre dos reservas (para destacarlos); vacío si no había reserva previa.
static func changed_stocks(previous: Dictionary, current: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if previous.is_empty():
		return out
	for k in STOCK_KEYS:
		if int(previous.get(k, 0)) != int(current.get(k, 0)):
			out.append(k)
	return out


## Texto de la población en la barra: solo cifras, "actual/máximo".
static func population_text(current: int, maximum: int) -> String:
	return "%d/%d" % [current, maximum]


## Trabajadores que recogen cada recurso (aldeanos con orden de recolectar, o de granja = comida).
static func gatherer_counts(state: GameState) -> Dictionary:
	var out: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	for u: Unit in state.units.values():
		var o: Order = u.order
		if o == null or not o.is_active():
			continue
		if o.type == Order.TYPE_FARM:
			out["food"] += 1
		elif o.type == Order.TYPE_GATHER and out.has(o.resource_type):
			out[o.resource_type] += 1
	return out


## Aldeanos inactivos: sin ninguna orden activa (ni recolectar, ni construir, ni mover).
static func idle_villager_count(state: GameState) -> int:
	var n: int = 0
	for u: Unit in state.units.values():
		if u.kind == "villager" and (u.order == null or not u.order.is_active()):
			n += 1
	return n


## Columna de recursos (abajo a la izquierda): icono, reserva y, a su derecha, cuántos la recogen.
func _build_resource_column() -> void:
	for key: String in ["food", "wood", "gold", "stone", "population"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.tooltip_text = String(BAR_NAMES.get(key, ""))
		var icon := TextureRect.new()
		icon.texture = art.get_texture("ui/" + key)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.custom_minimum_size = Vector2(24, 24)
		icon.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(icon)
		var value := Label.new()
		value.custom_minimum_size = Vector2(52, 0)
		row.add_child(value)
		if key != "population":
			var worker_icon := TextureRect.new()
			worker_icon.texture = art.get_texture("ui/villager")
			worker_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			worker_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			worker_icon.custom_minimum_size = Vector2(18, 18)
			worker_icon.mouse_filter = Control.MOUSE_FILTER_PASS
			worker_icon.tooltip_text = "Aldeanos recogiendo"
			row.add_child(worker_icon)
			var workers := Label.new()
			workers.text = "0"
			row.add_child(workers)
			_worker_labels[key] = workers
		resources_box.add_child(row)
		if key == "population":
			var idle_row := HBoxContainer.new()
			idle_row.add_theme_constant_override("separation", 6)
			idle_row.tooltip_text = "Aldeanos inactivos (sin hacer nada)"
			var idle_icon := TextureRect.new()
			idle_icon.texture = art.get_texture("ui/villager")
			idle_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			idle_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			idle_icon.custom_minimum_size = Vector2(24, 24)
			idle_icon.mouse_filter = Control.MOUSE_FILTER_PASS
			idle_row.add_child(idle_icon)
			idle_label = Label.new()
			idle_label.text = "0 inactivos"
			idle_row.add_child(idle_label)
			resources_box.add_child(idle_row)
		match key:
			"food": food_label = value
			"wood": wood_label = value
			"gold": gold_label = value
			"stone": stone_label = value
			"population": population_label = value


func _ready() -> void:
	end_turn_button.pressed.connect(func() -> void: end_turn_pressed.emit())
	UiAnim.hook_press(end_turn_button)
	_build_resource_column()
	# Panel de la derecha de los recursos: selección arriba y, debajo, las acciones como iconos.
	orders_panel = PanelContainer.new()
	orders_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	orders_panel.offset_left = 190.0
	orders_panel.offset_right = 190.0 + 280.0
	orders_panel.offset_top = -210.0
	orders_panel.offset_bottom = 0.0
	orders_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	orders_panel.theme = UI_THEME
	orders_panel.add_theme_stylebox_override("panel", ($BottomBar as PanelContainer).get_theme_stylebox("panel"))
	orders_panel.visible = false
	add_child(orders_panel)
	var orders_margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		orders_margin.add_theme_constant_override("margin_" + side, 12)
	orders_panel.add_child(orders_margin)
	orders_box = VBoxContainer.new()
	orders_box.add_theme_constant_override("separation", 8)
	orders_margin.add_child(orders_box)
	# El panel de selección (antes flotaba en el centro) pasa a ser la cabecera de este panel.
	remove_child(selection_panel)
	selection_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	orders_box.add_child(selection_panel)
	build_box = GridContainer.new()
	build_box.columns = 5
	build_box.add_theme_constant_override("h_separation", 4)
	build_box.add_theme_constant_override("v_separation", 4)
	build_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_box.visible = false
	build_box.theme = UI_THEME
	orders_box.add_child(build_box)
	move_button = _icon_button("ui/move", "Mover: pulsa y luego elige el destino en el mapa (un recurso u obra hace su acción)")
	move_button.pressed.connect(func() -> void: move_requested.emit())
	build_box.add_child(move_button)
	message_label = Label.new()
	message_label.position = Vector2(16, 16)
	message_label.add_theme_color_override("font_color", Color(0.85, 0.72, 0.42))
	message_label.theme = UI_THEME
	add_child(message_label)


## Mensaje temporal (rechazos y avisos de construcción); "" lo borra.
func show_message(text: String) -> void:
	message_label.text = text


## Botón cuadrado solo con icono (el desglose sale al pasar el ratón).
func _icon_button(key: String, tooltip: String) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(44, 44)
	btn.icon = art.get_texture(key) if art.has_entry(key) else null
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.expand_icon = false
	btn.tooltip_text = tooltip
	UiAnim.hook_press(btn)
	return btn


## Mete en el panel de la derecha el panel del edificio (lo llama la escena principal).
func adopt_building_panel(panel: Control) -> void:
	panel.get_parent().remove_child(panel)
	orders_box.add_child(panel)


func _ensure_build_buttons() -> void:
	for kind in session.buildable_kinds():
		if build_buttons.has(kind):
			continue
		var btn := _icon_button("ui/" + kind, "")
		btn.pressed.connect(func() -> void: build_requested.emit(kind))
		build_box.add_child(btn)
		build_buttons[kind] = btn


func _refresh_build_button() -> void:
	if session == null or session.state == null:
		return
	orders_panel.visible = not selected_ids.is_empty() or selected_building >= 0
	if selected_ids.is_empty():
		build_box.visible = false
		return
	move_button.disabled = session.is_resolving
	_ensure_build_buttons()
	# El explorador solo se mueve: sin botones de construir (FR-010).
	var any_worker: bool = false
	for id in selected_ids:
		var su: Unit = session.state.units.get(id)
		if su != null and session.data.can_work(su.kind):
			any_worker = true
	build_box.visible = true
	for kind: String in build_buttons:
		build_buttons[kind].visible = any_worker
	for kind: String in build_buttons:
		var btn: Button = build_buttons[kind]
		var cost: Dictionary = session.data.building_cost(kind)
		var parts: Array[String] = []
		var affordable: bool = true
		for t in cost:
			parts.append("%d %s" % [cost[t], TYPE_NAMES.get(t, t)])
			if int(session.state.stocks.get(t, 0)) < int(cost[t]):
				affordable = false
		btn.disabled = not affordable or session.is_resolving
		var tip: String = "Construir %s — %s" % [BUILD_NAMES.get(kind, kind), ", ".join(parts)]
		if not affordable:
			tip += " (recursos insuficientes)"
		btn.tooltip_text = tip


func bind(game_session: GameSession) -> void:
	session = game_session
	session.state_changed.connect(refresh)
	selection_panel.bind(session)
	refresh()


func set_selection(ids: Array[int]) -> void:
	selected_ids = ids.duplicate()
	message_label.text = ""
	selection_panel.set_units(ids)
	_refresh_build_button()


## Edificio seleccionado (-1 = ninguno): lo muestra el panel de selección.
func set_building(id: int) -> void:
	selected_building = id
	selection_panel.set_building(id)
	_refresh_build_button()


## Bloquea "Terminar turno" mientras se resuelve el turno.
func set_busy(busy: bool) -> void:
	end_turn_button.disabled = busy
	_refresh_build_button()


func refresh() -> void:
	if session == null or session.state == null:
		return
	var s: GameState = session.state
	var was_visible: bool = orders_panel.visible
	food_label.text = str(s.stocks["food"])
	wood_label.text = str(s.stocks["wood"])
	gold_label.text = str(s.stocks["gold"])
	stone_label.text = str(s.stocks["stone"])
	var counts: Dictionary = gatherer_counts(s)
	for k: String in _worker_labels:
		(_worker_labels[k] as Label).text = str(counts[k])
	var idle: int = idle_villager_count(s)
	idle_label.text = "%d inactivo%s" % [idle, "" if idle == 1 else "s"]
	idle_label.modulate = Color(1, 0.8, 0.3) if idle > 0 else Color(1, 1, 1, 0.6)
	var pop: Dictionary = session.population()
	population_label.text = population_text(int(pop["current"]), int(pop["max"]))
	_update_bar_effects(s, pop)
	_refresh_build_button()
	if orders_panel.visible and not was_visible:
		UiAnim.pop_in(orders_panel)


## Destaca el recurso que cambia y avisa cuando la población llega al máximo (FR-030, FR-032).
func _update_bar_effects(s: GameState, pop: Dictionary) -> void:
	var labels: Dictionary = {"food": food_label, "wood": wood_label, "gold": gold_label, "stone": stone_label}
	for k in changed_stocks(_last_stocks, s.stocks):
		UiAnim.flash(labels[k])
	_last_stocks = s.stocks.duplicate()
	var full: bool = is_population_full(int(pop["current"]), int(pop["max"]))
	population_label.add_theme_color_override("font_color", FULL_COLOR if full else NORMAL_COLOR)
	if full and not _population_full:
		UiAnim.flash(population_label)
	_population_full = full
