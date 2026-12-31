class_name DepthLayer
extends Node2D
## Lo que hay sobre el suelo, ordenado de fondo a frente (FR-012). Se reparte en filas por la altura (y) a la que pisa cada cosa:
## - Los recursos y las montañas se quedan dibujados y solo se rehace la fila de lo que cambia. Con el mapa entero a la vista son
##   miles: volver a dibujarlos en cada fotograma es lo que más costaba.
## - Edificios y unidades se dibujan de nuevo cada vez (`begin`, `row`, `finish`), entre las filas de los recursos.

## Ancho (px) de los trozos de cada fila: los que quedan fuera de la pantalla no se dibujan.
const CHUNK := 1024.0
## Lado (px) de las cuadrículas en las que se busca qué recurso tapa a una unidad.
const BUCKET := 128.0
const UNDER := -1
const OVER := 1 << 20

var view: IsoMapView
var atlas: PropAtlas = null
var _props: Dictionary = {} # id del recurso, o casilla de la montaña -> _Prop
var _rows: Dictionary = {} # Vector2i(altura, trozo) -> {_Prop: true}
var _row_items: Dictionary = {} # Vector2i(altura, trozo) -> RID
var _dirty: Dictionary = {}
var _by_cell: Dictionary = {} # casilla -> [_Prop, ...]
var _buckets: Dictionary = {} # Vector2i -> {_Prop: true}
var _seed: int = 0
var _pass: int = 0
var _pool: Array[RID] = []
var _used: int = 0
var _last_used: int = 0
var _row_y: int = 0


class _Prop:
	var row: Vector2i
	var pos: Vector2
	var cell: Vector2i
	var type: String
	var remaining: int # lo que le queda o, en una montaña, cuál de sus dibujos
	var lit: bool
	var sprite: Array
	var body: Rect2 # lo que tapa
	var seen: int # última pasada de `sync` en la que seguía ahí


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for item: RID in _pool + _row_items.values():
			RenderingServer.free_rid(item)


## Lo quita todo (otro mapa).
func clear() -> void:
	for key: Vector2i in _row_items:
		RenderingServer.canvas_item_clear(_row_items[key])
	_props.clear()
	_rows.clear()
	_dirty.clear()
	_by_cell.clear()
	_buckets.clear()


## Pone al día los recursos y las montañas con lo que enseña la vista. Solo redibuja las filas en las que algo ha cambiado.
func sync() -> void:
	if atlas == null:
		atlas = PropAtlas.build(view.art)
	var v: Vision = view._drawn_vision()
	_pass += 1
	for id: int in view._shown_resources:
		_put(id, view._shown_resources[id], v)
	for peak: Dictionary in view._peaks:
		_put(peak["pos"], peak, v)
	for key: Variant in _props.keys():
		if (_props[key] as _Prop).seen != _pass:
			_remove(key)
	_flush()


## Acaban de verse las casillas `cells` (índices): aclara lo que hay en ellas y pone lo que no se conocía.
func open(cells: PackedInt32Array, width: int) -> void:
	var v: Vision = view._drawn_vision()
	for i in cells:
		@warning_ignore("integer_division")
		for p: _Prop in _by_cell.get(Vector2i(i % width, i / width), []):
			if not p.lit:
				p.lit = true
				_dirty[p.row] = true
	for id: int in view._shown_resources:
		if not _props.has(id):
			_put(id, view._shown_resources[id], v)
	for peak: Dictionary in view._peaks:
		_put(peak["pos"], peak, v)
	_flush()


func _put(key: Variant, shown: Dictionary, v: Vision) -> void:
	var cell: Vector2i = shown["pos"]
	var lit: bool = v == null or v.is_visible(cell)
	var remaining: int = int(shown.get("variant", shown.get("remaining", 0)))
	var p: _Prop = _props.get(key)
	if p != null and p.cell == cell and p.remaining == remaining and p.type == shown["type"]:
		p.seen = _pass
		if p.lit != lit:
			p.lit = lit
			_dirty[p.row] = true
		return
	if p != null:
		_remove(key)
	var art_key: String = view.resource_key(shown)
	var sprite: Array = atlas.sprite(art_key, view.resource_frame(shown, art_key))
	if sprite.is_empty():
		return
	p = _Prop.new()
	p.seen = _pass
	p.cell = cell
	p.type = shown["type"]
	p.remaining = remaining
	p.lit = lit
	p.sprite = sprite
	p.pos = view.cell_to_world(cell) + shown.get("shift", Vector2.ZERO)
	p.body = view.art.body_rect(art_key, p.pos)
	p.row = Vector2i(floori(p.pos.y), floori(p.pos.x / CHUNK))
	_props[key] = p
	(_rows.get_or_add(p.row, {}) as Dictionary)[p] = true
	(_by_cell.get_or_add(cell, []) as Array).append(p)
	for b in _buckets_of(p.body):
		(_buckets.get_or_add(b, {}) as Dictionary)[p] = true
	_dirty[p.row] = true


func _remove(key: Variant) -> void:
	var p: _Prop = _props[key]
	_props.erase(key)
	(_rows[p.row] as Dictionary).erase(p)
	(_by_cell[p.cell] as Array).erase(p)
	for b in _buckets_of(p.body):
		(_buckets[b] as Dictionary).erase(p)
	_dirty[p.row] = true


func _flush() -> void:
	for key: Vector2i in _dirty:
		if not _row_items.has(key):
			_row_items[key] = _new_item()
			RenderingServer.canvas_item_set_draw_index(_row_items[key], key.x * 2)
		var item: RID = _row_items[key]
		RenderingServer.canvas_item_clear(item)
		var props: Array = (_rows[key] as Dictionary).keys()
		props.sort_custom(func(a: _Prop, b: _Prop) -> bool: return a.pos.x < b.pos.x)
		for p: _Prop in props:
			RenderingServer.canvas_item_add_texture_rect_region(item, Rect2((p.sprite[0] as Rect2).position + p.pos,
				(p.sprite[0] as Rect2).size), atlas.texture.get_rid(), p.sprite[1],
				Color.WHITE if p.lit else IsoMapView.REMEMBERED_TINT)
	_dirty.clear()


func _new_item() -> RID:
	var item: RID = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(item, get_canvas_item())
	return item


static func _buckets_of(area: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var a := Vector2i((area.position / BUCKET).floor())
	var b := Vector2i((area.end / BUCKET).floor())
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			out.append(Vector2i(x, y))
	return out


## ¿Hay un recurso o una montaña delante de lo que pisa a la altura `y` y ocupa `area`?
func hides(area: Rect2, y: float) -> bool:
	for b in _buckets_of(area):
		for p: _Prop in _buckets.get(b, {}):
			if p.pos.y > y and p.body.intersects(area):
				return true
	return false


## Empieza a dibujar edificios y unidades.
func begin() -> void:
	_used = 0
	_row_y = -OVER


## Dónde dibujar lo que pisa a la altura `y`: por delante de los recursos de esa altura. Las alturas se piden en orden; `UNDER` es
## debajo de todo y `OVER`, encima.
func row(y: float) -> RID:
	var at: int = floori(y)
	if _used == 0 or at != _row_y:
		_row_y = at
		if _used == _pool.size():
			_pool.append(_new_item())
		RenderingServer.canvas_item_clear(_pool[_used])
		RenderingServer.canvas_item_set_draw_index(_pool[_used], at * 2 + 1)
		_used += 1
	return _pool[_used - 1]


## Acaba: borra lo que sobra de la vez anterior.
func finish() -> void:
	for i in range(_used, _last_used):
		RenderingServer.canvas_item_clear(_pool[i])
	_last_used = _used
