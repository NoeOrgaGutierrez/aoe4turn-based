class_name FogLayer
extends Node
## Niebla de guerra pintada en el propio terreno (#210). No hay capa de niebla encima: la visión se guarda en una textura
## pequeña (un píxel por casilla) y el shader del suelo (`terrain_fog.gdshader`) la lee en cada píxel, en la casilla de ese
## píxel con la altura de su capa ya descontada. Así la niebla va pegada al relieve, sin capas por altura ni rejilla, como
## hacen los juegos con relieve (0 A.D., Civ, Age of Empires).
##
## - Nunca visto: color de la oscuridad opaco. La vista lo dibuja como llano y sin rampas, así que no delata nada.
## - Explorado sin visión: el suelo más oscuro y algo apagado.
## - El borde se funde suavemente (filtrado lineal de la textura) dentro de lo conocido, nunca dentro de lo no visto.
## Solo lee `Vision`; la vista lo llama cuando cambia la visión dibujada (al acabar la animación del turno).

## Lo nunca visto: un gris azulado muy oscuro, no negro puro. También es el fondo de la vista (fuera del mapa).
const BLACK_COLOR := Color(0.09, 0.10, 0.14, 1.0)
## Brillo del suelo explorado sin visión (1 = como visible).
const EXPLORED_BRIGHTNESS := 0.55
## Cuánto se apaga el color de lo explorado (0 = nada, 1 = gris).
const EXPLORED_DESATURATION := 0.45

const SHADER := preload("res://src/ui/art/terrain_fog.gdshader")

## Casillas cuyo estado ha cambiado en la última `update_from` (la vista repinta su suelo elevado y sus rampas).
var repainted: Array[Vector2i] = []
var _image: Image
var _texture: ImageTexture
var _painted: PackedByteArray = PackedByteArray()
var _width: int = 0
var _height: int = 0
var _materials: Array[ShaderMaterial] = []


## Valor de la textura de visión para un estado: R = conocida (vista alguna vez), G = visible ahora.
static func mask_value(state: int) -> Color:
	match state:
		Vision.VISIBLE:
			return Color(1, 1, 0)
		Vision.EXPLORED:
			return Color(1, 0, 0)
	return Color(0, 0, 0)


## Textura de visión (una casilla por píxel). Nula hasta la primera `update_from`.
func mask_texture() -> Texture2D:
	return _texture


## Imagen de la textura de visión (lo que lee el shader), para comprobarla sin pantalla.
func mask_image() -> Image:
	return _image


## Material para una capa de suelo que se dibuja `lift_px` píxeles más arriba que el llano.
func make_material(lift_px: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("lift", lift_px)
	mat.set_shader_parameter("shroud_color", BLACK_COLOR)
	mat.set_shader_parameter("explored_brightness", EXPLORED_BRIGHTNESS)
	mat.set_shader_parameter("explored_desaturation", EXPLORED_DESATURATION)
	if _texture != null:
		_bind(mat)
	_materials.append(mat)
	return mat


func _bind(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("mask", _texture)
	mat.set_shader_parameter("map_size", Vector2(_width, _height))
	mat.set_shader_parameter("enabled", true)


## Escribe en la textura solo las casillas cuyo estado ha cambiado. Sin visión, todo cuenta como visible.
func update_from(vision: Vision) -> void:
	repainted.clear()
	if vision == null:
		# Sin visión (partida sin niebla): el suelo se ve tal cual.
		for mat in _materials:
			mat.set_shader_parameter("enabled", false)
		_painted = PackedByteArray()
		return
	for mat in _materials:
		mat.set_shader_parameter("enabled", true)
	if _image == null or _width != vision.width or _height != vision.height or _painted.is_empty():
		_width = vision.width
		_height = vision.height
		_image = Image.create(_width, _height, false, Image.FORMAT_RG8)
		_texture = ImageTexture.create_from_image(_image)
		_painted.resize(_width * _height)
		_painted.fill(255)
		for mat in _materials:
			_bind(mat)
	for y in _height:
		for x in _width:
			var p := Vector2i(x, y)
			var st: int = vision.cell_state(p)
			var i: int = y * _width + x
			if _painted[i] == st:
				continue
			_painted[i] = st
			_image.set_pixel(x, y, mask_value(st))
			repainted.append(p)
	if not repainted.is_empty():
		_texture.update(_image)
