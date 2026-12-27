class_name GroundLayer
extends Node2D
## Suelo del mapa y niebla de guerra en un solo dibujo (`ground.gdshader`). Recibe el mapa, lo explorado y las casillas de
## tierra pisada, y guarda un píxel por casilla. De lo no explorado solo guarda que no se conoce: ni su terreno ni lo que
## asoma por el borde llega nunca al dibujo.

const SHADER := preload("res://src/ui/art/ground.gdshader")
const TILE_SIZE := Vector2i(64, 32)
## Suelos en el orden que espera el shader. Clave del catálogo: `ground/<nombre>`.
const GROUNDS: Array[String] = ["hierba", "tierra", "arena", "nieve", "bosque", "roca", "lecho", "agua"]
const DIRT := 1
const UNKNOWN := 255
const OF_TERRAIN := {
	GameMap.TERRAIN_GRASS: 0, GameMap.TERRAIN_SAND: 2, GameMap.TERRAIN_SNOW: 3, GameMap.TERRAIN_LEAF: 4,
	GameMap.TERRAIN_MOUNTAIN: 5, GameMap.TERRAIN_FORD: 6, GameMap.TERRAIN_WATER: 7,
}
## Casillas de agua desde la orilla hasta el azul más oscuro.
const DEEP_AT := 4
## Lado de la textura de azar y lo que se corre el dibujo en cada canal.
const NOISE := 256
const SHIFTS: Array[int] = [0, 41, 17, 51]
const LIGHT := {Vision.UNSEEN: 0, Vision.EXPLORED: 132, Vision.VISIBLE: 255}

var _size := Vector2i.ZERO
## Un píxel por casilla: suelo, profundidad y luz (ver el shader).
var _cells := PackedByteArray()
var _texture: ImageTexture = null


## Prepara los suelos. `origin` es el centro de la casilla (0, 0).
func setup(art: ArtCatalog, origin: Vector2) -> void:
	var images: Array[Image] = []
	for g in GROUNDS:
		var img: Image = art.get_texture("ground/" + g).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGB8)
		img.generate_mipmaps()
		images.append(img)
	var layers := Texture2DArray.new()
	layers.create_from_images(images)
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("suelos", layers)
	m.set_shader_parameter("azar", ImageTexture.create_from_image(noise()))
	m.set_shader_parameter("origen", origin)
	material = m


## Azar que usa el shader para que las orillas y la niebla serpenteen: un valor por punto y, en los otros tres canales, el mismo
## dibujo corrido, que hace de azar distinto.
static func noise() -> Image:
	var values := PackedByteArray()
	values.resize(NOISE * NOISE)
	for y in NOISE:
		var py: float = fmod(y * 0.1137, 1.0)
		for x in NOISE:
			var px: float = fmod(x * 0.1031, 1.0)
			var d: float = px * (py + 33.33) + py * (px + 33.33)
			values[y * NOISE + x] = int(fmod((px + py + d * 2.0) * (px + d) * 17.0, 1.0) * 255.0)
	var data := PackedByteArray()
	data.resize(NOISE * NOISE * 4)
	for i in NOISE * NOISE:
		var x: int = i % NOISE
		@warning_ignore("integer_division")
		var y: int = i / NOISE
		for c in 4:
			data[i * 4 + c] = values[(y + SHIFTS[c]) % NOISE * NOISE + (x + SHIFTS[c]) % NOISE]
	return Image.create_from_data(NOISE, NOISE, false, Image.FORMAT_RGBA8, data)


func clear() -> void:
	_size = Vector2i.ZERO
	_cells = PackedByteArray()
	queue_redraw()


## Suelo dibujado en una casilla (índice de `GROUNDS`), o `UNKNOWN` si no se ha explorado.
func ground_at(p: Vector2i) -> int:
	if p.x < 0 or p.y < 0 or p.x >= _size.x or p.y >= _size.y:
		return UNKNOWN
	return _cells[(p.y * _size.x + p.x) * 3]


## Actualiza el suelo y dice si ha cambiado. `vision` null (partidas sin niebla) lo enseña todo; `dirt` son las casillas de tierra pisada.
func update_from(map: GameMap, vision: Vision, dirt: Dictionary) -> bool:
	var cells: PackedByteArray = build_cells(map, vision, dirt)
	if cells == _cells and _size == Vector2i(map.width, map.height):
		return false
	var resized: bool = _size != Vector2i(map.width, map.height)
	_cells = cells
	_size = Vector2i(map.width, map.height)
	var img := Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGB8, _cells)
	if _texture == null or resized:
		_texture = ImageTexture.create_from_image(img)
		if material != null:
			(material as ShaderMaterial).set_shader_parameter("casillas", _texture)
			(material as ShaderMaterial).set_shader_parameter("tam", Vector2(_size))
		queue_redraw()
	else:
		_texture.update(img)
	return true


## Enseña como visibles las casillas `opened` (índices), con el suelo que tienen en `target` (`build_cells`). Es lo que se hace
## mientras se anima el turno: rehacer el mapa entero a cada paso se notaría.
func open(opened: PackedInt32Array, target: PackedByteArray) -> void:
	if target.size() != _cells.size() or _texture == null:
		return
	for i in opened:
		_cells[i * 3] = target[i * 3]
		_cells[i * 3 + 1] = target[i * 3 + 1]
		_cells[i * 3 + 2] = LIGHT[Vision.VISIBLE]
	_texture.update(Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGB8, _cells))


## Tres bytes por casilla: suelo, profundidad del agua y luz.
static func build_cells(map: GameMap, vision: Vision, dirt: Dictionary) -> PackedByteArray:
	var w: int = map.width
	var n: int = w * map.height
	var out := PackedByteArray()
	out.resize(n * 3)
	var deep: int = OF_TERRAIN[GameMap.TERRAIN_WATER]
	var shore := PackedInt32Array() # agua que toca tierra conocida
	for i in n:
		var state: int = Vision.VISIBLE
		if vision != null:
			state = Vision.VISIBLE if vision.visible[i] == 1 else (Vision.EXPLORED if vision.explored[i] == 1 else Vision.UNSEEN)
		if state == Vision.UNSEEN:
			out[i * 3] = UNKNOWN
			continue
		out[i * 3] = int(OF_TERRAIN.get(map.terrain[i], 0))
		out[i * 3 + 2] = LIGHT[state]
	for p: Vector2i in dirt:
		var i: int = p.y * w + p.x
		if map.in_bounds(p) and out[i * 3] != UNKNOWN and out[i * 3] != deep:
			out[i * 3] = DIRT
	# Profundidad: casillas hasta la tierra conocida más cercana, por capas desde la orilla.
	var level: PackedInt32Array = PackedInt32Array()
	level.resize(n)
	level.fill(-1)
	for i in n:
		if out[i * 3] != deep and out[i * 3] != UNKNOWN:
			level[i] = 0
			shore.append(i)
	for d in range(1, DEEP_AT):
		var next := PackedInt32Array()
		for i in shore:
			var x: int = i % w
			for j: int in [i + 1 if x + 1 < w else -1, i - 1 if x > 0 else -1, i + w, i - w]:
				if j >= 0 and j < n and level[j] < 0 and out[j * 3] == deep:
					level[j] = d
					next.append(j)
		shore = next
	for i in n:
		if out[i * 3] == deep:
			out[i * 3 + 1] = 255 if level[i] < 0 else int(255.0 * (level[i] - 1) / (DEEP_AT - 1))
	return out


func _draw() -> void:
	if _size == Vector2i.ZERO or material == null:
		return
	var half := Vector2(TILE_SIZE) / 2.0
	var o: Vector2 = (material as ShaderMaterial).get_shader_parameter("origen")
	var left: float = -(_size.y + 1) * half.x
	var right: float = (_size.x + 1) * half.x
	draw_rect(Rect2(o + Vector2(left, -half.y * 2.0), Vector2(right - left, (_size.x + _size.y + 2) * half.y)), Color.WHITE)
