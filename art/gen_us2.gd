extends SceneTree
## Genera SIN Blender las hojas de edificios de la US2 (determinista, sin red):
## centro urbano (3×3), casa, aserradero, molino y campamento de minería (2×2) y granja (3×3).
## Cada edificio: `building/<tipo>` con las etapas de obra y el terminado (la última columna),
## `building/<tipo>_anim` (animación discreta del terminado) y máscaras de color de equipo.
## La granja añade `building/farm_<estado>` (sembrada, creciendo, lista, agotada).
## Las huellas salen de `data/buildings.json`. `art/build_art.sh` las sustituye por el render
## de Blender cuando está disponible (mismas claves y misma geometría de fotograma).
## Uso: godot --headless --script art/gen_us2.gd

const CATALOG := "res://assets/art/catalog.json"
const OUTLINE := Color8(28, 22, 16, 255)
const MASK_ON := Color(1, 1, 1, 1)
const BUILD_FRAMES := 4 # 3 etapas de obra (umbrales de visual_states.json) + terminado
const ANIM_FRAMES := 3
const HEADROOM := 96 # alto libre sobre el rombo del suelo para el volumen
const FARM_HEADROOM := 16

var _catalog: Dictionary = {}
var _size: Dictionary = {}
var _w: int = 0
var _h: int = 0
var _ax: int = 0
var _ay: int = 0
var _hw: float = 0.0
var _hh: float = 0.0
var _img: Image
var _mask: Image


func _init() -> void:
	var f := FileAccess.open(CATALOG, FileAccess.READ)
	if f != null:
		_catalog = JSON.parse_string(f.get_as_text())
	var b := FileAccess.open("res://data/buildings.json", FileAccess.READ)
	var data: Dictionary = JSON.parse_string(b.get_as_text())
	for kind in data:
		_size[kind] = Vector2i(int(data[kind]["size"][0]), int(data[kind]["size"][1]))
	DirAccess.make_dir_recursive_absolute("res://assets/art/building")
	for kind in ["town_center", "house", "lumber_camp", "mill", "mining_camp"]:
		_setup(kind, HEADROOM)
		_save(kind, _frames(func(i: int) -> void: _construction_or_done(kind, i), BUILD_FRAMES), BUILD_FRAMES, false, 1.0)
		_save(kind + "_anim", _frames(func(i: int) -> void: _done(kind, i), ANIM_FRAMES), ANIM_FRAMES, true, 2.0)
	_setup("farm", FARM_HEADROOM)
	_save("farm", _frames(func(i: int) -> void: _farm_site(i), BUILD_FRAMES), BUILD_FRAMES, false, 1.0)
	var states: Array[String] = ["planted", "growing", "ready", "depleted"]
	for s in states.size():
		_save("farm_" + states[s], _frames(func(_i: int) -> void: _farm_crop(s), 1), 1, false, 1.0)
	_save_icon_villager()
	var out := FileAccess.open(CATALOG, FileAccess.WRITE)
	out.store_string(JSON.stringify(_catalog, "  ", true) + "\n")
	out.close()
	quit(0)


# ---- utilidades ----

func _hash(a: int, b: int, c: int = 0) -> int:
	var h: int = (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return (h ^ (h >> 16)) & 0x7fffffff


func _noise(x: int, y: int, salt: int) -> float:
	return float(_hash(x, y, salt) % 1000) / 1000.0


## Fotograma que cubre exactamente la huella: ancho = (sx + sy) · 32 (casilla 64×32); el rombo del
## suelo queda centrado en el anclaje y bajo él no hay nada (anclaje = centro de la huella).
func _setup(kind: String, headroom: int) -> void:
	var s: Vector2i = _size[kind]
	_w = (s.x + s.y) * 32
	_hw = _w / 2.0
	_hh = (s.x + s.y) * 8.0
	_ax = _w / 2
	_ay = int(_hh) + headroom
	_h = _ay + int(_hh)


func _blank() -> Image:
	var img := Image.create(_w, _h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


func _frames(painter: Callable, count: int) -> Array:
	var out: Array = []
	for i in count:
		_img = _blank()
		_mask = _blank()
		painter.call(i)
		out.append([_outline(_img), _mask])
	return out


func _outline(img: Image) -> Image:
	var out := img.duplicate() as Image
	for y in _h:
		for x in _w:
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < _w and q.y < _h and img.get_pixel(q.x, q.y).a > 0.0:
					out.set_pixel(x, y, OUTLINE)
					break
	return out


func _poly(pts: Array, col: Color, salt: int = 0, team: bool = false) -> void:
	var p := PackedVector2Array()
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for v: Vector2 in pts:
		p.append(v)
		lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
		hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
	for y in range(maxi(0, int(lo.y)), mini(_h, int(hi.y) + 1)):
		for x in range(maxi(0, int(lo.x)), mini(_w, int(hi.x) + 1)):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), p):
				var c: Color = col
				if salt != 0:
					var n: float = _noise(x, y, salt)
					c = c.darkened(0.08) if n < 0.15 else (c.lightened(0.06) if n > 0.9 else c)
				_img.set_pixel(x, y, c)
				if team:
					_mask.set_pixel(x, y, MASK_ON)


func _put(x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < _w and y < _h:
		_img.set_pixel(x, y, col)


func _line(a: Vector2, b: Vector2, col: Color) -> void:
	var n: int = int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in n + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(n))
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			_put(int(p.x) + d.x, int(p.y) + d.y, col)


func _ctr() -> Vector2:
	return Vector2(_ax, _ay)


## Esquinas N, E, S, W de un rombo del suelo escalado `k` (1 = huella completa), a altura `z`.
func _corners(k: float, z: float) -> Array:
	var c := _ctr() + Vector2(0, -z)
	return [c + Vector2(0, -_hh * k), c + Vector2(_hw * k, 0), c + Vector2(0, _hh * k), c + Vector2(-_hw * k, 0)]


## Prisma isométrico de base escalada `k` entre las alturas z0 y z1.
func _box(k: float, z0: float, z1: float, top: Color, left: Color, right: Color, salt: int = 0) -> void:
	var lo: Array = _corners(k, z0)
	var hi: Array = _corners(k, z1)
	_poly([lo[3], lo[2], hi[2], hi[3]], left, salt + 1)
	_poly([lo[2], lo[1], hi[1], hi[2]], right, salt + 2)
	_poly(hi, top, salt + 3)


## Tejado a cuatro aguas con vértice a altura `zt` (dos aguas visibles); la derecha lleva el equipo.
func _roof(k: float, z0: float, zt: float, left: Color, right: Color, team_right: bool = false) -> void:
	var lo: Array = _corners(k, z0)
	var apex: Vector2 = _ctr() + Vector2(0, -zt)
	_poly([lo[3], lo[2], apex], left, 11)
	_poly([lo[2], lo[1], apex], right, 12, team_right)


# ---- obra y terminados ----

func _construction_or_done(kind: String, i: int) -> void:
	if i >= BUILD_FRAMES - 1:
		_done(kind, 0)
	else:
		_site(kind, i)


## Obra: 0 = replanteo, 1 = cimientos y andamio bajo, 2 = muros sin tejado con andamio alto.
func _site(kind: String, stage: int) -> void:
	_poly(_corners(0.92, 0), Color8(138, 104, 68), 5)
	for p: Vector2 in _corners(0.8, 0):
		_line(p, p + Vector2(0, -8), Color8(120, 84, 48))
	if stage >= 1:
		var wall_h: float = 10.0 if stage == 1 else _wall_height(kind)
		_box(0.7, 0, wall_h, Color8(176, 164, 140), Color8(150, 134, 108), Color8(126, 112, 90), 20)
		var scaf_h: float = wall_h + 10.0
		for p: Vector2 in _corners(0.85, 0):
			_line(p, p + Vector2(0, -scaf_h), Color8(120, 84, 48))
		var top: Array = _corners(0.85, scaf_h)
		for j in 4:
			_line(top[j], top[(j + 1) % 4], Color8(150, 108, 64))


func _wall_height(kind: String) -> float:
	var h: Dictionary = {"town_center": 38.0, "house": 24.0, "lumber_camp": 16.0, "mill": 40.0, "mining_camp": 18.0}
	return float(h.get(kind, 20.0))


## Edificio terminado; `f` es el fotograma de la animación discreta (0..2).
func _done(kind: String, f: int) -> void:
	match kind:
		"house":
			_poly(_corners(0.95, 0), Color8(120, 100, 70), 5)
			_box(0.78, 0, 24, Color8(214, 196, 160), Color8(196, 176, 140), Color8(168, 148, 114), 30)
			_roof(0.9, 24, 50, Color8(160, 62, 50), Color8(130, 48, 40), true)
			_smoke(_ctr() + Vector2(14, -52), f)
		"town_center":
			_poly(_corners(0.97, 0), Color8(120, 100, 70), 5)
			_box(0.85, 0, 36, Color8(204, 190, 160), Color8(184, 168, 138), Color8(150, 134, 106), 40)
			_box(0.45, 36, 56, Color8(214, 200, 170), Color8(190, 172, 140), Color8(158, 140, 110), 50)
			_roof(0.55, 56, 80, Color8(160, 62, 50), Color8(130, 48, 40), true)
			_flag(_ctr() + Vector2(0, -80), 24.0, f)
			_smoke(_ctr() + Vector2(-40, -48), f)
		"lumber_camp":
			_poly(_corners(0.95, 0), Color8(100, 78, 48), 5)
			for p: Vector2 in _corners(0.55, 0):
				_line(p, p + Vector2(0, -28), Color8(110, 76, 42))
			_roof(0.7, 28, 40, Color8(150, 112, 62), Color8(122, 90, 48), true)
			for j in 3:
				for k in 3 - j % 2:
					var c := _ctr() + Vector2(-38 + k * 8 + (j % 2) * 4, 14 - j * 6)
					_poly([c, c + Vector2(7, 0), c + Vector2(7, -5), c + Vector2(0, -5)], Color8(140, 96, 52), 60)
			_glint(_ctr() + Vector2(24, -18), f)
		"mill":
			_poly(_corners(0.95, 0), Color8(150, 134, 84), 5)
			_box(0.5, 0, 34, Color8(230, 220, 190), Color8(214, 202, 166), Color8(176, 164, 130), 70)
			_roof(0.6, 34, 52, Color8(150, 98, 60), Color8(122, 78, 48))
			_blades(_ctr() + Vector2(10, -34), f)
		"mining_camp":
			_poly(_corners(0.95, 0), Color8(98, 98, 106), 5)
			_box(0.5, 0, 16, Color8(170, 160, 140), Color8(148, 136, 116), Color8(120, 110, 92), 80)
			_roof(0.6, 16, 34, Color8(110, 100, 96), Color8(88, 80, 78), true)
			var o := _ctr() + Vector2(-30, 14)
			_poly([o, o + Vector2(10, -14), o + Vector2(22, -8), o + Vector2(28, 2)], Color8(74, 74, 84), 90)
			_poly([o + Vector2(8, -2), o + Vector2(13, -8), o + Vector2(18, -2)], Color8(236, 190, 50))
			_glint(o + Vector2(12, -8), f)


func _smoke(base: Vector2, f: int) -> void:
	for j in 3:
		var p: Vector2 = base + Vector2((f + j) % 3 * 2 - 2, -j * 8 - f * 3)
		var col := Color(0.82, 0.82, 0.85, 0.75 - j * 0.2)
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dy * dy <= 9:
					_put(int(p.x) + dx, int(p.y) + dy, col)


## Mástil con bandera de equipo que ondea entre fotogramas.
func _flag(base: Vector2, height: float, f: int) -> void:
	var tip := base + Vector2(0, -height)
	_line(base, tip, Color8(90, 64, 40))
	var off: float = [0.0, 2.0, 4.0][f % 3]
	_poly([tip + Vector2(1, 0), tip + Vector2(15, 4 + off * 0.5), tip + Vector2(1, 9)], Color8(200, 200, 200), 0, true)


func _glint(p: Vector2, f: int) -> void:
	if f % 3 == 1:
		for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			_put(int(p.x) + d.x, int(p.y) + d.y, Color8(255, 240, 160))


## Aspas del molino: giran 30° por fotograma. Las velas llevan el color de equipo.
func _blades(hub: Vector2, f: int) -> void:
	for k in 4:
		var a: float = (k * 90.0 + f * 30.0) * PI / 180.0
		var tip: Vector2 = hub + Vector2(cos(a), sin(a)) * 24.0
		_line(hub, tip, Color8(110, 78, 46))
		var side: Vector2 = Vector2(-sin(a), cos(a)) * 5.0
		_poly([hub + (tip - hub) * 0.35, tip, tip + side, hub + (tip - hub) * 0.35 + side], Color8(214, 204, 176), 0, true)


# ---- granja ----

func _soil(u: float, v: float) -> Vector2:
	return _ctr() + Vector2((u - v) * _hw * 0.95, (u + v) * _hh * 0.95)


func _farm_site(i: int) -> void:
	_poly(_corners(0.97, 0), Color8(120, 88, 52), 5)
	if i == 0:
		for p: Vector2 in _corners(0.9, 0):
			_line(p, p + Vector2(0, -8), Color8(120, 84, 48))
		return
	_furrows(2 + 2 * i)
	if i == 3:
		_farm_crop(0)


func _furrows(rows: int) -> void:
	for r in rows:
		var v: float = (float(r) + 0.5) / float(rows) - 0.5
		_line(_soil(-0.45, v * 0.9), _soil(0.45, v * 0.9), Color8(92, 64, 38))


## Cultivo sobre el suelo: 0 sembrada, 1 creciendo, 2 lista, 3 agotada.
func _farm_crop(state: int) -> void:
	_poly(_corners(0.97, 0), Color8(120, 88, 52), 5)
	_furrows(8)
	if state == 3:
		for j in 14:
			var p := _soil((_noise(j, 1, 7) - 0.5) * 0.8, (_noise(j, 2, 7) - 0.5) * 0.8)
			_line(p, p + Vector2(2, -2), Color8(150, 130, 100))
		return
	var heights: Array[float] = [3.0, 8.0, 13.0]
	var cols: Array[Color] = [Color8(120, 170, 70), Color8(88, 150, 56), Color8(226, 190, 70)]
	for r in 8:
		for c in 6:
			var p: Vector2 = _soil((float(c) + 0.5) / 6.0 * 0.9 - 0.45, ((float(r) + 0.5) / 8.0 - 0.5) * 0.9)
			_line(p, p + Vector2(0, -heights[state]), cols[state])


# ---- guardado ----

## Icono 24×24 del aldeano (indicador de producción); T036 añade el resto de iconos.
func _save_icon_villager() -> void:
	_w = 24
	_h = 24
	_ax = 12
	_ay = 12
	_img = _blank()
	_mask = _blank()
	for y in 24:
		for x in 24:
			if Vector2(x + 0.5, y + 0.5).distance_to(Vector2(12, 7)) <= 4.5:
				_img.set_pixel(x, y, Color8(240, 204, 166))
			elif x >= 7 and x <= 16 and y >= 12 and y <= 21:
				_img.set_pixel(x, y, Color8(54, 90, 204))
				_mask.set_pixel(x, y, MASK_ON)
	DirAccess.make_dir_recursive_absolute("res://assets/art/icon")
	_save_to("icon", "villager", [[_outline(_img), _mask]], 1, false, 1.0)


func _save(name: String, frames: Array, count: int, loop: bool, fps: float) -> void:
	_save_to("building", name, frames, count, loop, fps)


func _save_to(category: String, name: String, frames: Array, count: int, loop: bool, fps: float) -> void:
	var sheet := Image.create(_w * count, _h, false, Image.FORMAT_RGBA8)
	var msheet := Image.create(_w * count, _h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 0, 0))
	msheet.fill(Color(0, 0, 0, 0))
	for i in count:
		sheet.blit_rect(frames[i][0], Rect2i(0, 0, _w, _h), Vector2i(i * _w, 0))
		msheet.blit_rect(frames[i][1], Rect2i(0, 0, _w, _h), Vector2i(i * _w, 0))
	var path := "res://assets/art/%s/%s.png" % [category, name]
	var mpath := "res://assets/art/%s/%s_mask.png" % [category, name]
	if sheet.save_png(path) != OK or msheet.save_png(mpath) != OK:
		push_error("no se pudo guardar %s" % path)
		quit(1)
	_catalog["%s/%s" % [category, name]] = {
		"sheet": path, "mask": mpath, "frame_size": [_w, _h], "frames": count, "directions": 1,
		"fps": fps, "loop": loop, "anchor": [_ax, _ay],
	}
