extends SceneTree
## Genera SIN Blender las hojas del aldeano de la US3 (determinista, sin red): 8 direcciones
## (filas, en el orden de `SpriteAnimator.DIRECTIONS`) × fotogramas (columnas) para reposo,
## caminar, talar, bayas, picar, construir, cultivar y caminar con carga (madera, comida, oro,
## piedra). Claves `unit/villager_<animación>`; túnica en la máscara de equipo (FR-019/020).
## `art/build_art.sh villager` las sustituye por el render de Blender cuando está disponible.
## Uso: godot --headless --script art/gen_us3.gd

const CATALOG := "res://assets/art/catalog.json"
const OUTLINE := Color8(28, 22, 16, 255)
const MASK_ON := Color(1, 1, 1, 1)
const W := 48
const H := 56
const FEET := Vector2(24, 46)
const SKIN := Color8(240, 204, 166)
const HAIR := Color8(92, 62, 38)
const TUNIC := Color8(54, 90, 204)
const PANTS := Color8(96, 78, 58)
const DIRECTIONS: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
]
const CARRY_COLORS := {
	"wood": Color8(128, 86, 46), "food": Color8(196, 52, 80),
	"gold": Color8(240, 200, 52), "stone": Color8(150, 150, 158),
}
## animación: [fotogramas, fps, bucle, herramienta, carga]
const ANIMS := {
	"idle": [2, 2.0, true, "", ""],
	"walk": [6, 10.0, true, "", ""],
	"chop": [4, 6.0, true, "axe", ""],
	"berries": [4, 5.0, true, "berries", ""],
	"mine": [4, 6.0, true, "pick", ""],
	"build": [4, 6.0, true, "hammer", ""],
	"farm": [4, 5.0, true, "hoe", ""],
	"walk_wood": [6, 10.0, true, "", "wood"],
	"walk_food": [6, 10.0, true, "", "food"],
	"walk_gold": [6, 10.0, true, "", "gold"],
	"walk_stone": [6, 10.0, true, "", "stone"],
}

var _catalog: Dictionary = {}
var _img: Image
var _mask: Image


func _init() -> void:
	var f := FileAccess.open(CATALOG, FileAccess.READ)
	if f != null:
		_catalog = JSON.parse_string(f.get_as_text())
	DirAccess.make_dir_recursive_absolute("res://assets/art/unit")
	var names: Array = ANIMS.keys()
	names.sort()
	for n: String in names:
		_save(n)
	var out := FileAccess.open(CATALOG, FileAccess.WRITE)
	out.store_string(JSON.stringify(_catalog, "  ", true) + "\n")
	out.close()
	quit(0)


func _save(anim: String) -> void:
	var spec: Array = ANIMS[anim]
	var frames: int = spec[0]
	var sheet := Image.create(W * frames, H * 8, false, Image.FORMAT_RGBA8)
	var msheet := Image.create(W * frames, H * 8, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0, 0, 0, 0))
	msheet.fill(Color(0, 0, 0, 0))
	for d in 8:
		var dir: Vector2i = DIRECTIONS[d]
		var face := Vector2(dir.x - dir.y, (dir.x + dir.y) * 0.5).normalized()
		for i in frames:
			_img = Image.create(W, H, false, Image.FORMAT_RGBA8)
			_mask = Image.create(W, H, false, Image.FORMAT_RGBA8)
			_img.fill(Color(0, 0, 0, 0))
			_mask.fill(Color(0, 0, 0, 0))
			_figure(anim, face, float(i) / float(frames), spec[3], spec[4])
			sheet.blit_rect(_outline(_img), Rect2i(0, 0, W, H), Vector2i(i * W, d * H))
			msheet.blit_rect(_mask, Rect2i(0, 0, W, H), Vector2i(i * W, d * H))
	var path := "res://assets/art/unit/villager_%s.png" % anim
	var mpath := "res://assets/art/unit/villager_%s_mask.png" % anim
	if sheet.save_png(path) != OK or msheet.save_png(mpath) != OK:
		push_error("no se pudo guardar %s" % path)
		quit(1)
	_catalog["unit/villager_" + anim] = {
		"sheet": path, "mask": mpath, "frame_size": [W, H], "frames": frames, "directions": 8,
		"fps": spec[1], "loop": spec[2], "anchor": [int(FEET.x), int(FEET.y)],
	}


# ---- dibujo ----

func _outline(img: Image) -> Image:
	var out := img.duplicate() as Image
	for y in H:
		for x in W:
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and img.get_pixel(q.x, q.y).a > 0.0:
					out.set_pixel(x, y, OUTLINE)
					break
	return out


func _poly(pts: Array, col: Color, team: bool = false) -> void:
	var p := PackedVector2Array()
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for v: Vector2 in pts:
		p.append(v)
		lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
		hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
	for y in range(maxi(0, int(lo.y)), mini(H, int(hi.y) + 1)):
		for x in range(maxi(0, int(lo.x)), mini(W, int(hi.x) + 1)):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), p):
				_img.set_pixel(x, y, col)
				if team:
					_mask.set_pixel(x, y, MASK_ON)


func _disc(c: Vector2, r: float, col: Color, team: bool = false) -> void:
	for y in range(maxi(0, int(c.y - r - 1)), mini(H, int(c.y + r + 2))):
		for x in range(maxi(0, int(c.x - r - 1)), mini(W, int(c.x + r + 2))):
			if Vector2(x + 0.5, y + 0.5).distance_to(c) <= r:
				_img.set_pixel(x, y, col)
				if team:
					_mask.set_pixel(x, y, MASK_ON)


func _limb(a: Vector2, b: Vector2, col: Color, thick: float = 1.6) -> void:
	var n: int = int(a.distance_to(b)) + 1
	for i in n + 1:
		_disc(a.lerp(b, float(i) / float(n)), thick, col)


## Figura completa. `face` = dirección de la vista en pantalla (unitaria); `ph` fase 0..1.
func _figure(anim: String, face: Vector2, ph: float, tool: String, carry: String) -> void:
	var side := Vector2(-face.y, face.x) # perpendicular en pantalla
	var toward: bool = face.y >= 0.0 # mira hacia la cámara
	var moving: bool = anim.begins_with("walk")
	var swing: float = sin(ph * TAU)
	var bob: float = absf(swing) * 1.5 if moving else (float(int(ph * 2.0) % 2) * 0.8 if anim == "idle" else 0.0)
	var lean: float = 0.0
	if tool == "berries":
		lean = 4.0 * (0.5 + 0.5 * sin(ph * TAU))
	var shadow := PackedVector2Array()
	for k in 12:
		shadow.append(FEET + Vector2(cos(k * TAU / 12.0) * 9.0, sin(k * TAU / 12.0) * 4.0))
	_poly(shadow, Color(0, 0, 0, 0.28))
	var hip: Vector2 = FEET + Vector2(0, -13 - bob)
	var fwd := Vector2(face.x, face.y * 0.5) # avance proyectado
	var carry_pos: Vector2 = hip + Vector2(0, -8) - fwd * 5.0
	if carry != "" and toward:
		_carry(carry, carry_pos)
	# piernas
	var stride: float = 4.0 if moving else 0.0
	for s in [-1.0, 1.0]:
		var foot: Vector2 = FEET + side * Vector2(1, 0.5) * 2.5 * s + fwd * swing * stride * s
		_limb(hip + side * Vector2(1, 0.5) * 2.0 * s, foot, PANTS, 1.7)
	# torso (túnica con equipo)
	var top: Vector2 = hip + fwd * lean + Vector2(0, -13)
	_poly([hip + Vector2(-5, 0), hip + Vector2(5, 0), top + Vector2(4.5, 0), top + Vector2(-4.5, 0)], TUNIC, true)
	_poly([hip + Vector2(-5, -1), hip + Vector2(5, -1), hip + Vector2(5, 0.5), hip + Vector2(-5, 0.5)], Color8(86, 62, 38))
	# brazos y herramienta
	var shoulder: Vector2 = top + Vector2(0, 2)
	var hand_r: Vector2 = shoulder + side * Vector2(1, 0.5) * 5.0 + fwd * 3.0 + Vector2(0, 5)
	var hand_l: Vector2 = shoulder - side * Vector2(1, 0.5) * 5.0 + fwd * 3.0 + Vector2(0, 5)
	if moving:
		hand_r = shoulder + side * Vector2(1, 0.5) * 5.0 + fwd * swing * 3.0 + Vector2(0, 6)
		hand_l = shoulder - side * Vector2(1, 0.5) * 5.0 - fwd * swing * 3.0 + Vector2(0, 6)
		if carry != "":
			hand_r = shoulder + side * Vector2(1, 0.5) * 3.5 + fwd * 5.0 + Vector2(0, 4)
			hand_l = shoulder - side * Vector2(1, 0.5) * 3.5 + fwd * 5.0 + Vector2(0, 4)
	if tool == "berries":
		hand_r = hip + fwd * 9.0 + side * Vector2(1, 0.5) * 3.0 + Vector2(0, 8 + 2 * sin(ph * TAU))
		hand_l = hip + fwd * 8.0 - side * Vector2(1, 0.5) * 3.0 + Vector2(0, 8)
	elif tool != "":
		var raise: float = 1.2 - 1.5 * _ease(ph)
		hand_r = shoulder + side * Vector2(1, 0.5) * 4.0 + fwd * 4.0 + Vector2(0, -3 - sin(raise) * 3.0)
		hand_l = hand_r - side * Vector2(1, 0.5) * 2.0
	_limb(shoulder + side * Vector2(1, 0.5) * 4.0, hand_r, SKIN, 1.3)
	_limb(shoulder - side * Vector2(1, 0.5) * 4.0, hand_l, SKIN, 1.3)
	if tool == "berries":
		_disc(hand_r + Vector2(1, 1), 1.2, CARRY_COLORS["food"])
		_disc(hand_l + Vector2(-1, 1), 1.2, CARRY_COLORS["food"])
	elif tool != "":
		_draw_tool(tool, hand_r, face, side, 1.2 - 1.5 * _ease(ph))
	# cabeza
	var head: Vector2 = top + fwd * lean * 0.6 + Vector2(0, -5.5)
	_disc(head, 4.6, SKIN)
	if toward:
		_poly([head + Vector2(-4.6, -1), head + Vector2(-3.5, -4.2), head + Vector2(0, -5.4), head + Vector2(3.5, -4.2), head + Vector2(4.6, -1)], HAIR)
		var eye: Vector2 = head + fwd * 2.0 + Vector2(0, 0.5)
		_disc(eye + side * Vector2(1, 0.5) * 1.5, 0.6, OUTLINE)
		_disc(eye - side * Vector2(1, 0.5) * 1.5, 0.6, OUTLINE)
	else:
		_disc(head + Vector2(0, -0.4), 4.7, HAIR)
	if carry != "" and not toward:
		_carry(carry, carry_pos)


func _ease(p: float) -> float:
	return p * p


func _carry(kind: String, c: Vector2) -> void:
	var col: Color = CARRY_COLORS[kind]
	match kind:
		"wood":
			for j in 3:
				_limb(c + Vector2(-5, -2 + j * 2.5), c + Vector2(5, -3 + j * 2.5), col.darkened(0.1 * j), 1.3)
				_disc(c + Vector2(5, -3 + j * 2.5), 1.3, Color8(222, 186, 124))
		"food":
			_poly([c + Vector2(-5, -3), c + Vector2(5, -3), c + Vector2(4, 4), c + Vector2(-4, 4)], Color8(150, 110, 60))
			for j in 3:
				_disc(c + Vector2(-3 + j * 3, -4), 1.5, col)
		"gold":
			_poly([c + Vector2(-4, 4), c + Vector2(-5, -1), c + Vector2(0, -5), c + Vector2(5, -1), c + Vector2(4, 4)], Color8(150, 120, 70))
			_disc(c + Vector2(-1, -2), 1.8, col)
			_disc(c + Vector2(2, 0), 1.5, col.lightened(0.2))
		"stone":
			_poly([c + Vector2(-5, 4), c + Vector2(-5, -1), c + Vector2(-1, -5), c + Vector2(5, -2), c + Vector2(5, 4)], col)
			_limb(c + Vector2(-3, 0), c + Vector2(3, 0), col.darkened(0.25), 0.7)


## Herramienta en la mano: mango + cabeza, con ángulo `a` (alto = atrás/arriba, bajo = golpe).
func _draw_tool(tool: String, hand: Vector2, face: Vector2, side: Vector2, a: float) -> void:
	var len_h: float = 11.0
	var tip: Vector2 = hand + Vector2(face.x * cos(a) * len_h, face.y * 0.5 * cos(a) * len_h - sin(a) * len_h)
	var wood := Color8(110, 76, 42)
	var steel := Color8(176, 180, 190)
	_limb(hand, tip, wood, 0.9)
	var sd: Vector2 = side * Vector2(1, 0.5) * 3.0
	match tool:
		"axe":
			_poly([tip - sd * 0.2, tip + sd * 1.2, tip + sd * 1.2 + Vector2(0, 3), tip + Vector2(0, 3)], steel)
		"pick":
			_limb(tip - sd, tip + sd, steel, 0.9)
		"hammer":
			_poly([tip - sd * 0.9 + Vector2(0, -2), tip + sd * 0.9 + Vector2(0, -2), tip + sd * 0.9 + Vector2(0, 2), tip - sd * 0.9 + Vector2(0, 2)], Color8(120, 120, 128))
		"hoe":
			_limb(tip, tip + sd * 1.2 + Vector2(0, 3), steel, 0.9)
