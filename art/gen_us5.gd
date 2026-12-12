extends SceneTree
## Genera SIN Blender los iconos y paneles de la interfaz de la US5 (determinista, sin red):
## iconos 24×24 de recursos, población, aldeano, edificios y botones; retratos 48×48 y paneles
## de madera y piedra 48×48 (para 9-slice). Claves `ui/<nombre>` en el catálogo (FR-030/031/032).
## `art/build_art.sh icons` los sustituye por el render de Blender cuando está disponible.
## Uso: godot --headless --script art/gen_us5.gd

const CATALOG := "res://assets/art/catalog.json"
const OUT := "res://assets/art/ui"
const OUTLINE := Color8(28, 22, 16, 255)
const WOOD := Color8(128, 86, 46)
const WOOD_LIGHT := Color8(176, 124, 70)
const STONE := Color8(150, 150, 158)
const STONE_DARK := Color8(104, 104, 114)
const GOLD := Color8(240, 200, 52)
const RED := Color8(196, 52, 80)
const GREEN := Color8(94, 150, 60)
const SKIN := Color8(240, 204, 166)
const BLUE := Color8(54, 90, 204)
const ROOF := Color8(168, 70, 52)
const ICONS: Array[String] = [
	"food", "wood", "gold", "stone", "population", "villager", "house", "lumber_camp", "mill",
	"farm", "mining_camp", "town_center", "rally", "cancel",
]
const PORTRAITS: Array[String] = [
	"villager", "house", "lumber_camp", "mill", "farm", "mining_camp", "town_center",
]

var _catalog: Dictionary = {}
var _img: Image


func _init() -> void:
	var f := FileAccess.open(CATALOG, FileAccess.READ)
	if f != null:
		_catalog = JSON.parse_string(f.get_as_text())
	DirAccess.make_dir_recursive_absolute(OUT)
	for n in ICONS:
		_draw_icon(n)
		_save(n, _outline(_img), 12, 12)
	for n in PORTRAITS:
		_draw_icon(n)
		_save("portrait_" + n, _portrait(_outline(_img)), 24, 24)
	_save("panel_wood", _panel(WOOD, WOOD_LIGHT, true), 24, 24)
	_save("panel_stone", _panel(STONE_DARK, STONE, false), 24, 24)
	var out := FileAccess.open(CATALOG, FileAccess.WRITE)
	out.store_string(JSON.stringify(_catalog, "  ", true) + "\n")
	out.close()
	quit(0)


func _draw_icon(n: String) -> void:
	_img = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	_img.fill(Color(0, 0, 0, 0))
	call("_icon_" + n)


# ---- primitivas ----

func _rect(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if x >= 0 and y >= 0 and x < _img.get_width() and y < _img.get_height():
				_img.set_pixel(x, y, c)


func _disc(cx: float, cy: float, r: float, c: Color) -> void:
	for y in _img.get_height():
		for x in _img.get_width():
			if Vector2(x + 0.5, y + 0.5).distance_to(Vector2(cx, cy)) <= r:
				_img.set_pixel(x, y, c)


## Triángulo con base horizontal en `base_y` entre `x0` y `x1` y vértice en (`apex_x`, `apex_y`).
func _tri(x0: int, x1: int, base_y: int, apex_x: int, apex_y: int, c: Color) -> void:
	for y in range(apex_y, base_y + 1):
		var t: float = float(y - apex_y) / float(maxi(base_y - apex_y, 1))
		var l: int = int(round(lerpf(apex_x, x0, t)))
		var r: int = int(round(lerpf(apex_x, x1, t)))
		_rect(l, y, r, y, c)


func _outline(src: Image) -> Image:
	var out: Image = src.duplicate()
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for y in src.get_height():
		for x in src.get_width():
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d in dirs:
				var p := Vector2i(x, y) + d
				if p.x >= 0 and p.y >= 0 and p.x < src.get_width() and p.y < src.get_height() \
						and src.get_pixel(p.x, p.y).a > 0.0:
					out.set_pixel(x, y, OUTLINE)
					break
	return out


# ---- iconos ----

func _icon_food() -> void:
	_disc(8, 14, 4.5, RED)
	_disc(15, 13, 4.5, RED)
	_disc(11.5, 9, 4.0, Color8(220, 70, 96))
	_rect(11, 3, 12, 6, GREEN)
	_rect(12, 4, 15, 5, GREEN)


func _icon_wood() -> void:
	_rect(3, 14, 20, 19, WOOD)
	_rect(3, 14, 20, 15, WOOD_LIGHT)
	_rect(6, 8, 17, 13, WOOD)
	_rect(6, 8, 17, 9, WOOD_LIGHT)
	_disc(4.5, 16.5, 2.4, Color8(214, 170, 110))


func _icon_gold() -> void:
	_disc(12, 12, 8, GOLD)
	_disc(12, 12, 5.5, Color8(255, 230, 120))
	_rect(11, 8, 12, 15, GOLD)


func _icon_stone() -> void:
	_tri(3, 20, 19, 12, 5, STONE)
	_tri(11, 20, 19, 14, 9, STONE_DARK)
	_rect(3, 17, 20, 19, STONE_DARK)


func _icon_population() -> void:
	_disc(12, 7, 4.2, SKIN)
	_rect(7, 12, 16, 20, BLUE)


func _icon_villager() -> void:
	_icon_population()


func _icon_house() -> void:
	_rect(5, 11, 18, 20, Color8(214, 190, 150))
	_tri(2, 21, 11, 12, 3, ROOF)
	_rect(10, 14, 13, 20, WOOD)


func _icon_lumber_camp() -> void:
	_rect(4, 14, 19, 20, WOOD)
	_tri(2, 21, 14, 12, 4, Color8(70, 60, 44))
	_rect(10, 14, 13, 20, Color8(60, 40, 24))
	_rect(15, 9, 16, 13, WOOD_LIGHT)


func _icon_mill() -> void:
	_rect(8, 10, 15, 20, Color8(214, 190, 150))
	_tri(7, 16, 10, 12, 5, ROOF)
	_rect(3, 11, 20, 12, WOOD_LIGHT)
	_rect(11, 3, 12, 20, WOOD_LIGHT)


func _icon_farm() -> void:
	_rect(3, 11, 20, 20, Color8(124, 90, 52))
	for x in range(4, 20, 3):
		_rect(x, 6, x + 1, 19, Color8(224, 196, 74))


func _icon_mining_camp() -> void:
	_tri(2, 21, 20, 12, 5, STONE_DARK)
	_rect(9, 13, 14, 20, Color8(40, 34, 30))
	_rect(8, 11, 15, 12, WOOD)


func _icon_town_center() -> void:
	_rect(4, 10, 19, 20, Color8(190, 170, 140))
	_rect(4, 7, 7, 10, Color8(190, 170, 140))
	_rect(16, 7, 19, 10, Color8(190, 170, 140))
	_rect(10, 14, 13, 20, WOOD)
	_rect(11, 2, 12, 9, WOOD_LIGHT)
	_rect(13, 3, 17, 5, BLUE)


func _icon_rally() -> void:
	_rect(6, 3, 7, 20, WOOD_LIGHT)
	_rect(8, 3, 19, 8, Color8(76, 200, 255))


func _icon_cancel() -> void:
	for i in 14:
		_rect(5 + i, 5 + i, 6 + i, 6 + i, RED)
		_rect(18 - i, 5 + i, 19 - i, 6 + i, RED)


# ---- retratos y paneles ----

## Retrato 48×48: icono ampliado ×2 sobre un fondo de piedra enmarcado.
func _portrait(icon: Image) -> Image:
	var big: Image = icon.duplicate()
	big.resize(44, 44, Image.INTERPOLATE_NEAREST)
	var out := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	out.fill(OUTLINE)
	out.fill_rect(Rect2i(1, 1, 46, 46), STONE_DARK)
	out.fill_rect(Rect2i(2, 2, 44, 44), Color8(122, 140, 110))
	out.blend_rect(big, Rect2i(0, 0, 44, 44), Vector2i(2, 2))
	return out


## Panel 48×48 para 9-slice (márgenes de 6 px): veta o piedra, marco oscuro y bisel claro.
func _panel(base: Color, light: Color, grain: bool) -> Image:
	var out := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var c: Color = base
			if grain and y % 6 == 0:
				c = base.darkened(0.12)
			elif not grain and (x * 7 + y * 13) % 11 == 0:
				c = base.lightened(0.1)
			if x < 6 or y < 6 or x >= 42 or y >= 42:
				c = base.darkened(0.2)
			if x == 0 or y == 0 or x == 47 or y == 47:
				c = OUTLINE
			elif x == 1 or y == 1:
				c = light
			out.set_pixel(x, y, c)
	return out


func _save(icon_name: String, img: Image, ax: int, ay: int) -> void:
	var path := "%s/%s.png" % [OUT, icon_name]
	if img.save_png(path) != OK:
		push_error("no se pudo guardar %s" % path)
		quit(1)
		return
	_catalog["ui/%s" % icon_name] = {
		"sheet": path, "frame_size": [img.get_width(), img.get_height()], "frames": 1,
		"directions": 1, "fps": 1.0, "loop": false, "anchor": [ax, ay],
	}
