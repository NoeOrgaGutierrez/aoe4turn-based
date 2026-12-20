extends RefCounted
## Comprobaciones automáticas de las hojas dibujadas por código. Lo que no cubren (que se entienda lo que es, que
## guste) se mira a ojo: ver docs/ART.md.

const Hoja := preload("res://art/codigo/lib/hoja.gd")
const Losa := preload("res://art/codigo/lib/losa.gd")
const CATALOGO := "res://assets/art/catalog.json"
const MAX_COLORES := 48
## Los edificios (rampas de 4-5 tonos, madera, piedra, tejas, cristal...) tienen más paleta que una persona.
const MAX_COLORES_EDIFICIO := 96
## Cuánto puede cambiar la altura de la figura entre fotogramas de una misma dirección (una hoja puede declarar `vaiven`
## mayor: al hachear, la herramienta sube sobre la cabeza y baja a la altura del pecho).
const VAIVEN := 5
## Retratos de unidad: un busto cortado por la celda, que la llena.
const RETRATOS := ["villager", "scout", "spearman", "archer", "horseman", "raider", "clubman", "crossbowman", "slinger",
	"swordsman", "musketeer", "rifleman", "soldier", "cannon", "artillery", "tank", "fighter", "conquistador", "tercio"]
## Trozos sueltos que puede tener un fotograma de una hoja que declara `vuelo` (la sombra en el suelo y la nave en el aire).
const TROZOS_VUELO := 3


static func asset(modelo: RefCounted) -> Array[String]:
	var fallos: Array[String] = []
	var catalogo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CATALOGO))
	var paletas := {}
	for clave: String in modelo.hojas():
		var h: Dictionary = modelo.hojas()[clave]
		if not catalogo.has(clave):
			fallos.append("%s: no está en el catálogo; falta generarlo" % clave)
			continue
		var e: Dictionary = catalogo[clave]
		var img := leer(e["sheet"])
		var mascara: Image = leer(e["mask"]) if e.has("mask") else null
		if img == null or (e.has("mask") and mascara == null):
			fallos.append("%s: falta la hoja o su máscara" % clave)
			continue
		if int(e["frames"]) != int(h["fotogramas"]):
			fallos.append("%s: el catálogo dice %d fotogramas y el script %d" % [clave, e["frames"], h["fotogramas"]])
			continue
		var r := Hoja.dibujar(modelo, clave)
		if r["error"] != "":
			fallos.append(r["error"])
		elif r["hoja"].get_data() != img.get_data():
			fallos.append("%s: el PNG no es el que dibuja su script; vuelve a generarlo" % clave)
		for f in hoja(img, mascara, e, h.get("piezas", {}).size() > 0, int(h.get("vaiven", VAIVEN)), bool(h.get("vuelo", false))):
			fallos.append("%s: %s" % [clave, f])
		for c: int in colores(img):
			paletas[c] = true
	var tope: int = MAX_COLORES_EDIFICIO if modelo.hojas().keys().any(func(k: String) -> bool: return k.begins_with("building/")) \
		else MAX_COLORES
	if paletas.size() > tope:
		fallos.append("%d colores entre todas sus hojas (máximo %d)" % [paletas.size(), tope])
	return fallos


## Fallos de una hoja. `figura`: es un personaje, y su silueta debe ser estable entre fotogramas. `vuelo`: la figura va
## en el aire sobre su sombra (hasta `TROZOS_VUELO` trozos sueltos y los pies lejos del ancla).
static func hoja(img: Image, mascara: Image, e: Dictionary, figura: bool, vaiven: int = VAIVEN, vuelo: bool = false) -> Array[String]:
	var fallos: Array[String] = []
	var t := Vector2i(int(e["frame_size"][0]), int(e["frame_size"][1]))
	var n: int = int(e["frames"])
	var dirs: int = int(e["directions"])
	if img.get_size() != Vector2i(t.x * n, t.y * dirs):
		return ["la hoja mide %s y debería medir %s" % [img.get_size(), Vector2i(t.x * n, t.y * dirs)]]
	if mascara != null and mascara.get_size() != img.get_size():
		return ["la máscara no mide lo mismo que la hoja"]
	for d in dirs:
		var alturas: Array[int] = []
		for i in n:
			var donde := "dirección %d, fotograma %d" % [d, i]
			var cel := img.get_region(Rect2i(Vector2i(i, d) * t, t))
			var caja := cel.get_used_rect()
			if caja.size == Vector2i.ZERO:
				fallos.append("%s: vacío" % donde)
				continue
			alturas.append(caja.size.y)
			if String(e["sheet"]).contains("/terrain/"):
				# Las losas de terreno llenan su rombo entero y nada más: así encajan con las vecinas.
				var mal := 0
				var parcial: bool = String(e["sheet"]).contains("/terrain/fringe_")
				for y in t.y:
					for x in t.x:
						var opaco: bool = cel.get_pixel(x, y).a > 0.0
						# Los bordes entre terrenos (`fringe_`) solo cubren parte del rombo, pero nunca se salen.
						if opaco != Losa.dentro(x, y) and (opaco or not parcial):
							mal += 1
				if mal > 0:
					fallos.append("%s: %d píxeles no encajan con el rombo de la casilla" % [donde, mal])
				continue
			# Los paneles y los retratos de unidad (un busto cortado por la celda) llenan la suya.
			var llena: bool = String(e["sheet"]).contains("/ui/panel_") or retrato_de_unidad(String(e["sheet"]))
			if not llena and (caja.position.x < 1 or caja.position.y < 1 or caja.end.x > t.x - 1 or caja.end.y > t.y - 1):
				fallos.append("%s: toca el borde de la celda" % donde)
			# Los edificios no llevan suelo propio (lo pone el cimiento del bioma, #210): matas, estacas y barriles pueden ir sueltos.
			var sueltos := trozos(cel) - 1
			if sueltos > (TROZOS_VUELO if vuelo else 0) and not String(e["sheet"]).contains("/building/"):
				fallos.append("%s: %d trozos sueltos" % [donde, sueltos])
			var equipo := 0
			for y in t.y:
				for x in t.x:
					var c := cel.get_pixel(x, y)
					if c.a > 0.0 and c.a < 1.0:
						fallos.append("%s: píxel semitransparente en (%d, %d)" % [donde, x, y])
						return fallos
					if mascara == null or mascara.get_pixel(i * t.x + x, d * t.y + y).a <= 0.0:
						continue
					equipo += 1
					if c.a <= 0.0 or c.r8 != c.g8 or c.g8 != c.b8:
						fallos.append("%s: la máscara cubre un píxel que no es gris en (%d, %d)" % [donde, x, y])
						return fallos
			if mascara != null and equipo < 12:
				fallos.append("%s: casi no se ve el color de equipo (%d píxeles)" % [donde, equipo])
			# Los pies (lo más bajo) tienen que caer cerca del ancla.
			if figura and not vuelo and absi(caja.end.y - 1 - int(e["anchor"][1])) > 8:
				fallos.append("%s: los pies no están en el ancla" % donde)
		if figura and not alturas.is_empty() and alturas.max() - alturas.min() > vaiven:
			fallos.append("dirección %d: la altura salta de %d a %d píxeles" % [d, alturas.min(), alturas.max()])
	return fallos


## ¿Es la hoja del retrato de una unidad? («…/ui/portrait_<id>.png»)
static func retrato_de_unidad(hoja_png: String) -> bool:
	for id: String in RETRATOS:
		if hoja_png.ends_with("/ui/portrait_%s.png" % id):
			return true
	return false


static func colores(img: Image) -> Array:
	var r := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				r[c.to_rgba32()] = true
	return r.keys()


## Cuántos grupos de píxeles separados hay (contando las diagonales como unidas).
static func trozos(img: Image) -> int:
	var visto := {}
	var r := 0
	for y in img.get_height():
		for x in img.get_width():
			if visto.has(Vector2i(x, y)) or img.get_pixel(x, y).a <= 0.0:
				continue
			r += 1
			var cola: Array[Vector2i] = [Vector2i(x, y)]
			visto[Vector2i(x, y)] = true
			while not cola.is_empty():
				var p: Vector2i = cola.pop_back()
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var q := p + Vector2i(dx, dy)
						if visto.has(q) or q.x < 0 or q.y < 0 or q.x >= img.get_width() or q.y >= img.get_height():
							continue
						if img.get_pixelv(q).a > 0.0:
							visto[q] = true
							cola.append(q)
	return r


static func leer(ruta: String) -> Image:
	var datos := FileAccess.get_file_as_bytes(ruta)
	var i := Image.new()
	if datos.is_empty() or i.load_png_from_buffer(datos) != OK:
		return null
	i.convert(Image.FORMAT_RGBA8)
	return i
