class_name EndBoard
extends VBoxContainer
## Tablero final: puntuación de cada jugador, gráficas de cómo ha ido cada cosa y desglose turno a turno. Tres pestañas; solo lee el estado.

const SIZE := Vector2(1040, 410) ## igual en las tres pestañas, para que la ventana no cambie de tamaño
const TABS := {"score": "Puntuación", "chart": "Gráficas", "turns": "Turno a turno"}
const TIMED_TAB := "Minuto a minuto"
## Lo que se enseña de cada jugador: campo de `MatchHistory` -> `[nombre, icono]` (sin icono, el nombre).
const FIELDS := {
	"score": ["Puntos", ""], "economy": ["Economía", ""], "army": ["Ejército", ""], "empire": ["Imperio", ""],
	"villagers": ["Aldeanos", "villager"], "troops": ["Tropas", "army_form"],
	"food": ["Comida recogida", "food"], "wood": ["Madera recogida", "wood"], "gold": ["Oro recogido", "gold"], "stone": ["Piedra recogida", "stone"],
	"produced": ["Unidades producidas", "population"], "killed": ["Unidades matadas", "attack"], "lost": ["Unidades perdidas", "death"],
}
## Columnas del marcador, en orden. En `lost` no se destaca al que más.
const SCORE_COLUMNS: Array[String] = ["economy", "army", "empire", "score", "food", "wood", "gold", "stone", "produced", "killed", "lost"]
## Columnas del desglose: campo -> título. Lo que se va sumando es lo de ese turno.
const TURN_COLUMNS := {"turn": "Turno", "age": "Edad", "score": "Puntos", "villagers": "Aldeanos", "troops": "Tropas", "food": "Comida",
	"wood": "Madera", "gold": "Oro", "stone": "Piedra", "produced": "Creadas", "killed": "Matadas", "lost": "Perdidas"}
const ACCENT := Color(0.85, 0.72, 0.42)

var _state: GameState
var _data: GameData
var _me: String
var _other_name: String
var _tabs: HBoxContainer
var _pages: Dictionary = {}
var _turns: Tree
var _who_buttons: Dictionary = {}


## Jugadores del que más puntos tiene al que menos (a igualdad, por orden de plaza): `{who, name, age, out, <SCORE_COLUMNS>}`.
static func score_rows(state: GameState, data: GameData, me: String, other_name: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for who in state.players:
		var row: Dictionary = MatchHistory.rows(state, data, who)[-1]
		row["who"] = who
		row["name"] = player_name(state, data, who, me, other_name)
		row["out"] = state.eliminated.has(who)
		out.append(row)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["score"] != b["score"]:
			return a["score"] > b["score"]
		return state.players.find(a["who"]) < state.players.find(b["who"]))
	return out


## «Tú» o el nombre del jugador, con su equipo si hay equipos.
static func player_name(state: GameState, data: GameData, who: String, me: String, other_name: String = "") -> String:
	var out: String = "Tú" if who == me else other_name if other_name != "" else state.name_of(who, data)
	return out + " (%d)" % int(state.teams[who]) if state.teams.has(who) else out


func _init(state: GameState, data: GameData, me: String, other_name: String = "") -> void:
	name = "EndBoard"
	_state = state
	_data = data
	_me = me
	_other_name = other_name
	add_theme_constant_override("separation", 10)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	add_child(_tabs)
	var buttons := ButtonGroup.new()
	for key: String in TABS:
		var b: Button = _toggle("Tab_" + key, TIMED_TAB if key == "turns" and IconText.turn_seconds > 0.0 else TABS[key], buttons)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(show_tab.bind(key))
		_tabs.add_child(b)
	var holder := MarginContainer.new()
	holder.custom_minimum_size = SIZE
	add_child(holder)
	_pages = {"score": _score_page(), "chart": _chart_page(), "turns": _turns_page()}
	for key: String in _pages:
		holder.add_child(_pages[key])
	show_tab("score")


func show_tab(key: String) -> void:
	for other: String in _pages:
		(_pages[other] as Control).visible = other == key
	(_tabs.get_node("Tab_" + key) as Button).set_pressed_no_signal(true)


func _score_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	var played: int = maxi(_state.turn - 1, 0)
	page.add_child(_text(IconText.wait_text(played), HudStyle.DIM))
	var grid := GridContainer.new()
	grid.name = "Scores"
	grid.columns = 2 + SCORE_COLUMNS.size()
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	grid.add_child(Control.new())
	grid.add_child(_head("age", "Edad"))
	for key in SCORE_COLUMNS:
		grid.add_child(_head(FIELDS[key][1], FIELDS[key][0]))
	var rows: Array[Dictionary] = score_rows(_state, _data, _me, _other_name)
	for row in rows:
		var cells: Array[Control] = [_player(row["who"], row["name"]), _text(IconText.roman(row["age"]))]
		for key in SCORE_COLUMNS:
			var best: bool = rows.size() > 1 and key != "lost" and int(row[key]) > 0 \
				and rows.all(func(r: Dictionary) -> bool: return r[key] <= row[key])
			var cell: Label = _text(str(row[key]), ACCENT if best else IconText.DEFAULT_COLOR)
			if key == "score":
				cell.add_theme_font_size_override("font_size", 20)
			cells.append(cell)
		for i in cells.size():
			if i > 0:
				(cells[i] as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				cells[i].size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cells[i].modulate.a = 0.6 if row["out"] else 1.0
			grid.add_child(cells[i])
	return page


func _chart_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	var chart := TurnChart.new()
	for who in _state.players:
		chart.add_player(player_name(_state, _data, who, _me, _other_name), line_color(who), MatchHistory.rows(_state, _data, who))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	page.add_child(bar)
	var buttons := ButtonGroup.new()
	for key: String in FIELDS:
		var b: Button = _toggle("Chart_" + key, FIELDS[key][0], buttons)
		if FIELDS[key][1] != "":
			IconText.icon_button(b, FIELDS[key][1], FIELDS[key][0])
			b.add_theme_constant_override("icon_max_width", 24)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: chart.show_field(key, FIELDS[key][0]))
		b.set_pressed_no_signal(key == "score")
		bar.add_child(b)
	chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(chart)
	chart.show_field("score", FIELDS["score"][0])
	return page


func _turns_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	bar.visible = _state.players.size() > 1
	page.add_child(bar)
	var buttons := ButtonGroup.new()
	for who in _state.players:
		var b: Button = _toggle("Turns_" + who, player_name(_state, _data, who, _me, _other_name), buttons)
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.tooltip_text = b.text
		b.add_theme_color_override("font_color", line_color(who))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(show_turns_of.bind(who))
		bar.add_child(b)
		_who_buttons[who] = b
	_turns = Tree.new()
	_turns.name = "Turns"
	_turns.columns = TURN_COLUMNS.size()
	_turns.hide_root = true
	_turns.hide_folding = true
	_turns.column_titles_visible = true
	_turns.select_mode = Tree.SELECT_ROW
	_turns.focus_mode = Control.FOCUS_NONE
	_turns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in TURN_COLUMNS.size():
		_turns.set_column_title(i, TURN_COLUMNS.values()[i])
		_turns.set_column_title_alignment(i, HORIZONTAL_ALIGNMENT_CENTER)
	page.add_child(_turns)
	show_turns_of(_me if _state.players.has(_me) else _state.players[0])
	return page


## Desglose de `who`: una fila por turno. Los ceros, apagados; la edad, destacada en el turno en que avanza.
func show_turns_of(who: String) -> void:
	(_who_buttons[who] as Button).set_pressed_no_signal(true)
	_turns.clear()
	var root: TreeItem = _turns.create_item()
	var age: int = MatchHistory.rows(_state, _data, who)[0]["age"]
	for row in MatchHistory.per_turn(_state, _data, who):
		var item: TreeItem = _turns.create_item(root)
		for i in TURN_COLUMNS.size():
			var key: String = TURN_COLUMNS.keys()[i]
			item.set_text(i, IconText.roman(row[key]) if key == "age" else str(row[key]))
			item.set_text_alignment(i, HORIZONTAL_ALIGNMENT_CENTER)
			item.set_custom_color(i, ACCENT if key == "age" and row[key] != age
				else Color(HudStyle.DIM, 0.55) if int(row[key]) == 0 else IconText.DEFAULT_COLOR)
		age = row["age"]


## Color del jugador, aclarado lo justo para que se vea sobre el fondo oscuro.
func line_color(who: String) -> Color:
	return _state.color_of(who, _data).lightened(0.2)


## Cuadradito de su color y su nombre.
func _player(who: String, text: String) -> Control:
	var out := HBoxContainer.new()
	out.add_theme_constant_override("separation", 8)
	out.add_child(TurnChart.swatch(line_color(who)))
	var l: Label = _text(text)
	l.custom_minimum_size.x = 150
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.tooltip_text = text
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	out.add_child(l)
	return out


func _head(icon: String, help: String) -> Control:
	if icon == "":
		var l: Label = _text(help, HudStyle.DIM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return l
	var out := TextureRect.new()
	out.texture = IconText.texture(icon)
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	out.custom_minimum_size = Vector2(44, 24)
	out.tooltip_text = help
	return out


static func _text(text: String, color: Color = IconText.DEFAULT_COLOR) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	return l


## Botón que se queda pulsado, uno por grupo; el pulsado lleva una raya dorada debajo.
static func _toggle(node_name: String, text: String, group: ButtonGroup) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 34)
	for st: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var open: bool = st.ends_with("pressed")
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1, 1, 1, 0.14 if open else 0.1 if st == "hover" else 0.04)
		style.border_color = ACCENT if open else Color(ACCENT, 0.25)
		style.border_width_bottom = 3
		style.set_content_margin_all(6)
		b.add_theme_stylebox_override(st, style)
	return b
