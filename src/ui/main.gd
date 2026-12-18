extends Node2D
## Escena principal: crea la sesión, genera la partida y conecta vista, cámara, HUD y selección.

@onready var view: IsoMapView = $IsoMapView
@onready var camera: CameraController = $Camera
@onready var hud: Hud = $Hud
@onready var selection: SelectionController = $Selection

## Punto activo (punta) de la flecha dibujada en `ui/cursor`; el reloj lo tiene en el centro.
const ARROW_HOTSPOT := Vector2(5, 4)
const WAIT_HOTSPOT := Vector2(16, 16)

var session: GameSession = GameSession.new()


## Dificultad de la IA al empezar (#222): `--dificultad=easy|normal|hard` en la línea de órdenes, o el metadato
## `dificultad` de este nodo (lo usan los scripts como `tools/jugar`). Sin ninguno, se pregunta con el selector.
func _ready() -> void:
	_set_cursors()
	var level: String = String(get_meta("dificultad", ""))
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--dificultad="):
			level = a.substr("--dificultad=".length())
	if level != "":
		_start(level)
		return
	hud.visible = false
	var picker := DifficultyPicker.new()
	add_child(picker)
	picker.chosen.connect(func(l: String) -> void:
		picker.queue_free()
		hud.visible = true
		_start(l))


func _start(level: String) -> void:
	session.hold_resolution = true # la vista libera la resolución al acabar las animaciones
	session.new_game(int(Time.get_unix_time_from_system()), level)
	view.bind(session)
	hud.bind(session)
	selection.bind(session, view)
	camera.set_bounds(view.world_bounds())
	camera.make_current()
	_center_on_start()
	hud.minimap.bind(session, view, camera)
	hud.minimap.view_requested.connect(camera.center_on)
	selection.selection_changed.connect(_on_selection_changed)
	selection.building_selected.connect(_on_building_selected)
	hud.end_turn_pressed.connect(session.end_turn)
	hud.build_requested.connect(selection.start_build)
	hud.idle_villager_pressed.connect(_on_idle_villager_pressed)
	hud.move_requested.connect(selection.start_move)
	hud.attack_move_requested.connect(selection.start_attack_move)
	selection.message.connect(hud.show_message)
	view.animation_finished.connect(session.finish_resolution)
	session.turn_resolved.connect(func(_events: Array[Dictionary]) -> void: _set_busy(true))
	session.turn_started.connect(func(_turn: int) -> void: _set_busy(false))
	hud.surrender_confirmed.connect(session.surrender)
	session.game_over.connect(_on_game_over)


## Partida acabada (#223): pantalla final con el resumen. «Seguir mirando» la cierra (el mapa queda congelado) y
## «Nueva partida» vuelve al selector de dificultad.
func _on_game_over(_winner: String) -> void:
	_set_busy(false)
	hud.set_game_over()
	var screen := EndScreen.new(session.state)
	add_child(screen)
	screen.keep_watching.connect(screen.queue_free)
	screen.new_game_requested.connect(func() -> void: get_tree().reload_current_scene())


## La cámara empieza sobre la base del jugador (no en el centro del mapa, que está en la niebla).
func _center_on_start() -> void:
	var ids: Array = session.state.units.keys()
	ids.sort()
	for id: int in ids:
		if session.state.units[id].owner == Unit.OWNER_PLAYER:
			camera.center_on(view.unit_world_pos(session.state.units[id]))
			return


func _on_selection_changed(ids: Array[int]) -> void:
	view.set_selection(ids)
	hud.set_selection(ids)


## Salta al siguiente aldeano inactivo: lo selecciona y centra la cámara en él.
func _on_idle_villager_pressed() -> void:
	var current: int = selection.selected[0] if selection.selected.size() == 1 else -1
	var id: int = Hud.next_idle_villager(session.state, current)
	if id < 0:
		return
	selection.select_unit(id)
	camera.center_on(view.unit_world_pos(session.state.units[id]))


func _on_building_selected(id: int) -> void:
	view.set_selected_building(id)
	hud.set_building(id)


## Cursores propios (pixel art): flecha normal y reloj de espera, en lugar de los del sistema.
func _set_cursors() -> void:
	var art: ArtCatalog = ArtCatalog.load_default()
	for c: Array in [["ui/cursor", Input.CURSOR_ARROW, ARROW_HOTSPOT], ["ui/cursor_wait", Input.CURSOR_WAIT, WAIT_HOTSPOT]]:
		if art.has_entry(c[0]):
			Input.set_custom_mouse_cursor(art.get_texture(c[0]), c[1], c[2])


## Bloquea la interfaz (botón y cursor de espera) mientras se resuelve el turno.
func _set_busy(busy: bool) -> void:
	hud.set_busy(busy)
	Input.set_default_cursor_shape(Input.CURSOR_WAIT if busy else Input.CURSOR_ARROW)
