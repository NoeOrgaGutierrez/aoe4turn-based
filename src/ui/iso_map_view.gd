class_name IsoMapView
extends Node2D
## Vista isométrica del estado (solo lectura). La lógica usa casillas cuadradas;
## aquí se proyectan con TileMapLayer (TILE_SHAPE_ISOMETRIC).

const TILE_SIZE := Vector2i(64, 32)
const ATLAS_GRASS := Vector2i(0, 0)
const ATLAS_WATER := Vector2i(1, 0)

const RESOURCE_COLORS := {
	"wood": Color(0.1, 0.45, 0.15),
	"food": Color(0.8, 0.2, 0.35),
	"gold": Color(0.95, 0.8, 0.2),
	"stone": Color(0.6, 0.6, 0.65),
}

## Segundos por casilla al animar un movimiento (4 casillas = 1 s, SC-003: < 2 s).
const STEP_TIME := 0.25

signal animation_finished

var layer: TileMapLayer
var drawer: _EntityDrawer
var session: GameSession = null
var selected_ids: Array[int] = []
var preview_unit_id: int = -1
var preview_cells: Array[Vector2i] = []
var preview_turns: int = 0
# unit_id -> Array[Vector2] con los puntos del mundo a recorrer durante la animación.
var _anim: Dictionary = {}
var _anim_time: float = 0.0


func _ready() -> void:
	layer = TileMapLayer.new()
	layer.tile_set = _build_tile_set()
	add_child(layer)
	drawer = _EntityDrawer.new()
	drawer.view = self
	add_child(drawer)
	set_process(false)


func bind(game_session: GameSession) -> void:
	session = game_session
	session.state_changed.connect(refresh)
	session.turn_resolved.connect(_on_turn_resolved)
	refresh()


func set_selection(ids: Array[int]) -> void:
	selected_ids = ids.duplicate()
	drawer.queue_redraw()


## Ruta prevista del aldeano `unit_id` (FR-007). `cells` vacío la oculta.
func set_preview(unit_id: int, cells: Array[Vector2i], turns: int) -> void:
	preview_unit_id = unit_id
	preview_cells = cells.duplicate()
	preview_turns = turns
	drawer.queue_redraw()


## Posición en pantalla de la unidad (con animación en curso si la hay).
func unit_world_pos(u: Unit) -> Vector2:
	if _anim.has(u.id):
		var pts: Array = _anim[u.id]
		var f: float = minf(_anim_time / STEP_TIME, float(pts.size() - 1))
		var i: int = int(f)
		if i >= pts.size() - 1:
			return pts[pts.size() - 1]
		return (pts[i] as Vector2).lerp(pts[i + 1], f - i)
	return cell_to_world(u.pos)


func _on_turn_resolved(events: Array[Dictionary]) -> void:
	_anim.clear()
	_anim_time = 0.0
	for ev in events:
		if ev["type"] != "moved":
			continue
		var pts: Array = [cell_to_world(ev["from"])]
		for c: Vector2i in ev["path"]:
			pts.append(cell_to_world(c))
		_anim[ev["unit_id"]] = pts
	if _anim.is_empty():
		animation_finished.emit.call_deferred()
	else:
		set_process(true)


func _process(delta: float) -> void:
	_anim_time += delta
	var longest: int = 0
	for pts: Array in _anim.values():
		longest = maxi(longest, pts.size() - 1)
	if _anim_time >= longest * STEP_TIME:
		_anim.clear()
		set_process(false)
		animation_finished.emit()
	drawer.queue_redraw()


func refresh() -> void:
	layer.clear()
	if session == null or session.state == null:
		return
	var m: GameMap = session.state.map
	for y in m.height:
		for x in m.width:
			var p := Vector2i(x, y)
			var atlas: Vector2i = ATLAS_WATER if m.get_terrain(p) == GameMap.TERRAIN_WATER else ATLAS_GRASS
			layer.set_cell(p, 0, atlas)
	drawer.queue_redraw()


func cell_to_world(p: Vector2i) -> Vector2:
	return layer.map_to_local(p)


func world_to_cell(world: Vector2) -> Vector2i:
	return layer.local_to_map(layer.to_local(world))


## Rectángulo del mapa en coordenadas del mundo (para límites de cámara).
func world_bounds() -> Rect2:
	var m: GameMap = session.state.map
	var pts: Array[Vector2] = [
		cell_to_world(Vector2i(0, 0)), cell_to_world(Vector2i(m.width - 1, 0)),
		cell_to_world(Vector2i(0, m.height - 1)), cell_to_world(Vector2i(m.width - 1, m.height - 1)),
	]
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r.grow_individual(TILE_SIZE.x / 2.0, TILE_SIZE.y / 2.0, TILE_SIZE.x / 2.0, TILE_SIZE.y / 2.0)


func _diamond(center: Vector2, half_w: float, half_h: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, -half_h), center + Vector2(half_w, 0),
		center + Vector2(0, half_h), center + Vector2(-half_w, 0)])


func _build_tile_set() -> TileSet:
	var ts := TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	ts.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	ts.tile_size = TILE_SIZE
	var img := Image.create(TILE_SIZE.x * 2, TILE_SIZE.y, false, Image.FORMAT_RGBA8)
	var colors: Array[Color] = [Color(0.36, 0.6, 0.3), Color(0.2, 0.4, 0.75)]
	for t in 2:
		var cx: float = TILE_SIZE.x * t + TILE_SIZE.x / 2.0
		var cy: float = TILE_SIZE.y / 2.0
		for y in TILE_SIZE.y:
			for x in TILE_SIZE.x:
				var px: float = TILE_SIZE.x * t + x + 0.5
				var dx: float = absf(px - cx) / (TILE_SIZE.x / 2.0)
				var dy: float = absf(y + 0.5 - cy) / (TILE_SIZE.y / 2.0)
				if dx + dy <= 1.0:
					var c: Color = colors[t]
					if dx + dy > 0.93:
						c = c.darkened(0.15)
					img.set_pixel(TILE_SIZE.x * t + x, y, c)
	var src := TileSetAtlasSource.new()
	src.texture = ImageTexture.create_from_image(img)
	src.texture_region_size = TILE_SIZE
	src.create_tile(ATLAS_GRASS)
	src.create_tile(ATLAS_WATER)
	ts.add_source(src, 0)
	return ts


## Dibuja recursos, centro urbano y aldeanos (formas provisionales propias, principio I).
class _EntityDrawer extends Node2D:
	var view: IsoMapView

	func _draw() -> void:
		if view == null or view.session == null or view.session.state == null:
			return
		var s: GameState = view.session.state
		# Orden de profundidad: de fondo (y menor de pantalla) a frente.
		var items: Array = []
		for r: ResourceNode in s.resources.values():
			items.append([view.cell_to_world(r.pos), 0, r])
		for b: Building in s.buildings.values():
			var center: Vector2 = (view.cell_to_world(b.origin) + view.cell_to_world(b.origin + b.size - Vector2i.ONE)) / 2.0
			items.append([center, 0, b])
		for u: Unit in s.units.values():
			items.append([view.unit_world_pos(u), 1, u])
		items.sort_custom(func(a: Array, c: Array) -> bool:
			if a[0].y != c[0].y:
				return a[0].y < c[0].y
			return a[1] < c[1])
		for it in items:
			var pos: Vector2 = it[0]
			var e: Object = it[2]
			if e is ResourceNode:
				_draw_resource(pos, e)
			elif e is Building:
				_draw_building(pos, e)
			else:
				_draw_unit(pos)
				if view.selected_ids.has((e as Unit).id):
					draw_polyline(view._diamond(pos, 18, 9) + PackedVector2Array([pos + Vector2(0, -9)]), Color(0.2, 1.0, 0.4), 2.0)
		_draw_preview(s)

	func _draw_preview(s: GameState) -> void:
		if view.preview_cells.is_empty() or not s.units.has(view.preview_unit_id):
			return
		var pts := PackedVector2Array([view.cell_to_world((s.units[view.preview_unit_id] as Unit).pos)])
		for c in view.preview_cells:
			pts.append(view.cell_to_world(c))
		var col := Color(1, 1, 1, 0.85)
		draw_polyline(pts, col, 2.0)
		var end: Vector2 = pts[pts.size() - 1]
		draw_circle(end, 5, col)
		var label: String = "%d turno%s" % [view.preview_turns, "" if view.preview_turns == 1 else "s"]
		draw_string(ThemeDB.fallback_font, end + Vector2(-20, -14), label, HORIZONTAL_ALIGNMENT_CENTER, 40, 14, col)

	func _draw_resource(pos: Vector2, r: ResourceNode) -> void:
		var col: Color = IsoMapView.RESOURCE_COLORS[r.type]
		match r.type:
			"wood":
				draw_rect(Rect2(pos + Vector2(-2, -4), Vector2(4, 8)), Color(0.4, 0.25, 0.1))
				draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -26), pos + Vector2(11, -4), pos + Vector2(-11, -4)]), col)
			"food":
				draw_circle(pos + Vector2(0, -4), 8, Color(0.2, 0.5, 0.2))
				draw_circle(pos + Vector2(-3, -6), 2.5, col)
				draw_circle(pos + Vector2(3, -3), 2.5, col)
			_:
				draw_colored_polygon(PackedVector2Array([pos + Vector2(-12, 2), pos + Vector2(-6, -14), pos + Vector2(6, -14), pos + Vector2(12, 2), pos + Vector2(0, 8)]), col)

	func _draw_building(pos: Vector2, b: Building) -> void:
		var hw: float = IsoMapView.TILE_SIZE.x / 2.0 * (b.size.x + b.size.y) / 2.0
		var hh: float = IsoMapView.TILE_SIZE.y / 2.0 * (b.size.x + b.size.y) / 2.0
		var base: PackedVector2Array = view._diamond(pos, hw, hh)
		draw_colored_polygon(base, Color(0.55, 0.4, 0.25))
		draw_colored_polygon(view._diamond(pos + Vector2(0, -22), hw * 0.8, hh * 0.8), Color(0.75, 0.3, 0.25))
		draw_polyline(base + PackedVector2Array([base[0]]), Color(0.2, 0.12, 0.05), 2.0)

	func _draw_unit(pos: Vector2) -> void:
		draw_circle(pos + Vector2(0, -12), 5, Color(0.95, 0.8, 0.65))
		draw_rect(Rect2(pos + Vector2(-4, -8), Vector2(8, 12)), Color(0.2, 0.35, 0.8))
