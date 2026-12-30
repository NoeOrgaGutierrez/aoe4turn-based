extends "res://art/codigo/3d/generar_unidades.gd"
## Retratos de las unidades (`ui/portrait_<tropa>_<civ>_age<N>`): el mismo modelo que en el mapa, de cerca y de cintura para arriba. Se
## fotografían todos los de una civilización a la vez y se recortan (docs/ART.md).
##
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script art/codigo/3d/generar_retratos.gd -- inglaterra [clave...] [--vista]
##
## `clave`: solo las tropas cuyo nombre contenga alguna; sin ella, todas (varios GB de memoria: de una en una).
const LADO := 84
## Celda de la foto: el retrato y, alrededor, sitio para lanzas y piernas, que se recortan.
const CELDA := Vector2i(140, 208)
const RECORTE := Vector2i(28, 86)
## Encuadre: [ampliación, altura de los pies en el retrato].
const A_PIE := [2.85, 117]
const MONTADA := [1.75, 92]
const ENCUADRES := {"catapult": [1.35, 72], "cannon": [1.45, 70], "artillery": [1.35, 68], "nest_of_bees": [1.45, 70], "great_bombard": [1.35, 70], "tank": [1.55, 66], "rocket_launcher": [1.40, 68], "fighter": [1.60, 124], "janissary": [2.55, 117]}


## Hace de modelo ante `_hoja`: cada celda es una tropa distinta, de frente y algo girada.
class Album:
	extends RefCounted
	var modelo: RefCounted
	var claves: Array
	var hojas: Dictionary
	var _celda := 0

	func construir(taller: RefCounted, _clave: String, i: int, _n: int) -> void:
		var fila := _celda % 8
		_celda += 1
		if i * 8 + fila >= claves.size():
			return
		var clave: String = claves[i * 8 + fila]
		modelo.construir(taller, clave, 0, hojas[clave]["cuadros"])
		var e := _encuadre(clave, hojas[clave])
		var sube: float = (CELDA.y - RECORTE.y - e[1]) / (PX * cos(PI / 6))
		var giro := Basis(Vector3.UP, fila * PI / 4 + 0.12).scaled(Vector3.ONE * e[0])
		taller.postura = Transform3D(giro, Vector3(0, sube, 0)) * taller.postura

	static func _encuadre(clave: String, hoja: Dictionary) -> Array:
		for tipo: String in ENCUADRES:
			if clave.begins_with("unit/%s_" % tipo):
				return ENCUADRES[tipo]
		if clave.begins_with("unit/scout_") and clave.ends_with("_age6"):
			return ENCUADRES["tank"]
		if clave.begins_with("unit/general_") and clave.ends_with("_age6"):
			return [1.30, 72]
		if clave.contains("_wagon_") and clave.contains("_camion_"):
			return [1.30, 62]
		return MONTADA if hoja.get("tamano", Vector2i.ZERO).x >= 96 else A_PIE


func _trabajar() -> void:
	var pedidos: Array = Array(OS.get_cmdline_user_args())
	var vista: bool = "--vista" in pedidos
	pedidos.erase("--vista")
	_preparar_luces()
	var album := Album.new()
	album.modelo = load("res://art/codigo/3d/unidades/%s.gd" % pedidos[0]).new()
	album.hojas = album.modelo.hojas()
	album.claves = album.hojas.keys().filter(func(c: String) -> bool: return "_idle" in c and (pedidos.size() < 2 or pedidos.slice(1).any(func(p: String) -> bool: return c.contains(p))))
	var foto: Array = await _hoja(album, "", {"cuadros": ceili(album.claves.size() / 8.0), "tamano": CELDA,
		"ancla": Vector2i(CELDA.x / 2, CELDA.y), "vuela": true, "sin_sombra": true})
	if vista:
		_guardar_vista("retratos_%s" % pedidos[0], foto[0], foto[1])
	for k in album.claves.size():
		if vista:
			break
		var clave: String = String(album.claves[k]).replace("unit/", "ui/portrait_").replace("_idle", "")
		var zona := Rect2i(Vector2i(k / 8, k % 8) * CELDA + RECORTE, Vector2i.ONE * LADO)
		var ruta := "res://assets/art/%s.png" % clave
		var entrada := {"sheet": ruta, "mask": ruta.replace(".png", "_mask.png"), "frame_size": [LADO, LADO], "frames": 1, "directions": 1,
			"fps": 1.0, "loop": false, "anchor": [LADO / 2, LADO], "render": "3d"}
		var error := Hoja.guardar(clave, {"hoja": foto[0].get_region(zona), "mascara": foto[1].get_region(zona), "entrada": entrada})
		print("%s: %s" % [clave, "hecho" if error == "" else error])
	quit()
