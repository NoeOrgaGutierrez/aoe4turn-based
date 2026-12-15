class_name Hud
extends CanvasLayer
## HUD: turno actual y reservas (FR-015). Solo lee el estado.

signal end_turn_pressed

@onready var turn_label: Label = $Panel/Row/TurnLabel
@onready var food_label: Label = $Panel/Row/FoodLabel
@onready var wood_label: Label = $Panel/Row/WoodLabel
@onready var gold_label: Label = $Panel/Row/GoldLabel
@onready var stone_label: Label = $Panel/Row/StoneLabel
@onready var population_label: Label = $Panel/Row/PopulationLabel
@onready var end_turn_button: Button = $Panel/Row/EndTurnButton
@onready var info_label: Label = $InfoLabel

const STATE_NAMES := {
	Unit.State.IDLE: "inactivo",
	Unit.State.MOVING_TO_TARGET: "en marcha",
	Unit.State.GATHERING: "recolectando",
	Unit.State.RETURNING: "volviendo",
	Unit.State.DEPOSITING: "depositando",
}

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

signal speed_changed(speed: String)

const SPEED_LABELS := {"normal": "Normal", "fast": "Rápida", "skip": "Saltar"}

var speed_buttons: Dictionary = {} # velocidad -> Button
var build_buttons: Dictionary = {} # kind -> Button
var build_box: VBoxContainer
var message_label: Label

const UI_THEME := preload("res://assets/ui/theme.tres")
const ACCENT_COLOR := Color(0.85, 0.72, 0.42)
const FULL_COLOR := Color(1.0, 0.45, 0.4)
const NORMAL_COLOR := Color(0.9, 0.87, 0.78)
const BAR_NAMES := {"food": "Comida", "wood": "Madera", "gold": "Oro", "stone": "Piedra", "population": "Población"}
const STOCK_KEYS: Array[String] = ["food", "wood", "gold", "stone"]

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


## Pone un icono delante de cada etiqueta de la barra superior (FR-030).
func _add_bar_icons() -> void:
	var row: HBoxContainer = $Panel/Row
	for pair: Array in [[food_label, "food"], [wood_label, "wood"], [gold_label, "gold"],
			[stone_label, "stone"], [population_label, "population"]]:
		var label: Label = pair[0]
		var icon := TextureRect.new()
		icon.texture = art.get_texture("ui/" + String(pair[1]))
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.custom_minimum_size = Vector2(24, 24)
		icon.tooltip_text = String(BAR_NAMES.get(pair[1], ""))
		icon.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(icon)
		row.move_child(icon, label.get_index())


func _ready() -> void:
	end_turn_button.pressed.connect(func() -> void: end_turn_pressed.emit())
	UiAnim.hook_press(end_turn_button)
	end_turn_button.add_theme_color_override("font_color", ACCENT_COLOR) # único acento dorado de la barra
	_add_bar_icons()
	build_box = VBoxContainer.new()
	build_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	# Caja de altura fija anclada abajo; los botones se apilan desde el borde
	# inferior (alignment END) para que ninguno quede fuera de pantalla.
	build_box.alignment = BoxContainer.ALIGNMENT_END
	build_box.offset_left = 16.0
	build_box.offset_top = -244.0
	build_box.offset_bottom = -44.0
	build_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_box.visible = false
	build_box.theme = UI_THEME
	add_child(build_box)
	_build_speed_control()
	message_label = Label.new()
	message_label.position = Vector2(16, 52)
	message_label.add_theme_color_override("font_color", Color(0.85, 0.72, 0.42))
	message_label.theme = UI_THEME
	add_child(message_label)


## Selector de velocidad de la animación del turno (FR-022), junto al botón de terminar turno.
func _build_speed_control() -> void:
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.offset_left = -320.0
	row.offset_top = 48.0
	row.offset_right = -16.0
	row.offset_bottom = 80.0
	row.alignment = BoxContainer.ALIGNMENT_END
	row.theme = UI_THEME
	add_child(row)
	var group := ButtonGroup.new()
	for speed: String in SPEED_LABELS:
		var btn := Button.new()
		btn.text = SPEED_LABELS[speed]
		btn.toggle_mode = true
		btn.button_group = group
		btn.button_pressed = speed == "normal"
		btn.pressed.connect(func() -> void: speed_changed.emit(speed))
		UiAnim.hook_press(btn)
		row.add_child(btn)
		speed_buttons[speed] = btn


## Marca la velocidad activa sin emitir `speed_changed` (al cargar la preferencia).
func set_speed(speed: String) -> void:
	if speed_buttons.has(speed):
		(speed_buttons[speed] as Button).set_pressed_no_signal(true)


## Mensaje temporal (rechazos y avisos de construcción); "" lo borra.
func show_message(text: String) -> void:
	message_label.text = text


func _ensure_build_buttons() -> void:
	for kind in session.buildable_kinds():
		if build_buttons.has(kind):
			continue
		var btn := Button.new()
		btn.pressed.connect(func() -> void: build_requested.emit(kind))
		UiAnim.hook_press(btn)
		if art.has_entry("ui/" + kind):
			btn.icon = art.get_texture("ui/" + kind)
		build_box.add_child(btn)
		build_buttons[kind] = btn


func _refresh_build_button() -> void:
	if session == null or session.state == null or selected_ids.is_empty():
		build_box.visible = false
		return
	_ensure_build_buttons()
	# El explorador solo se mueve: sin botones de construir (FR-010).
	var any_worker: bool = false
	for id in selected_ids:
		var su: Unit = session.state.units.get(id)
		if su != null and session.data.can_work(su.kind):
			any_worker = true
	build_box.visible = any_worker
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
		btn.text = "Construir %s — %s" % [BUILD_NAMES.get(kind, kind), ", ".join(parts)]
		if not affordable:
			btn.text += " (sin madera)"


func bind(game_session: GameSession) -> void:
	session = game_session
	session.state_changed.connect(refresh)
	refresh()


func set_selection(ids: Array[int]) -> void:
	selected_ids = ids.duplicate()
	message_label.text = ""
	_refresh_info()


## Bloquea "Terminar turno" mientras se resuelve el turno.
func set_busy(busy: bool) -> void:
	end_turn_button.disabled = busy
	_refresh_build_button()


func _refresh_info() -> void:
	_refresh_build_button()
	if session == null or session.state == null or selected_ids.is_empty():
		info_label.text = ""
		return
	if selected_ids.size() > 1:
		var scouts: int = 0
		for id in selected_ids:
			var su: Unit = session.state.units.get(id)
			if su != null and not session.data.can_work(su.kind):
				scouts += 1
		if scouts == 0:
			info_label.text = "%d aldeanos seleccionados" % selected_ids.size()
		else:
			info_label.text = "%d unidades seleccionadas (%d exploradores)" % [selected_ids.size(), scouts]
		return
	var u: Unit = session.state.units.get(selected_ids[0])
	if u == null:
		info_label.text = ""
		return
	var carry: String = "sin carga" if u.carry_amount == 0 \
		else "carga %d/%d %s" % [u.carry_amount, u.carry_capacity, TYPE_NAMES.get(u.carry_type, u.carry_type)]
	if not session.data.can_work(u.kind):
		info_label.text = "Explorador #%d (%d, %d) · %s · solo se mueve" % [u.id, u.cell().x, u.cell().y, STATE_NAMES[u.state]]
		return
	info_label.text = "Aldeano #%d (%d, %d) · %s · %s" % [u.id, u.cell().x, u.cell().y, STATE_NAMES[u.state], carry]


func refresh() -> void:
	if session == null or session.state == null:
		return
	var s: GameState = session.state
	var was_visible: bool = build_box.visible
	turn_label.text = "Turno %d" % s.turn
	food_label.text = str(s.stocks["food"])
	wood_label.text = str(s.stocks["wood"])
	gold_label.text = str(s.stocks["gold"])
	stone_label.text = str(s.stocks["stone"])
	var pop: Dictionary = session.population()
	population_label.text = population_text(int(pop["current"]), int(pop["max"]))
	_update_bar_effects(s, pop)
	_refresh_info()
	if build_box.visible and not was_visible:
		UiAnim.pop_in(build_box)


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
