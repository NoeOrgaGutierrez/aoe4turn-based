extends Node2D
## Escena principal: crea la sesión, genera la partida y conecta vista, cámara, HUD y selección.

@onready var view: IsoMapView = $IsoMapView
@onready var camera: CameraController = $Camera
@onready var hud: Hud = $Hud
@onready var selection: SelectionController = $Selection
@onready var building_panel: BuildingPanel = $PanelLayer/BuildingPanel

var session: GameSession = GameSession.new()


func _ready() -> void:
	session.hold_resolution = true # la vista libera la resolución al acabar las animaciones
	session.new_game(int(Time.get_unix_time_from_system()))
	# La velocidad de animación es configuración de usuario, no de la partida (FR-022).
	var speed: String = UserSettings.load_speed()
	view.anim_speed = speed
	hud.set_speed(speed)
	hud.speed_changed.connect(_on_speed_changed)
	view.bind(session)
	hud.bind(session)
	selection.bind(session, view)
	camera.set_bounds(view.world_bounds())
	camera.make_current()
	building_panel.bind(session)
	selection.selection_changed.connect(_on_selection_changed)
	selection.building_selected.connect(_on_building_selected)
	hud.end_turn_pressed.connect(session.end_turn)
	hud.build_requested.connect(selection.start_build)
	selection.message.connect(hud.show_message)
	view.animation_finished.connect(session.finish_resolution)
	session.turn_resolved.connect(func(_events: Array[Dictionary]) -> void: _set_busy(true))
	session.turn_started.connect(func(_turn: int) -> void: _set_busy(false))


func _on_speed_changed(speed: String) -> void:
	view.set_anim_speed(speed)
	UserSettings.save_speed(speed)


func _on_selection_changed(ids: Array[int]) -> void:
	view.set_selection(ids)
	hud.set_selection(ids)


func _on_building_selected(id: int) -> void:
	view.set_selected_building(id)
	building_panel.set_building(id)


## Bloquea la interfaz (botón y cursor de espera) mientras se resuelve el turno.
func _set_busy(busy: bool) -> void:
	hud.set_busy(busy)
	Input.set_default_cursor_shape(Input.CURSOR_WAIT if busy else Input.CURSOR_ARROW)
