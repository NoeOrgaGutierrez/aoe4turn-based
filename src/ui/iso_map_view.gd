class_name IsoMapView
extends Node2D
## Vista isométrica del estado (solo lectura). La lógica usa casillas cuadradas;
## aquí se proyectan con TileMapLayer (TILE_SHAPE_ISOMETRIC).

const TILE_SIZE := Vector2i(64, 32)
## Atlas de terreno (fila 0): hierbas 0..2, tierra 3, agua con máscara de orilla 4..19.
const ATLAS_DIRT := Vector2i(3, 0)
const ATLAS_WATER_BASE := 4
const WATER_MASKS := 16

const RESOURCE_COLORS := {
	"wood": Color(0.1, 0.45, 0.15),
	"food": Color(0.8, 0.2, 0.35),
	"gold": Color(0.95, 0.8, 0.2),
	"stone": Color(0.6, 0.6, 0.65),
}

## Segundos por casilla al animar un movimiento (4 casillas = 1 s, SC-003: < 2 s).
const STEP_TIME := 0.25

## Segundos que se muestran los textos "+N" tras el movimiento.
const POPUP_TIME := 0.6

signal animation_finished

var layer: TileMapLayer
var art: ArtCatalog
var visual: VisualState
var drawer: _EntityDrawer
var session: GameSession = null
var selected_ids: Array[int] = []
var selected_building_id: int = -1
var preview_unit_id: int = -1
var preview_cells: Array[Vector2i] = []
var preview_turns: int = 0
var build_cells: Array[Vector2i] = []
var build_valid: bool = true
# unit_id -> Array[Vector2] con los puntos del mundo a recorrer durante la animación.
var _anim: Dictionary = {}
var _anim_time: float = 0.0
var _move_time: float = 0.0
# Recursos tal como se muestran: id -> {type, pos, remaining, amount}. Durante la animación del
# turno se conserva el estado previo; la etapa nueva se aplica al terminar (FR-010).
var _shown_resources: Dictionary = {}
# Textos flotantes de eventos gathered/deposited: {pos, text, color}.
var _popups: Array[Dictionary] = []


func _ready() -> void:
	art = ArtCatalog.load_default()
	visual = VisualState.load_default()
	# Orden de profundidad (FR-012): el dibujante ordena por la parte inferior de la huella.
	y_sort_enabled = true
	layer = TileMapLayer.new()
	layer.tile_set = _build_tile_set()
	add_child(layer)
	drawer = _EntityDrawer.new()
	drawer.view = self
	drawer.y_sort_enabled = true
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


## Edificio resaltado (-1 = ninguno).
func set_selected_building(id: int) -> void:
	selected_building_id = id
	drawer.queue_redraw()


## Ruta prevista del aldeano `unit_id` (FR-007). `cells` vacío la oculta.
func set_preview(unit_id: int, cells: Array[Vector2i], turns: int) -> void:
	preview_unit_id = unit_id
	preview_cells = cells.duplicate()
	preview_turns = turns
	drawer.queue_redraw()


## Huella 2×2 fantasma al colocar un edificio (verde si es válida, roja si no). Vacío la oculta.
func set_build_preview(cells: Array[Vector2i], valid: bool) -> void:
	build_cells = cells.duplicate()
	build_valid = valid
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
	_popups.clear()
	_anim_time = 0.0
	_move_time = 0.0
	for ev in events:
		match ev["type"]:
			"moved":
				var pts: Array = [cell_to_world(ev["from"])]
				for c: Vector2i in ev["path"]:
					pts.append(cell_to_world(c))
				_anim[ev["unit_id"]] = pts
				_move_time = maxf(_move_time, (pts.size() - 1) * STEP_TIME)
			"gathered":
				_popups.append({"pos": cell_to_world(ev["pos"]), "text": "+%d" % ev["amount"],
					"color": RESOURCE_COLORS[ev["resource_type"]].lightened(0.4)})
			"deposited":
				_popups.append({"pos": cell_to_world(ev["pos"]), "text": "%d depositado" % ev["amount"],
					"color": Color(1, 1, 1)})
			"built":
				_popups.append({"pos": cell_to_world(ev["pos"]), "text": "¡Casa terminada!",
					"color": Color(1.0, 0.9, 0.5)})
			"spawned":
				# El nacido ya está en `state.units` (seleccionable y con órdenes como los iniciales).
				_popups.append({"pos": cell_to_world(ev["pos"]), "text": "¡Nuevo aldeano!",
					"color": Color(0.6, 1.0, 0.6)})
	if _anim.is_empty() and _popups.is_empty():
		animation_finished.emit.call_deferred()
	else:
		set_process(true)


func _process(delta: float) -> void:
	_anim_time += delta
	var total: float = _move_time + (POPUP_TIME if not _popups.is_empty() else 0.0)
	if _anim_time >= total:
		_anim.clear()
		_popups.clear()
		set_process(false)
		_sync_shown_resources() # la etapa nueva del recurso se aplica al terminar el turno
		animation_finished.emit()
	drawer.queue_redraw()


func refresh() -> void:
	layer.clear()
	if session == null or session.state == null:
		return
	var m: GameMap = session.state.map
	var mines: Dictionary = {}
	for r: ResourceNode in session.state.resources.values():
		if r.type == "gold" or r.type == "stone":
			mines[r.pos] = true
	for y in m.height:
		for x in m.width:
			var p := Vector2i(x, y)
			layer.set_cell(p, 0, _terrain_atlas(m, p, mines.has(p)))
	if not is_processing():
		_sync_shown_resources()
	drawer.queue_redraw()


## Copia los recursos del estado a lo que se muestra (también al cargar: sin transición, FR-010).
func _sync_shown_resources() -> void:
	_shown_resources.clear()
	if session == null or session.state == null:
		return
	for r: ResourceNode in session.state.resources.values():
		_shown_resources[r.id] = {"type": r.type, "pos": r.pos, "remaining": r.remaining,
			"amount": session.data.resource_amount(r.type)}
	if drawer != null:
		drawer.queue_redraw()


## Tile del atlas para una casilla: agua con orilla, tierra bajo minas o hierba con variación.
func _terrain_atlas(m: GameMap, p: Vector2i, dirt: bool) -> Vector2i:
	if m.get_terrain(p) == GameMap.TERRAIN_WATER:
		return Vector2i(ATLAS_WATER_BASE + ArtVariation.shore_mask(m, p), 0)
	if dirt:
		return ATLAS_DIRT
	return Vector2i(ArtVariation.grass_variant(session.state.seed, p), 0)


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
	var cols: int = ATLAS_WATER_BASE + WATER_MASKS
	var img := Image.create(TILE_SIZE.x * cols, TILE_SIZE.y, false, Image.FORMAT_RGBA8)
	var keys: Array[String] = ["terrain/grass_0", "terrain/grass_1", "terrain/grass_2", "terrain/dirt"]
	for i in keys.size():
		_blit_sheet(img, keys[i], i, 1)
	_blit_sheet(img, "terrain/water", ATLAS_WATER_BASE, WATER_MASKS)
	var src := TileSetAtlasSource.new()
	src.texture = ImageTexture.create_from_image(img)
	src.texture_region_size = TILE_SIZE
	for i in cols:
		src.create_tile(Vector2i(i, 0))
	ts.add_source(src, 0)
	return ts


## Copia `count` fotogramas de la hoja `key` en el atlas, desde la columna `col`.
func _blit_sheet(atlas: Image, key: String, col: int, count: int) -> void:
	var tex: Texture2D = art.get_texture(key)
	if tex == null:
		return
	var sheet: Image = tex.get_image()
	sheet.convert(Image.FORMAT_RGBA8)
	atlas.blit_rect(sheet, Rect2i(0, 0, TILE_SIZE.x * count, TILE_SIZE.y), Vector2i(TILE_SIZE.x * col, 0))


## Dibuja recursos, centro urbano y aldeanos (formas provisionales propias, principio I).
class _EntityDrawer extends Node2D:
	var view: IsoMapView

	func _draw() -> void:
		if view == null or view.session == null or view.session.state == null:
			return
		var s: GameState = view.session.state
		# Orden de profundidad (FR-012): de fondo a frente según la parte inferior de la huella
		# (cuarto elemento). Los recursos salen de lo que se muestra (`_shown_resources`).
		var items: Array = []
		for id: int in view._shown_resources:
			var rs: Dictionary = view._shown_resources[id]
			var rp: Vector2 = view.cell_to_world(rs["pos"])
			items.append([rp, 0, rs, rp.y])
		# Las granjas son planas y transitables: van siempre a ras de suelo, por debajo de
		# los aldeanos y del resto de entidades (si no, el orden por y los dejaba "detrás").
		for b: Building in s.buildings.values():
			if b.kind == "farm":
				var fc: Vector2 = (view.cell_to_world(b.origin) + view.cell_to_world(b.origin + b.size - Vector2i.ONE)) / 2.0
				_draw_building(fc, b)
		for b: Building in s.buildings.values():
			if b.kind == "farm":
				continue
			var center: Vector2 = (view.cell_to_world(b.origin) + view.cell_to_world(b.origin + b.size - Vector2i.ONE)) / 2.0
			# Origen de profundidad: la casilla más baja de la huella.
			items.append([center, 0, b, view.cell_to_world(b.origin + b.size - Vector2i.ONE).y])
		for u: Unit in s.units.values():
			var up: Vector2 = view.unit_world_pos(u)
			items.append([up, 1, u, up.y])
		items.sort_custom(func(a: Array, c: Array) -> bool:
			if a[3] != c[3]:
				return a[3] < c[3]
			return a[1] < c[1])
		for it in items:
			var pos: Vector2 = it[0]
			var e: Variant = it[2]
			if e is Dictionary:
				_draw_resource(pos, e)
			elif e is Building:
				_draw_building(pos, e)
			else:
				_draw_unit(pos, e as Unit)
				if view.selected_ids.has((e as Unit).id):
					draw_polyline(view._diamond(pos, 18, 9) + PackedVector2Array([pos + Vector2(0, -9)]), Color(0.2, 1.0, 0.4), 2.0)
		_draw_preview(s)
		_draw_build_ghost()
		_draw_rally(s)
		_draw_targets(s)
		_draw_popups()

	## Marca el recurso que están recolectando los aldeanos seleccionados.
	func _draw_targets(s: GameState) -> void:
		for id in view.selected_ids:
			var u: Unit = s.units.get(id)
			if u == null or u.order == null or not u.order.is_active() or u.order.type != Order.TYPE_GATHER:
				continue
			var r: ResourceNode = s.resources.get(u.order.target_resource_id)
			if r != null:
				draw_polyline(view._diamond(view.cell_to_world(r.pos), 22, 11) \
					+ PackedVector2Array([view.cell_to_world(r.pos) + Vector2(0, -11)]), Color(1, 0.9, 0.3), 2.0)

	## Marcador del punto de reunión, solo con el edificio seleccionado.
	func _draw_rally(s: GameState) -> void:
		var b: Building = s.buildings.get(view.selected_building_id)
		if b == null or b.rally.is_empty():
			return
		var p: Vector2 = view.cell_to_world(Vector2i(int(b.rally["pos"][0]), int(b.rally["pos"][1])))
		var col := Color(0.3, 0.8, 1.0)
		draw_line(p, p + Vector2(0, -30), col, 2.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -30), p + Vector2(14, -25), p + Vector2(0, -20)]), col)

	func _draw_popups() -> void:
		if view._popups.is_empty():
			return
		var t: float = (view._anim_time - view._move_time) / IsoMapView.POPUP_TIME
		if t < 0.0:
			return
		for p in view._popups:
			var col: Color = p["color"]
			col.a = 1.0 - 0.6 * t
			draw_string(ThemeDB.fallback_font, (p["pos"] as Vector2) + Vector2(-30, -36 - 20 * t),
				p["text"], HORIZONTAL_ALIGNMENT_CENTER, 60, 14, col)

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

	## Sprite del recurso con su etapa (`VisualState.resource_stage`): columna de la hoja.
	func _draw_resource(pos: Vector2, rs: Dictionary) -> void:
		var type: String = rs["type"]
		var key: String = ArtVariation.resource_art_key(type, view.session.state.seed, rs["pos"])
		var tex: Texture2D = view.art.get_texture(key)
		if tex == null:
			return
		var e: Dictionary = view.art.get_entry(key)
		var stage: String = view.visual.resource_stage(ArtVariation.resource_stage_kind(type),
			int(rs["remaining"]), int(rs["amount"]))
		var fs: Array = e["frame_size"]
		var anchor: Array = e["anchor"]
		var frame: int = mini(int(ArtVariation.STAGE_FRAME[stage]), int(e["frames"]) - 1)
		draw_texture_rect_region(tex, Rect2(pos - Vector2(int(anchor[0]), int(anchor[1])), Vector2(int(fs[0]), int(fs[1]))),
			Rect2(frame * int(fs[0]), 0, int(fs[0]), int(fs[1])))

	func _draw_build_ghost() -> void:
		var col: Color = Color(0.3, 1.0, 0.4, 0.45) if view.build_valid else Color(1.0, 0.3, 0.3, 0.45)
		for c in view.build_cells:
			var p: Vector2 = view.cell_to_world(c)
			draw_colored_polygon(view._diamond(p, 32, 16), col)

	## Obra: base en el suelo con vigas y barra de progreso; casa terminada: paredes y tejado.
	func _draw_house(pos: Vector2, b: Building) -> void:
		var hw: float = IsoMapView.TILE_SIZE.x / 2.0 * (b.size.x + b.size.y) / 2.0
		var hh: float = IsoMapView.TILE_SIZE.y / 2.0 * (b.size.x + b.size.y) / 2.0
		var base: PackedVector2Array = view._diamond(pos, hw, hh)
		var outline := Color(0.2, 0.12, 0.05)
		if not b.complete:
			draw_colored_polygon(base, Color(0.62, 0.5, 0.35, 0.8))
			draw_polyline(base + PackedVector2Array([base[0]]), outline, 2.0)
			for i in 4:
				draw_line(base[i], base[i] + Vector2(0, -14), outline, 3.0)
			var ratio: float = float(b.progress) / float(maxi(b.effort, 1))
			var bar := Rect2(pos + Vector2(-24, -34), Vector2(48, 8))
			draw_rect(bar, Color(0, 0, 0, 0.7))
			draw_rect(Rect2(bar.position + Vector2(1, 1), Vector2(46 * ratio, 6)), Color(1.0, 0.85, 0.2))
			draw_rect(bar, Color(1, 1, 1), false, 1.0)
			draw_string(ThemeDB.fallback_font, pos + Vector2(-24, -38), "%d/%d" % [b.progress, b.effort],
				HORIZONTAL_ALIGNMENT_CENTER, 48, 12, Color(1, 1, 1))
		else:
			draw_colored_polygon(base, Color(0.78, 0.7, 0.55))
			draw_colored_polygon(PackedVector2Array([base[1], base[2], base[2] + Vector2(0, -20), base[1] + Vector2(0, -20)]), Color(0.7, 0.6, 0.45))
			draw_colored_polygon(PackedVector2Array([base[2], base[3], base[3] + Vector2(0, -20), base[2] + Vector2(0, -20)]), Color(0.6, 0.5, 0.38))
			var roof := PackedVector2Array([base[0] + Vector2(0, -20), base[1] + Vector2(0, -20), base[2] + Vector2(0, -20), base[3] + Vector2(0, -20)])
			draw_colored_polygon(roof, Color(0.65, 0.25, 0.2))
			draw_colored_polygon(PackedVector2Array([roof[0], roof[1], pos + Vector2(0, -38)]), Color(0.75, 0.3, 0.25))
			draw_colored_polygon(PackedVector2Array([roof[3], roof[2], pos + Vector2(0, -38)]), Color(0.55, 0.2, 0.18))
			draw_polyline(base + PackedVector2Array([base[0]]), outline, 2.0)
		if b.id == view.selected_building_id:
			draw_polyline(base + PackedVector2Array([base[0]]), Color(0.2, 1.0, 0.4), 3.0)

	func _draw_building(pos: Vector2, b: Building) -> void:
		if b.kind == "house" or not b.complete:
			_draw_house(pos, b) # la obra (base, vigas y barra) es igual para todos los tipos
			return
		var hw: float = IsoMapView.TILE_SIZE.x / 2.0 * (b.size.x + b.size.y) / 2.0
		var hh: float = IsoMapView.TILE_SIZE.y / 2.0 * (b.size.x + b.size.y) / 2.0
		var base: PackedVector2Array = view._diamond(pos, hw, hh)
		match b.kind:
			"farm":
				_draw_farm(pos, b, base)
				return
			"lumber_camp", "mill", "mining_camp":
				_draw_camp(pos, b, base)
				return
		draw_colored_polygon(base, Color(0.55, 0.4, 0.25))
		draw_colored_polygon(view._diamond(pos + Vector2(0, -22), hw * 0.8, hh * 0.8), Color(0.75, 0.3, 0.25))
		draw_polyline(base + PackedVector2Array([base[0]]), Color(0.2, 0.12, 0.05), 2.0)
		if b.id == view.selected_building_id:
			draw_polyline(base + PackedVector2Array([base[0]]), Color(0.2, 1.0, 0.4), 3.0)

	## Granja terminada: parcela de tierra con surcos verdes (tono propio, sin recursos externos).
	func _draw_farm(pos: Vector2, b: Building, base: PackedVector2Array) -> void:
		draw_colored_polygon(base, Color(0.45, 0.33, 0.18))
		var crop := Color(0.55, 0.7, 0.25) # libre
		if _farm_worked(b):
			crop = Color(0.85, 0.75, 0.25) # ocupada: tono dorado
		draw_colored_polygon(view._diamond(pos, IsoMapView.TILE_SIZE.x * 0.5 * b.size.x * 0.85, IsoMapView.TILE_SIZE.y * 0.5 * b.size.y * 0.85), crop)
		for i in range(-1, 2):
			var off := Vector2(i * 12.0, i * 6.0)
			draw_line(pos + off + Vector2(-14, 7), pos + off + Vector2(14, -7), Color(0.35, 0.5, 0.15), 2.0)
		draw_polyline(base + PackedVector2Array([base[0]]), Color(0.2, 0.12, 0.05), 2.0)
		if b.id == view.selected_building_id:
			draw_polyline(base + PackedVector2Array([base[0]]), Color(0.2, 1.0, 0.4), 3.0)

	func _farm_worked(b: Building) -> bool:
		if view.session == null or view.session.state == null:
			return false
		for u: Unit in view.session.state.units.values():
			if u.order != null and u.order.is_active() and u.order.type == Order.TYPE_FARM \
					and u.order.target_building_id == b.id:
				return true
		return false

	## Campamento terminado: base más baja y un emblema propio por tipo.
	func _draw_camp(pos: Vector2, b: Building, base: PackedVector2Array) -> void:
		var outline := Color(0.2, 0.12, 0.05)
		var ground := Color(0.5, 0.4, 0.28)
		match b.kind:
			"lumber_camp":
				ground = Color(0.4, 0.3, 0.18)
			"mill":
				ground = Color(0.7, 0.62, 0.35)
			"mining_camp":
				ground = Color(0.42, 0.42, 0.46)
		draw_colored_polygon(base, ground)
		match b.kind:
			"lumber_camp": # troncos apilados
				for i in 3:
					draw_rect(Rect2(pos + Vector2(-14, -4 - i * 6), Vector2(28, 5)), Color(0.55, 0.35, 0.15))
					draw_circle(pos + Vector2(14, -1.5 - i * 6), 2.5, Color(0.8, 0.65, 0.4))
			"mill": # aspas sobre una torre
				draw_rect(Rect2(pos + Vector2(-5, -26), Vector2(10, 24)), Color(0.85, 0.8, 0.65))
				var hub: Vector2 = pos + Vector2(0, -26)
				for d: Vector2 in [Vector2(14, 0), Vector2(-14, 0), Vector2(0, 14), Vector2(0, -14)]:
					draw_line(hub, hub + d, Color(0.95, 0.9, 0.5), 3.0)
			"mining_camp": # montón de mineral
				draw_colored_polygon(PackedVector2Array([pos + Vector2(-14, 0), pos + Vector2(-5, -18), pos + Vector2(6, -22), pos + Vector2(15, 0)]), Color(0.3, 0.3, 0.35))
				draw_colored_polygon(PackedVector2Array([pos + Vector2(-4, -6), pos + Vector2(2, -14), pos + Vector2(8, -6)]), Color(0.95, 0.8, 0.2))
		draw_polyline(base + PackedVector2Array([base[0]]), outline, 2.0)
		if b.id == view.selected_building_id:
			draw_polyline(base + PackedVector2Array([base[0]]), Color(0.2, 1.0, 0.4), 3.0)

	func _draw_unit(pos: Vector2, u: Unit) -> void:
		if u.carry_amount > 0:
			draw_rect(Rect2(pos + Vector2(-3, -24), Vector2(6, 6)), IsoMapView.RESOURCE_COLORS[u.carry_type])
		draw_circle(pos + Vector2(0, -12), 5, Color(0.95, 0.8, 0.65))
		draw_rect(Rect2(pos + Vector2(-4, -8), Vector2(8, 12)), Color(0.2, 0.35, 0.8))
