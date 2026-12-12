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

const BUILD_KIND := "house"
const BUILD_NAME := "Construir casa"

var build_button: Button
var message_label: Label


func _ready() -> void:
	end_turn_button.pressed.connect(func() -> void: end_turn_pressed.emit())
	build_button = Button.new()
	build_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	build_button.offset_left = 16.0
	build_button.offset_top = -76.0
	build_button.offset_right = 256.0
	build_button.offset_bottom = -44.0
	build_button.visible = false
	build_button.pressed.connect(func() -> void: build_requested.emit(BUILD_KIND))
	add_child(build_button)
	message_label = Label.new()
	message_label.position = Vector2(16, 40)
	message_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	add_child(message_label)


## Mensaje temporal (rechazos y avisos de construcción); "" lo borra.
func show_message(text: String) -> void:
	message_label.text = text


func _refresh_build_button() -> void:
	if session == null or session.state == null or selected_ids.is_empty():
		build_button.visible = false
		return
	var cost: Dictionary = session.data.building_cost(BUILD_KIND)
	var parts: Array[String] = []
	var affordable: bool = true
	for t in cost:
		parts.append("%d %s" % [cost[t], TYPE_NAMES.get(t, t)])
		if int(session.state.stocks.get(t, 0)) < int(cost[t]):
			affordable = false
	build_button.visible = true
	build_button.disabled = not affordable or session.is_resolving
	build_button.text = "%s — %s" % [BUILD_NAME, ", ".join(parts)]
	if not affordable:
		build_button.text += " (sin madera)"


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
