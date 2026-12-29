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
	"team": "Equipo", "turns": "Turnos jugados", "food": "Comida recogida", "wood": "Madera recogida", "gold": "Oro recogido",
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


## Cómo ha caído el último en perder: rendido o sin su capital ("" = de otra forma).
static func reason(state: GameState, data: GameData, me: String = "") -> String:
	if state.eliminated.is_empty():
		return ""
	var who: String = state.eliminated[-1]
	var many: bool = state.named_after_civ(who, data)
	var name: String = state.name_of(who, data)
	if TurnResolver.resigns(state, who):
		return "Los %s se rinden" % name.to_lower() if many else "%s se rinde" % name
	if state.capital_lost.has(who) and state.turn - int(state.capital_lost[who]) >= data.capital_turns():
		if who == me:
			return "No has recuperado tu capital a tiempo"
		return "Los %s no han recuperado su capital" % name.to_lower() if many else "%s no ha recuperado su capital" % name
	return ""


## Quién ha ganado, para quien solo miraba: «Ganan los franceses», o todo el equipo.
static func watcher_title(state: GameState, data: GameData) -> String:
	if state.winner == "draw":
		return TITLES["draw"]
	if state.teams.has(state.winner) and state.players.any(func(o: String) -> bool: return o != state.winner and state.allied(o, state.winner)):
		return "Gana el equipo %d" % int(state.teams[state.winner])
	var name: String = state.name_of(state.winner, data)
	return "Ganan los %s" % name.to_lower() if state.named_after_civ(state.winner, data) else "Gana %s" % name


## Los demás jugadores, por orden de plaza.
static func others(state: GameState, me: String) -> Array[String]:
	return state.players.filter(func(who: String) -> bool: return who != me)


## Filas del resumen: [nombre, valor de `me`, valor de cada uno de los demás]. Los turnos jugados son los mismos para todos.
static func summary_rows(state: GameState, me: String = Unit.OWNER_PLAYER) -> Array:
	var shown: Array[String] = others(state, me)
	if state.players.has(me):
		shown.push_front(me)
	var rows: Array = [[ROW_NAMES["turns"]] + shown.map(func(_who: String) -> int: return maxi(state.turn - 1, 0))]
	if not state.teams.is_empty():
		rows.push_front([ROW_NAMES["team"]] + shown.map(func(who: String) -> int: return int(state.teams[who])))
	for t in ["food", "wood", "gold", "stone"]:
		rows.append([ROW_NAMES[t]] + shown.map(func(who: String) -> int: return int(state.stats[who]["gathered"][t])))
	for k in ["produced", "lost", "killed"]:
		rows.append([ROW_NAMES[k]] + shown.map(func(who: String) -> int: return int(state.stats[who][k])))
	return rows


var state: GameState
var grid: GridContainer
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
	grid = GridContainer.new()
	grid.columns = state.players.size() + 1 # con el nombre de la fila
	grid.add_theme_constant_override("h_separation", 32 if state.players.size() < 4 else 18)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	grid.add_child(_cell("", HORIZONTAL_ALIGNMENT_LEFT))
	if not watching:
		grid.add_child(_head("Tú", me))
	for who in others(state, me):
		grid.add_child(_head(other_name if other_name != "" else state.name_of(who, data) if data != null else "Rival", who))
	for row: Array in summary_rows(state, me):
		grid.add_child(_cell(String(row[0]), HORIZONTAL_ALIGNMENT_LEFT))
		for value in row.slice(1):
			grid.add_child(_cell(str(value), HORIZONTAL_ALIGNMENT_RIGHT))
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


## Nombre de un jugador en la cabecera, con su color aclarado para que se lea.
func _head(text: String, who: String) -> Label:
	var l := _cell(text, HORIZONTAL_ALIGNMENT_RIGHT)
	l.add_theme_color_override("font_color", state.color_of(who, data).lightened(0.35) if data != null else Color(0.85, 0.72, 0.42))
	return l
