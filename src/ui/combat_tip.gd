class_name CombatTip
extends PanelContainer
## Cuadro junto a un enemigo al pasar el ratón con tropas seleccionadas: qué pasaría al atacarlo (`CombatForecast.fight`).

const GOOD := Color(0.55, 0.9, 0.5)
const BAD := Color(1.0, 0.45, 0.4)
const WARN := Color(1.0, 0.75, 0.35)
const PLAIN := Color(0.9, 0.87, 0.78)
const TITLE := Color(0.85, 0.72, 0.42)

var session: GameSession = null
var view: IsoMapView = null
var selection: SelectionController = null

var _box := VBoxContainer.new()
var _shown: Array = [] # lo que se está enseñando: objetivo y seleccionadas
var _stale: bool = true


func _init() -> void:
	theme = load("res://assets/ui/theme.tres")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 2)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	visible = false


func bind(game_session: GameSession, map_view: IsoMapView, controller: SelectionController) -> void:
	session = game_session
	view = map_view
	selection = controller
	session.state_changed.connect(func() -> void: _stale = true)


func _process(_delta: float) -> void:
	if session == null or session.state == null:
		return
	var world: Vector2 = view.get_global_mouse_position()
	var unit_id: int = -1
	var building_id: int = -1
	if not selection.selected.is_empty() and not session.is_resolving and not view._animating \
			and selection.build_kind == "" and selection.over_map and get_viewport().gui_get_hovered_control() == null:
		unit_id = selection._enemy_at(world)
		building_id = selection._enemy_building_at(world) if unit_id < 0 else -1
	if unit_id < 0 and building_id < 0:
		visible = false
		_shown = []
		return
	var key: Array = [unit_id, building_id, selection.selected.duplicate()]
	if _stale or key != _shown:
		_stale = false
		_shown = key
		_fill(unit_id, building_id)
	var at: Vector2 = get_viewport().get_mouse_position() + Vector2(22, 18)
	var room: Vector2 = get_viewport_rect().size - size
	position = Vector2(minf(at.x, room.x), at.y if at.y <= room.y else at.y - size.y - 36)


func _fill(unit_id: int, building_id: int) -> void:
	var f: Dictionary = CombatForecast.fight(session.state, session.data, selection.selected, unit_id, building_id, session.me)
	visible = not f.is_empty()
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	if f.is_empty():
		return
	var kind: String = session.state.units[unit_id].kind if unit_id >= 0 else session.state.buildings[building_id].kind
	_line("Atacar: %s" % session.data.display_name(kind).to_lower(), TITLE)
	for l in lines(f):
		_line(l[0], l[1])
	size = Vector2.ZERO # encoge a lo que ocupa el texto nuevo


func _line(text: String, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(l)


## Frases del pronóstico `f`, cada una con su color.
static func lines(f: Dictionary) -> Array[Array]:
	var out: Array[Array] = []
	if int(f["damage"]) > 0:
		out.append(["Le quitas %d por turno" % int(f["damage"]), PLAIN])
	out.append(["Te quita %d por turno" % int(f["received"]) if int(f["received"]) > 0 else "No se defiende", PLAIN])
	if int(f["arrive"]) > 1:
		out.append(["Primer golpe en %d turnos" % int(f["arrive"]), PLAIN])
	if int(f["turns"]) > 0:
		var end: String = "Cae en %s" % _turns(int(f["turns"]))
		if int(f["lost_turn"]) > 0:
			out.append([end + ", pero tú también", WARN])
		elif int(f["losses"]) > 0:
			out.append(["%s y pierdes %s" % [end, "1 tropa" if int(f["losses"]) == 1 else "%d tropas" % int(f["losses"])], WARN])
		else:
			out.append([end, GOOD])
	elif int(f["lost_turn"]) > 0:
		out.append(["Pierdes: aguantas %s" % _turns(int(f["lost_turn"])), BAD])
	else:
		out.append(["Tardarías más de %d turnos" % CombatForecast.MAX_TURNS, BAD])
	if int(f["others"]) > 0:
		out.append(["Hay %s cerca" % ("otro enemigo" if int(f["others"]) == 1 else "otros %d enemigos" % int(f["others"])), WARN])
	return out


static func _turns(n: int) -> String:
	return "1 turno" if n == 1 else "%d turnos" % n
