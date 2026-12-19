class_name EndScreen
extends CanvasLayer
## Pantalla final (#223): Victoria, Derrota o Empate con el resumen de la partida. Solo lee el estado.

signal keep_watching
signal new_game_requested
signal menu_requested

const UI_THEME := preload("res://assets/ui/theme.tres")
const TITLES := {"win": "¡Victoria!", "loss": "Derrota", "draw": "Empate"}
const TITLE_COLORS := {"win": Color(0.85, 0.72, 0.42), "loss": Color(1.0, 0.45, 0.4), "draw": Color(0.9, 0.87, 0.78)}
const ROW_NAMES := {
	"turns": "Turnos jugados", "food": "Comida recogida", "wood": "Madera recogida", "gold": "Oro recogido",
	"stone": "Piedra recogida", "produced": "Unidades producidas", "lost": "Unidades perdidas", "killed": "Unidades matadas",
}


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


## Filas del resumen: [nombre, valor de `me`, valor del otro]. Los turnos jugados son los mismos para los dos.
static func summary_rows(state: GameState, me: String = Unit.OWNER_PLAYER) -> Array:
	var other: String = Unit.OWNER_RIVAL if me == Unit.OWNER_PLAYER else Unit.OWNER_PLAYER
	var p: Dictionary = state.stats[me]
	var r: Dictionary = state.stats[other]
	var turns: int = maxi(state.turn - 1, 0)
	var rows: Array = [[ROW_NAMES["turns"], turns, turns]]
	for t in ["food", "wood", "gold", "stone"]:
		rows.append([ROW_NAMES[t], int(p["gathered"][t]), int(r["gathered"][t])])
	for k in ["produced", "lost", "killed"]:
		rows.append([ROW_NAMES[k], int(p[k]), int(r[k])])
	return rows


var state: GameState
var grid: GridContainer
## Jugador de la pantalla y nombre del otro (#230: en red, el del amigo).
var me: String = Unit.OWNER_PLAYER
var other_name: String = "Rival"


func _init(game_state: GameState = null, viewer: String = Unit.OWNER_PLAYER, other: String = "Rival") -> void:
	state = game_state
	me = viewer
	other_name = other


func _ready() -> void:
	layer = 90
	var back := ColorRect.new()
	back.color = Color(0.05, 0.05, 0.07, 0.8)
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
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	var title := Label.new()
	title.name = "Title"
	title.text = title_for(state.winner, me)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", TITLE_COLORS.get(outcome_for(state.winner, me), Color.WHITE))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 32)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	for h in ["", "Tú", other_name]:
		var l := _cell(h, HORIZONTAL_ALIGNMENT_RIGHT if h != "" else HORIZONTAL_ALIGNMENT_LEFT)
		l.add_theme_color_override("font_color", Color(0.85, 0.72, 0.42))
		grid.add_child(l)
	for row: Array in summary_rows(state, me):
		grid.add_child(_cell(String(row[0]), HORIZONTAL_ALIGNMENT_LEFT))
		grid.add_child(_cell(str(row[1]), HORIZONTAL_ALIGNMENT_RIGHT))
		grid.add_child(_cell(str(row[2]), HORIZONTAL_ALIGNMENT_RIGHT))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	var watch := Button.new()
	watch.text = "Seguir mirando"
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


func _cell(text: String, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	return l
