class_name NewGamePanel
extends MenuLayer
## Nueva partida (#225): semilla, dificultad, tipo y tamaño del mapa.

signal start_requested(seed_value: int, level: String, map_type: String, map_size: int, player_civ: String)

const NAMES := {"easy": "Fácil", "normal": "Normal", "hard": "Difícil"}
const HINTS := {
	"easy": "Rival con menos aldeanos y tropas; ataca más tarde.",
	"normal": "Rival equilibrado.",
	"hard": "Rival con más aldeanos y tropas, ataca antes y recolecta un 15 % más.",
}

var seed_edit: LineEdit
var level: String = "normal"
var map_type: String = "continental"
var map_size: int = 72
var player_civ: String = "inglaterra"
var _hint: Label
var _map_hint: Label
var _civ_hint: Label
var _buttons: Dictionary = {}
var _civ_ids: Array[String] = []
var _map_types: Array[String] = []
var _map_sizes: Array[Dictionary] = []
var _map_type_select: OptionButton
var _map_size_select: OptionButton
var _civ_select: OptionButton
var _data: GameData


## Semilla del texto: vacío = `fallback` (aleatoria); un número, ese número; otro texto, su hash (misma palabra, mismo mapa).
static func seed_from(text: String, fallback: int) -> int:
	var t: String = text.strip_edges()
	if t == "":
		return fallback
	if t.is_valid_int():
		return t.to_int()
	return absi(t.hash())


func _init() -> void:
	super._init("Nueva partida", 0.7, 440.0)
	_data = GameData.new()
	_data.load_all()
	var data: GameData = _data
	level = data.ai_default_difficulty()
	map_type = data.default_map_type()
	_map_types = data.map_type_ids()
	for size_info: Variant in data.map_sizes():
		if typeof(size_info) == TYPE_DICTIONARY:
			_map_sizes.append(size_info)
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
	add_label("Tipo de mapa")
	_map_type_select = OptionButton.new()
	for id in _map_types:
		_map_type_select.add_item(String(data.map_type(id).get("name", id)))
	_map_type_select.item_selected.connect(_select_map_type)
	box.add_child(_map_type_select)
	_map_hint = add_label("", 11)
	_map_hint.custom_minimum_size = Vector2(0, 32)
	add_label("Tamaño")
	_map_size_select = OptionButton.new()
	for size_info: Dictionary in _map_sizes:
		_map_size_select.add_item(String(size_info.get("name", size_info.get("id", ""))))
		if String(size_info.get("id", "")) == "normal":
			map_size = int(size_info.get("size", map_size))
	_map_size_select.item_selected.connect(_select_map_size)
	box.add_child(_map_size_select)
	_sync_map_options(data)
	add_label("Civilización")
	_civ_ids = data.civ_ids()
	_civ_select = OptionButton.new()
	for id in _civ_ids:
		_civ_select.add_item(data.civ_name(id))
	_civ_select.item_selected.connect(_select_civ)
	box.add_child(_civ_select)
	_civ_hint = add_label("", 11)
	_civ_hint.custom_minimum_size = Vector2(0, 38)
	var default_civ_index: int = _civ_ids.find(data.default_player_civ())
	_civ_select.select(maxi(default_civ_index, 0))
	_select_civ(maxi(default_civ_index, 0))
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
	start_requested.emit(seed_from(seed_edit.text, int(Time.get_unix_time_from_system())), level, map_type, map_size,
			player_civ)


func _select_civ(index: int) -> void:
	if index < 0 or index >= _civ_ids.size():
		return
	player_civ = _civ_ids[index]
	_civ_hint.text = "%s\n%s" % [
		_data.civ_description(player_civ),
		_data.civ_culture(player_civ, 1)
	]


func _select_map_type(index: int) -> void:
	if index < 0 or index >= _map_types.size():
		return
	map_type = _map_types[index]
	_map_hint.text = String(_data.map_type(map_type).get("description", ""))


func _select_map_size(index: int) -> void:
	if index < 0 or index >= _map_sizes.size():
		return
	map_size = int(_map_sizes[index].get("size", 0))


func _sync_map_options(data: GameData) -> void:
	var type_index: int = _map_types.find(map_type)
	_map_type_select.select(maxi(type_index, 0))
	_map_hint.text = String(data.map_type(map_type).get("description", ""))
	var size_index: int = 0
	for i in _map_sizes.size():
		if int(_map_sizes[i].get("size", 0)) == map_size:
			size_index = i
			break
	_map_size_select.select(size_index)
