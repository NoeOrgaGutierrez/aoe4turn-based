extends RefCounted
## Escribe las hojas PNG y su entrada en `assets/art/catalog.json`, en el formato que lee `ArtCatalog`.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const CATALOGO := "res://assets/art/catalog.json"


## Dibuja `clave` entera con `modelo` (ver `unidad.gd`): {error, hoja, mascara, entrada}. No escribe nada.
static func dibujar(modelo: RefCounted, clave: String) -> Dictionary:
	var h: Dictionary = modelo.hojas()[clave]
	var n: int = h["fotogramas"]
	var dirs: int = h.get("direcciones", 8)
	var t: Vector2i = h.get("tamano", Vector2i(64, 72))
	var ancla: Vector2i = h.get("ancla", Vector2i(32, 56))
	var hoja := Image.create_empty(t.x * n, t.y * dirs, false, Image.FORMAT_RGBA8)
	var mascara := Image.create_empty(t.x * n, t.y * dirs, false, Image.FORMAT_RGBA8)
	var maximos := {}
	for d in dirs:
		for i in n:
			var l: Variant = modelo.fotograma(clave, d, i) # `Lienzo` o `Losa` (terreno)
			var r: Array[Image] = l.resolver()
			hoja.blit_rect(r[0], Rect2i(Vector2i.ZERO, t), Vector2i(i * t.x, d * t.y))
			mascara.blit_rect(r[1], Rect2i(Vector2i.ZERO, t), Vector2i(i * t.x, d * t.y))
			for g: String in l.visibles:
				maximos["%s %d" % [g, i]] = maxi(int(maximos.get("%s %d" % [g, i], 0)), l.visibles[g])
	for g: String in h.get("piezas", {}):
		for i in n:
			if int(maximos.get("%s %d" % [g, i], 0)) < int(h["piezas"][g]):
				return {"error": "%s: en el fotograma %d casi no se ve «%s» en ninguna dirección" % [clave, i, g]}
	var ruta := "res://assets/art/%s.png" % clave
	var entrada := {"sheet": ruta, "frame_size": [t.x, t.y], "frames": n, "directions": dirs, "fps": float(h["fps"]),
		"loop": bool(h["bucle"]), "anchor": [ancla.x, ancla.y]}
	if mascara.get_used_rect().size == Vector2i.ZERO:
		mascara = null
	else:
		entrada["mask"] = ruta.replace(".png", "_mask.png")
	return {"error": "", "hoja": hoja, "mascara": mascara, "entrada": entrada}


## Guarda lo que devuelve `dibujar()`. Devuelve "" o el error.
static func guardar(clave: String, r: Dictionary) -> String:
	var e: Dictionary = r["entrada"]
	DirAccess.make_dir_recursive_absolute(String(e["sheet"]).get_base_dir())
	if r["hoja"].save_png(e["sheet"]) != OK or (e.has("mask") and r["mascara"].save_png(e["mask"]) != OK):
		return "no se pudo guardar %s" % e["sheet"]
	return _apuntar(clave, e)


## Varios procesos pueden generar a la vez: el catálogo se cierra con una carpeta mientras se reescribe.
static func _apuntar(clave: String, entrada: Dictionary) -> String:
	var cerrojo := ProjectSettings.globalize_path("res://.arte_cerrojo")
	var intentos := 0
	while DirAccess.make_dir_absolute(cerrojo) != OK and intentos < 400: # a los 20 s se da por abandonado
		OS.delay_msec(50)
		intentos += 1
	var error := _reescribir(clave, entrada)
	DirAccess.remove_absolute(cerrojo)
	return error


static func _reescribir(clave: String, entrada: Dictionary) -> String:
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOGO))
	if typeof(datos) != TYPE_DICTIONARY:
		return "catalog.json no se puede leer"
	datos[clave] = entrada
	var f := FileAccess.open(CATALOGO, FileAccess.WRITE)
	f.store_string(_json(datos, 0, "") + "\n")
	f.close()
	return ""


## JSON con las claves ordenadas y los enteros sin decimales (solo `fps` los lleva), para que el diff sea pequeño.
static func _json(v: Variant, nivel: int, clave: String) -> String:
	var s := "  ".repeat(nivel + 1)
	var fin := "\n" + "  ".repeat(nivel)
	if typeof(v) == TYPE_DICTIONARY:
		var ks: Array = v.keys()
		ks.sort()
		return "{\n" + ",\n".join(ks.map(func(k: String) -> String:
			return s + JSON.stringify(k) + ": " + _json(v[k], nivel + 1, k))) + fin + "}"
	if typeof(v) == TYPE_ARRAY:
		return "[\n" + ",\n".join(v.map(func(x: Variant) -> String: return s + _json(x, nivel + 1, ""))) + fin + "]"
	if typeof(v) == TYPE_FLOAT and clave != "fps" and v == floorf(v):
		return str(int(v))
	if typeof(v) == TYPE_FLOAT and v == floorf(v):
		return "%.1f" % v
	return JSON.stringify(v)
