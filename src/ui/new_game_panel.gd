class_name NewGamePanel
extends MenuLayer
## Nueva partida (#225): a la izquierda, la lista de jugadores (tú, o una máquina en tu lugar para solo mirar, y de 0 a 7 máquinas, cada uno con su color, su
## dificultad, su civilización y su equipo); en medio, el mapa; a la derecha, las opciones de la partida (`data/match_options.json`). Los del mismo número de equipo son aliados. En línea (`online`) es la mesa que prepara quien
## crea la partida: además de máquinas, hay sitios para personas.

## `players` y `options`: los que pide `GameSession.new_match`, contigo el primero.
signal start_requested(seed_value: int, players: Array, map_type: String, map_size: int, options: Dictionary)

const NAMES := {"easy": "IA fácil", "normal": "IA normal", "hard": "IA difícil", "devil": "IA diablo"}
const HINTS := {
	"easy": "Con menos aldeanos y tropas; ataca más tarde.",
	"normal": "Equilibrada.",
	"hard": "Con más aldeanos y tropas, ataca antes y recolecta un 20 % más.",
	"devil": "La más dura. Recolecta lo mismo que la difícil, pero ensaya cada combate antes de jugarlo y no regala tropas.",
}
const PERSON := "Una persona"
const YOU := "Tú"
const YOU_HINT := "Juegas tú. Pon una IA en tu lugar para ver la partida sin jugar."
const TEAM_HINT := "Mismo número de equipo = aliados: no se atacan, comparten lo que ven y ganan juntos."
const RANDOM_CIV := "Al azar"
const MAX_PLAYERS := 8

## Lo último que se eligió, para no rehacerlo en cada partida.
static var _last: Dictionary = {}
static var _last_online: Dictionary = {}

var online: bool = false

var seed_edit: LineEdit
var map_type: String = "azar"
var map_size: int = 72
## Un jugador por fila: {ai: dificultad ("" = tú o, en línea, otra persona), color: html, civ: id ("" = al azar), team: 1 a 8}.
var players: Array[Dictionary] = []
## Opciones de la partida: id -> valor elegido.
var options: Dictionary = {}
## Cómo pasa el tiempo: `turns` (por turnos) o `rts` (tiempo real). Va con las opciones, como `mode`.
var mode: String = "turns"
const MODES := {"turns": "Por turnos", "rts": "Tiempo real (RTS)"}
const MODE_HINTS := {"turns": "Das las órdenes con calma y terminas el turno.", "rts": "El tiempo corre solo para todos. Contra la máquina puedes pausar."}
var _mode_hint: Label
var _option_selects: Dictionary = {}
var _option_hints: Dictionary = {}
var _map_hint: Label
var _civ_hint: Label
var _count_label: Label
var _rows: GridContainer
var _add: Button
var _go: Button
var _civ_ids: Array[String] = []
var _map_types: Array[String] = []
var _map_sizes: Array[Dictionary] = []
var _map_type_select: OptionButton
var _map_size_select: OptionButton
var _palette: Array[String] = []
var _data: GameData


## Semilla del texto: vacío = `fallback` (aleatoria); un número, ese número; otro texto, su hash (misma palabra, mismo mapa).
static func seed_from(text: String, fallback: int) -> int:
	var t: String = text.strip_edges()
	if t == "":
		return fallback
	if t.is_valid_int():
		return t.to_int()
	return absi(t.hash())


func _init(for_friends: bool = false) -> void:
	super._init("Partida con amigos" if for_friends else "Nueva partida", 0.7, 1070.0)
	online = for_friends
	var last: Dictionary = _last_online if online else _last
	_data = GameData.new()
	_data.load_all()
	_palette = _data.player_palette()
	_civ_ids = _data.civ_ids()
	map_type = String(last.get("map_type", _data.menu_map_type()))
	map_size = int(last.get("map_size", map_size))
	players.assign((last.get("players", [
		{"ai": "", "color": _palette[0], "civ": _data.default_player_civ(), "team": 1},
		{"ai": "" if online else _data.ai_default_difficulty(), "color": _palette[1], "civ": "", "team": 2},
	]) as Array).duplicate(true))
	mode = String(last.get("options", {}).get("mode", "turns"))
	box.add_child(_mode_row())
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	box.add_child(columns)
	columns.add_child(_players_column())
	columns.add_child(_map_column())
	for id in _data.option_ids():
		options[id] = last.get("options", {}).get(id, _data.option_default(id))
	columns.add_child(_options_column())
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var back := add_button("Atrás", func() -> void: closed.emit(), row)
	back.custom_minimum_size.x = 120
	var go := add_button("Crear sala" if online else "Empezar", _start, row)
	go.name = "StartButton"
	_go = go
	go.custom_minimum_size.x = 180
	go.grab_focus.call_deferred()
	_refresh()


## Los dos modos, uno al lado del otro, y lo que cambia con el elegido.
func _mode_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for id: String in MODES:
		var b := Button.new()
		b.name = "Mode_" + id
		b.text = MODES[id]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = id == mode
		b.custom_minimum_size.x = 180
		b.pressed.connect(_select_mode.bind(id))
		row.add_child(b)
	_mode_hint = _text(row)
	_mode_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_mode_hint.text = MODE_HINTS[mode]
	return row


func _select_mode(id: String) -> void:
	mode = id
	_mode_hint.text = MODE_HINTS[id]
	_show_options()
	_refresh()


## Las opciones que se piden: las elegidas y, en tiempo real, el modo.
func match_options() -> Dictionary:
	var out: Dictionary = options.duplicate()
	if mode == "rts":
		out["mode"] = mode
	return out


func _players_column() -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	_count_label = _heading("", col)
	_rows = GridContainer.new()
	_rows.columns = 5
	_rows.add_theme_constant_override("h_separation", 8)
	_rows.add_theme_constant_override("v_separation", 6)
	col.add_child(_rows)
	_add = add_button("+ Añadir jugador", _add_player, col)
	_add.name = "AddPlayer"
	_text(col).text = TEAM_HINT
	_civ_hint = _text(col)
	return col


func _map_column() -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 250
	col.add_theme_constant_override("separation", 8)
	_heading("Mapa", col)
	_map_types = _data.map_type_ids()
	_map_type_select = OptionButton.new()
	for id in _map_types:
		_map_type_select.add_item(String(_data.map_type(id).get("name", id)))
	_map_type_select.item_selected.connect(_select_map_type)
	col.add_child(_map_type_select)
	_map_hint = _text(col)
	_map_hint.custom_minimum_size.y = 48
	_heading("Tamaño", col)
	_map_size_select = OptionButton.new()
	for size_info: Variant in _data.map_sizes():
		_map_sizes.append(size_info)
		_map_size_select.add_item(String(size_info.get("name", size_info.get("id", ""))))
		if int(size_info["size"]) == map_size:
			_map_size_select.select(_map_sizes.size() - 1)
	_map_size_select.item_selected.connect(_select_map_size)
	col.add_child(_map_size_select)
	_text(col).text = "Con más de dos jugadores el mapa crece para que quepan."
	_heading("Semilla", col)
	seed_edit = LineEdit.new()
	seed_edit.name = "SeedEdit"
	seed_edit.placeholder_text = "Vacía = aleatoria"
	seed_edit.text_submitted.connect(func(_t: String) -> void: _start())
	col.add_child(seed_edit)
	_map_type_select.select(maxi(_map_types.find(map_type), 0))
	_select_map_type(_map_type_select.selected)
	return col


## Un desplegable por opción y, debajo, lo que hace si no está como siempre.
func _options_column() -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 230
	col.add_theme_constant_override("separation", 4)
	_heading("Opciones", col)
	for id in _data.option_ids():
		_text(col).text = _data.option_name(id)
		var select := OptionButton.new()
		select.name = "Option_" + id
		var values: Array[Dictionary] = _data.option_values(id)
		for v in values:
			select.add_item(v["name"])
			select.set_item_tooltip(select.item_count - 1, v["description"])
		select.item_selected.connect(func(k: int) -> void: _select_option(id, values[k]["value"]))
		col.add_child(select)
		_option_selects[id] = select
		_option_hints[id] = _text(col)
	_show_options()
	return col


## La era inicial no puede pasar de la era final: al mover una, la otra la acompaña.
func _select_option(id: String, value: Variant) -> void:
	options[id] = value
	if id == "start_age":
		options["end_age"] = maxi(int(options["end_age"]), int(value))
	elif id == "end_age":
		options["start_age"] = mini(int(options["start_age"]), int(value))
	_show_options()


func _show_options() -> void:
	for id: String in _option_selects:
		var values: Array[Dictionary] = _data.option_values(id)
		for k in values.size():
			if values[k]["value"] == options[id]:
				(_option_selects[id] as OptionButton).select(k)
				var hint: Label = _option_hints[id]
				hint.text = String(values[k]["description"]).replace("Unos 100 turnos.", "Lo de siempre." if mode == "rts" else "Unos 100 turnos.")
				hint.visible = options[id] != _data.option_default(id)


func _heading(text: String, parent: Node) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", ACCENT)
	parent.add_child(l)
	return l


func _text(parent: Node) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 11)
	parent.add_child(l)
	return l


## Rehace las filas: color, quién lo lleva, civilización y quitar.
func _refresh() -> void:
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for title: String in ["", "Jugador", "Civilización", "Equipo", ""]:
		var l := Label.new()
		l.text = title
		l.add_theme_font_size_override("font_size", 11)
		_rows.add_child(l)
	for i in players.size():
		_add_row(i)
	_add.disabled = players.size() >= MAX_PLAYERS
	var note: String = " (sin rivales, a tu aire)" if players.size() == 1 else ""
	var watch: bool = only_watch()
	_go.text = "Crear sala" if online else "Ver partida" if watch else "Empezar"
	_go.disabled = false
	if watch:
		_go.disabled = players.size() < 2
		note = " (pon al menos dos IA)" if players.size() < 2 else " (todos IA: solo miras)"
	if online:
		var people: int = players.filter(func(p: Dictionary) -> bool: return String(p["ai"]) == "").size()
		_go.disabled = people < 2
		note = " (pon al menos una persona más)" if people < 2 else ""
	if players.size() > 1 and one_team(players):
		_go.disabled = true
		note = " (pon al menos dos equipos)"
	_count_label.text = "Jugadores: %d de %d%s" % [players.size(), MAX_PLAYERS, note]
	var civ: String = players[0]["civ"]
	if watch:
		_civ_hint.text = "La partida se juega sola y se ve todo el mapa. Puedes pausar." if mode == "rts" else "Los turnos pasan solos y se ve todo el mapa. Puedes pausar y cambiar la velocidad."
		return
	_civ_hint.text = "Tu civilización se elige al azar." if civ == "" else "%s\n%s" % [_data.civ_description(civ), _data.civ_culture(civ, 1)]


## ¿Va una máquina también en tu lugar? Entonces la partida solo se mira.
func only_watch() -> bool:
	return not online and String(players[0]["ai"]) != ""


func _add_row(i: int) -> void:
	var p: Dictionary = players[i]
	var color := Button.new()
	color.name = "Color%d" % (i + 1)
	color.custom_minimum_size = Vector2(34, 34)
	color.tooltip_text = "Cambiar de color"
	color.icon = _swatch(p["color"])
	color.pressed.connect(func() -> void: _open_palette(i, color))
	_rows.add_child(color)
	if i == 0 and online:
		var you := Label.new()
		you.text = YOU
		you.custom_minimum_size.x = 150
		_rows.add_child(you)
	else:
		var level := OptionButton.new()
		level.name = "Level%d" % (i + 1)
		level.custom_minimum_size.x = 150
		var kinds: Array[String] = _data.ai_difficulties().duplicate()
		if online or i == 0:
			kinds.push_front("")
		for l in kinds:
			level.add_item((PERSON if online else YOU) if l == "" else String(NAMES.get(l, l)))
			level.set_item_tooltip(level.item_count - 1,
				("Entra con el código de la sala." if online else YOU_HINT) if l == "" else String(HINTS.get(l, "")))
		if i == 0:
			level.tooltip_text = YOU_HINT
		level.select(kinds.find(String(p["ai"])))
		level.item_selected.connect(func(k: int) -> void:
			p["ai"] = kinds[k]
			_refresh())
		_rows.add_child(level)
	var civ := OptionButton.new()
	civ.name = "Civ%d" % (i + 1)
	civ.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	civ.add_item(RANDOM_CIV)
	for id in _civ_ids:
		civ.add_item(_data.civ_name(id))
	civ.select(_civ_ids.find(String(p["civ"])) + 1)
	civ.item_selected.connect(func(k: int) -> void: _select_civ(i, k - 1))
	if i > 0 and String(p["ai"]) == "":
		civ.disabled = true # la elige al entrar
		civ.text = "La que elija"
	_rows.add_child(civ)
	var team := team_select(int(p["team"]), func(t: int) -> void:
		p["team"] = t
		_refresh())
	team.name = "Team%d" % (i + 1)
	_rows.add_child(team)
	if i == 0:
		_rows.add_child(Control.new())
		return
	var out := Button.new()
	out.name = "Remove%d" % (i + 1)
	out.text = "×"
	out.tooltip_text = "Quitar"
	out.custom_minimum_size = Vector2(34, 34)
	out.pressed.connect(func() -> void:
		players.remove_at(i)
		_refresh())
	_rows.add_child(out)


## Selector de equipo, del 1 al 8; llama a `on_pick` con el número elegido.
static func team_select(current: int, on_pick: Callable) -> OptionButton:
	var b := OptionButton.new()
	b.custom_minimum_size.x = 62
	b.tooltip_text = TEAM_HINT
	for t in range(1, MAX_PLAYERS + 1):
		b.add_item(str(t))
	b.select(clampi(current, 1, MAX_PLAYERS) - 1)
	b.item_selected.connect(func(k: int) -> void: on_pick.call(k + 1))
	return b


## ¿Van todos en el mismo equipo? Así no habría contra quien jugar.
static func one_team(list: Array) -> bool:
	return list.all(func(p: Dictionary) -> bool: return int(p.get("team", 0)) > 0 and int(p["team"]) == int(list[0]["team"]))


## Otra máquina, con la dificultad de la última y el primer color y el primer equipo libres.
func _add_player() -> void:
	if players.size() >= MAX_PLAYERS:
		return
	var used: Array = players.map(func(p: Dictionary) -> String: return p["color"])
	var level: String = String(players[-1]["ai"])
	var teams: Array = players.map(func(p: Dictionary) -> int: return p["team"])
	players.append({"ai": level if level != "" or (online and players.size() > 1) else _data.ai_default_difficulty(), "civ": "",
		"color": _palette.filter(func(c: String) -> bool: return not used.has(c))[0],
		"team": range(1, MAX_PLAYERS + 1).filter(func(t: int) -> bool: return not teams.has(t))[0]})
	_refresh()


func _open_palette(i: int, from: Control) -> void:
	var menu := PopupPanel.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.1, 0.13)
	back.border_color = ACCENT
	back.set_border_width_all(1)
	back.set_content_margin_all(6)
	menu.add_theme_stylebox_override("panel", back)
	var grid := GridContainer.new()
	grid.columns = 4
	menu.add_child(grid)
	for c in _palette:
		var b := Button.new()
		b.icon = _swatch(c)
		b.pressed.connect(func() -> void:
			menu.hide()
			_pick_color(i, c))
		grid.add_child(b)
	menu.popup_hide.connect(menu.queue_free)
	add_child(menu)
	menu.popup(Rect2i(Vector2i(from.global_position) + Vector2i(0, int(from.size.y) + 4), Vector2i.ZERO))


## Pone el color `c` al jugador `i`; si lo tenía otro, se lo cambian.
func _pick_color(i: int, c: String) -> void:
	for p in players:
		if p["color"] == c:
			p["color"] = players[i]["color"]
	players[i]["color"] = c
	_refresh()


static func _swatch(color: String) -> Texture2D:
	var img := Image.create(18, 18, false, Image.FORMAT_RGBA8)
	img.fill(Color.html(color))
	return ImageTexture.create_from_image(img)


func _start() -> void:
	if _go.disabled:
		return
	var chosen: Dictionary = {"players": players.duplicate(true), "map_type": map_type, "map_size": map_size, "options": match_options()}
	if online:
		_last_online = chosen
	else:
		_last = chosen
	start_requested.emit(seed_from(seed_edit.text, int(Time.get_unix_time_from_system())), players, map_type, map_size, match_options())


## Civilización del jugador `i`: índice en `_civ_ids`, o -1 para al azar.
func _select_civ(i: int, index: int) -> void:
	players[i]["civ"] = _civ_ids[index] if index >= 0 else ""
	_refresh()


func _select_map_type(index: int) -> void:
	if index < 0 or index >= _map_types.size():
		return
	map_type = _map_types[index]
	_map_hint.text = String(_data.map_type(map_type).get("description", ""))


func _select_map_size(index: int) -> void:
	if index < 0 or index >= _map_sizes.size():
		return
	map_size = int(_map_sizes[index].get("size", 0))
