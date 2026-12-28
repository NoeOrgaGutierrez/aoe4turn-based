class_name WatchBar
extends PanelContainer
## Mandos de quien solo mira una partida entre máquinas: los turnos pasan solos y se puede pausar, avanzar de uno en uno, cambiar
## la velocidad y soltar la cámara. Lleva la cuenta de cuándo toca el turno siguiente; quien la usa lo termina.

## Toca terminar el turno.
signal turn_due
signal speed_picked(speed: String)
signal camera_picked(guided: bool)

## Segundos que se ve el mapa quieto entre un turno y el siguiente, por velocidad de la animación.
const REST := {"normal": 0.6, "fast": 0.3, "skip": 0.2}

var playing: bool = true
## Con la partida en pausa, se está viendo un turno suelto.
var stepping: bool = false
var speed: String = "normal"
var guided: bool = true
var session: GameSession
## Fila de los botones del turno; el HUD mete aquí «Repetir» y «Combates».
var turn_row: HBoxContainer
var _rest: float = 0.0
var _turn: IconText
var _play: Button
var _next: Button
var _camera: Button
var _speeds: Dictionary = {}


func _init(game_session: GameSession) -> void:
	name = "WatchBar"
	session = game_session
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	margin.add_child(rows)
	turn_row = _row(rows)
	_turn = IconText.new()
	_turn.custom_minimum_size.x = 60
	_turn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	turn_row.add_child(_turn)
	_play = _button("PlayButton", "", toggle, turn_row)
	_play.custom_minimum_size.x = 90
	_play.tooltip_text = "Parar o seguir (Intro)"
	_next = _button("NextTurnButton", "Turno siguiente", step, turn_row)
	_next.tooltip_text = "Ver un turno y parar"
	var row: HBoxContainer = _row(rows)
	for sp: String in TurnAnimator.SPEEDS:
		var b: Button = _button("Speed_" + sp, String(OptionsPanel.SPEED_NAMES.get(sp, sp)), func() -> void: speed_picked.emit(sp), row)
		b.toggle_mode = true
		_speeds[sp] = b
	_camera = _button("WatchCamera", "", func() -> void: camera_picked.emit(not guided), row)
	_camera.tooltip_text = "Con «sí», la cámara va sola a lo más importante de cada turno"
	refresh()


func _row(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	return row


func _button(node_name: String, text: String, action: Callable, parent: Node) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func refresh() -> void:
	_turn.show_text("{turn} %d" % (session.state.turn if session.state != null else 1))
	_play.text = "Pausar" if playing else "Seguir"
	_play.disabled = session.is_over()
	_next.disabled = session.is_over()
	for sp: String in _speeds:
		(_speeds[sp] as Button).set_pressed_no_signal(sp == speed)
	_camera.text = "Cámara automática: %s" % ("sí" if guided else "no")


## Velocidad y cámara elegidas, vengan de aquí o de las opciones.
func show_options(options: Dictionary) -> void:
	speed = String(options["anim_speed"])
	guided = bool(options["guided_camera"])
	refresh()


func toggle() -> void:
	playing = not playing
	stepping = false
	_rest = 0.0
	refresh()


## Para y enseña un solo turno; con uno a medias, lo acaba.
func step() -> void:
	playing = false
	if not session.is_resolving:
		turn_due.emit()
	stepping = session.is_resolving
	refresh()


## Empieza un turno: el suelto ya se ha visto.
func new_turn() -> void:
	stepping = false
	_rest = 0.0
	refresh()


## ¿Hay que dejar quieta la animación del turno?
func frozen() -> bool:
	return session.is_resolving and not playing and not stepping


## Pasa el tiempo sin ningún menú delante: al acabar la espera, toca el turno siguiente.
func advance(delta: float) -> void:
	if not playing or session.is_resolving or session.is_over():
		return
	_rest += delta
	if _rest >= float(REST[speed]):
		_rest = 0.0
		turn_due.emit()
