extends SceneTree
## Genera SIN Blender las hojas de terreno y recursos de la US1 (determinista, sin red):
## hierbas, tierra, agua con 16 máscaras de orilla, árboles, arbusto, minas de oro y piedra.
## Registra las entradas en assets/art/catalog.json. `art/build_art.sh terrain|resources`
## las sustituye por el render de Blender cuando está disponible.
## Uso: godot --headless --script art/gen_us1.gd

const TW := 64
const TH := 32
const RW := 64
const RH := 64
const RANCHOR := Vector2i(32, 48) # centro de la casilla (suelo) dentro del fotograma
const OUTLINE := Color8(28, 22, 16, 255)
const CATALOG := "res://assets/art/catalog.json"

var _catalog: Dictionary = {}


func _init() -> void:
	var f := FileAccess.open(CATALOG, FileAccess.READ)
	if f != null:
		_catalog = JSON.parse_string(f.get_as_text())
	DirAccess.make_dir_recursive_absolute("res://assets/art/terrain")
	DirAccess.make_dir_recursive_absolute("res://assets/art/resource")
	for v in 3:
		_save_terrain("grass_%d" % v, [_tile(func(x: int, y: int) -> Color: return _grass(x, y, v))])
	_save_terrain("dirt", [_tile(func(x: int, y: int) -> Color: return _dirt(x, y))])
	var water: Array[Image] = []
	for m in 16:
		water.append(_tile(func(x: int, y: int) -> Color: return _water(x, y, m)))
	_save_terrain("water", water)
	for v in 3:
		_save_resource("tree_%d" % v, [_tree(v, 0), _tree(v, 1), _tree(v, 2), _tree(v, 3)])
	_save_resource("berry_bush", [_bush(5), _bush(3), _bush(1), _bush(0)])
	_save_resource("gold_mine", [_mine(true, 0), _mine(true, 1), _mine(true, 2), _mine(true, 3)])
	_save_resource("stone_mine", [_mine(false, 0), _mine(false, 1), _mine(false, 2), _mine(false, 3)])
	var out := FileAccess.open(CATALOG, FileAccess.WRITE)
	out.store_string(JSON.stringify(_catalog, "  ", true) + "\n")
	out.close()
	quit(0)


func _h(a: int, b: int, c: int = 0) -> int:
	var h: int = (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return (h ^ (h >> 16)) & 0x7fffffff


func _noise(x: int, y: int, salt: int) -> float:
	return float(_h(x, y, salt) % 1000) / 1000.0


func _diamond_d(x: int, y: int) -> float:
	return absf(x + 0.5 - TW / 2.0) / (TW / 2.0) + absf(y + 0.5 - TH / 2.0) / (TH / 2.0)


func _tile(shader: Callable) -> Image:
	var img := Image.create(TW, TH, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in TH:
		for x in TW:
			if _diamond_d(x, y) <= 1.0:
				img.set_pixel(x, y, shader.call(x, y))
	return img


func _grass(x: int, y: int, v: int) -> Color:
	var base := Color8(92, 140, 61)
	var n: float = _noise(x, y, 10 + v)
	var c: Color = base.darkened(0.12) if n < 0.18 else (base.lightened(0.10) if n > 0.88 else base)
	if v == 1 and _noise(x / 3, y / 2, 21) > 0.82:
		c = c.lightened(0.18) # matas claras
	if v == 2 and _noise(x / 2, y / 2, 33) < 0.14:
		c = Color8(70, 116, 48) # manchas oscuras
	return c


func _dirt(x: int, y: int) -> Color:
	var base := Color8(122, 90, 56)
	var n: float = _noise(x, y, 5)
	return base.darkened(0.15) if n < 0.2 else (base.lightened(0.12) if n > 0.85 else base)


## Agua con orilla: banda de arena/espuma en los bordes cuyo vecino lógico es tierra.
func _water(x: int, y: int, mask: int) -> Color:
	var dx: float = (x + 0.5 - TW / 2.0) / (TW / 2.0)
	var dy: float = (y + 0.5 - TH / 2.0) / (TH / 2.0)
	var d: float = absf(dx) + absf(dy)
	var edge_bit: int = 0
	if dx >= 0 and dy >= 0:
		edge_bit = 1 # SE (+x)
	elif dx < 0 and dy >= 0:
		edge_bit = 2 # SW (+y)
	elif dx < 0 and dy < 0:
		edge_bit = 4 # NW (-x)
	else:
		edge_bit = 8 # NE (-y)
	if (mask & edge_bit) != 0 and d > 0.72:
		return Color8(214, 196, 142) if d > 0.84 else Color8(176, 214, 220)
	var c := Color8(52, 106, 168)
	if _noise(x / 4, y, 7) > 0.86:
		c = c.lightened(0.2) # reflejos
	return c if _noise(x, y, 8) > 0.12 else c.darkened(0.08)


func _save_terrain(name: String, frames: Array) -> void:
	_save_sheet("terrain", name, frames, TW, TH, Vector2i(TW / 2, TH / 2), 1.0)


func _save_resource(name: String, frames: Array) -> void:
	_save_sheet("resource", name, frames, RW, RH, RANCHOR, 1.0)


func _save_sheet(category: String, name: String, frames: Array, w: int, h: int, anchor: Vector2i, fps: float) -> void:
	var sheet := Image.create(w * frames.size(), h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 0, 0))
	for i in frames.size():
		sheet.blit_rect(frames[i], Rect2i(0, 0, w, h), Vector2i(i * w, 0))
	var path := "res://assets/art/%s/%s.png" % [category, name]
	if sheet.save_png(path) != OK:
		push_error("no se pudo guardar %s" % path)
		quit(1)
	_catalog["%s/%s" % [category, name]] = {
		"sheet": path, "frame_size": [w, h], "frames": frames.size(), "directions": 1,
		"fps": fps, "loop": false, "anchor": [anchor.x, anchor.y],
	}


# ---- dibujo de sprites de recurso ----

func _canvas() -> Image:
	var img := Image.create(RW, RH, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


func _ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color, salt: int = 0) -> void:
	for y in range(maxi(0, int(cy - ry) - 1), mini(RH, int(cy + ry) + 2)):
		for x in range(maxi(0, int(cx - rx) - 1), mini(RW, int(cx + rx) + 2)):
			var nx: float = (x + 0.5 - cx) / rx
			var ny: float = (y + 0.5 - cy) / ry
			if nx * nx + ny * ny <= 1.0:
				var c: Color = col
				# luz arriba-izquierda, sombra abajo-derecha
				c = c.lightened(0.15) if (nx + ny) < -0.5 else (c.darkened(0.15) if (nx + ny) > 0.6 else c)
				if salt != 0 and _noise(x, y, salt) > 0.9:
					c = c.lightened(0.1)
				img.set_pixel(x, y, c)


func _rect(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	for y in range(maxi(0, y0), mini(RH, y1)):
		for x in range(maxi(0, x0), mini(RW, x1)):
			img.set_pixel(x, y, col)


## Contorno oscuro de 1 px alrededor de la silueta (como el contorno del render de Blender).
func _outline(img: Image) -> Image:
	var out := img.duplicate() as Image
	for y in RH:
		for x in RW:
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < RW and q.y < RH and img.get_pixel(q.x, q.y).a > 0.0:
					out.set_pixel(x, y, OUTLINE)
					break
	return out


func _shadow(img: Image, rx: float, ry: float) -> void:
	_ellipse(img, RANCHOR.x, RANCHOR.y, rx, ry, Color(0, 0, 0, 0.28))


## Árbol: tronco + copa; stage 0 lleno, 1 medio, 2 ralo, 3 tocón. 3 variantes de forma y tono.
func _tree(variant: int, stage: int) -> Image:
	var img := _canvas()
	_shadow(img, 14, 6)
	var trunk := Color8(104, 70, 38)
	if stage == 3:
		_rect(img, 29, 42, 36, 49, trunk)
		_ellipse(img, 32.5, 42, 3.5, 1.8, Color8(170, 130, 80))
		return _outline(img)
	_rect(img, 30, 30 + variant, 35, 49, trunk)
	var leaf: Color = [Color8(46, 112, 52), Color8(60, 128, 56), Color8(38, 98, 60)][variant]
	var scale: float = [1.0, 0.8, 0.55][stage]
	var rx: float = (13.0 + variant * 1.5) * scale
	var ry: float = (15.0 - variant) * scale
	_ellipse(img, 32.5, 22 + (1.0 - scale) * 8.0, rx, ry, leaf, 3)
	if stage < 2:
		_ellipse(img, 26, 26, rx * 0.55, ry * 0.5, leaf.darkened(0.1), 4)
		_ellipse(img, 38, 17, rx * 0.5, ry * 0.45, leaf.lightened(0.1), 5)
	return _outline(img)


## Arbusto de bayas con `berries` bayas visibles (5, 3, 1, 0 = vacío).
func _bush(berries: int) -> Image:
	var img := _canvas()
	_shadow(img, 13, 6)
	var leaf := Color8(64, 118, 50)
	_ellipse(img, 32, 41, 12, 8, leaf, 6)
	_ellipse(img, 26, 38, 7, 6, leaf.lightened(0.08), 7)
	_ellipse(img, 38, 38, 7, 6, leaf.darkened(0.05), 8)
	var spots: Array[Vector2] = [Vector2(27, 37), Vector2(36, 35), Vector2(32, 42), Vector2(40, 40), Vector2(24, 42)]
	for i in berries:
		_ellipse(img, spots[i].x, spots[i].y, 2.2, 2.2, Color8(196, 40, 70))
	return _outline(img)


## Mina de oro o piedra; stage 0 llena, 1 media, 2 casi vacía, 3 agotada (escombro).
func _mine(gold: bool, stage: int) -> Image:
	var img := _canvas()
	_shadow(img, 15, 7)
	var rock := Color8(128, 128, 136)
	var sizes: Array[float] = [1.0, 0.75, 0.5, 0.25]
	var s: float = sizes[stage]
	_ellipse(img, 32, 40, 14 * s + 2, 10 * s + 1, rock, 11)
	if stage < 3:
		_ellipse(img, 25, 43, 8 * s + 1, 6 * s + 1, rock.darkened(0.08), 12)
		_ellipse(img, 39, 36, 8 * s + 1, 6 * s + 1, rock.lightened(0.06), 13)
	if gold:
		var flecks: Array[Vector2] = [Vector2(30, 36), Vector2(37, 40), Vector2(26, 42), Vector2(34, 33), Vector2(41, 37), Vector2(31, 44)]
		var n: int = [6, 3, 1, 0][stage]
		for i in n:
			_ellipse(img, flecks[i].x, flecks[i].y, 2.4, 2.0, Color8(236, 190, 50))
	return _outline(img)
