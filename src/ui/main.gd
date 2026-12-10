extends Node2D
## Escena principal: crea la sesión, genera la partida y conecta vista, cámara y HUD.

@onready var view: IsoMapView = $IsoMapView
@onready var camera: CameraController = $Camera
@onready var hud: Hud = $Hud

var session: GameSession = GameSession.new()


func _ready() -> void:
	session.new_game(int(Time.get_unix_time_from_system()))
	view.bind(session)
	hud.bind(session)
	camera.set_bounds(view.world_bounds())
	camera.make_current()
	# "Terminar turno" se conecta en US2 (T035).
