class_name Minimap
extends Control
## Minimapa (#182, parte 2): terreno, niebla, recursos conocidos, edificios y unidades del jugador
## y el rectángulo de la vista. Clic o arrastre con el botón izquierdo centran la cámara.
## Solo lee el estado; la conversión está en `MinimapMath`.

const GRASS := Color(0.24, 0.38, 0.2)
const WATER := Color(0.16, 0.3, 0.5)
const UNSEEN := Color(0.0, 0.0, 0.0, 0.0)
const BACKDROP := Color(0.05, 0.05, 0.06)
const REMEMBERED_SHADE := 0.55
const CAMERA_COLOR := Color(0.95, 0.9, 0.75)
const RESOURCE_COLORS := {
	"wood": Color(0.1, 0.3, 0.12),
	"food": Color(0.8, 0.2, 0.35),
	"gold": Color(0.95, 0.8, 0.2),
	"stone": Color(0.62, 0.62, 0.68),
}

signal view_requested(world: Vector2)

var session: GameSession = null
var view: IsoMapView = null
var camera: CameraController = null
var _image: Image = null
var _texture: ImageTexture = null
var _dragging: bool = false
var _last_camera: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_rebuild)


func bind(game_session: GameSession, map_view: IsoMapView, cam: CameraController) -> void:
	session = game_session
	view = map_view
	camera = cam
	session.state_changed.connect(_rebuild)
	if view != null:
		view.animation_finished.connect(_rebuild)
	_rebuild()


func _map_size() -> Vector2i:
	var m: GameMap = session.state.map
	return Vector2i(m.width, m.height)


## Zona del minimapa dentro del control (sin el borde de 2 px).
func _rect() -> Rect2:
	return Rect2(Vector2(2, 2), size - Vector2(4, 4))


func _process(_delta: float) -> void:
	if camera == null or session == null or session.state == null:
		return
	var key: Array = [camera.position, camera.zoom, get_viewport().get_visible_rect().size]
	if key != _last_camera:
		_last_camera = key
		queue_redraw()


## Repinta la imagen del mapa (terreno, niebla y entidades) a la resolución del control.
func _rebuild() -> void:
	if session == null or session.state == null or size.x < 8 or size.y < 8:
		return
	# Durante la animación del turno el minimapa se queda como estaba (visión del turno anterior): todo
	# cambio de visión se ve al empezar el turno siguiente, cuando se repinta con `animation_finished`.
	if view != null and view._animating and _image != null:
		return
	var s: GameState = session.state
	var rect: Rect2 = _rect()
	var w: int = int(rect.size.x)
	var h: int = int(rect.size.y)
	var msize: Vector2i = _map_size()
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for py in h:
		for px in w:
			var m := Vector2(px + 0.5, py + 0.5)
			if not MinimapMath.inside_diamond(m + rect.position, Rect2(rect.position, rect.size)):
				continue
			var pt: Vector2 = MinimapMath.minimap_to_point(m + rect.position, msize, rect)
			img.set_pixel(px, py, _terrain_color(s, Vector2i(mini(int(pt.x), msize.x - 1), mini(int(pt.y), msize.y - 1))))
	_paint_entities(s, img, rect, msize)
	_image = img
	if _texture == null or _texture.get_size() != Vector2(w, h):
		_texture = ImageTexture.create_from_image(img)
	else:
		_texture.update(img)
	queue_redraw()


## Color del bioma de una casilla (`data/biomes.json`); sin datos, el de la hierba.
func _biome_color(biome_index: int) -> Color:
	if session == null or session.data == null:
		return GRASS
	var ids: Array[String] = session.data.biome_ids()
	if biome_index < 0 or biome_index >= ids.size():
		return GRASS
	return Color.html(String(session.data.biome(ids[biome_index]).get("color", "#3d6133")))


func _terrain_color(s: GameState, c: Vector2i) -> Color:
	var v: Vision = s.vision
	var col: Color = WATER if s.map.get_terrain(c) == GameMap.TERRAIN_WATER else _biome_color(s.map.get_biome(c))
	if v == null:
		return col
	match v.cell_state(c):
		Vision.UNSEEN:
			return UNSEEN
		Vision.EXPLORED:
			return col.darkened(REMEMBERED_SHADE)
	return col


func _plot(img: Image, rect: Rect2, msize: Vector2i, p: Vector2, col: Color, r: int) -> void:
	var m: Vector2 = MinimapMath.point_to_minimap(p, msize, rect) - rect.position
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x: int = int(m.x) + dx
			var y: int = int(m.y) + dy
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				img.set_pixel(x, y, col)


func _paint_entities(s: GameState, img: Image, rect: Rect2, msize: Vector2i) -> void:
	var v: Vision = s.vision
	for id in s.resources:
		var r: ResourceNode = s.resources[id]
		if v != null and not v.knows_resource(id):
			continue
		_plot(img, rect, msize, Vector2(r.pos) + Vector2(0.5, 0.5), RESOURCE_COLORS.get(r.type, Color.WHITE), 0)
	for id in s.buildings:
		var b: Building = s.buildings[id]
		var col: Color = IsoMapView.TEAM_COLOR if b.complete else IsoMapView.TEAM_COLOR.darkened(0.4)
		_plot(img, rect, msize, Vector2(b.origin) + Vector2(b.size) * 0.5, col, 1)
	for id in s.units:
		var u: Unit = s.units[id]
		if v != null and not v.is_visible(u.pos):
			continue
		_plot(img, rect, msize, Vector2(u.pos) + Vector2(0.5, 0.5), IsoMapView.TEAM_COLOR.lightened(0.35), 0)


## Esquinas de la pantalla en puntos del mapa.
func _camera_corners() -> Array[Vector2]:
	var half: Vector2 = get_viewport().get_visible_rect().size / (2.0 * camera.zoom.x)
	var out: Array[Vector2] = []
	for sgn: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(view.world_to_point(camera.position + sgn * half))
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)
	if _texture == null or session == null or session.state == null or camera == null:
		return
	draw_texture(_texture, _rect().position)
	var poly: PackedVector2Array = MinimapMath.camera_polygon(_camera_corners(), _map_size(), _rect())
	poly.append(poly[0])
	draw_polyline(poly, CAMERA_COLOR, 1.0)


func _gui_input(event: InputEvent) -> void:
	if session == null or session.state == null or view == null:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = (event as InputEventMouseButton).pressed
		if _dragging:
			_request((event as InputEventMouseButton).position)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_request((event as InputEventMouseMotion).position)
		accept_event()


func _request(local: Vector2) -> void:
	var pt: Vector2 = MinimapMath.minimap_to_point(local, _map_size(), _rect())
	view_requested.emit(view.point_to_world(pt))
