class_name FrontierLayer
extends Node2D
## Dibuja en el suelo la línea de las fronteras (`Frontier`), cada una del color de su dueño. Solo se rehace si cambian.

const WIDTH := 4.0
const SHADE := Color(0.0, 0.0, 0.0, 0.35)
const SHADE_WIDTH := 7.5
## Lo que se mete la línea hacia dentro de su casilla: entre dos vecinos se ven las dos.
const INSET := 0.15
## Pasadas que redondean los escalones de las casillas.
const SMOOTHING := 3
## Lados de una casilla: vecina y esquinas, en casillas desde su centro.
const SIDES := [
	[Vector2i(0, -1), Vector2(-0.5, -0.5), Vector2(0.5, -0.5)], [Vector2i(1, 0), Vector2(0.5, -0.5), Vector2(0.5, 0.5)],
	[Vector2i(0, 1), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)], [Vector2i(-1, 0), Vector2(-0.5, 0.5), Vector2(-0.5, -0.5)],
]

var _lines: Dictionary = {} # bando -> líneas (PackedVector2Array), cerradas o hasta donde está explorado
var _colors: Dictionary = {}
var _shown: Array = [] # lo que hay dibujado


## `view`: para pasar de casilla a mundo y para los colores. `vision` null = se ve todo. La propia se ve entera, también donde
## no se ha explorado.
func show_frontier(view: IsoMapView, frontier: Frontier, vision: Vision) -> void:
	var explored := PackedByteArray() if vision == null else vision.explored
	if _shown.size() == 2 and _shown[0] == frontier and _shown[1] == explored:
		return
	_shown = [frontier, explored.duplicate()]
	_lines.clear()
	var edges: Dictionary = {} # bando -> {esquina: [[esquina siguiente, centro del lado], ...]}
	var cells: PackedByteArray = frontier.cells
	var w: int = frontier.width
	var mine: int = GameState.SEATS.find(view.session.me) + 1
	for i in cells.size():
		var owner: int = cells[i]
		if owner == 0 or (owner != mine and not explored.is_empty() and explored[i] == 0):
			continue
		var x: int = i % w
		if x > 0 and x < w - 1 and i >= w and i + w < cells.size() \
				and cells[i - 1] == owner and cells[i + 1] == owner and cells[i - w] == owner and cells[i + w] == owner:
			continue
		@warning_ignore("integer_division")
		var c := Vector2i(x, i / w)
		var who: String = GameState.SEATS[owner - 1]
		for side: Array in SIDES:
			if frontier.owner_at(c + side[0]) == who:
				continue
			var middle: Vector2 = Vector2(c) + Vector2(side[0]) * (0.5 - INSET)
			var corners: Dictionary = edges.get_or_add(who, {})
			(corners.get_or_add(Vector2(c) + side[1], []) as Array).append([Vector2(c) + side[2], middle])
	var o: Vector2 = view.cell_to_world(Vector2i.ZERO)
	var to_world := Transform2D(view.cell_to_world(Vector2i(1, 0)) - o, view.cell_to_world(Vector2i(0, 1)) - o, o)
	for who: String in edges:
		_colors[who] = view.team_color(who).lightened(0.3)
		_lines[who] = _chain(edges[who]).map(func(line: PackedVector2Array) -> PackedVector2Array: return to_world * _smooth(line))
	queue_redraw()


## Une los lados que se siguen en líneas por sus centros. Las cerradas acaban donde empiezan.
static func _chain(corners: Dictionary) -> Array:
	var starts: Dictionary = corners.duplicate()
	for from: Vector2 in corners:
		for edge: Array in corners[from]:
			starts.erase(edge[0]) # a esta esquina se llega desde otra: no empieza ninguna línea
	var out: Array = []
	for from: Vector2 in starts.keys() + corners.keys():
		while not (corners[from] as Array).is_empty():
			var line := PackedVector2Array()
			var at: Vector2 = from
			while corners.has(at) and not (corners[at] as Array).is_empty():
				var edge: Array = (corners[at] as Array).pop_back()
				line.append(edge[1])
				at = edge[0]
			if at == from:
				line.append(line[0])
			out.append(line)
	return out


static func _smooth(line: PackedVector2Array) -> PackedVector2Array:
	var closed: bool = line[0] == line[-1]
	for _pass in SMOOTHING:
		var out: PackedVector2Array = line.duplicate()
		for i in range(1, line.size() - 1):
			out[i] = (line[i - 1] + line[i] * 2.0 + line[i + 1]) / 4.0
		if closed and line.size() > 3:
			out[0] = (line[-2] + line[0] * 2.0 + line[1]) / 4.0
			out[-1] = out[0]
		line = out
	return line


func clear() -> void:
	_shown = []
	_lines.clear()
	queue_redraw()


func _draw() -> void:
	for pass_color: bool in [false, true]:
		for who: String in _lines:
			for line: PackedVector2Array in _lines[who]:
				if line.size() > 1:
					draw_polyline(line, _colors[who] if pass_color else SHADE, WIDTH if pass_color else SHADE_WIDTH, true)
