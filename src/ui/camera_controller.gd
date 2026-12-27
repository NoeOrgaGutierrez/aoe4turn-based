class_name CameraController
extends Camera2D
## Cámara: arrastre (botón central), bordes de pantalla, teclas y zoom con rueda (FR-004).

const SPEED: float = 700.0
const EDGE_MARGIN: float = 12.0
const ZOOM_MIN: float = 0.4
const ZOOM_MAX: float = 2.5
const ZOOM_STEP: float = 1.1
## Segundos que tarda en volver al sitio del jugador tras enseñar el turno.
const RETURN_TIME: float = 0.5

var bounds: Rect2 = Rect2()
var _dragging: bool = false
## Enseñando el turno: el jugador no la mueve (ni teclas, ni bordes, ni arrastre) hasta que acaba o lo salta.
var following: bool = false
## Dónde estaba al empezar, para volver al acabar (INF = no ha viajado).
var _home: Vector2 = Vector2.INF
var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.INF
var _travel: float = 0.0
var _travel_time: float = 0.0


func set_bounds(r: Rect2) -> void:
	bounds = r
	position = r.get_center()
	_clamp()


## Centra la cámara en un punto del mundo (respeta los límites del mapa).
func center_on(world: Vector2) -> void:
	take_over()
	position = world
	_clamp()


## Empieza a enseñar un turno.
func start_following() -> void:
	if not following: # si estaba repitiendo el turno anterior, se vuelve a donde se estaba antes de repetirlo
		_home = Vector2.INF
	following = true
	_dragging = false


## Acaba: vuelve con suavidad a donde estaba el jugador.
func stop_following() -> void:
	following = false
	if _home != Vector2.INF:
		_travel_from_here(_home, RETURN_TIME)
	_home = Vector2.INF


## El jugador coge la cámara: se corta el viaje.
func take_over() -> void:
	_to = Vector2.INF


## Viaja con suavidad hasta un punto del mundo.
func travel_to(world: Vector2, seconds: float) -> void:
	if _home == Vector2.INF:
		_home = position
	_travel_from_here(world, seconds)


func _travel_from_here(world: Vector2, seconds: float) -> void:
	_from = position
	_to = world
	_travel = 0.0
	_travel_time = maxf(seconds, 0.01)


## Con la cámara en `from` (null = donde está), ¿se ve bien `world`? El borde y los paneles de abajo no cuentan.
func would_see(from: Variant, world: Vector2) -> bool:
	var half: Vector2 = get_viewport_rect().size / zoom * 0.5
	var d: Vector2 = world - (position if from == null else from as Vector2)
	return absf(d.x) < half.x * 0.7 and d.y > -half.y * 0.7 and d.y < half.y * 0.25


func is_travelling() -> bool:
	return _to != Vector2.INF


func _advance_travel(delta: float) -> void:
	_travel = minf(_travel + delta / _travel_time, 1.0)
	position = _from.lerp(_to, smoothstep(0.0, 1.0, _travel))
	_clamp()
	if _travel >= 1.0:
		_to = Vector2.INF


func _process(delta: float) -> void:
	var dir := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down"))
	if following:
		dir = Vector2.ZERO
	if dir != Vector2.ZERO:
		take_over()
	elif is_travelling():
		_advance_travel(delta)
		return
	var vp: Viewport = get_viewport()
	if not following and vp != null and DisplayServer.get_name() != "headless" and not _dragging:
		var size: Vector2 = vp.get_visible_rect().size
		var m: Vector2 = vp.get_mouse_position()
		if m.x >= 0 and m.y >= 0 and m.x <= size.x and m.y <= size.y:
			if m.x < EDGE_MARGIN:
				dir.x -= 1
			elif m.x > size.x - EDGE_MARGIN:
				dir.x += 1
			if m.y < EDGE_MARGIN:
				dir.y -= 1
			elif m.y > size.y - EDGE_MARGIN:
				dir.y += 1
	if dir != Vector2.ZERO:
		position += dir.normalized() * SPEED * delta / zoom.x
		_clamp()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = mb.pressed and not following
			if _dragging:
				take_over()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(zoom.x * ZOOM_STEP)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(zoom.x / ZOOM_STEP)
	elif event is InputEventMouseMotion and _dragging:
		take_over()
		position -= (event as InputEventMouseMotion).relative / zoom.x
		_clamp()


func _set_zoom(z: float) -> void:
	z = clampf(z, ZOOM_MIN, ZOOM_MAX)
	zoom = Vector2(z, z)
	_clamp()


## Mantiene el centro de la cámara dentro de los límites del mapa.
func _clamp() -> void:
	if bounds.size == Vector2.ZERO:
		return
	position = Vector2(
		clampf(position.x, bounds.position.x, bounds.end.x),
		clampf(position.y, bounds.position.y, bounds.end.y))
