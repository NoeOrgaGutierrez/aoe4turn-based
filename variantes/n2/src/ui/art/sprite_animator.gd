class_name SpriteAnimator
extends Sprite2D
## Reproduce una hoja del catálogo: filas = direcciones, columnas = fotogramas.

## Orden de las 8 direcciones (fila de la hoja).
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
]

var catalog: ArtCatalog
var key: String = ""
var direction: int = 0
var speed: float = 1.0
var finished: bool = false
var _entry: Dictionary = {}
var _time: float = 0.0
var _frames: int = 1


## Fila de la hoja para un vector de movimiento (signo de cada eje); 0 si es cero.
static func direction_index(v: Vector2i) -> int:
	var s := Vector2i(signi(v.x), signi(v.y))
	var i: int = DIRECTIONS.find(s)
	return maxi(i, 0)


func play(art_key: String, dir: int = 0, play_speed: float = 1.0) -> void:
	if catalog == null:
		catalog = ArtCatalog.load_default()
	_entry = catalog.get_entry(art_key)
	if _entry.is_empty():
		return
	key = art_key
	speed = play_speed
	_frames = int(_entry["frames"])
	var dirs: int = int(_entry["directions"])
	direction = clampi(dir, 0, dirs - 1) if dirs > 1 else 0
	_time = 0.0
	finished = false
	texture = catalog.get_texture(art_key)
	var fs: Array = _entry["frame_size"]
	region_enabled = true
	offset = Vector2(fs[0] / 2.0 - float(_entry["anchor"][0]), fs[1] / 2.0 - float(_entry["anchor"][1]))
	_apply_frame()


## Fotograma actual para un tiempo dado (0 si la animación no avanza).
func frame_at(t: float) -> int:
	if _entry.is_empty() or _frames <= 1:
		return 0
	var f: int = int(floor(t * float(_entry["fps"]) * speed))
	if bool(_entry["loop"]):
		return f % _frames
	return mini(f, _frames - 1)


func advance(delta: float) -> void:
	if _entry.is_empty():
		return
	_time += delta
	if not bool(_entry["loop"]) and int(floor(_time * float(_entry["fps"]) * speed)) >= _frames - 1:
		finished = true
	_apply_frame()


func _process(delta: float) -> void:
	advance(delta)


func _apply_frame() -> void:
	var fs: Array = _entry["frame_size"]
	region_rect = Rect2(frame_at(_time) * fs[0], direction * fs[1], fs[0], fs[1])
