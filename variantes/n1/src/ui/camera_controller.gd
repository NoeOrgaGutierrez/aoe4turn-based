class_name CameraController
extends Camera2D
## Cámara: arrastre (botón central), bordes de pantalla, teclas y zoom con rueda (FR-004).

const SPEED: float = 700.0
const EDGE_MARGIN: float = 12.0
const ZOOM_MIN: float = 0.4
const ZOOM_MAX: float = 2.5
const ZOOM_STEP: float = 1.1
## Lo más que se acerca sola para enseñar algo pequeño.
const CLOSEST: float = 1.6
## Parte de la pantalla libre de paneles, en la que se encuadra lo que pasa en el turno.
const CLEAR := Rect2(0.15, 0.15, 0.7, 0.47)
## Lo mismo mientras se enseña un combate, sin paneles (`Hud.set_cinema`), y lo más que se acerca entonces.
const CLEAR_CINEMA := Rect2(0.12, 0.16, 0.76, 0.66)
const CLOSEST_CINEMA: float = 2.3

var bounds: Rect2 = Rect2()
var _dragging: bool = false
## Enseñando el turno: el jugador no la mueve (ni teclas, ni bordes, ni arrastre) hasta que acaba o lo salta.
var following: bool = false
## Encuadrando un combate, sin paneles.
var cinema: bool = false
var _from: Vector2 = Vector2.ZERO
var _from_zoom: float = 1.0
var _to_zoom: float = 1.0
var _to: Vector2 = Vector2.INF
var _shown: Rect2 = Rect2() # lo último que ha encuadrado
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
	following = true
	_shown = Rect2()
	_dragging = false


## Acaba: el jugador vuelve a mover la cámara, que se queda en lo último que ha enseñado.
func stop_following() -> void:
	following = false


## Vuelven los paneles: lo que se estaba viendo se corre a donde no lo tapan.
func leave_cinema(seconds: float) -> void:
	if not cinema:
		return
	cinema = false
	if _shown.size != Vector2.ZERO:
		travel_to(_shown, seconds)


## El jugador coge la cámara: se corta el viaje.
func take_over() -> void:
	_to = Vector2.INF


## Viaja con suavidad, acercándose o alejándose, hasta encuadrar una zona del mundo.
func travel_to(area: Rect2, seconds: float) -> void:
	var target: Dictionary = shot(area, _screen(), cinema)
	_shown = area
	_from = position
	_from_zoom = zoom.x
	_to = target["position"]
	_to_zoom = target["zoom"]
	_travel = 0.0
	_travel_time = maxf(seconds, 0.01)


## ¿Merece la pena moverse para ver un choque? Solo si se sale de lo que se ve o se vería bastante más de cerca.
func worth_moving(area: Rect2) -> bool:
	var screen: Vector2 = _screen()
	var free: Rect2 = CLEAR_CINEMA if cinema else CLEAR
	var seen := Rect2(position + (free.position - Vector2(0.5, 0.5)) * screen / zoom.x, free.size * screen / zoom.x)
	return not seen.encloses(area) or float(shot(area, screen, cinema)["zoom"]) > zoom.x * 1.2


## Encuadre de una zona del mundo en una pantalla de tamaño `screen`: `{position, zoom}` con los que se ve entera en `CLEAR` (o en
## `CLEAR_CINEMA`), lo más cerca posible.
static func shot(area: Rect2, screen: Vector2, in_cinema: bool = false) -> Dictionary:
	var free: Rect2 = CLEAR_CINEMA if in_cinema else CLEAR
	var clear: Vector2 = screen * free.size
	var z: float = clampf(minf(clear.x / maxf(area.size.x, 1.0), clear.y / maxf(area.size.y, 1.0)), ZOOM_MIN,
		CLOSEST_CINEMA if in_cinema else CLOSEST)
	return {"position": area.get_center() - (free.get_center() - Vector2(0.5, 0.5)) * screen / z, "zoom": z}


## Con la cámara encuadrando `from` (null = como está ahora), ¿está ya puesta para `area`? Entonces no hace falta viajar.
func is_set_for(from: Variant, area: Rect2) -> bool:
	var screen: Vector2 = _screen()
	var now: Dictionary = {"position": position, "zoom": zoom.x} if from == null else shot(from, screen, cinema)
	var target: Dictionary = shot(area, screen, cinema)
	return (now["position"] as Vector2).distance_to(target["position"]) * float(target["zoom"]) < 24.0 \
		and absf(float(now["zoom"]) / float(target["zoom"]) - 1.0) < 0.05


func is_travelling() -> bool:
	return _to != Vector2.INF


func _advance_travel(delta: float) -> void:
	_travel = minf(_travel + delta / _travel_time, 1.0)
	var t: float = smoothstep(0.0, 1.0, _travel)
	position = _from.lerp(_to, t)
	zoom = Vector2.ONE * _from_zoom * pow(_to_zoom / _from_zoom, t)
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


## Tamaño de la pantalla; fuera del árbol (tests), el de la ventana por defecto.
func _screen() -> Vector2:
	return get_viewport_rect().size if is_inside_tree() else Vector2(1152, 648)


## Mantiene el centro de la cámara dentro de los límites del mapa. Por abajo puede pasarse un poco, para que los paneles no
## tapen la esquina sur.
func _clamp() -> void:
	if bounds.size == Vector2.ZERO:
		return
	var below: float = (0.5 - CLEAR.get_center().y) * _screen().y / zoom.y
	position = Vector2(
		clampf(position.x, bounds.position.x, bounds.end.x),
		clampf(position.y, bounds.position.y, bounds.end.y + below))
