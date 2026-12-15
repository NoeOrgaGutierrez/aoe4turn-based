extends SceneTree
## Captura final del arte ya guardado: terreno, edificios, recursos, aldeanos y explorador juntos, a tamaño de juego
## y ampliada, para comprobar que se ve un único estilo. Escribe `.arte/mapa_final.png`.
##
##     godot --headless --script art/codigo/captura.gd

const Validacion := preload("res://art/codigo/lib/validacion.gd")
const EQUIPO := Color(0.2, 0.35, 0.8)
const ANCHO := 640
const ALTO := 400
const AUMENTO := 2

var _catalogo: Dictionary


func _init() -> void:
	_catalogo = JSON.parse_string(FileAccess.get_file_as_string(Validacion.CATALOGO))
	var r := Image.create_empty(ANCHO, ALTO, false, Image.FORMAT_RGBA8)
	for f in range(-1, ALTO / 16 + 2):
		for c in range(-1, ANCHO / 64 + 2):
			var clave := "terrain/grass_%d" % ((f * 7 + c * 5 + 12) % 3)
			if c >= 8 and f >= 21 and f <= 24:
				clave = "terrain/water"
			elif c == 4 and f >= 14 and f <= 17:
				clave = "terrain/dirt"
			_poner(r, clave, Vector2i(c * 64 + (f % 2) * 32 + 32, f * 16 + 16), 0, 0)
	# Edificios (último fotograma: terminado), de atrás hacia delante.
	_poner(r, "building/town_center", Vector2i(200, 150), 3, 0)
	_poner(r, "building/mill", Vector2i(400, 140), 3, 0)
	_poner(r, "building/house", Vector2i(520, 170), 3, 0)
	_poner(r, "building/lumber_camp", Vector2i(80, 230), 3, 0)
	_poner(r, "building/mining_camp", Vector2i(560, 300), 3, 0)
	_poner(r, "building/farm", Vector2i(350, 290), 3, 0)
	# Recursos.
	for i in 3:
		_poner(r, "resource/tree_%d" % i, Vector2i(30 + i * 34, 330 + (i % 2) * 14), 0, 0)
	_poner(r, "resource/berry_bush", Vector2i(150, 330), 0, 0)
	_poner(r, "resource/gold_mine", Vector2i(240, 345), 0, 0)
	_poner(r, "resource/stone_mine", Vector2i(300, 360), 0, 0)
	# Aldeanos haciendo cosas distintas y explorador, en varias direcciones.
	_poner(r, "unit/villager_idle", Vector2i(200, 215), 0, 0)
	_poner(r, "unit/villager_walk_wood", Vector2i(260, 235), 2, 1)
	_poner(r, "unit/villager_chop", Vector2i(120, 330), 1, 5)
	_poner(r, "unit/villager_mine", Vector2i(215, 360), 1, 3)
	_poner(r, "unit/villager_farm", Vector2i(340, 300), 1, 7)
	_poner(r, "unit/villager_build", Vector2i(470, 175), 1, 0)
	_poner(r, "unit/villager_walk_food", Vector2i(420, 240), 3, 2)
	_poner(r, "unit/scout_walk", Vector2i(330, 215), 2, 6)
	_poner(r, "unit/scout_idle", Vector2i(300, 240), 0, 3)
	r.resize(ANCHO * AUMENTO, ALTO * AUMENTO, Image.INTERPOLATE_NEAREST)
	DirAccess.make_dir_recursive_absolute("res://.arte")
	r.save_png("res://.arte/mapa_final.png")
	print("VISTA .arte/mapa_final.png")
	quit(0)


## Pone el fotograma `fotograma` de la dirección `direccion` con el ancla en `pos`.
func _poner(destino: Image, clave: String, pos: Vector2i, fotograma: int, direccion: int) -> void:
	var e: Dictionary = _catalogo[clave]
	var t := Vector2i(int(e["frame_size"][0]), int(e["frame_size"][1]))
	var ancla := Vector2i(int(e["anchor"][0]), int(e["anchor"][1]))
	var n: int = int(e["frames"])
	var celda := Vector2i(mini(fotograma, n - 1), direccion % int(e["directions"])) * t
	var img := _con_equipo(Validacion.leer(e["sheet"]), Validacion.leer(e["mask"]) if e.has("mask") else null)
	destino.blend_rect(img, Rect2i(celda, t), pos - ancla)


func _con_equipo(img: Image, mascara: Image) -> Image:
	var r := img.duplicate() as Image
	if mascara == null:
		return r
	for y in r.get_height():
		for x in r.get_width():
			var m := mascara.get_pixel(x, y).a
			if m > 0.0:
				var c := r.get_pixel(x, y)
				var luz := c.get_luminance()
				var t := EQUIPO * (0.4 + luz)
				r.set_pixel(x, y, Color(lerpf(c.r, t.r, m), lerpf(c.g, t.g, m), lerpf(c.b, t.b, m), c.a))
	return r
