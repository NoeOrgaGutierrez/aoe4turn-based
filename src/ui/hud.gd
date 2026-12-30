class_name Hud
extends CanvasLayer
## HUD: reservas, trabajadores por recurso y población (FR-015). Solo lee el estado.

signal end_turn_pressed
signal force_end_turn_pressed
## Un aldeano más o menos en un recurso.
signal work_shift_pressed(type: String, delta: int)
## El jugador pulsó un recurso del panel para ver en el mapa dónde lo recogen.
signal work_sites_pressed(type: String)
## Parar (true) o reanudar (false) la producción de aldeanos.
signal stop_villagers_pressed(on: bool)
## Un aldeano más o menos en la obra que se está colocando o en la seleccionada.
signal crew_shift_pressed(delta: int)
signal skip_scenes_pressed
signal replay_pressed
signal fights_pressed
## El jugador quiere ver el panel de mejoras.
signal techs_pressed
signal menu_pressed
## Llevar la cámara a una casilla (una novedad del turno).
signal place_requested(cell: Vector2i)
## El jugador pulsó "Mover" (las unidades seleccionadas esperan un destino en el mapa).
signal move_requested
signal attack_move_requested
## El jugador confirmó que se rinde (#223).
signal surrender_confirmed

@onready var resources_box: VBoxContainer = $Resources
@onready var end_turn_button: Button = $EndTurnButton
## Termina el turno aunque quede algo por ordenar; solo se ve mientras el otro botón avisa de ello.
@onready var force_end_turn_button: Button = $ForceEndTurnButton
@onready var minimap: Minimap = $Minimap
@onready var selection_panel: SelectionPanel = $SelectionPanel

var selected_ids: Array[int] = []

var session: GameSession = null


signal build_requested(kind: String)
signal relocate_requested(building_id: int)
## «Eliminar» un edificio: `main.gd` pide confirmación.
signal demolish_requested(building_id: int)
signal monument_requested
signal send_requested(building_id: int)
signal market_requested(building_id: int)
signal exchange_requested

var order_grid: OrderGrid
## Franja «En cola» del edificio, entre la cabecera y las acciones: al aparecer sube la cabecera y las acciones no se mueven.
var queue_box: PanelContainer
var queue_grid: OrderGrid
var orders_box: VBoxContainer
var shortcuts_dialog: AcceptDialog
var selected_building: int = -1
var orders_panel: PanelContainer
var message_label: Label
var status_label: Label
var _turn_sent: bool = false
var army_panel: ArmyPanel
## Arriba a la izquierda: el ejército y, debajo, lo que está en marcha en todo el imperio.
var left_column: VBoxContainer
var empire_queue: EmpireQueue
var group_bar: GroupBar
var turn_news: TurnNews
var turn_label: IconText
## Selección y cola, a la izquierda de las acciones.
var info_box: VBoxContainer

## Ancho de la parte de la selección, a la izquierda de las acciones.
const INFO_WIDTH := 270.0
const UI_THEME := preload("res://assets/ui/theme.tres")
const ACCENT_COLOR := Color(0.85, 0.72, 0.42)
const FULL_COLOR := Color(1.0, 0.45, 0.4)
const NORMAL_COLOR := Color(0.9, 0.87, 0.78)
const DIM_HEAD := Color(0.65, 0.63, 0.58)
const BAR_NAMES := {"food": "Comida", "wood": "Madera", "gold": "Oro", "stone": "Piedra", "population": "Población"}
const STOCK_KEYS: Array[String] = ["food", "wood", "gold", "stone"]

var food_label: Label
var wood_label: Label
var gold_label: Label
var stone_label: Label
var population_label: Label
var age_label: IconText
## Recursos raros que se tienen, al lado de la edad.
var rares_row: HBoxContainer
## Aldeanos construyendo, y cómo van los que faltan por nacer.
var builders_label: IconText
var villagers_label: IconText
var stop_button: Button
## Título del panel sin nada seleccionado, y la fila de aldeanos de la obra.
var build_title: IconText
var crew_row: HBoxContainer
var crew_label: Label
var crew_info: IconText
## Lo que pide órdenes antes de terminar el turno y el rótulo que lo dice, encima del minimapa.
var pending := PendingOrders.new()
var pending_plate: PanelContainer
var pending_label: IconText
## Franjas negras de un combate (`set_cinema`).
const BAR_HEIGHT := 56.0
const CINEMA_TIME := 0.35
var cinema_bars: Control
var _bars: float = 0.0
var _cinema: bool = false
var _cinema_tween: Tween = null
var scene_plate: PanelContainer
var scene_label: Label
var replay_button: Button
var fights_button: Button
## Últimos golpes del combate que enseña la cámara, sobre el minimapa.
var fight_box: VBoxContainer
## Como mucho se ven estos golpes a la vez; el parte los tiene todos.
const FIGHT_LINES := 3
var _site_buttons: Dictionary = {} # tipo -> Button con su icono y su reserva
var _more_buttons: Dictionary = {} # tipo -> su botón +
var _worker_labels: Dictionary = {} # tipo -> Label con los trabajadores que lo recogen
var _forecast_timer: Timer
var _forecast_labels: Dictionary = {} # tipo -> Label con el cambio previsto en la próxima reserva
var art: ArtCatalog = ArtCatalog.load_default()
var _last_stocks: Dictionary = {}
var _population_full: bool = false


## True si la población actual alcanzó el máximo (aviso visual de la barra, FR-030).
static func is_population_full(current: int, maximum: int) -> bool:
	return maximum > 0 and current >= maximum


## Recursos cuyo valor cambió entre dos reservas (para destacarlos); vacío si no había reserva previa.
static func changed_stocks(previous: Dictionary, current: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if previous.is_empty():
		return out
	for k in STOCK_KEYS:
		if int(previous.get(k, 0)) != int(current.get(k, 0)):
			out.append(k)
	return out


## Texto de la población en la barra: solo cifras, "actual/máximo".
static func population_text(current: int, maximum: int) -> String:
	return "%d/%d" % [current, maximum]


## Trabajadores que recogen cada recurso (aldeanos con orden de recolectar, o de granja = comida).
static func gatherer_counts(state: GameState, owner: String = Unit.OWNER_PLAYER) -> Dictionary:
	var out: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	for u: Unit in state.units.values():
		var o: Order = u.order
		if u.owner != owner or o == null or not o.is_active():
			continue
		if o.type == Order.TYPE_FARM:
			out["food"] += 1
		elif o.type == Order.TYPE_GATHER and out.has(o.resource_type):
			out[o.resource_type] += 1
	return out


## Columna de recursos (abajo a la izquierda): reserva, trabajadores y variación prevista el próximo turno.
func _build_resource_column() -> void:
	age_label = IconText.new()
	# Placa propia encima de la barra: crece hacia arriba y nunca pisa la columna de recursos.
	var bar: PanelContainer = $BottomBar
	var plate := PanelContainer.new()
	var style: StyleBoxFlat = bar.get_theme_stylebox("panel").duplicate()
	style.content_margin_left = 16.0
	style.content_margin_right = 10.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 4.0
	plate.theme = UI_THEME
	plate.add_theme_stylebox_override("panel", style)
	plate.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	plate.offset_right = bar.offset_right
	plate.offset_top = bar.offset_top
	plate.offset_bottom = bar.offset_top
	add_child(plate)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	plate.add_child(top_row)
	top_row.add_child(age_label)
	rares_row = HBoxContainer.new()
	rares_row.add_theme_constant_override("separation", 2)
	top_row.add_child(rares_row)
	resources_box.add_child(_column_heads())
	for key: String in ["food", "wood", "gold", "stone", "population"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.tooltip_text = String(BAR_NAMES.get(key, ""))
		var icon := TextureRect.new()
		icon.texture = art.get_texture("ui/" + key)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.custom_minimum_size = Vector2(24, 24)
		icon.mouse_filter = Control.MOUSE_FILTER_PASS
		var value := Label.new()
		value.custom_minimum_size = Vector2(46, 0)
		if key == "population":
			row.add_child(icon)
			row.add_child(value)
		else:
			row.add_child(_site_button(key, icon, value))
		if key != "population":
			var workers := Label.new()
			workers.text = "0"
			workers.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			workers.custom_minimum_size = Vector2(46, 0)
			workers.mouse_filter = Control.MOUSE_FILTER_PASS
			row.add_child(_work_button("−", key, -1))
			row.add_child(workers)
			var more: Button = _work_button("+", key, 1)
			row.add_child(more)
			_more_buttons[key] = more
			_worker_labels[key] = workers
			var forecast := Label.new()
			forecast.text = "+0"
			forecast.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			forecast.custom_minimum_size = Vector2(RATE_WIDTH, 0)
			forecast.mouse_filter = Control.MOUSE_FILTER_PASS
			forecast.tooltip_text = "Variación neta estimada en la próxima resolución, según las órdenes actuales."
			forecast.add_theme_color_override("font_color", HudStyle.DIM)
			row.add_child(forecast)
			_forecast_labels[key] = forecast
		resources_box.add_child(row)
		if key == "population":
			stop_button = _small_button("PararAldeanos", "")
			stop_button.custom_minimum_size = Vector2(30, 24)
			stop_button.expand_icon = true
			stop_button.pressed.connect(func() -> void:
				stop_villagers_pressed.emit(not session.state.villagers_stopped.has(session.me)))
			row.add_child(stop_button)
			builders_label = IconText.new()
			row.add_child(builders_label)
			villagers_label = IconText.new(13)
			resources_box.add_child(villagers_label)
		match key:
			"food": food_label = value
			"wood": wood_label = value
			"gold": gold_label = value
			"stone": stone_label = value
			"population": population_label = value


const STOCK_WIDTH := 76.0
const WORK_WIDTH := 98.0
const RATE_WIDTH := 44.0


## Qué es cada columna de los recursos: lo que hay, los aldeanos y lo que cambia por turno.
func _column_heads() -> HBoxContainer:
	var heads := HBoxContainer.new()
	heads.add_theme_constant_override("separation", 6)
	for column: Array in [["", STOCK_WIDTH, ""], ["{villager}", WORK_WIDTH, "Aldeanos en cada recurso y sitio que hay para ellos"],
			["{turn}", RATE_WIDTH, "Lo que cambia cada reserva por turno"]]:
		var l := IconText.new(12)
		l.show_text(column[0], DIM_HEAD, HORIZONTAL_ALIGNMENT_CENTER if column[1] == WORK_WIDTH else HORIZONTAL_ALIGNMENT_RIGHT)
		l.custom_minimum_size = Vector2(column[1], 16)
		l.tooltip_text = column[2]
		heads.add_child(l)
	return heads


## El icono y la reserva de un recurso, como botón que enseña en el mapa dónde lo recogen los aldeanos.
func _site_button(type: String, icon: TextureRect, value: Label) -> Button:
	var b: Button = _small_button("Ver_" + type, "")
	b.custom_minimum_size = Vector2(STOCK_WIDTH, 24)
	b.toggle_mode = true
	b.tooltip_text = "%s: pulsa para ver en el mapa dónde trabajan tus aldeanos" % String(BAR_NAMES[type])
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var inside := HBoxContainer.new()
	inside.add_theme_constant_override("separation", 6)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(icon)
	inside.add_child(value)
	b.add_child(inside)
	b.pressed.connect(func() -> void: work_sites_pressed.emit(type))
	_site_buttons[type] = b
	return b


## Deja marcado el recurso cuyos sitios se están enseñando en el mapa ("" = ninguno).
func set_work_sites(type: String) -> void:
	for k: String in _site_buttons:
		(_site_buttons[k] as Button).set_pressed_no_signal(k == type)


## Botón bajo, de los que caben en una fila de la columna de recursos.
func _small_button(node_name: String, text: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.add_theme_font_size_override("font_size", 12)
	b.custom_minimum_size = Vector2(20, 20)
	for st: String in ["normal", "hover", "pressed"]:
		var box: StyleBoxFlat = (UI_THEME.get_stylebox(st, "Button") as StyleBoxFlat).duplicate()
		box.set_content_margin_all(0.0)
		b.add_theme_stylebox_override(st, box)
	b.focus_mode = Control.FOCUS_NONE
	return b


## Botón para poner (+1) o quitar (-1) un aldeano de un recurso.
func _work_button(text: String, type: String, delta: int) -> Button:
	var b: Button = _small_button(("Mas_" if delta > 0 else "Menos_") + type, text)
	if type == "crew":
		b.tooltip_text = "Un aldeano %s en la obra" % ("más" if delta > 0 else "menos")
		b.pressed.connect(func() -> void: crew_shift_pressed.emit(delta))
		return b
	b.tooltip_text = ("Un aldeano más a por %s" if delta > 0 else "Un aldeano menos a por %s") % String(BAR_NAMES.get(type, type)).to_lower()
	b.pressed.connect(func() -> void: work_shift_pressed.emit(type, delta))
	return b


func _ready() -> void:
	_forecast_timer = Timer.new()
	_forecast_timer.one_shot = true
	_forecast_timer.wait_time = 0.35
	_forecast_timer.timeout.connect(_refresh_forecast)
	add_child(_forecast_timer)
	end_turn_button.pressed.connect(func() -> void: end_turn_pressed.emit())
	end_turn_button.focus_mode = Control.FOCUS_NONE # si no, Mayús+Intro lo pulsaría como un Intro normal
	UiAnim.hook_press(end_turn_button)
	force_end_turn_button.pressed.connect(func() -> void: force_end_turn_pressed.emit())
	force_end_turn_button.focus_mode = Control.FOCUS_NONE
	UiAnim.hook_press(force_end_turn_button)
	_build_resource_column()
	_build_pending_plate()
	_build_scene_plate()
	# Panel de la derecha de los recursos: selección arriba y, debajo, las acciones como iconos.
	orders_panel = PanelContainer.new()
	orders_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	var left: float = ($BottomBar as Control).offset_right
	orders_panel.offset_left = left
	orders_panel.offset_right = left + 280.0
	orders_panel.offset_top = -210.0
	orders_panel.offset_bottom = 0.0
	orders_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	orders_panel.theme = UI_THEME
	orders_panel.add_theme_stylebox_override("panel", ($BottomBar as PanelContainer).get_theme_stylebox("panel"))
	orders_panel.visible = false
	add_child(orders_panel)
	var orders_margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		orders_margin.add_theme_constant_override("margin_" + side, 12)
	orders_panel.add_child(orders_margin)
	# La selección a un lado y las acciones al otro: así las acciones no se mueven según lo que diga la selección.
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 16)
	orders_margin.add_child(sides)
	info_box = VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 8)
	info_box.custom_minimum_size = Vector2(INFO_WIDTH, 0)
	sides.add_child(info_box)
	orders_box = VBoxContainer.new()
	orders_box.add_theme_constant_override("separation", 8)
	sides.add_child(orders_box)
	# El panel de selección (antes flotaba en el centro) pasa a ser la cabecera de este panel.
	remove_child(selection_panel)
	selection_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	info_box.add_child(selection_panel)
	build_title = IconText.new()
	build_title.show_text("{repair}")
	build_title.tooltip_text = "Construir"
	orders_box.add_child(build_title)
	_build_crew_row()
	_build_queue_box()
	order_grid = OrderGrid.new()
	order_grid.theme = UI_THEME
	order_grid.visible = false
	order_grid.columns = 6
	order_grid.order_pressed.connect(_on_order_pressed)
	orders_box.add_child(order_grid)
	message_label = Label.new()
	message_label.position = Vector2(16, 16)
	message_label.add_theme_color_override("font_color", Color(0.85, 0.72, 0.42))
	message_label.theme = UI_THEME
	add_child(message_label)
	# Línea de estado de la partida en red (#230): «Esperando a…», «Sin conexión…». Arriba, centrada.
	status_label = Label.new()
	status_label.name = "NetStatus"
	status_label.theme = UI_THEME
	status_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	status_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	status_label.offset_top = 14.0
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.75))
	status_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.07))
	status_label.add_theme_constant_override("outline_size", 6)
	add_child(status_label)
	army_panel = ArmyPanel.new(art)
	army_panel.theme = UI_THEME
	left_column = VBoxContainer.new()
	left_column.name = "LeftColumn"
	left_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_column.position = Vector2(12, 44)
	left_column.add_theme_constant_override("separation", 6)
	add_child(left_column)
	army_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left_column.add_child(army_panel)
	empire_queue = EmpireQueue.new(art)
	empire_queue.theme = UI_THEME
	empire_queue.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left_column.add_child(empire_queue)
	_build_group_bar()
	_build_turn_label()
	_build_turn_news()
	_build_surrender()
	_build_techs_button()


## Grupos de control, encima de la placa de la civilización.
func _build_group_bar() -> void:
	group_bar = GroupBar.new()
	group_bar.theme = UI_THEME
	group_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	group_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	group_bar.offset_left = 12.0
	group_bar.offset_bottom = -252.0
	group_bar.offset_top = -252.0
	add_child(group_bar)


func refresh_groups() -> void:
	if not session.watching:
		group_bar.refresh(session, func(kind: String) -> Texture2D: return army_panel.portrait(kind, session))


## Turno de la partida, encima del minimapa.
func _build_turn_label() -> void:
	turn_label = IconText.new(15)
	turn_label.theme = UI_THEME
	turn_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	turn_label.offset_left = -336.0
	turn_label.offset_right = -16.0
	turn_label.offset_top = -204.0
	turn_label.offset_bottom = -180.0
	add_child(turn_label)


## Novedades del turno, encima del minimapa y del rótulo de lo pendiente.
func _build_turn_news() -> void:
	turn_news = TurnNews.new()
	turn_news.theme = UI_THEME
	turn_news.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	turn_news.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	turn_news.grow_vertical = Control.GROW_DIRECTION_BEGIN
	turn_news.offset_right = -8.0
	turn_news.offset_bottom = -252.0
	turn_news.offset_top = -252.0
	turn_news.place_requested.connect(func(cell: Vector2i) -> void: place_requested.emit(cell))
	add_child(turn_news)


## Novedades de `events` para quien juega; se guardan y salen cuando acaba la animación (`_show_news`), para no contarla antes.
var _news: Array[Dictionary] = []


func take_news(events: Array[Dictionary]) -> void:
	_news = TurnNews.rows(events, session.state, session.data, session.me)
	turn_news.show_rows([] as Array[Dictionary])
	minimap.set_alerts([] as Array[Vector2i])


func _show_news() -> void:
	turn_news.show_rows(_news)
	minimap.set_alerts(TurnNews.danger_cells(_news))


## Línea de estado de arriba (partida en red, #230); "" la oculta.
func set_status(text: String) -> void:
	status_label.text = text
	status_label.visible = text != ""


var players_box: VBoxContainer
var players_panel: PanelContainer


## Lo que la lista de jugadores dice de `who`: su nombre, su equipo si hay aliados y la edad en la que está.
static func player_text(state: GameState, data: GameData, who: String, me: String) -> String:
	var out: String = "Tú" if who == me else state.name_of(who, data)
	if state.teams.has(who):
		out += "  {rally} %d" % int(state.teams[who])
	if who != me and state.eliminated.has(who):
		return out + "  {death}"
	var left: int = Capital.turns_left(state, data, who)
	if left >= 0:
		out += "  {alert} %d {turn}" % left
	return "%s  {age} %s" % [out, IconText.roman(state.age_of(who))]


## Aviso de los demás jugadores que llegan a una edad en `events` ("" = ninguno). Con varios a la vez, cuántos: la lista dice quiénes.
static func ages_news(state: GameState, data: GameData, events: Array[Dictionary], me: String) -> String:
	var others: Array[Dictionary] = events.filter(func(e: Dictionary) -> bool:
		return String(e.get("type", "")) == "age_advanced" and String(e.get("owner", "")) != me)
	if others.is_empty():
		return ""
	if others.size() > 1:
		return "%d jugadores avanzan de edad." % others.size()
	var who: String = String(others[0]["owner"])
	var name: String = state.name_of(who, data)
	var age_name: String = data.age_name(int(others[0]["age"]))
	return "Los %s avanzan a la %s." % [name.to_lower(), age_name] if state.named_after_civ(who, data) \
		else "%s avanza a la %s." % [name, age_name]


## Aviso de la capital de `me` ("" = la tiene en pie).
static func capital_warning(state: GameState, data: GameData, me: String) -> String:
	var left: int = Capital.turns_left(state, data, me)
	if left < 0:
		return ""
	return "Has perdido tu capital. Repárala en %d %s o quedas fuera." % [left, "turno" if left == 1 else "turnos"]


## Quién juega, bajo los botones de arriba (si hay alguien más): su color, su edad y su puntuación. Los eliminados, apagados.
func _refresh_players() -> void:
	if players_panel == null:
		players_panel = PanelContainer.new()
		players_panel.name = "Players"
		players_panel.theme = UI_THEME
		players_panel.add_theme_stylebox_override("panel", HudStyle.plate())
		players_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		players_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		players_panel.offset_right = -12.0
		players_panel.offset_top = 50.0
		players_box = VBoxContainer.new()
		players_box.add_theme_constant_override("separation", 0)
		players_panel.add_child(players_box)
		add_child(players_panel)
	for c in players_box.get_children():
		players_box.remove_child(c)
		c.queue_free()
	var state: GameState = session.state
	players_panel.visible = state.players.size() > 1
	if not players_panel.visible:
		return
	for who in state.players:
		players_box.add_child(_player_row(who))


func _player_row(who: String) -> HBoxContainer:
	var state: GameState = session.state
	var color: Color = state.color_of(who, session.data)
	var points: Dictionary = Score.of(state, session.data, who)
	var row := HBoxContainer.new()
	row.name = "Player_" + who
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.modulate.a = 0.5 if state.eliminated.has(who) else 1.0
	row.tooltip_text = score_help(state, session.data, who, session.me, points)
	var mark := ColorRect.new()
	mark.color = color
	mark.custom_minimum_size = Vector2(4, 0)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	var l := IconText.new(14)
	var text: PackedStringArray = player_text(state, session.data, who, session.me).split("  {age} ")
	l.show_text(text[0], color.lightened(0.35))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	var age := IconText.new(14) # en su columna, para compararlas de un vistazo
	age.custom_minimum_size = Vector2(48, 0)
	age.show_text("{age} " + text[1] if text.size() > 1 else "", color.lightened(0.35))
	age.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(age)
	var total := Label.new()
	total.text = str(points["total"])
	total.custom_minimum_size = Vector2(44, 0)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total.mouse_filter = Control.MOUSE_FILTER_IGNORE
	total.add_theme_font_size_override("font_size", 14)
	row.add_child(total)
	return row


## Ayuda de un jugador de la lista. De los demás solo se dice el total: el desglose diría cuántas tropas esconden en la niebla.
static func score_help(state: GameState, data: GameData, who: String, me: String, points: Dictionary) -> String:
	if state.eliminated.has(who):
		return "Eliminado"
	var out: String = "%s. Puntos: %d" % [data.age_name(state.age_of(who)), points["total"]]
	if who == me:
		out += "\nEconomía: %d\nEjército: %d\nImperio (edificios, mejoras y eras): %d" % [points["economy"], points["army"], points["empire"]]
	if state.capital_lost.has(who):
		out += "\nHa perdido su capital: queda fuera si no la recupera en %d turnos" % Capital.turns_left(state, data, who)
	return out


var surrender_button: Button
var surrender_confirm: PanelContainer


## Botón «Rendirse» (arriba a la derecha) con su confirmación (#223).
func _build_surrender() -> void:
	surrender_button = Button.new()
	surrender_button.name = "SurrenderButton"
	IconText.icon_button(surrender_button, "surrender", "Rendirse")
	surrender_button.theme = UI_THEME
	surrender_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	surrender_button.offset_left = -52.0
	surrender_button.offset_right = -12.0
	surrender_button.offset_top = 12.0
	surrender_button.offset_bottom = 44.0
	surrender_button.focus_mode = Control.FOCUS_NONE
	surrender_button.pressed.connect(func() -> void: surrender_confirm.visible = true)
	add_child(surrender_button)
	surrender_confirm = PanelContainer.new()
	surrender_confirm.name = "SurrenderConfirm"
	surrender_confirm.theme = UI_THEME
	surrender_confirm.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	surrender_confirm.grow_horizontal = Control.GROW_DIRECTION_BOTH
	surrender_confirm.grow_vertical = Control.GROW_DIRECTION_BOTH
	surrender_confirm.visible = false
	add_child(surrender_confirm)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 16)
	surrender_confirm.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	var q := Label.new()
	q.text = "¿Rendirte? Perderás la partida."
	v.add_child(q)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var yes := Button.new()
	yes.text = "Sí, rendirme"
	yes.pressed.connect(func() -> void:
		surrender_confirm.visible = false
		surrender_confirmed.emit())
	h.add_child(yes)
	var no := Button.new()
	no.text = "Seguir jugando"
	no.pressed.connect(func() -> void: surrender_confirm.visible = false)
	h.add_child(no)


## Botón «Mejoras», a la izquierda de «Rendirse»: abre el panel con todas las mejoras y su edad.
func _build_techs_button() -> void:
	var b := Button.new()
	b.name = "TechsButton"
	IconText.icon_button(b, "techs", "Mejoras: todas, y la edad en que se desbloquea cada una (F2)")
	b.theme = UI_THEME
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	b.offset_left = -98.0
	b.offset_right = -58.0
	b.offset_top = 12.0
	b.offset_bottom = 44.0
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: techs_pressed.emit())
	add_child(b)
	var menu := Button.new()
	menu.name = "MenuButton"
	menu.theme = UI_THEME
	menu.tooltip_text = "Menú: guardar, cargar, opciones y salir (Esc)"
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu.offset_left = -144.0
	menu.offset_right = -104.0
	menu.offset_top = 12.0
	menu.offset_bottom = 44.0
	menu.focus_mode = Control.FOCUS_NONE
	menu.draw.connect(func() -> void:
		for i in 3:
			menu.draw_rect(Rect2(menu.size * 0.5 + Vector2(-9, -8 + i * 7), Vector2(18, 2)), NORMAL_COLOR))
	menu.pressed.connect(func() -> void: menu_pressed.emit())
	add_child(menu)


## Esc cierra la confirmación de rendirse si está abierta (#223); si no, llega a `main.gd`, que abre la pausa (#225).
func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE and surrender_confirm.visible:
		surrender_confirm.visible = false
		get_viewport().set_input_as_handled()


## Partida acabada (#223): fuera el botón de rendirse y el de terminar turno.
func set_game_over() -> void:
	if session.watching:
		watch_table.refresh(session.state, session.data)
	surrender_button.visible = false
	surrender_confirm.visible = false
	end_turn_button.disabled = true


## Mensaje temporal (rechazos y avisos de construcción); "" lo borra.
func show_message(text: String) -> void:
	message_label.text = text


func _build_queue_box() -> void:
	queue_box = PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.0, 0.0, 0.0, 0.35)
	back.set_corner_radius_all(4)
	back.set_content_margin_all(6)
	back.expand_margin_left = 6
	back.expand_margin_right = 6
	back.content_margin_left = 0
	back.content_margin_right = 0
	queue_box.add_theme_stylebox_override("panel", back)
	queue_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_box.visible = false
	info_box.add_child(queue_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_box.add_child(col)
	var title := IconText.new(12)
	title.show_text("{turn}")
	title.tooltip_text = "En cola, con los turnos que faltan"
	col.add_child(title)
	queue_grid = OrderGrid.new()
	queue_grid.order_pressed.connect(_on_order_pressed)
	col.add_child(queue_grid)


## Ayuda de teclado: controles globales más las órdenes disponibles para la selección actual.
func show_shortcuts(global_shortcuts: String) -> void:
	if shortcuts_dialog == null:
		shortcuts_dialog = AcceptDialog.new()
		shortcuts_dialog.title = "Atajos de teclado"
		shortcuts_dialog.theme = UI_THEME
		add_child(shortcuts_dialog)
	var orders: String = order_grid.shortcuts_text()
	shortcuts_dialog.dialog_text = "%s\n\nÓrdenes de la selección:\n%s" % [
		global_shortcuts, orders if orders != "" else "Selecciona unidades o un edificio para ver sus órdenes."]
	shortcuts_dialog.popup_centered(Vector2i(460, 360))


## Acción de un botón de la cuadrícula de órdenes (la lista y sus reglas salen de `OrderList`).
func _on_order_pressed(id: String) -> void:
	var parts: PackedStringArray = id.split(":")
	match parts[0]:
		"move":
			move_requested.emit()
		"explore":
			var given: bool = session.order_next(selected_ids, Order.TYPE_EXPLORE, Vector2i.ZERO)["ok"] if Input.is_key_pressed(KEY_SHIFT) \
				else session.order_explore(selected_ids)
			if given:
				Enganches.al_dar_orden_de_seleccion(selected_ids, session.state, session.data)
		"attack_move":
			attack_move_requested.emit()
		"stance":
			session.set_stance(selected_ids, parts[1])
		"retreat":
			session.set_retreat(selected_ids, int(parts[1]))
		"guard":
			session.set_guard(selected_ids, parts[1])
		"army":
			session.set_army(selected_ids, int(parts[1] == "form"))
		"build":
			build_requested.emit(id.trim_prefix("build:"))
		"relocate":
			relocate_requested.emit(selected_building)
		"school":
			session.set_school(selected_building, parts[1])
		"vizier":
			session.name_vizier(parts[1])
		"repeat":
			session.toggle_repeat(selected_building)
		"shelter":
			session.set_shelter(int(parts[1]))
		"double":
			session.toggle_double(selected_building)
		"train":
			session.queue_unit(selected_building, parts[1])
		"research":
			session.research_tech(selected_building, parts[1])
		"advance_age":
			monument_requested.emit()
		"trade":
			session.order_trade(selected_ids)
		"route":
			session.set_trade_route(selected_building, int(parts[1]))
		"market":
			market_requested.emit(selected_building)
		"exchange":
			exchange_requested.emit()
		"send":
			send_requested.emit(selected_building)
		"queue":
			session.cancel_queued(selected_building, int(parts[1]))
		"repair":
			var repaired: Dictionary = session.repair_building(selected_building)
			if repaired["ok"]:
				Enganches.al_dar_orden_de_seleccion(repaired["ids"], session.state, session.data)
		"clear_ruins":
			session.clear_ruins(selected_building)
		"demolish":
			demolish_requested.emit(selected_building)
		"cancel_site":
			session.cancel_construction(selected_building)


func _refresh_build_button() -> void:
	if session == null or session.state == null:
		return
	if session.watching: # de un edificio se ve qué es y qué hace, sin nada que ordenar
		orders_panel.visible = selected_building >= 0
		info_box.visible = true
		for n: CanvasItem in [build_title, crew_row, queue_box, order_grid]:
			n.visible = false
		return
	orders_panel.visible = true
	var nothing: bool = selected_ids.is_empty() and selected_building < 0
	build_title.visible = nothing
	info_box.visible = not nothing
	order_grid.show_orders(OrderList.build_menu(session.state, session.data, session.is_resolving, session.me) if nothing \
			else OrderList.for_selection(session.state, session.data, selected_ids, selected_building, session.is_resolving, session.me))
	_refresh_crew()
	var queued: Array[Dictionary] = []
	if selected_ids.is_empty():
		queued = OrderList.queue_of(session.state, session.data, selected_building, session.is_resolving, session.me)
	queue_grid.show_orders(queued)
	queue_box.visible = not queued.is_empty()


func bind(game_session: GameSession) -> void:
	session = game_session
	if session.watching:
		_build_watch()
	session.state_changed.connect(refresh)
	session.turn_started.connect(func(_turn: int) -> void:
		if session.watching:
			watch_table.refresh(session.state, session.data)
			return
		_refresh_players()
		_show_news()
		army_panel.refresh(session)
		empire_queue.refresh(session)
		refresh_groups()
		_forecast_timer.start())
	selection_panel.bind(session)
	if not session.watching:
		_refresh_players()
	refresh()


## Mandos y marcador de quien mira una partida entre máquinas; null si se juega.
var watch_bar: WatchBar = null
var watch_table: WatchTable = null


## Mirando no hay nada que mandar: fuera recursos, tropas, terminar turno, mejoras y rendirse. En su lugar, los mandos y la tabla.
func _build_watch() -> void:
	for n: CanvasItem in [resources_box, $BottomBar, age_label.get_parent().get_parent(), left_column, group_bar, turn_news, turn_label, end_turn_button, surrender_button, $TechsButton]:
		n.visible = false
	var back: StyleBox = ($BottomBar as PanelContainer).get_theme_stylebox("panel")
	($RightBar as Control).offset_left = -352.0
	orders_panel.offset_left = 0.0
	orders_panel.offset_right = 280.0
	orders_panel.offset_top = 0.0
	watch_bar = WatchBar.new(session)
	watch_bar.theme = UI_THEME
	watch_bar.add_theme_stylebox_override("panel", back)
	watch_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT) # junto al minimapa: a la izquierda va el edificio elegido
	watch_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	watch_bar.offset_right = -360.0
	watch_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(watch_bar)
	for b: Button in [replay_button, fights_button]:
		b.reparent(watch_bar.turn_row, false)
		b.visible = true
		b.disabled = true
	# El rótulo de la escena, a la izquierda: en el centro lo taparía la tabla.
	scene_plate.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	scene_plate.grow_horizontal = Control.GROW_DIRECTION_END
	scene_plate.position = Vector2(12, 44)
	watch_table = WatchTable.new(art)
	watch_table.theme = UI_THEME
	watch_table.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	watch_table.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	watch_table.offset_right = -12.0
	watch_table.offset_top = 12.0
	add_child(watch_table)
	watch_table.refresh(session.state, session.data)


func set_selection(ids: Array[int]) -> void:
	if ids != selected_ids:
		message_label.text = "" # al acabar un turno llega la misma selección: el aviso de edad se queda
	selected_ids = ids.duplicate()
	selection_panel.set_units(ids)
	_refresh_build_button()


## Edificio seleccionado (-1 = ninguno): lo muestra el panel de selección.
func set_building(id: int) -> void:
	selected_building = id
	selection_panel.set_building(id)
	_refresh_build_button()


## Obra que se está colocando: `{kind, crew, max, turns}` ({} = ninguna). La seleccionada se lee del estado.
var placing: Dictionary = {}


func set_placing(info: Dictionary) -> void:
	placing = info
	_refresh_crew()


## Fila con los aldeanos de la obra: la que se coloca o la seleccionada, si es propia.
func _refresh_crew() -> void:
	var info: Dictionary = placing
	var site: Building = session.state.buildings.get(selected_building) if selected_building >= 0 else null
	if info.is_empty() and site != null and site.owner == session.me and not site.complete and not site.is_ruined():
		var at: int = WorkSplit.builders(session.state, session.me, site.id).size()
		info = {"crew": site.crew if site.crew >= 0 else at, "max": WorkSplit.max_site_crew(session.state, session.data, session.me, site),
			"turns": ceili(float(site.effort - site.progress) / float(at)) if at > 0 else 0}
	crew_row.visible = not info.is_empty()
	if info.is_empty():
		return
	crew_label.text = str(info["crew"])
	crew_info.show_text("/ %d%s%s" % [info["max"], "" if int(info["turns"]) == 0 else "   {turn} %d" % int(info["turns"]),
		"" if String(info.get("posts", "")) == "" else "   " + String(info["posts"])])


func _build_crew_row() -> void:
	crew_row = HBoxContainer.new()
	crew_row.add_theme_constant_override("separation", 6)
	crew_row.tooltip_text = "Aldeanos en la obra, y turnos de trabajo sin contar el camino"
	var icon := TextureRect.new()
	icon.texture = art.get_texture("ui/villager")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(24, 24)
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	crew_row.add_child(icon)
	crew_row.add_child(_work_button("−", "crew", -1))
	crew_label = Label.new()
	crew_label.custom_minimum_size = Vector2(20, 0)
	crew_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crew_row.add_child(crew_label)
	crew_row.add_child(_work_button("+", "crew", 1))
	crew_info = IconText.new()
	crew_row.add_child(crew_info)
	crew_row.visible = false
	orders_box.add_child(crew_row)


## Cómo tener más puestos de `type`.
func more_posts_text(type: String) -> String:
	return "construye un %s junto a %s." % [session.data.display_name(WorkPosts.camp_for(session.data, type)).to_lower(),
		"un bosque" if type == "wood" else "una mina"]


## Aviso de que no queda ningún sitio conocido para `type`, con lo que se puede hacer.
func no_place_text(type: String) -> String:
	if session.data.has_posts(type):
		return "Sin sitio para más aldeanos en %s: %s" % [String(BAR_NAMES[type]).to_lower(), more_posts_text(type)]
	return "No conoces más sitios de %s: %sexplora el mapa." % [String(BAR_NAMES[type]).to_lower(),
		"haz granjas o " if type == "food" and session.kind_age("farm") <= session.age_of() else ""]


## Aldeanos que huyen, vienen, sobran o no tienen dónde ir (`WorkSplit.status`), con iconos; "" si no hay nada que contar.
## `farms`: ya se pueden hacer granjas.
static func villagers_text(st: Dictionary, farms: bool = true) -> String:
	var inside: int = int(st.get("inside", 0))
	if bool(st.get("sheltering", false)):
		var coming: int = int(st["on_the_way"])
		return "{shelter} %d%s" % [inside, "" if coming == 0 else "  {move} %d" % coming]
	if inside > 0:
		return "{shelter} %s %d" % ["Sale" if inside == 1 else "Salen", inside]
	var fleeing: int = int(st.get("fleeing", 0))
	var hiding: int = int(st.get("hiding", 0))
	if fleeing > 0 or hiding > 0:
		var parts: PackedStringArray = []
		if fleeing > 0:
			parts.append("%s %d" % ["Huye" if fleeing == 1 else "Huyen", fleeing])
		if hiding > 0:
			parts.append("%s %d" % ["Espera" if hiding == 1 else "Esperan", hiding])
		return "{villager} " + " · ".join(parts)
	var no_place: String = String(st.get("no_place", ""))
	if no_place != "": # lo primero: por mucho que suba el número, no irá nadie
		return "Sin {%s}: %s" % [no_place, {"wood": "haz {lumber_camp}", "gold": "haz {mining_camp}", "stone": "haz {mining_camp}"}.get(no_place, "haz {farm}" if farms else "explora")]
	var missing: int = int(st["missing"])
	if bool(st.get("stopped", false)):
		return "{villager_stop} Parados" + ("" if missing == 0 else ": faltan %d" % missing)
	if missing > 0:
		if int(st["turns"]) > 0:
			return "{villager} +1  {turn} %d%s" % [int(st["turns"]), "" if missing == 1 else "  (faltan %d)" % missing]
		var why: String = {"no_resources": "sin {food}", "population_cap": "haz {house}", "queue_full": "cola llena",
			"no_center": "sin {town_center}"}.get(String(st["reason"]), "en breve")
		return "{villager} +%d: %s" % [missing, why]
	if int(st["spare"]) > 0:
		return "{villager} %d sin trabajo" % int(st["spare"])
	return ""


## Bloquea "Terminar turno" mientras se resuelve el turno.
func set_busy(busy: bool) -> void:
	_turn_sent = false
	end_turn_button.disabled = busy
	_refresh_pending()
	_refresh_build_button()


## En red, turno ya terminado a la espera de los demás: el botón se apaga y no reclama nada, pero se puede seguir jugando.
func set_turn_sent() -> void:
	_turn_sent = true
	end_turn_button.disabled = true
	_refresh_pending()


func refresh() -> void:
	if session == null or session.state == null:
		return
	if session.watching:
		watch_bar.refresh()
		_refresh_turn()
		_refresh_build_button()
		return
	_refresh_turn()
	var s: GameState = session.state
	var was_visible: bool = orders_panel.visible
	var age_name: String = session.data.age_name(session.age_of())
	var civ_name: String = session.data.civ_name(session.civ_of())
	var culture: String = session.data.civ_culture(session.civ_of(), session.age_of())
	age_label.show_text(("%s  {age} %s" % [civ_name, IconText.roman(session.age_of())]).strip_edges(), ACCENT_COLOR)
	age_label.tooltip_text = age_name if civ_name == "" else "%s · %s\n%s" % [civ_name, culture, age_name]
	_refresh_rares(s)
	var stocks: Dictionary = s.stocks_of(session.me)
	food_label.text = str(stocks["food"])
	wood_label.text = str(stocks["wood"])
	gold_label.text = str(stocks["gold"])
	stone_label.text = str(stocks["stone"])
	var counts: Dictionary = gatherer_counts(s, session.me)
	var posts := WorkPosts.new(s, session.data, session.me)
	for k: String in _worker_labels:
		var goal: int = int((s.work_split.get(session.me, {}) as Dictionary).get(k, 0))
		var label: Label = _worker_labels[k]
		var most: int = posts.total(k)
		label.text = str(goal) if most < 0 else "%d/%d" % [goal, most]
		label.tooltip_text = "Quieres %d aldeanos y trabajan %d.%s Si faltan, se crean solos." % [goal, int(counts[k]),
			"" if most < 0 else " Hay sitio para %d." % most]
		var more: Button = _more_buttons[k]
		more.disabled = most >= 0 and goal >= most
		more.tooltip_text = "Sin sitio para más: %s" % more_posts_text(k) if more.disabled else "Un aldeano más a por %s" % String(BAR_NAMES[k]).to_lower()
		label.add_theme_color_override("font_color", NORMAL_COLOR if int(counts[k]) >= goal else ACCENT_COLOR)
	if not session.is_resolving:
		_forecast_timer.start()
	builders_label.show_text("{villager} %d  {repair} %d" % [WorkSplit.villagers(s, session.me).size(), WorkSplit.builders(s, session.me).size()])
	villagers_label.show_text(villagers_text(WorkSplit.status(s, session.data, session.me),
		session.kind_age("farm") <= session.age_of()), ACCENT_COLOR)
	var stopped: bool = s.villagers_stopped.has(session.me)
	IconText.icon_button(stop_button, "villager" if stopped else "villager_stop", "Crear aldeanos: vuelven a salir los que falten." if stopped \
		else "Parar aldeanos: no se crean más hasta que lo vuelvas a pulsar.\nSi hay uno en camino, se anula y recuperas la comida.")
	var pop: Dictionary = session.population()
	population_label.text = population_text(int(pop["current"]), int(pop["max"]))
	_update_bar_effects(s, pop)
	if not session.is_resolving: # las bajas y heridas se cuentan cuando ya se han visto
		army_panel.refresh(session)
		empire_queue.refresh(session)
		refresh_groups()
	_refresh_pending()
	_refresh_build_button()
	if orders_panel.visible and not was_visible:
		UiAnim.pop_in(orders_panel)


func _refresh_turn() -> void:
	turn_label.show_text("{turn} Turno %d" % session.state.turn, ACCENT_COLOR)


## Lo que cambiará cada reserva este turno. Simula el turno, así que se calcula cuando el jugador lleva un momento sin dar órdenes.
func _refresh_forecast() -> void:
	if session == null or session.state == null or session.is_resolving or session.watching:
		return
	var forecast: Dictionary = session.forecast_stock_delta(session.me)
	for k: String in _forecast_labels:
		var label: Label = _forecast_labels[k]
		if not forecast.has(k):
			label.text = "?"
			label.tooltip_text = "No se pudo estimar la variación de este recurso."
			continue
		var delta: int = int(forecast[k])
		label.text = "+%d" % delta if delta > 0 else str(delta)
		label.add_theme_color_override("font_color", HudStyle.BAD if delta < 0 else HudStyle.GOOD if delta > 0 else HudStyle.DIM)


## Lo que falta por ordenar antes de terminar el turno: el botón lo avisa y su rótulo dice qué es.
func _refresh_pending() -> void:
	var text: String = ""
	if session != null and session.state != null and not session.watching and not session.is_resolving and not session.is_over() \
			and not _turn_sent:
		text = pending.text(session.state, session.data, session.me)
	_pending_text = text
	if _work_message != "" and text != _work_pending:
		if message_label.text == _work_message:
			show_message("")
		_work_message = ""
	pending_plate.visible = text != ""
	force_end_turn_button.visible = text != ""
	pending_label.show_text("{alert} " + text.replace(" sin órdenes", ""), ACCENT_COLOR)
	var end_icon: EndTurnIcon = end_turn_button.get_node("Icon")
	end_icon.pending = text != ""
	end_icon.modulate.a = 0.35 if _turn_sent else 1.0
	if _turn_sent:
		end_turn_button.tooltip_text = "Ya has terminado el turno. Lo que ordenes ahora también cuenta, hasta que acaben los demás."
		return
	end_turn_button.tooltip_text = "Terminar turno" if text == "" else \
		"%s: pulsa para ir. El botón de debajo (o Mayús+Intro) termina el turno de todas formas." % text


## Aviso de los aldeanos que se ha enseñado al querer terminar el turno, y lo que pedía el rótulo entonces.
var _work_message: String = ""
var _work_pending: String = ""
var _pending_text: String = ""


## Dice cómo dar trabajo a los aldeanos sin hacer nada y destaca los números del panel.
func show_idle_villagers(count: int) -> void:
	_show_work_message("Pulsa + en un recurso para %s sin hacer nada." % ("darle trabajo: tienes 1 aldeano" if count == 1 \
		else "darles trabajo: tienes %d aldeanos" % count), STOCK_KEYS)


## Dice qué hacer con un recurso del que no se conocen más sitios y destaca su número.
func show_no_place(type: String) -> void:
	_show_work_message(no_place_text(type) + " O baja su número con − para pasar de turno.", [type] as Array[String])


## El aviso se quita solo en cuanto cambia lo que falta.
func _show_work_message(text: String, types: Array[String]) -> void:
	show_message(text)
	_work_message = text
	_work_pending = _pending_text
	for type in types:
		UiAnim.flash(_worker_labels[type])


func _build_pending_plate() -> void:
	pending_plate = PanelContainer.new()
	pending_plate.theme = UI_THEME
	pending_plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	pending_plate.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pending_plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pending_plate.offset_bottom = -210.0
	pending_plate.offset_top = -210.0
	pending_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pending_label = IconText.new()
	pending_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pending_plate.add_child(pending_label)
	pending_plate.visible = false
	add_child(pending_plate)


## Rótulo de la escena que enseña la cámara, arriba en el centro, con el botón para saltarla ("" lo quita).
func show_scene(title: String) -> void:
	scene_plate.visible = title != ""
	scene_label.text = title


## Enseñando un combate: los paneles se apartan y entran dos franjas negras, como en el cine. Solo quedan el rótulo, el botón de
## saltar, los golpes y los avisos.
func set_cinema(on: bool) -> void:
	if on == _cinema:
		return
	_cinema = on
	if _cinema_tween != null:
		_cinema_tween.kill()
	_cinema_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	for c in get_children():
		if c is Control and not c in [scene_plate, fight_box, message_label, cinema_bars]:
			_cinema_tween.tween_property(c, "modulate:a", 0.0 if on else 1.0, CINEMA_TIME)
	_cinema_tween.tween_method(_set_bars, _bars, 1.0 if on else 0.0, CINEMA_TIME)
	fight_box.offset_bottom = -BAR_HEIGHT - 8.0 if on else ($RightBar as Control).offset_top - 8.0


func _set_bars(shown: float) -> void:
	_bars = shown
	cinema_bars.queue_redraw()


## Golpes que han salido ya en el combate de la escena (`FightLog.lines`); vacío lo quita.
func show_fight(lines: Array[Dictionary]) -> void:
	fight_box.visible = not lines.is_empty()
	for c in fight_box.get_children():
		fight_box.remove_child(c)
		c.queue_free()
	var from: int = maxi(lines.size() - FIGHT_LINES, 0)
	for i in range(from, lines.size()):
		var l := IconText.new(13)
		l.show_text(String(lines[i]["text"]), lines[i]["color"])
		l.size_flags_horizontal = Control.SIZE_SHRINK_END
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
		l.add_theme_constant_override("outline_size", 4)
		l.modulate.a = 0.95 - 0.25 * (lines.size() - 1 - i)
		fight_box.add_child(l)


## Botón para volver a ver el último turno, encima de «Terminar turno».
func set_can_replay(can: bool) -> void:
	replay_button.visible = can or watch_bar != null # en la barra no se quita, para que no salte
	replay_button.disabled = not can


func set_has_fights(has: bool) -> void:
	fights_button.visible = has or watch_bar != null
	fights_button.disabled = not has


func _build_scene_plate() -> void:
	cinema_bars = Control.new()
	cinema_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	cinema_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cinema_bars.draw.connect(func() -> void:
		var h: float = BAR_HEIGHT * _bars
		cinema_bars.draw_rect(Rect2(0, 0, cinema_bars.size.x, h), Color.BLACK)
		cinema_bars.draw_rect(Rect2(0, cinema_bars.size.y - h, cinema_bars.size.x, h), Color.BLACK))
	add_child(cinema_bars)
	scene_plate = PanelContainer.new()
	scene_plate.theme = UI_THEME
	scene_plate.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	scene_plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	scene_plate.offset_top = 16.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	scene_plate.add_child(row)
	scene_label = Label.new()
	scene_label.add_theme_color_override("font_color", ACCENT_COLOR)
	row.add_child(scene_label)
	var skip := Button.new()
	skip.name = "SkipScenes"
	IconText.icon_button(skip, "skip", "Saltar: ir al final del turno (Espacio)")
	skip.focus_mode = Control.FOCUS_NONE
	skip.pressed.connect(func() -> void: skip_scenes_pressed.emit())
	row.add_child(skip)
	scene_plate.visible = false
	add_child(scene_plate)
	replay_button = Button.new()
	replay_button.name = "ReplayButton"
	replay_button.theme = UI_THEME
	IconText.icon_button(replay_button, "repeat", "Repetir: volver a ver el último turno")
	replay_button.focus_mode = Control.FOCUS_NONE
	replay_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	replay_button.offset_left = -392.0
	replay_button.offset_right = -352.0
	replay_button.offset_top = -170.0
	replay_button.offset_bottom = -138.0
	replay_button.visible = false
	replay_button.pressed.connect(func() -> void: replay_pressed.emit())
	add_child(replay_button)
	fights_button = replay_button.duplicate(0)
	fights_button.name = "FightsButton"
	IconText.icon_button(fights_button, "attack", "Combates: qué ha pasado en cada uno en el último turno")
	fights_button.offset_top = -206.0
	fights_button.offset_bottom = -174.0
	fights_button.pressed.connect(func() -> void: fights_pressed.emit())
	add_child(fights_button)
	# En la esquina, sobre el minimapa y sin recuadro: el combate se ve en el centro y no se tapa.
	fight_box = VBoxContainer.new()
	fight_box.name = "FightLines"
	fight_box.theme = UI_THEME
	fight_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fight_box.add_theme_constant_override("separation", 0)
	fight_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	fight_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	fight_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fight_box.offset_right = -12.0
	fight_box.offset_bottom = ($RightBar as Control).offset_top - 8.0
	fight_box.visible = false
	add_child(fight_box)


## Destaca el recurso que cambia y avisa cuando la población llega al máximo (FR-030, FR-032).
func _update_bar_effects(s: GameState, pop: Dictionary) -> void:
	var labels: Dictionary = {"food": food_label, "wood": wood_label, "gold": gold_label, "stone": stone_label}
	var stocks: Dictionary = s.stocks_of(session.me)
	for k in changed_stocks(_last_stocks, stocks):
		UiAnim.flash(labels[k])
	_last_stocks = stocks.duplicate()
	var full: bool = is_population_full(int(pop["current"]), int(pop["max"]))
	population_label.add_theme_color_override("font_color", FULL_COLOR if full else NORMAL_COLOR)
	if full and not _population_full:
		UiAnim.flash(population_label)
	_population_full = full


## Un dibujo por cada clase de recurso raro que se tiene, con lo que da al pasar el ratón.
func _refresh_rares(s: GameState) -> void:
	var held: Array[String] = Rares.held_kinds(s, session.me)
	if rares_row.get_child_count() == held.size() and range(held.size()).all(func(i: int) -> bool: return rares_row.get_child(i).name == held[i]):
		return
	for c in rares_row.get_children():
		rares_row.remove_child(c)
		c.queue_free()
	for kind in held:
		var r := TextureRect.new()
		r.name = kind
		r.texture = IconText.model("building/" + kind, 28, s.color_of(session.me, session.data))
		r.custom_minimum_size = Vector2(28, 28)
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.tooltip_text = "%s: %s" % [session.data.display_name(kind), String(session.data.buildings[kind]["rare"]["text"]).to_lower()]
		rares_row.add_child(r)
