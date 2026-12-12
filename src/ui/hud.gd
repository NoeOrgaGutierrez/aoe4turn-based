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
@onready var end_turn_button: Button = $EndTurnButton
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


func _ready() -> void:
	end_turn_button.pressed.connect(func() -> void: end_turn_pressed.emit())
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
	add_child(build_box)
	_build_speed_control()
	message_label = Label.new()
	message_label.position = Vector2(16, 40)
	message_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	add_child(message_label)


## Selector de velocidad de la animación del turno (FR-022), junto al botón de terminar turno.
func _build_speed_control() -> void:
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_left = -320.0
	row.offset_top = -100.0
	row.offset_right = -16.0
	row.offset_bottom = -64.0
	row.alignment = BoxContainer.ALIGNMENT_END
	add_child(row)
	var group := ButtonGroup.new()
	for speed: String in SPEED_LABELS:
		var btn := Button.new()
		btn.text = SPEED_LABELS[speed]
		btn.toggle_mode = true
		btn.button_group = group
		btn.button_pressed = speed == "normal"
		btn.pressed.connect(func() -> void: speed_changed.emit(speed))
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
		build_box.add_child(btn)
		build_buttons[kind] = btn


func _refresh_build_button() -> void:
	if session == null or session.state == null or selected_ids.is_empty():
		build_box.visible = false
		return
	_ensure_build_buttons()
	build_box.visible = true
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
		info_label.text = "%d aldeanos seleccionados" % selected_ids.size()
		return
	var u: Unit = session.state.units.get(selected_ids[0])
	if u == null:
		info_label.text = ""
		return
	var carry: String = "sin carga" if u.carry_amount == 0 \
		else "carga %d/%d %s" % [u.carry_amount, u.carry_capacity, TYPE_NAMES.get(u.carry_type, u.carry_type)]
	info_label.text = "Aldeano #%d (%d, %d) · %s · %s" % [u.id, u.pos.x, u.pos.y, STATE_NAMES[u.state], carry]


func refresh() -> void:
	if session == null or session.state == null:
		return
	var s: GameState = session.state
	turn_label.text = "Turno %d" % s.turn
	food_label.text = "Comida: %d" % s.stocks["food"]
	wood_label.text = "Madera: %d" % s.stocks["wood"]
	gold_label.text = "Oro: %d" % s.stocks["gold"]
	stone_label.text = "Piedra: %d" % s.stocks["stone"]
	var pop: Dictionary = session.population()
	population_label.text = "Población: %d/%d" % [pop["current"], pop["max"]]
	_refresh_info()
