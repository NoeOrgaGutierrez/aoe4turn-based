extends RefCounted
## Vistas ampliadas para revisar el arte a ojo. Se guardan en `.arte/`, que no entra en el repositorio.

const Validacion := preload("res://art/codigo/lib/validacion.gd")
const CARPETA := "res://.arte"
const HIERBA := Color8(118, 158, 72)
const EQUIPO := Color(0.2, 0.35, 0.8) # el mismo que usa el mapa
const LADO := 1536 # más grande, Read la reduce y se pierden píxeles


## Hoja ampliada (en el orden de la hoja: los fotogramas de cada dirección, seguidos) y el asset junto al arte que ya hay. Devuelve las rutas.
static func guardar(clave: String, img: Image, mascara: Image, e: Dictionary) -> Array[String]:
	DirAccess.make_dir_recursive_absolute(CARPETA)
	var base := CARPETA.path_join(clave.replace("/", "_"))
	var t := Vector2i(int(e["frame_size"][0]), int(e["frame_size"][1]))
	var color := _con_equipo(img, mascara)
	var rutas: Array[String] = []
	# Filas con direcciones enteras, hasta llenar el ancho a 4 aumentos.
	var por_fila: int = mini(int(e["frames"]) * maxi(1, LADO / 4 / t.x / int(e["frames"])), LADO / t.x)
	var total: int = int(e["frames"]) * int(e["directions"])
	por_fila = mini(por_fila, total)
	var aumento: int = clampi(LADO / (por_fila * t.x), 1, 6)
	var filas: int = maxi(1, LADO / (t.y * aumento))
	var paginas: int = ceili(float(total) / (por_fila * filas))
	for p in paginas:
		var n: int = mini(por_fila * filas, total - p * por_fila * filas)
		var r := Image.create_empty(por_fila * t.x, ceili(float(n) / por_fila) * t.y, false, Image.FORMAT_RGBA8)
		r.fill(HIERBA)
		for k in n:
			var c: int = p * por_fila * filas + k
			var origen := Vector2i(c % int(e["frames"]), c / int(e["frames"])) * t
			r.blend_rect(color, Rect2i(origen, t), Vector2i(k % por_fila, k / por_fila) * t)
		r.resize(r.get_width() * aumento, r.get_height() * aumento, Image.INTERPOLATE_NEAREST)
		for x in range(0, r.get_width(), t.x * aumento):
			r.fill_rect(Rect2i(x, 0, 1, r.get_height()), HIERBA.darkened(0.2))
		for y in range(0, r.get_height(), t.y * aumento):
			r.fill_rect(Rect2i(0, y, r.get_width(), 1), HIERBA.darkened(0.2))
		rutas.append("%s%s.png" % [base, "" if paginas == 1 else "_%d" % (p + 1)])
		r.save_png(rutas[-1])
	rutas.append(base + "_en_el_mapa.png")
	_en_el_mapa(color, e, t).save_png(rutas[-1])
	return rutas


## El asset sobre hierba del juego, al lado de una casa y un aldeano: tamaño, estilo y encaje en la casilla.
static func _en_el_mapa(color: Image, e: Dictionary, t: Vector2i) -> Image:
	var catalogo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Validacion.CATALOGO))
	var r := Image.create_empty(384, 256, false, Image.FORMAT_RGBA8)
	for f in range(-1, 18):
		for c in range(-1, 7):
			var clave := "terrain/grass_%d" % ((f * 7 + c * 5 + 12) % 3)
			_poner(r, catalogo, clave, Vector2i(c * 64 + (f % 2) * 32, f * 16), Vector2i.ZERO)
	_poner(r, catalogo, "building/house", Vector2i(96, 144), Vector2i(3, 0))
	_poner(r, catalogo, "unit/villager_idle", Vector2i(192, 144), Vector2i(0, 0))
	var ancla := Vector2i(int(e["anchor"][0]), int(e["anchor"][1]))
	var dirs: int = int(e["directions"])
	if dirs == 1:
		r.blend_rect(color, Rect2i(Vector2i(t.x * (int(e["frames"]) - 1) if t.x > 64 else 0, 0), t), Vector2i(288, 192) - ancla)
	else:
		for k in 3: # de frente, de lado y de espaldas
			var d: int = [0, 6, 3][k]
			r.blend_rect(color, Rect2i(Vector2i(0, d * t.y), t), Vector2i(224 + k * 48, 160 + (k % 2) * 32) - ancla)
	r.resize(r.get_width() * 4, r.get_height() * 4, Image.INTERPOLATE_NEAREST)
	return r


static func _poner(r: Image, catalogo: Dictionary, clave: String, donde: Vector2i, celda: Vector2i) -> void:
	if not catalogo.has(clave):
		return
	var e: Dictionary = catalogo[clave]
	var t := Vector2i(int(e["frame_size"][0]), int(e["frame_size"][1]))
	var img := _con_equipo(Validacion.leer(e["sheet"]), Validacion.leer(e["mask"]) if e.has("mask") else null)
	r.blend_rect(img, Rect2i(celda * t, t), donde - Vector2i(int(e["anchor"][0]), int(e["anchor"][1])))


## Misma cuenta que `team_color.gdshader`.
static func _con_equipo(img: Image, mascara: Image) -> Image:
	var r: Image = img.duplicate()
	if mascara != null:
		for y in r.get_height():
			for x in r.get_width():
				if mascara.get_pixel(x, y).a > 0.0:
					var c := r.get_pixel(x, y)
					r.set_pixel(x, y, Color(minf(c.r * EQUIPO.r * 1.6, 1), minf(c.g * EQUIPO.g * 1.6, 1),
						minf(c.b * EQUIPO.b * 1.6, 1), c.a))
	return r
