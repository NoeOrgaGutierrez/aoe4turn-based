extends SceneTree
## Mosaico de terreno para revisar a ojo cómo encajan las losas entre sí (costuras, bordes entre biomas, orillas, vados,
## montañas) tal como las coloca el mapa del juego. Lee `assets/art/` (hay que haber generado antes) y escribe
## `.arte/mosaico_<escena>.png`, ampliado.
##
##     godot --headless --script art/codigo/mosaico.gd -- <escena> [fase [x y ancho alto]]
##
## Escenas: biomas, rio, lago, montanas, recursos (todos los recursos y sus etapas), arboles (los 24 árboles; `fase` = etapa
## 0..3). `fase` (0..3) es también el fotograma de oleaje del agua profunda y el vado. Con
## `x y ancho alto` (píxeles del mosaico ampliado) escribe `mosaico_<escena>_zoom.png`: ese recorte otra vez ×2 (o ×N con un
## séptimo argumento).

const Validacion := preload("res://art/codigo/lib/validacion.gd")
const Losa := preload("res://art/codigo/lib/losa.gd")

## Terreno de cada letra del plano: clave de la losa, número de variantes, prioridad (como `data/biomes.json`) y clave del borde.
const TERRENOS := {
	"g": ["terrain/grass_%d", 3, 0, ""],
	"l": ["terrain/leaf_%d", 2, 1, "terrain/fringe_leaf"],
	"s": ["terrain/sand_%d", 2, 2, "terrain/fringe_sand"],
	"n": ["terrain/snow_%d", 2, 3, "terrain/fringe_snow"],
	"d": ["terrain/dirt", 1, 0, ""],
	"m": ["terrain/mountain_%d", 4, 4, "terrain/fringe_mountain"],
	"w": ["terrain/water", 1, 0, ""],
	"D": ["terrain/deep_water", 1, 0, ""],
	"f": ["terrain/ford", 1, 0, ""],
}
const AGUAS := "wDf"
## Profundidad: el agua más somera (mayor número) se mete con su borde en la más profunda.
const PROF_AGUA := {"D": 0, "w": 1, "f": 2}
const FRINGE_AGUA := {"w": "terrain/fringe_water", "f": "terrain/fringe_ford"}
const AUMENTO := 2
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]

const ESCENAS := {
	"biomas": [
		"gggggggggggllllll",
		"gggggggggglllllll",
		"ggggggggglllllllg",
		"gggddgggglllllggg",
		"gggddgggggllggggg",
		"gggggggggggggggss",
		"ggggggggggggssssss",
		"nnngggggggssssssss",
		"nnnnnggggggssssss",
		"nnnnnnggggggsssss",
		"nnnnnnngggggggsss",
		"nnnnnnnngggggggss",
	],
	"rio": [
		"ggggggggDDggggggg",
		"gggggggDDDDgggggg",
		"ggggggDDDDDggsssg",
		"gggggDDDDDDgssssg",
		"gggggDDDDffgssssg",
		"ggggggDDDffggsssg",
		"gggggDDDDDDggggll",
		"ggggggDDDDDgggwll",
		"gggggggDDDgggwwww",
		"ggggggggDDDgwwwwg",
		"ggggggggggDDwwwgg",
		"gggggggggggwwwggg",
	],
	"lago": [
		"sssssssssssssssss",
		"ssssssDDDDssssssn",
		"sssssDDDDDDsssnnn",
		"ssssDDDDDDDDssnnn",
		"sssDDDDDDDDDDsnnn",
		"sssDDDDDwwDDDssnn",
		"ssssDDDDwwDDssssn",
		"sssssDDDDDDDsssss",
		"sssssssDDDDsssggg",
		"sssssssssssssgggg",
		"ssssssssssssggggg",
		"ssssssssssssggggg",
	],
	"montanas": [
		"nnnnnnnnnnnnnnnnn",
		"nnnnnmmnnnnnnnnnn",
		"nnnnmmmmmnnnnnnnn",
		"nnnnmmmmmmnnnnnnn",
		"ggnnnmmmmmmnnnggg",
		"gggggnmmmmmmggggg",
		"ggggggggmmmmmgggg",
		"gggggggggmmmggggg",
		"ggggggggggggggggg",
		"gggggggggssssgggg",
		"ggggggggsssssssgg",
		"gggggggggssssgggg",
	],
}
## Escenas de recursos: un terreno llano de este lado, con los sprites puestos a mano (ver `_recursos` y `_arboles`).
const LLANO := 30

var _catalogo: Dictionary
var _hojas: Dictionary = {}
var _fase: int = 0


func _init() -> void:
	_catalogo = JSON.parse_string(FileAccess.get_file_as_string(Validacion.CATALOGO))
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var escena: String = args[0] if args.size() > 0 else "biomas"
	_fase = int(args[1]) if args.size() > 1 else 0
	var plano: Array = ESCENAS.get(escena, [])
	if plano.is_empty():
		for y in LLANO:
			plano.append("g".repeat(LLANO))
	var h: int = plano.size()
	var w: int = String(plano[0]).length()
	var ancho: int = (w + h) * 32 + 64
	var alto: int = (w + h) * 16 + 160
	var r := Image.create_empty(ancho, alto, false, Image.FORMAT_RGBA8)
	r.fill(Color8(16, 18, 24))
	var origen := Vector2i(h * 32 + 32, 112)
	for y in h:
		for x in w:
			_losa(r, plano, x, y, origen)
	for y in h:
		for x in w:
			_bordes(r, plano, x, y, origen)
	if escena == "recursos":
		_recursos(r, origen)
	elif escena == "arboles":
		_arboles(r, origen)
	else:
		_picos(r, plano, origen)
	r.resize(r.get_width() * AUMENTO, r.get_height() * AUMENTO, Image.INTERPOLATE_NEAREST)
	var nombre: String = escena
	if args.size() >= 6:
		# Recorte ampliado (x y ancho alto, en píxeles del mosaico ya ampliado) para ver los detalles de cerca.
		var zona := Rect2i(int(args[2]), int(args[3]), int(args[4]), int(args[5]))
		var f: int = int(args[6]) if args.size() > 6 else 2
		r = r.get_region(zona)
		r.resize(r.get_width() * f, r.get_height() * f, Image.INTERPOLATE_NEAREST)
		nombre += "_zoom"
	DirAccess.make_dir_recursive_absolute("res://.arte")
	r.save_png("res://.arte/mosaico_%s.png" % nombre)
	print("VISTA .arte/mosaico_%s.png" % nombre)
	quit(0)


func _terreno(plano: Array, x: int, y: int) -> String:
	if y < 0 or x < 0 or y >= plano.size() or x >= String(plano[y]).length():
		return ""
	return String(plano[y])[x]


func _variante(x: int, y: int, n: int) -> int:
	var k: int = ((x * 73856093) ^ (y * 19349663) ^ 5381) & 0x7fffffff
	return ((k ^ (k >> 13)) * 1274126177 & 0x7fffffff) % n


func _pos(origen: Vector2i, x: int, y: int) -> Vector2i:
	return origen + Vector2i((x - y) * 32, (x + y) * 16)


func _losa(r: Image, plano: Array, x: int, y: int, origen: Vector2i) -> void:
	var c: String = _terreno(plano, x, y)
	var t: Array = TERRENOS[c]
	var clave: String = String(t[0]) % _variante(x, y, int(t[1])) if "%" in String(t[0]) else String(t[0])
	var marco: int = 0
	if c in AGUAS:
		var mascara := 0
		for i in 4:
			var v: String = _terreno(plano, x + DIRS[i].x, y + DIRS[i].y)
			if v != "" and not v in AGUAS:
				mascara |= 1 << i
		marco = mascara
		if c != "w" and _fase > 0:
			clave += "_%d" % _fase
	_poner(r, clave, marco, _pos(origen, x, y))


func _bordes(r: Image, plano: Array, x: int, y: int, origen: Vector2i) -> void:
	var c: String = _terreno(plano, x, y)
	var agua: bool = c in AGUAS
	var propio: int = PROF_AGUA[c] if agua else int(TERRENOS[c][2])
	var mascaras := {}
	for i in 4:
		var v: String = _terreno(plano, x + DIRS[i].x, y + DIRS[i].y)
		if v == "" or v == c:
			continue
		if agua:
			# El agua más somera se mete en la más profunda con su borde.
			if v in AGUAS and PROF_AGUA[v] > propio:
				mascaras[v] = int(mascaras.get(v, 0)) | (1 << i)
		elif not v in AGUAS:
			var t: Array = TERRENOS[v]
			if String(t[3]) != "" and int(t[2]) > propio:
				mascaras[v] = int(mascaras.get(v, 0)) | (1 << i)
	var orden: Array = mascaras.keys()
	orden.sort_custom(func(a: String, b: String) -> bool:
		return (PROF_AGUA[a] if a in AGUAS else int(TERRENOS[a][2])) < (PROF_AGUA[b] if b in AGUAS else int(TERRENOS[b][2])))
	for v: String in orden:
		var clave: String = FRINGE_AGUA[v] if v in AGUAS else String(TERRENOS[v][3])
		_poner(r, clave, int(mascaras[v]) - 1, _pos(origen, x, y))


## Picos de montaña (`resource/mountain_peak`, un fotograma por variante): se dibujan de atrás hacia delante, como las entidades.
func _picos(r: Image, plano: Array, origen: Vector2i) -> void:
	if not _catalogo.has("resource/mountain_peak"):
		return
	var h: int = plano.size()
	var w: int = String(plano[0]).length()
	for suma in h + w:
		for y in h:
			var x: int = suma - y
			if x >= 0 and x < w and _terreno(plano, x, y) == "m":
				_poner(r, "resource/mountain_peak", _variante(x + 3, y + 5, 4), _pos(origen, x, y))


## Todos los recursos que no son árboles, uno por fila y sus cuatro etapas (fotogramas 0..3) por columnas.
func _recursos(r: Image, origen: Vector2i) -> void:
	var claves: Array = []
	for k: String in _catalogo:
		if k.begins_with("resource/") and not k.begins_with("resource/tree_") and k != "resource/mountain_peak":
			claves.append(k)
	claves.sort()
	for i in claves.size():
		for etapa in 4:
			_poner(r, claves[i], etapa, origen + Vector2i(-150 + etapa * 100, 290 + i * 58))


## Los árboles de cada bioma (pradera, bosque, desierto, nieve): una fila por bioma, una columna por variante.
func _arboles(r: Image, origen: Vector2i) -> void:
	var prefijos: Array = ["resource/tree_%d", "resource/tree_forest_%d", "resource/tree_desert_%d", "resource/tree_snow_%d"]
	for b in prefijos.size():
		for v in 6:
			_poner(r, String(prefijos[b]) % v, _fase, origen + Vector2i(-250 + v * 100, 300 + b * 110))


func _poner(r: Image, clave: String, marco: int, donde: Vector2i) -> void:
	if not _catalogo.has(clave):
		return
	var e: Dictionary = _catalogo[clave]
	var t := Vector2i(int(e["frame_size"][0]), int(e["frame_size"][1]))
	if not _hojas.has(clave):
		_hojas[clave] = Validacion.leer(e["sheet"])
	var img: Image = _hojas[clave]
	if img == null:
		return
	marco = clampi(marco, 0, int(e["frames"]) - 1)
	var ancla := Vector2i(int(e["anchor"][0]), int(e["anchor"][1]))
	r.blend_rect(img, Rect2i(Vector2i(marco, 0) * t, t), donde - ancla)
