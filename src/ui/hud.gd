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


func _ready() -> void:
	end_turn_button.pressed.connect(func() -> void: end_turn_pressed.emit())


func bind(game_session: GameSession) -> void:
	session = game_session
	session.state_changed.connect(refresh)
	refresh()


func set_selection(ids: Array[int]) -> void:
	selected_ids = ids.duplicate()
	_refresh_info()


## Bloquea "Terminar turno" mientras se resuelve el turno.
func set_busy(busy: bool) -> void:
	end_turn_button.disabled = busy


func _refresh_info() -> void:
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
