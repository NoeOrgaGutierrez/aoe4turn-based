class_name NewGamePanel
extends MenuLayer
## Nueva partida (#225): semilla (vacía = aleatoria) y dificultad del rival (la de #222, parte 5).

signal start_requested(seed_value: int, level: String)

const NAMES := {"easy": "Fácil", "normal": "Normal", "hard": "Difícil"}
const HINTS := {
	"easy": "Rival con menos aldeanos y tropas; ataca más tarde.",
	"normal": "Rival equilibrado.",
	"hard": "Rival con más aldeanos y tropas, ataca antes y recolecta un 15 % más.",
}

var seed_edit: LineEdit
var level: String = "normal"
var _hint: Label
var _buttons: Dictionary = {}


## Semilla del texto: vacío = `fallback` (aleatoria); un número, ese número; otro texto, su hash (misma palabra, mismo mapa).
static func seed_from(text: String, fallback: int) -> int:
	var t: String = text.strip_edges()
	if t == "":
		return fallback
	if t.is_valid_int():
		return t.to_int()
	return absi(t.hash())


func _init() -> void:
	super._init("Nueva partida", 0.7, 340.0)
	var data := GameData.new()
	data.load_all()
	level = data.ai_default_difficulty()
	add_label("Semilla del mapa (vacía = aleatoria)")
	seed_edit = LineEdit.new()
	seed_edit.name = "SeedEdit"
	seed_edit.placeholder_text = "Aleatoria"
	seed_edit.text_submitted.connect(func(_t: String) -> void: _start())
	box.add_child(seed_edit)
	add_label("Dificultad del rival")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for l in data.ai_difficulties():
		var b := add_button(String(NAMES.get(l, l)), func() -> void: _select(l), row)
		b.name = String(l).capitalize() + "Button"
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_buttons[l] = b
	_hint = add_label("", 11)
	_hint.custom_minimum_size = Vector2(0, 30)
	_select(level)
	var go := add_button("Empezar", _start)
	go.name = "StartButton"
	go.grab_focus.call_deferred()
	add_button("Atrás", func() -> void: closed.emit())


func _select(l: String) -> void:
	level = l
	for k: String in _buttons:
		(_buttons[k] as Button).button_pressed = k == l
	_hint.text = String(HINTS.get(l, ""))


func _start() -> void:
	start_requested.emit(seed_from(seed_edit.text, int(Time.get_unix_time_from_system())), level)
