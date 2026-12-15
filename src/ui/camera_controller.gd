class_name CameraController
extends Camera2D
## Cámara: arrastre (botón central), bordes de pantalla, teclas y zoom con rueda (FR-004).

const SPEED: float = 700.0
const EDGE_MARGIN: float = 12.0
const ZOOM_MIN: float = 0.4
const ZOOM_MAX: float = 2.5
const ZOOM_STEP: float = 1.1

var bounds: Rect2 = Rect2()
var _dragging: bool = false


func set_bounds(r: Rect2) -> void:
	bounds = r
	position = r.get_center()
	_clamp()


## Centra la cámara en un punto del mundo (respeta los límites del mapa).
func center_on(world: Vector2) -> void:
	position = world
	_clamp()


func _process(delta: float) -> void:
	var dir := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down"))
	var vp: Viewport = get_viewport()
	if vp != null and DisplayServer.get_name() != "headless" and not _dragging:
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
			_dragging = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(zoom.x * ZOOM_STEP)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(zoom.x / ZOOM_STEP)
	elif event is InputEventMouseMotion and _dragging:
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
