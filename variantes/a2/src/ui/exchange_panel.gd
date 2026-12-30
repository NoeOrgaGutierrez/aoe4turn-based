class_name ExchangePanel
extends MenuLayer
## Ventana «Intercambiar» de un mercado: comprar comida, madera o piedra con oro, o venderlas, de 100 en 100 o de 500 en 500. Solo
## da órdenes a la sesión.

const TEXT_COLOR := Color(0.95, 0.93, 0.87)
const GOOD := Color(0.55, 0.85, 0.5)
const BAD := Color(0.95, 0.55, 0.45)
const SIZES: Array[int] = [1, 5]
const REASONS := {"no_market": "Necesitas un mercado en pie", "no_resources": "Faltan recursos", "resolving": "Resolviendo turno"}

var session: GameSession
## Lotes de cada intercambio.
var lots: int = 1
var _body: VBoxContainer
var _note: String = ""


func _init(game: GameSession) -> void:
	session = game
	super._init("Intercambiar", 0.6, 480.0)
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
	var top := _row()
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	_text("{gold} %d" % session.state.stocks_of(session.me)["gold"], top, 18)
	for n in SIZES:
		var b: Button = add_button("×%d" % (n * Exchange.lot(session.data)), _pick.bind(n), top)
		b.name = "Lotes_%d" % n
		b.toggle_mode = true
		b.set_pressed_no_signal(n == lots)
	for type in Exchange.TYPES:
		_line(type)
	if _note != "":
		_text(_note, _body, 14, ACCENT)


## Un recurso: lo que tienes, cómo está su precio y los botones de vender y comprar.
func _line(type: String) -> void:
	var amount: int = lots * Exchange.lot(session.data)
	var row := _row()
	_text("{%s} %d" % [type, session.state.stocks_of(session.me)[type]], row, 16).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var base: int = Exchange.base(session.data, type)
	var change: int = roundi(100.0 * (Exchange.price(session.state, session.data, session.me, type) - base) / base)
	if change != 0:
		var l: IconText = _text("%+d %%" % change, row, 14, BAD if change > 0 else GOOD)
		l.tooltip_text = "Precio respecto al normal. Sube al comprar, baja al vender y vuelve poco a poco cada turno"
	_deal(type, -lots, "Vender", "Das %d de %s" % [amount, OrderList.TYPE_NAMES[type]], row)
	_deal(type, lots, "Comprar", "Recibes %d de %s" % [amount, OrderList.TYPE_NAMES[type]], row)


func _deal(type: String, count: int, verb: String, help: String, row: Node) -> void:
	var gold: int = Exchange.gold_for(session.state, session.data, session.me, type, count)
	var reason: String = Exchange.can_exchange(session.state, session.data, session.me, type, count)
	var b: Button = add_button("%s  %s%d" % [verb, "+" if count < 0 else "−", gold], _exchange.bind(type, count), row)
	b.name = "%s_%s" % [verb, type]
	b.custom_minimum_size.x = 150
	b.icon = IconText.texture("gold")
	b.add_theme_constant_override("icon_max_width", 20)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.disabled = reason != ""
	b.tooltip_text = REASONS.get(reason, "%s %s %d de oro" % [help, "por" if count > 0 else "y recibes", gold])


func _pick(n: int) -> void:
	lots = n
	_note = ""
	refresh()


func _exchange(type: String, count: int) -> void:
	var reason: String = session.exchange(type, count)
	_note = "" if reason == "" else String(REASONS.get(reason, reason))
	refresh()


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	return row


func _text(text: String, target: Node, size: int, color: Color = TEXT_COLOR) -> IconText:
	var t := IconText.new(size)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.show_text(text, color)
	target.add_child(t)
	return t
