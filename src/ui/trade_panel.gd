class_name TradePanel
extends MenuLayer
## Ventana de un mercado para mandar recursos a un aliado: a quién, cuánto de cada cosa y lo que aún espera a que lo recoja un
## comerciante. Solo da órdenes a la sesión.

const REASONS := {
	"no_market": "Ese mercado ya no está",
	"not_ally": "Ya no es tu aliado",
	"no_resources": "Faltan recursos",
	"no_delivery": "Tu aliado no tiene dónde recibirlo",
	"resolving": "Resolviendo turno",
}
const STEP := 50

var session: GameSession
var market_id: int
var ally: String = ""
var amounts: Dictionary = {}
var _icon_of: Callable
var _body: VBoxContainer
var _note: String = ""


func _init(game: GameSession, building_id: int, icon_of: Callable) -> void:
	session = game
	market_id = building_id
	_icon_of = icon_of
	super._init("Enviar a un aliado", 0.6, 460.0)
	ally = Trade.allies(session.state, session.me)[0]
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	box.add_child(_body)
	add_button("Cerrar", closed.emit)
	refresh()
	session.turn_resolved.connect(_on_turn_resolved)


## En red el turno puede pasar con la ventana abierta: se pone al día.
func _on_turn_resolved(_events: Array[Dictionary]) -> void:
	_note = ""
	refresh()


func refresh() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var state: GameState = session.state
	var data: GameData = session.data
	var market: Building = state.buildings.get(market_id)
	var allies: Array[String] = Trade.allies(state, session.me)
	if market == null or allies.is_empty():
		_line("Ya no se puede enviar nada desde aquí.")
		return
	if not ally in allies:
		ally = allies[0]
	var who := HBoxContainer.new()
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(who)
	for a in allies:
		var b: Button = add_button(state.name_of(a, data), _pick.bind(a), who)
		b.name = "Aliado_" + a
		b.toggle_mode = true
		b.button_pressed = a == ally
		b.add_theme_color_override("font_color", state.color_of(a, data).lightened(0.35))
		b.add_theme_color_override("font_pressed_color", state.color_of(a, data).lightened(0.5))
	for type: String in GameData.RESOURCE_TYPES:
		_body.add_child(_row(type))
	var count: int = Trade.traders(state, data, session.me, market_id).size()
	var to: Building = Trade.delivery_of(state, data, ally, market.origin)
	var info: String = "Lo llevan los comerciantes de este mercado, %d por viaje. " % _load()
	if count == 0:
		info += "Aún no tienes ninguno: entrena uno para que salga."
	elif to != null:
		info += "Tienes %d y el camino son unos %s." % [count, IconText.wait_text(Trade.trip_turns(data, market, to))]
	_line(info)
	var send: Button = add_button("Enviar", _send, _body)
	send.name = "Enviar"
	send.disabled = _total() == 0 or to == null
	if to == null:
		_note = REASONS["no_delivery"]
	if _note != "":
		_line(_note, ACCENT)
	var title: bool = false
	for s in state.shipments:
		if s["market"] != market_id:
			continue
		if not title:
			_line("Esperando a un comerciante", ACCENT)
			title = true
		var row := HBoxContainer.new()
		_body.add_child(row)
		var l: Label = _line("%d de %s para %s" % [s["amount"], OrderList.TYPE_NAMES[s["type"]], state.name_of(s["to"], data)], Color(0.95, 0.93, 0.87), row)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_button("Cancelar", _cancel.bind(String(s["to"]), String(s["type"])), row)


func _row(type: String) -> Control:
	var have: int = int(session.state.stocks_of(session.me).get(type, 0))
	var amount: int = mini(int(amounts.get(type, 0)), have)
	amounts[type] = amount
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var icon := TextureRect.new()
	icon.texture = _icon_of.call("ui/" + type)
	icon.custom_minimum_size = Vector2(28, 28)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.tooltip_text = "%s que tienes" % String(OrderList.TYPE_NAMES[type]).capitalize()
	row.add_child(icon)
	var l: Label = _line(str(have), Color(0.95, 0.93, 0.87), row)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var less: Button = add_button("−", _change.bind(type, -STEP), row)
	less.name = "Menos_" + type
	less.disabled = amount == 0
	less.custom_minimum_size.x = 40
	var n: Label = _line(str(amount), ACCENT, row)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.custom_minimum_size.x = 60
	var more: Button = add_button("+", _change.bind(type, STEP), row)
	more.name = "Mas_" + type
	more.disabled = amount >= have
	more.custom_minimum_size.x = 40
	var load: Button = add_button("+%d" % _load(), _change.bind(type, _load()), row)
	load.name = "Carga_" + type
	load.tooltip_text = "Un viaje entero de un comerciante"
	load.disabled = amount >= have
	return row


## Lo que lleva un comerciante en un viaje.
func _load() -> int:
	return int(session.data.units["trader"]["trader"]["load"])


func _pick(who: String) -> void:
	ally = who
	_note = ""
	refresh()


## Sube o baja de 50 en 50, o un viaje entero; el último paso se queda en lo que haya.
func _change(type: String, by: int) -> void:
	var have: int = int(session.state.stocks_of(session.me).get(type, 0))
	var now: int = int(amounts.get(type, 0))
	if by < 0 and now % STEP != 0:
		by = -(now % STEP)
	amounts[type] = clampi(now + by, 0, have)
	_note = ""
	refresh()


func _send() -> void:
	_note = "Hecho: saldrá con el próximo comerciante."
	for type: String in GameData.RESOURCE_TYPES:
		if int(amounts.get(type, 0)) > 0:
			var reason: String = session.send_resources(market_id, ally, type, int(amounts[type]))
			if reason != "":
				_note = REASONS.get(reason, reason)
	amounts.clear()
	refresh()


func _cancel(who: String, type: String) -> void:
	var done: bool = session.cancel_shipment(market_id, who, type)
	_note = "Cancelado: los recursos han vuelto a tus reservas." if done else "Ya no se puede cancelar: ha salido."
	refresh()


func _total() -> int:
	var sum: int = 0
	for t in amounts:
		sum += int(amounts[t])
	return sum


func _line(text: String, color: Color = Color(0.9, 0.87, 0.78), target: Node = null) -> Label:
	var l := Label.new()
	l.text = text
	if target == null:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", color)
	(target if target != null else _body).add_child(l)
	return l
