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
## Lo nunca visto: un gris azulado muy oscuro, opaco, no negro puro.
const BLACK_COLOR := Color(0.09, 0.10, 0.14, 1.0)
const DIM_COLOR := Color(0, 0, 0, 0.45)

## Estado pintado de cada casilla (`Vision.UNSEEN|EXPLORED|VISIBLE`); evita reescribir lo igual.
var _painted: PackedByteArray = PackedByteArray()
var _painted_mask: PackedByteArray = PackedByteArray()
var _width: int = 0
var _height: int = 0
## Relieve (#210): la niebla de una casilla elevada sube con ella. Esta capa es la del llano; las colinas tienen la suya
## (altura -> capa).
var _level_layers: Dictionary = {}
## Casillas repintadas en la última `update_from` (la vista usa esto para ocultar el arte de las rampas no vistas).
var repainted: Array[Vector2i] = []


func _init() -> void:
	tile_set = build_tile_set()
	for h in range(1, ReliefShape.MAX_LEVEL + 1):
		var lv := TileMapLayer.new()
		lv.tile_set = tile_set
		lv.position = ReliefShape.lift(h)
		add_child(lv)
		_level_layers[h] = lv


## Capa que lleva la niebla de las casillas de la altura `h`.
func _layer_at(h: int) -> TileMapLayer:
	return self if h <= 0 else _level_layers[mini(h, ReliefShape.MAX_LEVEL)]


func _clear_all() -> void:
	clear()
	for l: TileMapLayer in _level_layers.values():
		l.clear()


## Losa de negro macizo (fuente 1 del TileSet): el rombo de la casilla ensanchado `SOLID_PAD` píxeles por lado.
const SOLID_PAD := 2
const SOLID_SIZE := Vector2i(TILE_SIZE.x + 2 * SOLID_PAD, TILE_SIZE.y + 2 * SOLID_PAD)
static var SOLID_TEXTURE: Texture2D = _make_solid_texture()


static func _make_solid_texture() -> Texture2D:
	var img := Image.create(SOLID_SIZE.x, SOLID_SIZE.y, false, Image.FORMAT_RGBA8)
	var hw: float = TILE_SIZE.x / 2.0
	var hh: float = TILE_SIZE.y / 2.0
	for py in SOLID_SIZE.y:
		for px in SOLID_SIZE.x:
			var u: float = (px + 0.5 - SOLID_SIZE.x / 2.0) / hw
			var v: float = (py + 0.5 - SOLID_SIZE.y / 2.0) / hh
			if absf(u) + absf(v) <= 1.0 + 2.0 * SOLID_PAD / hw:
				img.set_pixel(px, py, BLACK_COLOR)
	return ImageTexture.create_from_image(img)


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
	# Fuente 1: negro macizo y un píxel más ancho que el rombo, para lo nunca visto. Así no se cuela el terreno ni el fondo por
	# las juntas entre losas (la rejilla de colores que se veía en la niebla).
	var solid := TileSetAtlasSource.new()
	solid.texture = SOLID_TEXTURE
	solid.texture_region_size = SOLID_SIZE
	solid.create_tile(Vector2i.ZERO)
	ts.add_source(solid, 1)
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
	for l: TileMapLayer in _level_layers.values():
		l.tile_set = tile_set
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


## Máscara de una casilla: bit activo por cada vecino cardinal menos cubierto que ella.
static func neighbor_mask(vision: Vision, p: Vector2i) -> int:
	var mine: int = vision.cell_state(p)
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
			# Lo nunca visto es negro opaco sin degradado en la frontera: no deja ver nada del terreno de debajo.
			return 0
		Vision.EXPLORED:
			return DIM_BASE + mask
	return NONE


## Actualiza solo las casillas cuyo estado (o el de sus vecinas) ha cambiado.
func update_from(vision: Vision, map: GameMap = null) -> void:
	if vision == null:
		_clear_all()
		_painted = PackedByteArray()
		return
	repainted.clear()
	if _width != vision.width or _height != vision.height or _painted.is_empty():
		_clear_all()
		_width = vision.width
		_height = vision.height
		_painted.resize(_width * _height)
		_painted.fill(255)
		_painted_mask.resize(_width * _height)
		_painted_mask.fill(255)
	for y in _height:
		for x in _width:
			var p := Vector2i(x, y)
			var st: int = vision.cell_state(p)
			var mask: int = neighbor_mask(vision, p)
			var i: int = y * _width + x
			if _painted[i] == st and _painted_mask[i] == mask:
				continue
			_painted[i] = st
			_painted_mask[i] = mask
			var col: int = atlas_column(st, mask)
			var lv: int = map.get_elevation(p) if map != null else 0
			var layer_here: TileMapLayer = _layer_at(lv)
			var is_ramp: bool = map != null and lv < ReliefShape.MAX_LEVEL and map.get_ramp(p) > 0
			repainted.append(p)
			if is_ramp:
				_layer_at(lv + 1).erase_cell(p)
			if is_ramp and st == Vision.EXPLORED:
				# Una rampa recordada no lleva velo: se oscurece su propio arte (`IsoMapView._set_ramp`), igual que
				# el velo y sin doble capa que la delate.
				layer_here.erase_cell(p)
				continue
			# Lo no visto es un rombo plano también en las rampas (sin arte de rampa debajo: ver `IsoMapView`),
			# así que la niebla no delata dónde hay una.
			if col == NONE:
				layer_here.erase_cell(p)
			elif st == Vision.UNSEEN:
				layer_here.set_cell(p, 1, Vector2i.ZERO)
			else:
				layer_here.set_cell(p, 0, Vector2i(col, 0))
			# En una colina la casilla sube y deja su sitio del llano sin suelo (asoma el fondo gris): se tapa también.
			if lv > 0:
				if st == Vision.UNSEEN:
					set_cell(p, 1, Vector2i.ZERO)
				else:
					erase_cell(p)
