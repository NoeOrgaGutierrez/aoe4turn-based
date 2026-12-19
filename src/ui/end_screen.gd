class_name EndScreen
extends CanvasLayer
## Pantalla final (#223): Victoria, Derrota o Empate con el resumen de la partida. Solo lee el estado.

signal keep_watching
signal new_game_requested
signal menu_requested

const UI_THEME := preload("res://assets/ui/theme.tres")
const TITLES := {"player": "¡Victoria!", "rival": "Derrota", "draw": "Empate"}
const TITLE_COLORS := {"player": Color(0.85, 0.72, 0.42), "rival": Color(1.0, 0.45, 0.4), "draw": Color(0.9, 0.87, 0.78)}
const ROW_NAMES := {
	"turns": "Turnos jugados", "food": "Comida recogida", "wood": "Madera recogida", "gold": "Oro recogido",
	"stone": "Piedra recogida", "produced": "Unidades producidas", "lost": "Unidades perdidas", "killed": "Unidades matadas",
}


## Título de la pantalla según el resultado.
static func title_for(winner: String) -> String:
	return String(TITLES.get(winner, ""))


## Filas del resumen: [nombre, valor del jugador, valor del rival]. Los turnos jugados son los mismos para los dos.
static func summary_rows(state: GameState) -> Array:
	var p: Dictionary = state.stats["player"]
	var r: Dictionary = state.stats["rival"]
	var turns: int = maxi(state.turn - 1, 0)
	var rows: Array = [[ROW_NAMES["turns"], turns, turns]]
	for t in ["food", "wood", "gold", "stone"]:
		rows.append([ROW_NAMES[t], int(p["gathered"][t]), int(r["gathered"][t])])
	for k in ["produced", "lost", "killed"]:
		rows.append([ROW_NAMES[k], int(p[k]), int(r[k])])
	return rows


var state: GameState
var grid: GridContainer


func _init(game_state: GameState = null) -> void:
	state = game_state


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
	title.text = title_for(state.winner)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", TITLE_COLORS.get(state.winner, Color.WHITE))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 32)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	for h in ["", "Tú", "Rival"]:
		var l := _cell(h, HORIZONTAL_ALIGNMENT_RIGHT if h != "" else HORIZONTAL_ALIGNMENT_LEFT)
		l.add_theme_color_override("font_color", Color(0.85, 0.72, 0.42))
		grid.add_child(l)
	for row: Array in summary_rows(state):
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
