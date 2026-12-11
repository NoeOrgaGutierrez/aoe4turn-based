class_name BuildingPanel
extends PanelContainer
## Panel del edificio productor seleccionado: botón de encargo, cola y cancelación (US1).
## Solo lee el estado y llama a la fachada (principio II).

const UNIT_KIND := "villager"
const UNIT_NAME := "Aldeano"
const TYPE_NAMES := {"food": "comida", "wood": "madera", "gold": "oro", "stone": "piedra"}
const REASONS := {
	"no_resources": "sin comida",
	"queue_full": "cola llena",
	"population_cap": "Población al máximo – construye casas",
	"resolving": "resolviendo turno",
	"not_producible": "no disponible",
}

var session: GameSession = null
var building_id: int = -1

var _box: VBoxContainer
var _train_button: Button
var _queue_box: VBoxContainer


func _ready() -> void:
	_box = VBoxContainer.new()
	add_child(_box)
	_train_button = Button.new()
	_train_button.pressed.connect(_on_train_pressed)
	_box.add_child(_train_button)
	_queue_box = VBoxContainer.new()
	_box.add_child(_queue_box)
	visible = false


func bind(game_session: GameSession) -> void:
	session = game_session
	session.state_changed.connect(refresh)
	session.turn_started.connect(func(_t: int) -> void: refresh())


## Muestra el panel del edificio `id`, o lo oculta con -1.
func set_building(id: int) -> void:
	building_id = id
	refresh()


func refresh() -> void:
	if session == null or session.state == null or not session.state.buildings.has(building_id):
		visible = false
		return
	var b: Building = session.state.buildings[building_id]
	if not session.data.buildings[b.kind].has("produces"):
		visible = false
		return
	visible = true
	var cost: Dictionary = session.data.unit_cost(UNIT_KIND)
	var parts: Array[String] = []
	for t in cost:
		parts.append("%d %s" % [cost[t], TYPE_NAMES.get(t, t)])
	var text: String = "%s — %s" % [UNIT_NAME, ", ".join(parts)]
	var check: Dictionary = session.can_queue(building_id, UNIT_KIND)
	_train_button.disabled = not check["ok"]
	if check["reason"] == "population_cap":
		text = REASONS["population_cap"]
	elif not check["ok"]:
		text +=" (%s)" % REASONS.get(check["reason"], check["reason"])
	_train_button.text = text
	for c in _queue_box.get_children():
		_queue_box.remove_child(c)
		c.queue_free()
	var title := Label.new()
	title.text = "Cola (%d/%d)" % [b.queue.size(), session.data.queue_capacity(b.kind)]
	_queue_box.add_child(title)
	for i in b.queue.size():
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = "%s — %d turnos" % [UNIT_NAME, b.queue[i]["remaining"]]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var cancel := Button.new()
		cancel.text = "Cancelar"
		cancel.disabled = session.is_resolving
		var index: int = i
		cancel.pressed.connect(func() -> void: session.cancel_queued(building_id, index))
		row.add_child(cancel)
		_queue_box.add_child(row)


func _on_train_pressed() -> void:
	session.queue_unit(building_id, UNIT_KIND)
