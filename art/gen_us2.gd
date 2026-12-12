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


# ---- detalle: caras, ventanas, puertas, texturas ----

func _line1(a: Vector2, b: Vector2, col: Color) -> void:
	var n: int = int(maxf(absf(b.x - a.x), absf(b.y - a.y))) + 1
	for i in n + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(n))
		_put(int(p.x), int(p.y), col)


## Punto de la cara izquierda (0) o derecha (1) de un prisma de base `k`: u recorre la arista, z es la altura.
func _fp(side: int, k: float, u: float, z: float) -> Vector2:
	var b: Array = _corners(k, 0)
	var a: Vector2 = b[3] if side == 0 else b[2]
	var c: Vector2 = b[2] if side == 0 else b[1]
	return a.lerp(c, u) + Vector2(0, -z)


func _frect(side: int, k: float, u0: float, u1: float, z0: float, z1: float, col: Color, team: bool = false) -> void:
	_poly([_fp(side, k, u0, z0), _fp(side, k, u1, z0), _fp(side, k, u1, z1), _fp(side, k, u0, z1)], col, 0, team)


## Hiladas: líneas horizontales cada `step` px; con `bond` añade juntas verticales alternadas (sillería).
func _courses(side: int, k: float, z0: float, z1: float, step: float, col: Color, bond: bool = false) -> void:
	var z: float = z0 + step
	var row: int = 0
	while z < z1:
		_line1(_fp(side, k, 0.02, z), _fp(side, k, 0.98, z), col)
		if bond:
			var u: float = 0.1 + (0.5 / 4.0 if row % 2 == 1 else 0.0)
			while u < 0.97:
				_line1(_fp(side, k, u, z), _fp(side, k, u, z - step), col)
				u += 0.25
		z += step
		row += 1


func _beam(side: int, k: float, u: float, z0: float, z1: float, col: Color) -> void:
	_line1(_fp(side, k, u, z0), _fp(side, k, u, z1), col)
	_line1(_fp(side, k, u + 0.012, z0), _fp(side, k, u + 0.012, z1), col)


func _window(side: int, k: float, u: float, z: float, w: float, h: float) -> void:
	_frect(side, k, u - w * 0.6, u + w * 0.6, z - 1.5, z + h + 1.5, Color8(96, 66, 38))
	_frect(side, k, u - w * 0.4, u + w * 0.4, z, z + h, Color8(44, 62, 92))
	_frect(side, k, u - w * 0.4, u + w * 0.4, z + h * 0.55, z + h, Color8(96, 128, 170))
	_line1(_fp(side, k, u, z), _fp(side, k, u, z + h), Color8(96, 66, 38))
	_line1(_fp(side, k, u - w * 0.4, z + h * 0.5), _fp(side, k, u + w * 0.4, z + h * 0.5), Color8(96, 66, 38))


func _door(side: int, k: float, u: float, w: float, h: float, col: Color = Color8(92, 58, 32)) -> void:
	_frect(side, k, u - w * 0.6, u + w * 0.6, 0, h + 2, Color8(70, 50, 34))
	_frect(side, k, u - w * 0.5, u + w * 0.5, 0, h, col)
	_line1(_fp(side, k, u, 0), _fp(side, k, u, h), Color8(60, 40, 24))
	_put(int(_fp(side, k, u + w * 0.3, h * 0.45).x), int(_fp(side, k, u + w * 0.3, h * 0.45).y), Color8(236, 200, 90))


## Tejas: hileras paralelas al alero sobre las dos aguas, más cumbrera clara.
func _shingles(k: float, z0: float, zt: float, dark: Color) -> void:
	var lo: Array = _corners(k, z0)
	var apex: Vector2 = _ctr() + Vector2(0, -zt)
	for j in range(1, 6):
		var t: float = float(j) / 6.0
		_line1(lo[3].lerp(apex, t), lo[2].lerp(apex, t), dark)
		_line1(lo[2].lerp(apex, t), lo[1].lerp(apex, t), dark.darkened(0.12))
	_line1(lo[2], apex, dark.lightened(0.35))
	_line1(lo[3], lo[2], dark.darkened(0.25))
	_line1(lo[2], lo[1], dark.darkened(0.35))


func _chimney(base: Vector2, h: float) -> void:
	var s := Color8(150, 140, 130)
	_poly([base, base + Vector2(8, -4), base + Vector2(8, -4 - h), base + Vector2(0, -h)], s.darkened(0.12), 140)
	_poly([base + Vector2(8, -4), base + Vector2(14, 0), base + Vector2(14, -h), base + Vector2(8, -4 - h)], s.darkened(0.3), 141)
	_poly([base + Vector2(0, -h), base + Vector2(8, -4 - h), base + Vector2(14, -h), base + Vector2(6, 4 - h)], s.lightened(0.1), 142)


func _barrel(c: Vector2) -> void:
	_poly([c + Vector2(-4, -9), c + Vector2(4, -9), c + Vector2(5, -3), c + Vector2(4, 0), c + Vector2(-4, 0), c + Vector2(-5, -3)], Color8(132, 88, 48), 150)
	_line1(c + Vector2(-5, -6), c + Vector2(5, -6), Color8(70, 70, 76))
	_line1(c + Vector2(-5, -2), c + Vector2(5, -2), Color8(70, 70, 76))


func _sack(c: Vector2) -> void:
	_poly([c + Vector2(-4, 0), c + Vector2(-5, -5), c + Vector2(-2, -8), c + Vector2(2, -8), c + Vector2(5, -5), c + Vector2(4, 0)], Color8(214, 196, 150), 160)
	_line1(c + Vector2(-2, -7), c + Vector2(2, -7), Color8(150, 120, 80))


## Merlones sobre el borde superior de un prisma.
func _crenels(k: float, z: float) -> void:
	for side in 2:
		for j in 5:
			var u: float = 0.08 + j * 0.2
			_frect(side, k, u, u + 0.09, z, z + 5, Color8(196, 180, 148) if side == 0 else Color8(160, 144, 116))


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
		_courses(0, 0.7, 0, wall_h, 4, Color8(104, 92, 74), true)
		_courses(1, 0.7, 0, wall_h, 4, Color8(88, 78, 62), true)
		if stage == 2:
			_door(1, 0.7, 0.5, 0.2, minf(wall_h - 6.0, 14.0), Color8(60, 44, 30))
		var scaf_h: float = wall_h + 10.0
		for p: Vector2 in _corners(0.85, 0):
			_line(p, p + Vector2(0, -scaf_h), Color8(120, 84, 48))
		var top: Array = _corners(0.85, scaf_h)
		for j in 4:
			_line(top[j], top[(j + 1) % 4], Color8(150, 108, 64))
		var mid: Array = _corners(0.85, scaf_h * 0.5)
		for j in 4:
			_line1(mid[j], mid[(j + 1) % 4], Color8(150, 108, 64))
		_line1(_corners(0.85, 0)[3], _corners(0.85, scaf_h)[2], Color8(130, 92, 54))
		_line1(_corners(0.85, 0)[2], _corners(0.85, scaf_h)[1], Color8(130, 92, 54))
	# montón de tablones junto a la obra
	var pl := _ctr() + Vector2(34, 18)
	for j in 3:
		_poly([pl + Vector2(-8, -j * 3), pl + Vector2(8, -j * 3 - 3), pl + Vector2(8, -j * 3 - 5), pl + Vector2(-8, -j * 3 - 2)], Color8(190, 148, 90) if j % 2 == 0 else Color8(166, 126, 76), 120 + j)


func _wall_height(kind: String) -> float:
	var h: Dictionary = {"town_center": 38.0, "house": 24.0, "lumber_camp": 16.0, "mill": 40.0, "mining_camp": 18.0}
	return float(h.get(kind, 20.0))


## Edificio terminado; `f` es el fotograma de la animación discreta (0..2).
func _done(kind: String, f: int) -> void:
	match kind:
		"house":
			_poly(_corners(0.97, 0), Color8(112, 120, 70), 5)
			_poly(_corners(0.9, 0), Color8(150, 128, 92), 6)
			_box(0.8, 0, 6, Color8(150, 146, 140), Color8(128, 124, 120), Color8(104, 100, 98), 31)
			_courses(0, 0.8, 0, 6, 3, Color8(96, 92, 90), true)
			_courses(1, 0.8, 0, 6, 3, Color8(80, 76, 74), true)
			_box(0.76, 6, 24, Color8(222, 206, 170), Color8(204, 184, 148), Color8(172, 152, 118), 30)
			for side in 2:
				_beam(side, 0.76, 0.0, 6, 24, Color8(104, 70, 40))
				_beam(side, 0.76, 0.5, 6, 24, Color8(104, 70, 40))
				_line1(_fp(side, 0.76, 0.0, 22), _fp(side, 0.76, 1.0, 22), Color8(104, 70, 40))
			_window(0, 0.76, 0.27, 11, 0.12, 8)
			_window(0, 0.76, 0.75, 11, 0.12, 8)
			_door(1, 0.76, 0.28, 0.2, 13)
			_window(1, 0.76, 0.74, 11, 0.12, 8)
			_roof(0.96, 24, 52, Color8(168, 66, 52), Color8(136, 50, 42), true)
			_shingles(0.96, 24, 52, Color8(110, 38, 32))
			_chimney(_ctr() + Vector2(-16, -44), 12.0)
			_smoke(_ctr() + Vector2(-9, -62), f)
		"town_center":
			_poly(_corners(0.99, 0), Color8(112, 120, 70), 5)
			_poly(_corners(0.94, 0), Color8(158, 140, 104), 6)
			for s in 3:
				var kk: float = 0.9 - s * 0.03
				_box(kk, 0, 4 + s * 2, Color8(190, 178, 152), Color8(166, 152, 126), Color8(136, 124, 100), 41)
			_box(0.84, 0, 12, Color8(168, 160, 148), Color8(146, 138, 128), Color8(118, 112, 104), 42)
			_courses(0, 0.84, 0, 12, 3, Color8(100, 94, 88), true)
			_courses(1, 0.84, 0, 12, 3, Color8(84, 78, 72), true)
			_box(0.8, 12, 38, Color8(208, 194, 164), Color8(188, 172, 142), Color8(154, 138, 110), 40)
			for side in 2:
				for j in 5:
					_beam(side, 0.8, j * 0.25, 12, 38, Color8(104, 70, 40))
				_line1(_fp(side, 0.8, 0.0, 36), _fp(side, 0.8, 1.0, 36), Color8(104, 70, 40))
			for u in [0.12, 0.38, 0.62]:
				_window(0, 0.8, u + 0.07, 20, 0.07, 10)
			_window(1, 0.8, 0.12, 20, 0.07, 10)
			_window(1, 0.8, 0.88, 20, 0.07, 10)
			_door(1, 0.8, 0.5, 0.2, 18)
			_frect(1, 0.8, 0.22, 0.34, 18, 34, Color8(210, 210, 214), true) # estandarte de equipo
			_frect(1, 0.8, 0.66, 0.78, 18, 34, Color8(210, 210, 214), true)
			_crenels(0.8, 38)
			_box(0.46, 38, 60, Color8(218, 204, 174), Color8(194, 176, 144), Color8(162, 144, 114), 50)
			_courses(0, 0.46, 38, 60, 4, Color8(130, 116, 92))
			_window(0, 0.46, 0.5, 46, 0.12, 8)
			_window(1, 0.46, 0.5, 46, 0.12, 8)
			_roof(0.6, 60, 88, Color8(168, 66, 52), Color8(136, 50, 42), true)
			_shingles(0.6, 60, 88, Color8(110, 38, 32))
			_flag(_ctr() + Vector2(0, -88), 24.0, f)
			_barrel(_ctr() + Vector2(34, 22))
			_sack(_ctr() + Vector2(-38, 26))
			_smoke(_ctr() + Vector2(-44, -50), f)
		"lumber_camp":
			_poly(_corners(0.97, 0), Color8(96, 104, 58), 5)
			_poly(_corners(0.9, 0), Color8(118, 90, 56), 6)
			for p: Vector2 in _corners(0.55, 0):
				_line(p, p + Vector2(0, -28), Color8(110, 76, 42))
				_line1(p + Vector2(1, 0), p + Vector2(1, -28), Color8(150, 108, 62))
			_box(0.6, 26, 30, Color8(170, 126, 72), Color8(140, 100, 54), Color8(112, 80, 44), 63)
			_roof(0.82, 30, 44, Color8(156, 116, 64), Color8(124, 92, 50), true)
			for j in range(1, 7):
				var lo: Array = _corners(0.82, 30)
				var apex: Vector2 = _ctr() + Vector2(0, -44)
				_line1(lo[3].lerp(apex, j / 7.0), lo[2].lerp(apex, j / 7.0), Color8(96, 68, 36))
				_line1(lo[2].lerp(apex, j / 7.0), lo[1].lerp(apex, j / 7.0), Color8(80, 56, 30))
			# pila de troncos con testas claras
			for j in 3:
				for k in 3 - j % 2:
					var c := _ctr() + Vector2(-42 + k * 9 + (j % 2) * 4.5, 16 - j * 7)
					_poly([c, c + Vector2(8, -2), c + Vector2(8, -8), c + Vector2(0, -6)], Color8(128, 86, 46), 60)
					for d in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
						_put(int(c.x) - 1 + d.x, int(c.y) - 4 + d.y, Color8(222, 186, 124))
			# tajo con hacha
			var st := _ctr() + Vector2(30, 14)
			_poly([st + Vector2(-6, 0), st + Vector2(6, 0), st + Vector2(6, -8), st + Vector2(-6, -8)], Color8(124, 84, 46), 64)
			_poly([st + Vector2(-6, -8), st + Vector2(0, -11), st + Vector2(6, -8), st + Vector2(0, -5)], Color8(214, 176, 112))
			_line(st + Vector2(1, -9), st + Vector2(8, -22), Color8(100, 66, 36))
			_poly([st + Vector2(5, -22), st + Vector2(12, -24), st + Vector2(11, -17), st + Vector2(7, -18)], Color8(168, 172, 180))
			_glint(_ctr() + Vector2(24, -18), f)
		"mill":
			_poly(_corners(0.97, 0), Color8(150, 134, 84), 5)
			_poly(_corners(0.88, 0), Color8(176, 156, 100), 6)
			_box(0.54, 0, 10, Color8(160, 156, 148), Color8(138, 134, 128), Color8(110, 106, 102), 71)
			_courses(0, 0.54, 0, 10, 3, Color8(92, 88, 84), true)
			_courses(1, 0.54, 0, 10, 3, Color8(76, 72, 68), true)
			_box(0.5, 10, 34, Color8(234, 224, 194), Color8(216, 204, 168), Color8(178, 166, 132), 70)
			_beam(0, 0.5, 0.0, 10, 34, Color8(120, 84, 50))
			_beam(1, 0.5, 0.0, 10, 34, Color8(120, 84, 50))
			_beam(1, 0.5, 0.98, 10, 34, Color8(120, 84, 50))
			_window(0, 0.5, 0.5, 20, 0.12, 8)
			_door(1, 0.5, 0.3, 0.22, 14)
			_window(1, 0.5, 0.72, 20, 0.12, 8)
			_roof(0.64, 34, 54, Color8(150, 98, 60), Color8(122, 78, 48))
			_shingles(0.64, 34, 54, Color8(88, 56, 34))
			_sack(_ctr() + Vector2(-34, 22))
			_sack(_ctr() + Vector2(-26, 26))
			_sack(_ctr() + Vector2(-30, 17))
			_blades(_ctr() + Vector2(12, -36), f)
		"mining_camp":
			_poly(_corners(0.97, 0), Color8(92, 94, 100), 5)
			_poly(_corners(0.9, 0), Color8(112, 108, 104), 6)
			_box(0.52, 0, 16, Color8(170, 160, 140), Color8(148, 136, 116), Color8(120, 110, 92), 80)
			_courses(0, 0.52, 0, 16, 4, Color8(90, 82, 70), true)
			_courses(1, 0.52, 0, 16, 4, Color8(76, 68, 58), true)
			_door(1, 0.52, 0.5, 0.26, 11, Color8(30, 26, 26)) # bocamina
			_beam(1, 0.52, 0.34, 0, 14, Color8(120, 84, 50))
			_beam(1, 0.52, 0.66, 0, 14, Color8(120, 84, 50))
			_line1(_fp(1, 0.52, 0.32, 13), _fp(1, 0.52, 0.68, 13), Color8(120, 84, 50))
			_roof(0.66, 16, 36, Color8(112, 102, 98), Color8(90, 82, 80), true)
			_shingles(0.66, 16, 36, Color8(60, 54, 54))
			# montón de mineral con vetas de oro y gemas
			var o := _ctr() + Vector2(-32, 16)
			_poly([o + Vector2(-6, 0), o + Vector2(4, -16), o + Vector2(16, -10), o + Vector2(24, 0)], Color8(78, 78, 90), 90)
			_poly([o + Vector2(10, -2), o + Vector2(15, -9), o + Vector2(20, -2)], Color8(236, 190, 50))
			_poly([o + Vector2(2, -2), o + Vector2(5, -7), o + Vector2(8, -2)], Color8(236, 190, 50))
			_glint(o + Vector2(14, -9), f)
			# vagoneta con rueda
			var cc := _ctr() + Vector2(30, 20)
			_poly([cc + Vector2(-9, -9), cc + Vector2(9, -9), cc + Vector2(6, -2), cc + Vector2(-6, -2)], Color8(120, 82, 50), 95)
			_poly([cc + Vector2(-7, -12), cc + Vector2(7, -12), cc + Vector2(8, -9), cc + Vector2(-8, -9)], Color8(236, 190, 50))
			for w in [-5, 5]:
				for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					_put(int(cc.x) + w + d.x, int(cc.y) - 2 + d.y, Color8(50, 50, 56))
			# pico clavado y farol
			var pk := _ctr() + Vector2(-8, 26)
			_line(pk, pk + Vector2(4, -16), Color8(100, 66, 36))
			_line(pk + Vector2(-3, -16), pk + Vector2(11, -14), Color8(150, 154, 162))
			_put(int(_ctr().x) + 12, int(_ctr().y) - 22, Color8(255, 220, 120))
			_glint(_ctr() + Vector2(12, -22), f)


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
	if i >= 2:
		_fence()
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
	_fence()
	if state == 3:
		for j in 14:
			var p := _soil((_noise(j, 1, 7) - 0.5) * 0.8, (_noise(j, 2, 7) - 0.5) * 0.8)
			_line(p, p + Vector2(2, -2), Color8(150, 130, 100))
		return
	var heights: Array[float] = [3.0, 8.0, 12.0]
	var cols: Array[Color] = [Color8(120, 170, 70), Color8(88, 150, 56), Color8(214, 176, 60)]
	var tips: Array[Color] = [Color8(160, 204, 100), Color8(130, 190, 76), Color8(246, 214, 96)]
	for r in 8:
		for c in 6:
			var p: Vector2 = _soil((float(c) + 0.5) / 6.0 * 0.9 - 0.45, ((float(r) + 0.5) / 8.0 - 0.5) * 0.9)
			var hgt: float = heights[state] + (_noise(c, r, 9) - 0.5) * 2.0
			_line(p, p + Vector2(0, -hgt), cols[state])
			_put(int(p.x) - 1, int(p.y - hgt * 0.6), tips[state])
			_put(int(p.x) + 2, int(p.y - hgt * 0.4), cols[state].darkened(0.15))
			_line1(p + Vector2(1, -hgt), p + Vector2(1, -hgt - 2), tips[state])
	if state >= 1:
		_scarecrow(_soil(0.0, -0.05))


## Valla de postes y travesaños en el borde frontal del rombo.
func _fence() -> void:
	var cs: Array = _corners(0.97, 0)
	var wood := Color8(150, 106, 60)
	for e in [[3, 2], [2, 1]]:
		var a: Vector2 = cs[e[0]]
		var b: Vector2 = cs[e[1]]
		_line1(a + Vector2(0, -3), b + Vector2(0, -3), wood)
		_line1(a + Vector2(0, -6), b + Vector2(0, -6), wood.darkened(0.15))
		for j in 7:
			var q: Vector2 = a.lerp(b, float(j) / 6.0)
			_line1(q, q + Vector2(0, -7), wood.lightened(0.1))


func _scarecrow(p: Vector2) -> void:
	_line1(p, p + Vector2(0, -16), Color8(110, 76, 42))
	_line1(p + Vector2(-5, -11), p + Vector2(5, -11), Color8(110, 76, 42))
	_poly([p + Vector2(-2, -11), p + Vector2(2, -11), p + Vector2(2, -6), p + Vector2(-2, -6)], Color8(180, 70, 60))
	_poly([p + Vector2(-2, -17), p + Vector2(2, -17), p + Vector2(2, -13), p + Vector2(-2, -13)], Color8(226, 196, 120))
	_line1(p + Vector2(-3, -17), p + Vector2(3, -17), Color8(120, 84, 48))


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
