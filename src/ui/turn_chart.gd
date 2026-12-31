class_name TurnChart
extends HBoxContainer
## Gráfica de líneas por turnos, una por jugador. A la derecha, el valor de cada uno en el turno que señala el ratón (o en el
## último), del que más al que menos: el mismo orden que las líneas, así no hace falta distinguirlas solo por el color. Señalar un nombre destaca su línea.

const TEXT_SIZE := 13
const GRID := Color(1, 1, 1, 0.1)
const MARGIN := Rect2(46, 30, 12, 24) ## izquierda, arriba, derecha, abajo

var _players: Array[Dictionary] = [] # {name, color, rows}
var _field: String = ""
var _title: String = ""
var _at: int = -1 # turno señalado (posición en `rows`); -1 = ninguno
var _lit: int = -1 # jugador destacado
var _plot: Control
var _when: Label
var _list: VBoxContainer
var _lines: Array[Dictionary] = [] # filas de la derecha: {row, swatch, name, value, player}


## Marcas del eje para llegar a `top`: de 1, 2 o 5 (por potencias de 10) en 1, 2 o 5, con `most` huecos como mucho.
static func ticks(top: int, most: int = 5) -> Array[int]:
	var step: int = 1
	var factors: Array[int] = [2, 5, 10]
	var base: int = 1
	var i: int = 0
	while step * most < top:
		step = base * factors[i]
		i += 1
		if i == factors.size():
			i = 0
			base *= 10
	var out: Array[int] = [0]
	while out[-1] < top or out.size() < 2:
		out.append(out[-1] + step)
	return out


static func swatch(color: Color) -> ColorRect:
	var out := ColorRect.new()
	out.color = color
	out.custom_minimum_size = Vector2(12, 12)
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return out


func _init() -> void:
	name = "TurnChart"
	add_theme_constant_override("separation", 14)
	_plot = Control.new()
	_plot.name = "Plot"
	_plot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plot.draw.connect(_draw_plot)
	_plot.gui_input.connect(_on_plot_input)
	_plot.mouse_exited.connect(_point_at.bind(-1))
	add_child(_plot)
	_list = VBoxContainer.new()
	_list.custom_minimum_size.x = 210
	_list.add_theme_constant_override("separation", 6)
	add_child(_list)
	_when = Label.new()
	_when.name = "When"
	_when.add_theme_color_override("font_color", HudStyle.DIM)
	_list.add_child(_when)


## `rows`: las de `MatchHistory.rows`.
func add_player(player_name: String, color: Color, rows: Array[Dictionary]) -> void:
	_players.append({"name": player_name, "color": color, "rows": rows})
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var line: Dictionary = {"row": row, "swatch": swatch(color), "name": Label.new(), "value": Label.new(), "player": -1}
	(line["name"] as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(line["name"] as Label).clip_text = true
	(line["name"] as Label).text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for key: String in ["swatch", "name", "value"]:
		row.add_child(line[key])
	row.mouse_entered.connect(func() -> void: _light(line["player"]))
	row.mouse_exited.connect(_light.bind(-1))
	_list.add_child(row)
	_lines.append(line)


func show_field(field: String, title: String) -> void:
	_field = field
	_title = title
	_refresh()


func _light(player: int) -> void:
	_lit = player
	_plot.queue_redraw()


func _point_at(at: int) -> void:
	if at != _at:
		_at = at
		_refresh()


func _count() -> int:
	return (_players[0]["rows"] as Array).size() if not _players.is_empty() else 0


func _value(player: int, at: int) -> int:
	return int(_players[player]["rows"][at][_field])


func _refresh() -> void:
	_plot.queue_redraw()
	if _count() == 0:
		return
	var at: int = _at if _at >= 0 else _count() - 1
	_when.text = "Turno %d" % int(_players[0]["rows"][at]["turn"]) if IconText.turn_seconds <= 0.0 \
		else IconText.span(int(_players[0]["rows"][at]["turn"]) * IconText.turn_seconds)
	var order: Array = range(_players.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _value(a, at) > _value(b, at) if _value(a, at) != _value(b, at) else a < b)
	for i in order.size():
		var p: Dictionary = _players[order[i]]
		_lines[i]["player"] = order[i]
		(_lines[i]["swatch"] as ColorRect).color = p["color"]
		(_lines[i]["name"] as Label).text = p["name"]
		(_lines[i]["value"] as Label).text = str(_value(order[i], at))


func _on_plot_input(event: InputEvent) -> void:
	var m := event as InputEventMouse
	if m == null or _count() == 0:
		return
	var area: Rect2 = _area()
	_point_at(clampi(roundi((m.position.x - area.position.x) / maxf(area.size.x, 1.0) * (_count() - 1)), 0, _count() - 1))


func _area() -> Rect2:
	return Rect2(MARGIN.position, _plot.size - MARGIN.position - MARGIN.size)


func _draw_plot() -> void:
	var font: Font = _plot.get_theme_default_font()
	_plot.draw_string(font, Vector2(0, 16), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, IconText.DEFAULT_COLOR)
	if _count() < 2:
		_plot.draw_string(font, _plot.size / 2 - Vector2(150, 0), "No se ha jugado ningún turno", HORIZONTAL_ALIGNMENT_CENTER, 300, 15, HudStyle.DIM)
		return
	var area: Rect2 = _area()
	var top: int = 0
	for p in _players.size():
		for at in _count():
			top = maxi(top, _value(p, at))
	var marks: Array[int] = ticks(top)
	var place := func(at: int, value: int) -> Vector2:
		return area.position + Vector2(area.size.x * at / (_count() - 1), area.size.y * (1.0 - float(value) / marks[-1]))
	for mark in marks:
		var y: float = place.call(0, mark).y
		_plot.draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), GRID, 1.0)
		_plot.draw_string(font, Vector2(0, y + 5), str(mark), HORIZONTAL_ALIGNMENT_RIGHT, area.position.x - 8, TEXT_SIZE, HudStyle.DIM)
	var first: int = int(_players[0]["rows"][0]["turn"])
	for turn in ticks(first + _count() - 1, 8):
		var at: int = turn - first
		if at >= 0 and at < _count():
			_plot.draw_string(font, Vector2(place.call(at, 0).x - 25, area.end.y + 18), str(turn), HORIZONTAL_ALIGNMENT_CENTER, 50, TEXT_SIZE, HudStyle.DIM)
	if _at >= 0:
		var x: float = place.call(_at, 0).x
		_plot.draw_line(Vector2(x, area.position.y), Vector2(x, area.end.y), Color(1, 1, 1, 0.4), 1.0)
	for p in _players.size():
		var color: Color = _players[p]["color"]
		if _lit >= 0 and p != _lit:
			color.a = 0.2
		var points := PackedVector2Array()
		for at in _count():
			points.append(place.call(at, _value(p, at)))
		_plot.draw_polyline(points, color, 3.0 if p == _lit else 2.0, true)
		if _at >= 0:
			_plot.draw_circle(points[_at], 6.0, Color(0.09, 0.09, 0.11), true, -1.0, true)
			_plot.draw_circle(points[_at], 4.0, color, true, -1.0, true)
