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
const POST_COLOR := Color(0.95, 0.80, 0.35) # puestos comerciales
const CAMERA_COLOR := Color(0.95, 0.9, 0.75)
const RESOURCE_COLORS := {
	"wood": Color(0.1, 0.3, 0.12),
	"food": Color(0.8, 0.2, 0.35),
	"gold": Color(0.95, 0.8, 0.2),
	"stone": Color(0.62, 0.62, 0.68),
}

signal view_requested(world: Vector2)

## Lo que se señala con un aro rojo: donde han atacado al jugador el último turno.
const ALERT_COLOR := Color(1.0, 0.3, 0.25)
## Segundos que late el aro al salir; después se queda quieto.
const ALERT_PULSE := 3.0
var alerts: Array[Vector2i] = []
var _alert_time: float = ALERT_PULSE

var session: GameSession = null
var view: IsoMapView = null
var camera: CameraController = null
var _image: Image = null
var _texture: ImageTexture = null
var _dragging: bool = false
var _last_camera: Array = []
## Colores de los biomas (`data/biomes.json`), en el orden de `biome_ids()`; se leen una vez.
var _biome_colors: Array[Color] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_rebuild)


func bind(game_session: GameSession, map_view: IsoMapView, cam: CameraController) -> void:
	session = game_session
	_biome_colors.clear()
	_base_key = []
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


func set_alerts(cells: Array[Vector2i]) -> void:
	alerts = cells
	_alert_time = 0.0 if not cells.is_empty() else ALERT_PULSE
	queue_redraw()


func _process(delta: float) -> void:
	if _alert_time < ALERT_PULSE:
		_alert_time += delta
		queue_redraw()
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
	# Durante la animación del turno el minimapa se queda como estaba; se repinta con `animation_finished`.
	if view != null and view._animating and _image != null:
		return
	var s: GameState = session.state
	var rect: Rect2 = _rect()
	var w: int = int(rect.size.x)
	var h: int = int(rect.size.y)
	var msize: Vector2i = _map_size()
	# Cada píxel toma el color de su casilla. La casilla de cada píxel solo depende del tamaño (se guarda) y el
	# color de cada casilla se calcula una vez por repintado: mismo resultado que preguntarlo píxel a píxel.
	var cells: PackedInt32Array = _pixel_cells(w, h, msize, rect)
	var cell_colors: PackedInt32Array = _cell_colors(s, msize)
	var pixels := PackedInt32Array()
	pixels.resize(w * h)
	for i in pixels.size():
		var c: int = cells[i]
		if c >= 0:
			pixels[i] = cell_colors[c]
	var img: Image = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, pixels.to_byte_array())
	_paint_entities(s, img, rect, msize)
	_image = img
	if _texture == null or _texture.get_size() != Vector2(w, h):
		_texture = ImageTexture.create_from_image(img)
	else:
		_texture.update(img)
	queue_redraw()


## Casilla (índice `y * ancho + x`) que pinta cada píxel del minimapa, o -1 fuera del rombo. Se guarda por tamaño.
var _cells_key: Array = []
var _cells: PackedInt32Array = PackedInt32Array()


func _pixel_cells(w: int, h: int, msize: Vector2i, rect: Rect2) -> PackedInt32Array:
	var key: Array = [w, h, msize, rect]
	if key == _cells_key:
		return _cells
	_cells_key = key
	_cells = PackedInt32Array()
	_cells.resize(w * h)
	_cells.fill(-1)
	for py in h:
		for px in w:
			var m := Vector2(px + 0.5, py + 0.5)
			if not MinimapMath.inside_diamond(m + rect.position, Rect2(rect.position, rect.size)):
				continue
			var pt: Vector2 = MinimapMath.minimap_to_point(m + rect.position, msize, rect)
			_cells[py * w + px] = mini(int(pt.y), msize.y - 1) * msize.x + mini(int(pt.x), msize.x - 1)
	return _cells


## Color RGBA8 (como lo guarda la imagen) de cada casilla según terreno, bioma y niebla: lo mismo que
## `_terrain_color`, pero con los colores de terreno de cada casilla guardados mientras el mapa no cambie.
var _base_key: Array = []
var _base_rgba: PackedInt32Array = PackedInt32Array()
var _dim_rgba: PackedInt32Array = PackedInt32Array()


func _cell_colors(s: GameState, msize: Vector2i) -> PackedInt32Array:
	var m: GameMap = s.map
	var key: Array = [m.get_instance_id(), m.terrain, m.biome]
	if key != _base_key:
		_base_key = key
		_base_rgba.resize(msize.x * msize.y)
		_dim_rgba.resize(msize.x * msize.y)
		var packed: Dictionary = {} # Color -> entero RGBA8; hay pocos colores distintos
		for y in msize.y:
			for x in msize.x:
				var c := Vector2i(x, y)
				var col: Color = WATER if m.get_terrain(c) == GameMap.TERRAIN_WATER else _biome_color(m.get_biome(c))
				var dim: Color = col.darkened(REMEMBERED_SHADE)
				if not packed.has(col):
					packed[col] = _rgba8(col)
				if not packed.has(dim):
					packed[dim] = _rgba8(dim)
				_base_rgba[y * msize.x + x] = packed[col]
				_dim_rgba[y * msize.x + x] = packed[dim]
	var v: Vision = s.vision_of(_me())
	if v == null:
		return _with_borders(s, _base_rgba.duplicate(), PackedByteArray())
	var out := PackedInt32Array()
	out.resize(msize.x * msize.y)
	var unseen: int = _rgba8(UNSEEN)
	var vis: PackedByteArray = v.visible
	var exp: PackedByteArray = v.explored
	for i in out.size():
		if vis[i] == 1:
			out[i] = _base_rgba[i]
		elif exp[i] == 1:
			out[i] = _dim_rgba[i]
		else:
			out[i] = unseen
	return _with_borders(s, out, exp)


## Pinta las casillas del borde de cada frontera (`Frontier`) del color de su dueño: la propia entera y las demás en lo explorado.
func _with_borders(s: GameState, out: PackedInt32Array, explored: PackedByteArray) -> PackedInt32Array:
	var frontier: Frontier = Frontier.of(s, session.data, _me())
	var colors: Dictionary = {}
	var mine: int = GameState.SEATS.find(_me()) + 1
	var w: int = frontier.width
	var cells: PackedByteArray = frontier.cells
	for i in cells.size():
		var owner: int = cells[i]
		if owner == 0 or (owner != mine and not explored.is_empty() and explored[i] == 0):
			continue
		var x: int = i % w
		if (x == 0 or cells[i - 1] == owner) and (x == w - 1 or cells[i + 1] == owner) \
				and (i < w or cells[i - w] == owner) and (i + w >= cells.size() or cells[i + w] == owner):
			continue
		if not colors.has(owner):
			colors[owner] = _rgba8(_team(GameState.SEATS[owner - 1]))
		out[i] = colors[owner]
	return out


## Entero RGBA8 de un color convertido exactamente como lo hace `Image.set_pixel`.
static func _rgba8(col: Color) -> int:
	var one := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	one.set_pixel(0, 0, col)
	return one.get_data().decode_u32(0)


## Color del bioma de una casilla (`data/biomes.json`); sin datos, el de la hierba.
func _biome_color(biome_index: int) -> Color:
	if session == null or session.data == null:
		return GRASS
	if _biome_colors.is_empty():
		for id: String in session.data.biome_ids():
			_biome_colors.append(Color.html(String(session.data.biome(id).get("color", "#3d6133"))))
	if biome_index < 0 or biome_index >= _biome_colors.size():
		return GRASS
	return _biome_colors[biome_index]


func _terrain_color(s: GameState, c: Vector2i) -> Color:
	var v: Vision = s.vision_of(_me())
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
	var v: Vision = s.vision_of(_me())
	# Con niebla, recursos y edificios salen de la memoria del jugador (lo visto la última vez), no del estado real: así
	# no se delata que algo recordado ya ha cambiado, se ha agotado o se ha destruido fuera de su vista.
	if v == null:
		for r: ResourceNode in s.resources.values():
			_plot(img, rect, msize, Vector2(r.pos) + Vector2(0.5, 0.5), RESOURCE_COLORS.get(r.type, Color.WHITE), 0)
		for b: Building in s.buildings.values():
			_plot_building(img, rect, msize, _holder(b.id, b.owner), b.origin, b.size, b.complete)
	else:
		for id in v.seen_resources:
			var sr: Dictionary = v.seen_resources[id]
			_plot(img, rect, msize, Vector2(sr["pos"]) + Vector2(0.5, 0.5), RESOURCE_COLORS.get(sr["type"], Color.WHITE), 0)
		for b: Building in s.buildings.values(): # lo propio, siempre como está: también la obra recién colocada
			if b.owner == _me():
				_plot_building(img, rect, msize, _holder(b.id, b.owner), b.origin, b.size, b.complete)
		for id in v.seen_buildings:
			var sb: Dictionary = v.seen_buildings[id]
			if String(sb.get("owner", Unit.OWNER_PLAYER)) == _me():
				continue
			_plot_building(img, rect, msize, _holder(int(id), String(sb.get("owner", Unit.OWNER_PLAYER))), sb["origin"], sb["size"],
				bool(sb["complete"]))
	for id in s.units:
		var u: Unit = s.units[id]
		if v != null and not v.is_visible(u.pos):
			continue
		if u.dead:
			continue
		var ucol: Color = _team(u.owner).lightened(0.35)
		_plot(img, rect, msize, Vector2(u.pos) + Vector2(0.5, 0.5), ucol, 0)


## Dueño del que se pinta un edificio: un recurso raro ocupado, del color de quien lo tiene.
func _holder(id: int, owner: String) -> String:
	if owner != Unit.OWNER_NEUTRAL or not session.state.buildings.has(id):
		return owner
	var who: String = Rares.holder_seen(session.state, session.state.buildings[id], _me())
	return who if who != "" else owner


func _plot_building(img: Image, rect: Rect2, msize: Vector2i, owner: String, origin: Vector2i, bsize: Vector2i,
		complete: bool) -> void:
	var team: Color = POST_COLOR if owner == Unit.OWNER_NEUTRAL else _team(owner)
	var col: Color = team if complete else team.darkened(0.4)
	_plot(img, rect, msize, Vector2(origin) + Vector2(bsize) * 0.5, col, 1)


## Jugador de la pantalla (#230): su niebla es la que se dibuja.
func _me() -> String:
	return session.me if session != null else Unit.OWNER_PLAYER


func _team(owner: String) -> Color:
	return view.team_color(owner) if view != null else IsoMapView.TEAM_COLOR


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
	for site in view.work_sites: # dónde recogen el recurso elegido en el panel
		var at: Vector2 = Vector2(site["cell"]) + Vector2(site["size"]) * 0.5
		draw_arc(MinimapMath.point_to_minimap(at, _map_size(), _rect()), 4.0, 0.0, TAU, 16, Color(1.0, 0.9, 0.3), 1.5)
	for cell in alerts:
		var at: Vector2 = MinimapMath.point_to_minimap(Vector2(cell) + Vector2(0.5, 0.5), _map_size(), _rect())
		var beat: float = absf(sin(_alert_time * PI)) * 5.0 if _alert_time < ALERT_PULSE else 0.0
		draw_arc(at, 5.0 + beat, 0.0, TAU, 20, ALERT_COLOR, 1.5)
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
