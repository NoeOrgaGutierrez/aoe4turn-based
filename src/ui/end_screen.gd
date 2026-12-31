class_name EndScreen
extends CanvasLayer
## Pantalla final (#223): Victoria, Derrota o Empate con el tablero de la partida (`EndBoard`). Solo lee el estado.

signal keep_watching
signal new_game_requested
signal menu_requested

const UI_THEME := preload("res://assets/ui/theme.tres")
const TITLES := {"win": "¡Victoria!", "loss": "Derrota", "draw": "Empate"}
const TITLE_COLORS := {"win": Color(0.85, 0.72, 0.42), "loss": Color(1.0, 0.45, 0.4), "draw": Color(0.9, 0.87, 0.78)}


## Resultado para el jugador de la pantalla `me` (#230: en red puede ser `rival`): "win", "loss", "draw" o "".
static func outcome_for(winner: String, me: String = Unit.OWNER_PLAYER) -> String:
	if winner == "":
		return ""
	if winner == "draw":
		return "draw"
	return "win" if winner == me else "loss"


## Título de la pantalla según el resultado, visto por `me`.
static func title_for(winner: String, me: String = Unit.OWNER_PLAYER) -> String:
	return String(TITLES.get(outcome_for(winner, me), ""))


## Cómo ha caído el último en perder: rendido ("" = de otra forma).
static func reason(state: GameState, data: GameData, me: String = "") -> String:
	if state.eliminated.is_empty():
		return ""
	var who: String = state.eliminated[-1]
	var many: bool = state.named_after_civ(who, data)
	var name: String = state.name_of(who, data)
	if TurnResolver.resigns(state, who):
		return "Los %s se rinden" % name.to_lower() if many else "%s se rinde" % name
	return ""


## Quién ha ganado, para quien solo miraba: «Ganan los franceses», o todo el equipo.
static func watcher_title(state: GameState, data: GameData) -> String:
	if state.winner == "draw":
		return TITLES["draw"]
	if state.teams.has(state.winner) and state.players.any(func(o: String) -> bool: return o != state.winner and state.allied(o, state.winner)):
		return "Gana el equipo %d" % int(state.teams[state.winner])
	var name: String = state.name_of(state.winner, data)
	return "Ganan los %s" % name.to_lower() if state.named_after_civ(state.winner, data) else "Gana %s" % name


var state: GameState
## Jugador de la pantalla y nombre del otro (#230: en red, el del amigo); vacío, el de la partida.
var me: String = Unit.OWNER_PLAYER
var other_name: String = ""
var data: GameData


func _init(game_state: GameState = null, viewer: String = Unit.OWNER_PLAYER, other: String = "", game_data: GameData = null) -> void:
	state = game_state
	me = viewer
	other_name = other
	data = game_data


func _ready() -> void:
	layer = 90
	var back := ColorRect.new()
	back.color = Color(0.05, 0.05, 0.07, 0.45) # se ve detrás el mapa, ya destapado
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme = UI_THEME
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	var title := Label.new()
	title.name = "Title"
	var watching: bool = not state.players.has(me)
	title.text = watcher_title(state, data) if watching else title_for(state.winner_for(me), me)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", TITLE_COLORS.get(
		"win" if watching and state.winner != "draw" else outcome_for(state.winner_for(me), me), Color.WHITE))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var why: String = reason(state, data, me) if data != null else ""
	if why != "":
		var line := Label.new()
		line.name = "Reason"
		line.text = why
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(line)
	if data != null:
		box.add_child(EndBoard.new(state, data, me, other_name))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	var watch := Button.new()
	watch.text = "Ver el mapa"
	watch.pressed.connect(func() -> void: keep_watching.emit())
	buttons.add_child(watch)
	var again := Button.new()
	again.text = "Nueva partida"
	again.pressed.connect(func() -> void: new_game_requested.emit())
	buttons.add_child(again)
	var menu := Button.new()
	menu.text = "Menú"
	menu.pressed.connect(func() -> void: menu_requested.emit())
	buttons.add_child(menu)
	again.grab_focus.call_deferred()
