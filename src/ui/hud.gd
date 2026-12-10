class_name Hud
extends CanvasLayer
## HUD: turno actual y reservas (FR-015). Solo lee el estado.

signal end_turn_pressed

@onready var turn_label: Label = $Panel/Row/TurnLabel
@onready var food_label: Label = $Panel/Row/FoodLabel
@onready var wood_label: Label = $Panel/Row/WoodLabel
@onready var gold_label: Label = $Panel/Row/GoldLabel
@onready var stone_label: Label = $Panel/Row/StoneLabel
@onready var end_turn_button: Button = $EndTurnButton

var session: GameSession = null


func _ready() -> void:
	end_turn_button.pressed.connect(func() -> void: end_turn_pressed.emit())


func bind(game_session: GameSession) -> void:
	session = game_session
	session.state_changed.connect(refresh)
	refresh()


func refresh() -> void:
	if session == null or session.state == null:
		return
	var s: GameState = session.state
	turn_label.text = "Turno %d" % s.turn
	food_label.text = "Comida: %d" % s.stocks["food"]
	wood_label.text = "Madera: %d" % s.stocks["wood"]
	gold_label.text = "Oro: %d" % s.stocks["gold"]
	stone_label.text = "Piedra: %d" % s.stocks["stone"]
