class_name FogLayer
extends TileMapLayer
## Capa de niebla de guerra (spec 007): negro para lo nunca visto y oscurecido para lo explorado.
## Los tiles son rombos planos generados en código; la máscara de los 4 vecinos cardinales
## (como `ArtVariation.shore_mask`) suaviza la frontera con la casilla menos cubierta.
## Solo lee `Vision`; se reescribe únicamente cuando cambia el estado de las casillas.

const TILE_SIZE := Vector2i(64, 32)
const MASKS := 16
const NONE := -1
## Columnas del atlas: negro 0..15, oscurecido 16..31.
const DIM_BASE := MASKS
const BLACK_COLOR := Color(0, 0, 0, 1.0)
const DIM_COLOR := Color(0, 0, 0, 0.45)

## Estado pintado de cada casilla (`Vision.UNSEEN|EXPLORED|VISIBLE`); evita reescribir lo igual.
var _painted: PackedByteArray = PackedByteArray()
var _painted_mask: PackedByteArray = PackedByteArray()
var _width: int = 0
var _height: int = 0


func _init() -> void:
	tile_set = build_tile_set()


## Clave de la hoja de arte de la niebla (32 fotogramas: negro 0..15, oscurecido 16..31).
const ART_KEY := "terrain/fog"


## Atlas generado: 16 máscaras de negro y 16 de oscurecido.
static func build_tile_set() -> TileSet:
	var img := Image.create(TILE_SIZE.x * MASKS * 2, TILE_SIZE.y, false, Image.FORMAT_RGBA8)
	for m in MASKS:
		img.blit_rect(make_tile(BLACK_COLOR, m), Rect2i(Vector2i.ZERO, TILE_SIZE), Vector2i(TILE_SIZE.x * m, 0))
		img.blit_rect(make_tile(DIM_COLOR, m), Rect2i(Vector2i.ZERO, TILE_SIZE), Vector2i(TILE_SIZE.x * (DIM_BASE + m), 0))
	return tile_set_from_texture(ImageTexture.create_from_image(img))


## TileSet con las 32 columnas del atlas (negro 0..15, oscurecido 16..31) tomadas de `tex`.
static func tile_set_from_texture(tex: Texture2D) -> TileSet:
	var ts := TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	ts.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	ts.tile_size = TILE_SIZE
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = TILE_SIZE
	for i in MASKS * 2:
		src.create_tile(Vector2i(i, 0))
	ts.add_source(src, 0)
	return ts


## ¿Trae el catálogo una hoja de niebla utilizable (32 fotogramas de 64×32 y la imagen presente)?
static func art_usable(art: ArtCatalog) -> bool:
	if art == null or not art.has_entry(ART_KEY):
		return false
	var e: Dictionary = art.get_entry(ART_KEY)
	return int(e["frames"]) == MASKS * 2 and Vector2i(int(e["frame_size"][0]), int(e["frame_size"][1])) == TILE_SIZE \
			and art.get_texture(ART_KEY) != null


## Usa la hoja de arte de la niebla si existe; si no, conserva los tonos planos generados en código.
## Devuelve true si se ha cambiado a la hoja.
func use_art(art: ArtCatalog) -> bool:
	if not art_usable(art):
		return false
	tile_set = tile_set_from_texture(art.get_texture(ART_KEY))
	_painted = PackedByteArray()  # fuerza repintar con el nuevo atlas
	return true


## Rombo plano de color `col`; hacia cada lado marcado en `mask` la opacidad baja a la mitad.
static func make_tile(col: Color, mask: int) -> Image:
	var img := Image.create(TILE_SIZE.x, TILE_SIZE.y, false, Image.FORMAT_RGBA8)
	var hw: float = TILE_SIZE.x / 2.0
	var hh: float = TILE_SIZE.y / 2.0
	for py in TILE_SIZE.y:
		for px in TILE_SIZE.x:
			var u: float = (px + 0.5 - hw) / hw
			var v: float = (py + 0.5 - hh) / hh
			if absf(u) + absf(v) > 1.0:
				continue
			var a: float = col.a
			if absf(u) + absf(v) > 0.5:
				if (u >= 0.0 and v >= 0.0 and mask & ArtVariation.SHORE_SE) \
						or (u < 0.0 and v >= 0.0 and mask & ArtVariation.SHORE_SW) \
						or (u < 0.0 and v < 0.0 and mask & ArtVariation.SHORE_NW) \
						or (u >= 0.0 and v < 0.0 and mask & ArtVariation.SHORE_NE):
					a *= 0.5
			img.set_pixel(px, py, Color(col.r, col.g, col.b, a))
	return img


## Máscara de una casilla: bit activo por cada vecino cardinal menos cubierto que ella. Lo nunca visto no suaviza su
## frontera: su niebla es opaca (si se transparentara dejaría ver el suelo real de una casilla no explorada).
static func neighbor_mask(vision: Vision, p: Vector2i) -> int:
	var mine: int = vision.cell_state(p)
	if mine == Vision.UNSEEN:
		return 0
	var mask: int = 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	for i in dirs.size():
		var q: Vector2i = p + dirs[i]
		if vision.in_bounds(q) and vision.cell_state(q) > mine:
			mask |= 1 << i
	return mask


## Columna del atlas para el estado y la máscara, o NONE si la casilla está visible.
static func atlas_column(state: int, mask: int) -> int:
	match state:
		Vision.UNSEEN:
			return mask
		Vision.EXPLORED:
			return DIM_BASE + mask
	return NONE


## Actualiza solo las casillas cuyo estado (o el de sus vecinas) ha cambiado.
func update_from(vision: Vision) -> void:
	if vision == null:
		clear()
		_painted = PackedByteArray()
		return
	if _width != vision.width or _height != vision.height or _painted.is_empty():
		clear()
		_width = vision.width
		_height = vision.height
		_painted.resize(_width * _height)
		_painted.fill(255)
		_painted_mask.resize(_width * _height)
		_painted_mask.fill(255)
	# Estado de cada casilla de una vez (como Vision.cell_state): así la máscara de vecinos se lee por
	# índice, sin llamadas por casilla.
	var states := PackedByteArray()
	states.resize(_width * _height)
	var vis: PackedByteArray = vision.visible
	var exp: PackedByteArray = vision.explored
	for i in states.size():
		states[i] = Vision.VISIBLE if vis[i] == 1 else (Vision.EXPLORED if exp[i] == 1 else Vision.UNSEEN)
	for y in _height:
		for x in _width:
			var i: int = y * _width + x
			var st: int = states[i]
			# Misma máscara que neighbor_mask: bit por vecino cardinal (+x, +y, -x, -y) más visible; la niebla de
			# lo nunca visto siempre es opaca (máscara 0).
			var mask: int = 0
			if st != Vision.UNSEEN:
				if x + 1 < _width and states[i + 1] > st:
					mask |= 1
				if y + 1 < _height and states[i + _width] > st:
					mask |= 2
				if x > 0 and states[i - 1] > st:
					mask |= 4
				if y > 0 and states[i - _width] > st:
					mask |= 8
			if _painted[i] == st and _painted_mask[i] == mask:
				continue
			_painted[i] = st
			_painted_mask[i] = mask
			var p := Vector2i(x, y)
			var col: int = atlas_column(st, mask)
			if col == NONE:
				erase_cell(p)
			else:
				set_cell(p, 0, Vector2i(col, 0))
