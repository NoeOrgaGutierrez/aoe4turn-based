class_name MarketPanel
extends MenuLayer
## Ventana «Comerciantes y rutas» de un mercado: adónde se puede comerciar y cuánto renta, y qué hace cada comerciante (adónde va,
## qué lleva y cuándo llega). Desde ella se elige el destino de todos o de cada uno, se reparten, se para el comercio y se entrenan
## más. Solo da órdenes a la sesión.

signal send_requested
signal exchange_requested
signal unit_pressed(id: int)
signal building_pressed(id: int)

const WIDTH := 640.0
const TEXT_COLOR := Color(0.95, 0.93, 0.87)
## Sitio que ocupa lo que no es la lista: con menos pantalla, la lista se desplaza.
const LIST_ROOM := 120.0

var session: GameSession
var market_id: int
var _body: VBoxContainer
var _scroll: ScrollContainer
var _list: VBoxContainer
var _note: String = ""


func _init(game: GameSession, building_id: int) -> void:
	session = game
	market_id = building_id
	super._init("Comerciantes y rutas", 0.6, WIDTH)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 6)
	box.add_child(_body)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	_scroll.add_child(_list)
	_list.minimum_size_changed.connect(_fit)
	add_button("Cerrar", closed.emit)
	refresh()
	session.turn_resolved.connect(_on_turn_resolved)


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


## La lista crece con los comerciantes hasta lo que deja la pantalla.
func _fit() -> void:
	if not is_inside_tree():
		return
	var room: float = get_viewport().get_visible_rect().size.y - _body.get_combined_minimum_size().y - 180.0
	_scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, maxf(room, LIST_ROOM))


## Lo que se enseña de cada comerciante del mercado: `{id, doing, goal, turns, text}`, con `text` para `IconText`.
static func trader_rows(state: GameState, data: GameData, market: Building) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for u in Trade.traders(state, data, market.owner, market.id):
		var row: Dictionary = Trade.trip_of(state, data, u)
		row["id"] = u.id
		var goal: Building = row["goal"]
		match String(row["doing"]):
			"out":
				row["text"] = "Va %s" % _to(OrderList.route_name(state, data, goal))
			"deliver":
				row["text"] = "Lleva un envío a %s" % state.name_of(u.cargo_to, data)
			"back":
				row["text"] = "Vuelve al mercado"
			"settle":
				row["text"] = "Va a instalarse: %s" % data.display_name(goal.kind)
			"settled":
				row["text"] = "Instalado: %s" % data.display_name(goal.kind)
			"wait":
				row["text"] = "Comercio parado" if market.trade_paused else "Sin destino: descubre un puesto comercial"
			_:
				row["text"] = "No está comerciando"
		if goal != null and row["doing"] != "settled":
			row["text"] += "  {turn} %d" % row["turns"]
		if u.carry_amount > 0:
			row["text"] += "  {%s} %d" % [u.carry_type, u.carry_amount]
		if u.hp < u.max_hp:
			row["text"] += "  {life} %d/%d" % [u.hp, u.max_hp]
		out.append(row)
	return out


## Destinos del mercado: `{id, count, danger, text}`. `count`: comerciantes que tienen esa ruta. Primero, el que más oro da por turno.
static func destination_rows(state: GameState, data: GameData, market: Building) -> Array[Dictionary]:
	var routes: Dictionary = {}
	for u in Trade.traders(state, data, market.owner, market.id):
		var to: Building = Trade.route_for(state, data, u, market)
		if to != null and Trade.is_trading(u) and not Rares.is_rare(data, state.buildings.get(u.route)):
			routes[to.id] = int(routes.get(to.id, 0)) + 1
	var out: Array[Dictionary] = []
	for b in Trade.destinations(state, data, market.owner):
		var rate: float = Trade.gold_per_turn(data, market, b)
		out.append({"id": b.id, "count": int(routes.get(b.id, 0)), "rate": rate,
			"danger": Trade.crosses_enemy(state, data, market.owner, market, b),
			"text": "{trader} %d   {gold} %d   {turn} %d   %s {gold}/{turn}" % [int(routes.get(b.id, 0)), Trade.gold_for(data, market, b),
				Trade.trip_turns(data, market, b) * 2, _decimal(rate)]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["id"] < b["id"] if a["rate"] == b["rate"] else a["rate"] > b["rate"])
	return out


## Recursos raros que conoce: `{id, mine, taken, text}`, primero el más cercano al mercado. `mine`: el comerciante propio que va o está allí, o -1;
## `taken`: lo tiene otro, que se vea.
static func rare_rows(state: GameState, data: GameData, market: Building) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b in Rares.known(state, data, market.owner):
		var mine: int = -1
		for u in Trade.traders(state, data, market.owner):
			if u.route == b.id and mine < 0:
				mine = u.id
		var holder: String = Rares.holder_seen(state, b, market.owner)
		out.append({"id": b.id, "mine": mine, "taken": holder != "" and holder != market.owner, "far": Building.gap(market, b),
			"text": "%s   {turn} %d" % [SelectionSummary.rare_text(state, data, b, market.owner), Trade.trip_turns(data, market, b)]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["id"] < b["id"] if a["far"] == b["far"] else a["far"] < b["far"])
	return out


## Reparto de los comerciantes entre los destinos por igual: destino -> ids. Los primeros, a los que más rentan.
static func spread(state: GameState, data: GameData, market: Building) -> Dictionary:
	var out: Dictionary = {}
	var to: Array[Dictionary] = destination_rows(state, data, market)
	if to.is_empty():
		return out
	var i: int = 0
	for u in Trade.traders(state, data, market.owner, market.id):
		if Rares.is_rare(data, state.buildings.get(u.route)):
			continue
		var id: int = to[i % to.size()]["id"]
		if not out.has(id):
			out[id] = [] as Array[int]
		out[id].append(u.id)
		i += 1
	return out


## En red el turno puede pasar con la ventana abierta: se pone al día.
func _on_turn_resolved(_events: Array[Dictionary]) -> void:
	_note = ""
	refresh()


func refresh() -> void:
	var at: int = _scroll.scroll_vertical
	for target: Node in [_body, _list]:
		for c in target.get_children():
			target.remove_child(c)
			c.queue_free()
	var state: GameState = session.state
	var data: GameData = session.data
	var market: Building = state.buildings.get(market_id)
	if market == null or market.owner != session.me or market.is_ruined():
		_text("Este mercado ya no está.", _body)
		return
	var traders: Array[Dictionary] = trader_rows(state, data, market)
	var places: Array[Dictionary] = destination_rows(state, data, market)
	_text(_summary(market, places), _body, 18)
	_actions(market, traders, places)
	if _note != "":
		_text(_note, _body, 14, ACCENT)
	_heading("Destinos")
	if places.is_empty():
		_text("Aún no conoces ninguno: explora para descubrir un puesto comercial.", _list)
	for p in places:
		_destination(market, p)
	var rares: Array[Dictionary] = rare_rows(state, data, market)
	if not rares.is_empty():
		_heading("Recursos raros")
	for r in rares:
		_rare(r)
	_heading("Comerciantes")
	if traders.is_empty():
		_text("Todavía no hay ninguno.", _list)
	for i in traders.size():
		_trader(i + 1, traders[i], places)
	_fit()
	if at > 0: # sin saltar al principio al cambiar el destino de uno del final
		await get_tree().process_frame
		_scroll.scroll_vertical = at


## Comerciantes, oro que dan entre todos por turno y oro que viene de camino.
func _summary(market: Building, places: Array[Dictionary]) -> String:
	var rate: float = 0.0
	for p in places:
		rate += float(p["rate"]) * int(p["count"])
	var coming: int = 0
	var all: Array[Unit] = Trade.traders(session.state, session.data, session.me, market_id)
	for u in all:
		if u.cargo_to == "" and u.carry_type == "gold":
			coming += u.carry_amount
	var out: String = "{trader} %d   ≈ %s {gold}/{turn}" % [all.size(), _decimal(0.0 if market.trade_paused else rate)]
	return out + ("   {move} %d {gold}" % coming if coming > 0 else "")


func _actions(market: Building, traders: Array[Dictionary], places: Array[Dictionary]) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	_body.add_child(row)
	var can: Dictionary = session.can_queue(market_id, "trader")
	var queued: int = market.queue.filter(func(q: Dictionary) -> bool: return String(q.get("unit_kind", "")) == "trader").size()
	var train: Button = _button("Entrenar" if queued == 0 else "Entrenar (%d en cola)" % queued, "Entrenar", _train, row)
	train.disabled = not can["ok"]
	train.tooltip_text = "Un comerciante más: %s" % OrderList.cost_text(session.data.units["trader"]["cost"]) if can["ok"] \
		else String(OrderList.REASONS.get(can["reason"], can["reason"]))
	var again: Button = _button("", "Repetir", _order.bind(func() -> bool: return session.toggle_repeat(market_id)), row)
	IconText.icon_button(again, "repeat", "Repetir: al acabar un comerciante empieza otro")
	again.custom_minimum_size.x = 38
	_toggle(again, market.repeat)
	var split: Button = _button("Repartir", "Repartir", _spread, row)
	split.tooltip_text = "Repartir los comerciantes por igual entre todos los destinos"
	split.disabled = places.size() < 2 or traders.size() < 2
	var stop: Button = _button("Reanudar comercio" if market.trade_paused else "Parar comercio", "Parar",
		_order.bind(func() -> bool: return session.set_trade_paused(market_id, int(not market.trade_paused))), row)
	stop.tooltip_text = "Los comerciantes vuelven a sus rutas" if market.trade_paused \
		else "Los comerciantes vuelven y esperan en el mercado. Los que llevan un envío lo entregan antes"
	_toggle(stop, market.trade_paused)
	var swap: Button = _button("Intercambiar", "Intercambiar", exchange_requested.emit, row)
	swap.tooltip_text = "Comprar o vender comida, madera y piedra por oro"
	if not Trade.allies(session.state, session.me).is_empty():
		var send: Button = _button("Enviar", "Enviar", send_requested.emit, row)
		send.custom_minimum_size.x = 96
		send.icon = IconText.texture("send")
		send.tooltip_text = "Mandar recursos a un aliado"


func _destination(market: Building, place: Dictionary) -> void:
	var to: Building = session.state.buildings[place["id"]]
	var row: HBoxContainer = _row()
	_icon(to.kind, row)
	var name_of: String = OrderList.route_name(session.state, session.data, to).trim_prefix("el ")
	_text(name_of[0].to_upper() + name_of.substr(1), row).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if place["danger"]:
		_icon("alert", row).tooltip_text = "El camino recto pasa por tierra enemiga"
	_text(String(place["text"]), row).tooltip_text = "Comerciantes, oro por viaje, turnos de ida y vuelta y oro por turno de cada uno"
	var all: Button = _button("Todos", "Todos_%d" % to.id, _all_to.bind(to.id), row)
	all.tooltip_text = "Mandar aquí a todos los comerciantes de este mercado, también a los que salgan después"
	var own: bool = Trade.traders(session.state, session.data, session.me, market_id).any(func(u: Unit) -> bool:
		return Trade.route_for(session.state, session.data, u, market) != to)
	_toggle(all, Trade.route_of(session.state, session.data, market) == to and not own)
	_see(building_pressed.emit.bind(to.id), "Ver_%d" % to.id, row)


func _rare(info: Dictionary) -> void:
	var b: Building = session.state.buildings[info["id"]]
	var row: HBoxContainer = _row()
	var icon: TextureRect = _icon(b.kind, row)
	icon.texture = ArtCatalog.shared().portrait_texture("building/" + b.kind, Color.WHITE, 40)
	icon.custom_minimum_size = Vector2(36, 36)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(names)
	_text(session.data.display_name(b.kind), names, 14, ACCENT)
	_text(IconText.iconize(String(session.data.buildings[b.kind]["rare"]["text"])), names, 13)
	_text(String(info["text"]), row).tooltip_text = "Lo que da por turno mientras tengas allí un comerciante, de quién es y turnos para llegar"
	if info["mine"] >= 0:
		_button("Retirar", "Retirar_%d" % b.id, _order.bind(func() -> bool: return session.set_trader_route([info["mine"]] as Array[int], -1)), row) \
			.tooltip_text = "Su comerciante vuelve a la ruta del mercado"
	else:
		var go: Button = _button("Enviar uno", "Instalar_%d" % b.id, _settle.bind(b.id), row)
		go.disabled = Rares.free_trader(session.state, session.data, session.state.buildings[market_id], b) == null
		go.tooltip_text = "No queda ningún comerciante libre: entrena otro" if go.disabled else \
			"Lo tiene otro jugador: se instalará si su comerciante se va o cae" if info["taken"] else "Manda allí al comerciante libre más cercano, y se queda"
	_see(building_pressed.emit.bind(b.id), "Ver_%d" % b.id, row)


func _settle(rare_id: int) -> void:
	_note = SelectionController.settle(session, market_id, rare_id)
	refresh()


func _trader(number: int, info: Dictionary, places: Array[Dictionary]) -> void:
	var u: Unit = session.state.units[info["id"]]
	var row: HBoxContainer = _row()
	_icon("trader", row)
	_text(str(number), row, 16, ACCENT)
	_text(String(info["text"]), row).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if info["doing"] == "off":
		_button("Comerciar", "Comerciar_%d" % u.id, _order.bind(func() -> bool: return session.order_trade([u.id] as Array[int])), row)
	elif not places.is_empty():
		var pick := OptionButton.new()
		pick.name = "Destino_%d" % u.id
		pick.tooltip_text = "Destino de este comerciante. Auto: el que tenga el mercado"
		pick.custom_minimum_size = Vector2(200, 34)
		pick.clip_text = true
		pick.add_item("Auto: %s" % _short(Trade.route_of(session.state, session.data, session.state.buildings[market_id])), 0)
		for p in places:
			var to: Building = session.state.buildings[p["id"]]
			pick.add_item(_short(to), to.id)
			if u.route == to.id:
				pick.select(pick.item_count - 1)
		for r in rare_rows(session.state, session.data, session.state.buildings[market_id]):
			pick.add_item(session.data.display_name(session.state.buildings[r["id"]].kind), r["id"])
			if u.route == r["id"]:
				pick.select(pick.item_count - 1)
		pick.item_selected.connect(func(i: int) -> void:
			var id: int = pick.get_item_id(i)
			_order(func() -> bool: return session.set_trader_route([u.id] as Array[int], id if i > 0 else -1)))
		row.add_child(pick)
	_see(unit_pressed.emit.bind(u.id), "VerComerciante_%d" % u.id, row)


func _short(to: Building) -> String:
	if Trade.is_post(session.data, to):
		return "Puesto (%d, %d)" % [to.origin.x, to.origin.y]
	return "%s (%d, %d)" % [session.state.name_of(to.owner, session.data), to.origin.x, to.origin.y]


func _train() -> void:
	_order(func() -> bool: return session.queue_unit(market_id, "trader"))


## Todos a `target_id`: el destino del mercado, y ninguno con uno propio.
func _all_to(target_id: int) -> void:
	_order(func() -> bool:
		return session.set_trade_route(market_id, target_id) and (_ids().is_empty() or session.set_trader_route(_ids(), -1)))


func _spread() -> void:
	var plan: Dictionary = spread(session.state, session.data, session.state.buildings[market_id])
	_order(func() -> bool:
		for id: int in plan:
			if not session.set_trader_route(plan[id], id):
				return false
		return true)


func _ids() -> Array[int]:
	var out: Array[int] = []
	for u in Trade.traders(session.state, session.data, session.me, market_id):
		out.append(u.id)
	return out


## Da la orden y pone la ventana al día.
func _order(action: Callable) -> void:
	_note = "" if action.call() else "Resolviendo turno" if session.is_resolving else "No se ha podido hacer"
	refresh()


# --- Piezas ---

func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_list.add_child(row)
	return row


func _heading(text: String) -> void:
	_text(text, _list, 16, ACCENT)


func _text(text: String, target: Node, size: int = 14, color: Color = TEXT_COLOR) -> IconText:
	var t := IconText.new(size)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.show_text(text, color, HORIZONTAL_ALIGNMENT_CENTER if target == _body else HORIZONTAL_ALIGNMENT_LEFT)
	target.add_child(t)
	return t


func _icon(key: String, target: Node) -> TextureRect:
	var r := TextureRect.new()
	r.texture = IconText.texture(key)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(28, 28)
	target.add_child(r)
	return r


func _button(text: String, node_name: String, action: Callable, target: Node) -> Button:
	var b: Button = add_button(text, action, target)
	b.name = node_name
	b.expand_icon = true
	return b


func _toggle(b: Button, on: bool) -> void:
	b.toggle_mode = true
	b.set_pressed_no_signal(on)


func _see(action: Callable, node_name: String, target: Node) -> void:
	_button("Ver", node_name, action, target).tooltip_text = "Verlo en el mapa"


## «el puesto…» -> «al puesto…».
static func _to(place: String) -> String:
	return "al " + place.trim_prefix("el ")


static func _decimal(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")
