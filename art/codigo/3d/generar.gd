extends SceneTree
## Modela en 3D lo que hay en `edificios/`, `recursos/` y `terreno/` de `art/codigo/3d/`, lo fotografía con la cámara isométrica del juego y guarda la
## hoja, la máscara de color y su entrada del catálogo (docs/ART.md). Necesita pantalla: en la nube, xvfb-run.
##
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script art/codigo/3d/generar.gd -- casa_inglaterra [clave] [--vista [--fases | --dano]]
##
## `clave`: solo las hojas cuyo nombre la contenga (con `@` al final, el nombre acaba ahí). `--vista`: no guarda en `assets/`, solo la foto terminada en `.arte/`.
##
## Cada foto suma muchas luces con sombra: un sol cálido (varias, juntas, para que el borde sea suave) y un cielo azulado.

const Taller := preload("res://art/codigo/3d/taller.gd")
const Hoja := preload("res://art/codigo/lib/hoja.gd")
const Escalas := preload("res://art/codigo/3d/escalas.gd")
const RAIZ := "res://art/codigo/3d/"
const CARPETAS: Array[String] = ["edificios/", "recursos/", "terreno/", "efectos/"]
## Píxeles por casilla: el lado de una casilla mide 1 y la casilla de 64×32 tiene 64 píxeles de diagonal.
const PX := 45.2548
## Cada foto se hace a este tamaño y se reduce (suaviza los bordes).
const SS := 4
const FASES := 4
const SOLES := 8
const CIELOS := 30

var _vp: SubViewport
var _luz: DirectionalLight3D
var _suelo: MeshInstance3D
var _croma := StandardMaterial3D.new()
var _luces: Array = []
var _lut := PackedFloat32Array()
var _tam: Vector2i
var _ancla: Vector2
## Recursos: los fotogramas son etapas (entero... agotado) y la sombra cae libre, sin huella que la recorte.
var _etapas := false
var _suave := false
var _sin_sombra := false
var _estira := 1.0
## Muralla: la sombra se queda en el rombo de su casilla; más allá oscurecería el tramo de al lado, que ya está dibujado.
var _en_rombo := false


func _initialize() -> void:
	_trabajar.call_deferred()


func _trabajar() -> void:
	var pedidos: Array = Array(OS.get_cmdline_user_args())
	var vista: bool = "--vista" in pedidos
	var fases: bool = "--fases" in pedidos
	pedidos.erase("--vista")
	pedidos.erase("--fases")
	var danos: bool = "--dano" in pedidos
	pedidos.erase("--dano")
	var archivo := ""
	var hay: Array[String] = []
	for carpeta in CARPETAS:
		for f in DirAccess.get_files_at(RAIZ + carpeta):
			if f.ends_with(".gd"):
				hay.append(f.get_basename())
				if not pedidos.is_empty() and f.get_basename() == String(pedidos[0]):
					archivo = RAIZ + carpeta + f
	if archivo == "":
		printerr("Uso: -- <modelo> [clave] [--vista]. Hay: %s" % ", ".join(hay))
		quit(1)
		return
	var modelo: RefCounted = load(archivo).new()
	RenderingServer.render_loop_enabled = false # solo se dibuja cuando se hace una foto
	_croma.albedo_color = Color(1, 0, 1)
	_croma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_preparar_luces()
	for clave: String in modelo.hojas():
		if pedidos.size() > 1 and not (clave + "@").contains(String(pedidos[1])):
			continue
		var h: Dictionary = modelo.hojas()[clave]
		_estira = Escalas.alto(clave)
		var ancla: Vector2i = h.get("ancla", Vector2i(64, 128))
		var mas := Vector2i(0, ceili(ancla.y * (_estira - 1.0) / 8.0) * 8) # sitio para lo que crece
		_estudio(h.get("tamano", Vector2i(128, 160)) + mas, ancla + mas)
		_etapas = h.get("etapas", false)
		_suave = h.get("sombra_libre", false)
		_sin_sombra = h.get("sin_sombra", false)
		_en_rombo = h.get("tramos", 0) > 0
		if h.get("suelo", false):
			var im: Image = await _baldosa(modelo, clave)
			if vista:
				_guardar_vista(clave, [[im, Image.create_empty(_tam.x, _tam.y, false, Image.FORMAT_RGBA8)]], 2)
			else:
				var ruta := "res://assets/art/%s.png" % clave
				var error := Hoja.guardar(clave, {"hoja": im, "entrada": {"sheet": ruta, "frame_size": [_tam.x, _tam.y], "frames": 1,
					"directions": 1, "fps": 1.0, "loop": false, "anchor": [int(_ancla.x), int(_ancla.y)], "render": "3d"}})
				print("%s: %s" % [clave, "hecho" if error == "" else error])
		elif h.has("cuadros"): # ciclo animado: el humo va de 0 a 1
			await _hoja(modelo, clave, h["cuadros"], true)
		elif vista:
			var fotos: Array = []
			for f in ([0, 1, 2, 3] if fases else ([4, 5, 6] if danos else [3])):
				fotos.append(await _retratar(modelo, clave, mini(f, 3), 0.0, maxi(f - 3, 0)))
			_guardar_vista(clave, fotos)
		else:
			await _hoja(modelo, clave, FASES, false, h.get("mascara", not _etapas))
			if h.get("tramos", 0) > 0:
				await _hoja_tramos(modelo, clave, h["tramos"])
			elif h.get("danos", not _etapas):
				await _hoja_danos(modelo, clave)
		_vp.queue_free()
	quit()


## Fases de obra de un edificio, etapas de un recurso o cuadros de un efecto (`animada`).
func _hoja(modelo: RefCounted, clave: String, n: int, animada: bool, con_mascara := false) -> void:
	var hoja := Image.create_empty(_tam.x * n, _tam.y, false, Image.FORMAT_RGBA8)
	var masc := Image.create_empty(_tam.x * n, _tam.y, false, Image.FORMAT_RGBA8)
	var humos: Array = []
	var giros: Array = []
	for i in n:
		var r: Array = await _retratar(modelo, clave, 3 if animada else i, float(i) / n if animada else 0.0)
		hoja.blit_rect(r[0], Rect2i(Vector2i.ZERO, _tam), Vector2i(i * _tam.x, 0))
		masc.blit_rect(r[1], Rect2i(Vector2i.ZERO, _tam), Vector2i(i * _tam.x, 0))
		humos = r[3].map(func(q: Array) -> Array: return _pixel(q[0]) + [snappedf(q[1], 0.01)])
		giros = r[4].map(func(q: Array) -> Array: return _pixel(q[0]) + [q[1]])
	var nombre := clave
	var ruta := "res://assets/art/%s.png" % nombre
	var entrada := {"sheet": ruta, "mask": ruta.replace(".png", "_mask.png"), "frame_size": [_tam.x, _tam.y], "frames": n,
		"directions": 1, "fps": 8.0 if animada else 1.0, "loop": animada, "anchor": [int(_ancla.x), int(_ancla.y)], "render": "3d"}
	if not con_mascara:
		entrada.erase("mask")
	if not humos.is_empty():
		entrada["humos"] = humos
	if not giros.is_empty():
		entrada["giros"] = giros
	entrada["body"] = _cuerpo(hoja.get_region(Rect2i(Vector2i((n - 1 if not _etapas else 0) * _tam.x, 0), _tam)))
	var error := Hoja.guardar(nombre, {"hoja": hoja, "mascara": masc, "entrada": entrada})
	print("%s: %s" % [nombre, "hecho" if error == "" else error])


## Píxeles desde el ancla de un punto del modelo.
func _pixel(p: Vector3) -> Array:
	return [roundi((p.x - p.z) * 32.0), roundi((p.x + p.z) * 16.0 - p.y * _estira * PX * cos(PI / 6))]


## Rectángulo [x, y, ancho, alto] de lo macizo, sin sombra ni humo: el juego lo usa para saber si algo tapa a una unidad.
func _cuerpo(im: Image) -> Array:
	var r := Rect2i()
	for y in _tam.y:
		for x in _tam.x:
			if im.get_pixel(x, y).a > 0.9:
				r = Rect2i(x, y, 1, 1) if r.size == Vector2i.ZERO else r.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
	return [r.position.x, r.position.y, r.size.x, r.size.y]


## Tres fotogramas: tocado, ardiendo y en ruinas. `focos` dice, para cada uno, dónde arde o humea (píxeles desde el ancla).
func _hoja_danos(modelo: RefCounted, clave: String) -> void:
	var hoja := Image.create_empty(_tam.x * 3, _tam.y, false, Image.FORMAT_RGBA8)
	var masc := Image.create_empty(_tam.x * 3, _tam.y, false, Image.FORMAT_RGBA8)
	var focos: Array = []
	for i in 3:
		var r: Array = await _retratar(modelo, clave, 3, 0.0, i + 1)
		hoja.blit_rect(r[0], Rect2i(Vector2i.ZERO, _tam), Vector2i(i * _tam.x, 0))
		masc.blit_rect(r[1], Rect2i(Vector2i.ZERO, _tam), Vector2i(i * _tam.x, 0))
		var f: Array = []
		for b: Array in r[2]:
			var p := Vector3(b[0].x, b[2] * 0.92 if i < 2 else 0.12, b[0].y)
			f.append(_pixel(p))
		focos.append(f)
	var nombre := clave + "_dano"
	var ruta := "res://assets/art/%s.png" % nombre
	var entrada := {"sheet": ruta, "mask": ruta.replace(".png", "_mask.png"), "frame_size": [_tam.x, _tam.y], "frames": 3,
		"directions": 1, "fps": 1.0, "loop": false, "anchor": [int(_ancla.x), int(_ancla.y)], "render": "3d", "focos": focos}
	entrada["body"] = _cuerpo(hoja.get_region(Rect2i(Vector2i.ZERO, _tam)))
	var error := Hoja.guardar(nombre, {"hoja": hoja, "mascara": masc, "entrada": entrada})
	print("%s: %s" % [nombre, "hecho" if error == "" else error])


## Muralla por piezas, que el juego junta según los vecinos: `n` piezas (los ocho brazos y los centros) en cuatro estados (entera y
## los tres daños). El modelo recibe la clave acabada en `_tramos` y el número de pieza como momento.
func _hoja_tramos(modelo: RefCounted, clave: String, n: int) -> void:
	var hoja := Image.create_empty(_tam.x * n * 4, _tam.y, false, Image.FORMAT_RGBA8)
	var masc := Image.create_empty(_tam.x * n * 4, _tam.y, false, Image.FORMAT_RGBA8)
	var nombre := clave + "_tramos"
	for d in 4:
		for i in n:
			var r: Array = await _retratar(modelo, nombre, 3, i, d)
			hoja.blit_rect(r[0], Rect2i(Vector2i.ZERO, _tam), Vector2i((d * n + i) * _tam.x, 0))
			masc.blit_rect(r[1], Rect2i(Vector2i.ZERO, _tam), Vector2i((d * n + i) * _tam.x, 0))
	var ruta := "res://assets/art/%s.png" % nombre
	var error := Hoja.guardar(nombre, {"hoja": hoja, "mascara": masc, "entrada": {"sheet": ruta, "mask": ruta.replace(".png", "_mask.png"),
		"frame_size": [_tam.x, _tam.y], "frames": n * 4, "directions": 1, "fps": 1.0, "loop": false, "anchor": [int(_ancla.x), int(_ancla.y)],
		"render": "3d", "tramos": n, "focos": [[[0, -30]], [[0, -30]], [[0, -6]]]}})
	print("%s: %s" % [nombre, "hecho" if error == "" else error])


func _preparar_luces() -> void:
	for i in 256:
		_lut.append(Color8(i, i, i).srgb_to_linear().r)
	var sol := Vector3(-0.42, 0.95, 0.80).normalized()
	for i in SOLES:
		var a := i * 2.399
		var r := 0.05 * sqrt(float(i) / SOLES)
		_luces.append([(sol + Vector3(cos(a), 0, sin(a)) * r).normalized(), Color(1.0, 0.90, 0.72) * 2.5 / SOLES])
	for i in CIELOS:
		var y := (i + 0.5) / CIELOS
		var a := i * 2.399963
		var q := sqrt(1 - y * y)
		_luces.append([Vector3(cos(a) * q, y + 0.06, sin(a) * q).normalized(), Color(0.74, 0.82, 1.0) * 3.0 / CIELOS])


func _estudio(tam: Vector2i, ancla: Vector2i) -> void:
	_tam = tam
	_ancla = ancla
	_vp = SubViewport.new()
	_vp.size = tam * SS
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	_suelo = MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(16, 16)
	_suelo.mesh = plano
	var gris := StandardMaterial3D.new()
	gris.albedo_color = Color(0.735, 0.735, 0.735)
	gris.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_suelo.material_override = gris
	_vp.add_child(_suelo)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tam.y / PX
	cam.near = 0.1
	cam.far = 40
	_vp.add_child(cam)
	cam.look_at_from_position(Vector3(cos(PI / 6) / sqrt(2), 0.5, cos(PI / 6) / sqrt(2)) * 16, Vector3.ZERO)
	cam.position += cam.basis.y * ((_ancla.y - tam.y / 2.0) / PX) - cam.basis.x * ((_ancla.x - tam.x / 2.0) / PX)
	var mundo := WorldEnvironment.new()
	mundo.environment = Environment.new()
	mundo.environment.background_mode = Environment.BG_COLOR
	mundo.environment.background_color = Color.BLACK
	mundo.environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	_vp.add_child(mundo)
	_luz = DirectionalLight3D.new()
	_luz.shadow_enabled = true
	_luz.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_luz.directional_shadow_max_distance = 26
	_luz.shadow_bias = 0.015
	_luz.shadow_normal_bias = 0.4
	_luz.light_specular = 0
	_vp.add_child(_luz)


## [imagen, máscara de color] del modelo en una fase; `humo` (0-1) es el momento del ciclo del humo.
func _retratar(modelo: RefCounted, clave: String, fase: int, humo: float, dano := 0) -> Array:
	var t := Taller.new()
	t.fase = 3 if _etapas else fase
	t.etapa = fase if _etapas else 0
	t.estira = _estira
	if dano > 0:
		t.danar(dano, _tam.x / 128.0)
	modelo.construir(t, clave, humo)
	var nodo: Node3D = t.terminar()
	nodo.scale.y = _estira
	_vp.add_child(nodo)
	var n := _tam.x * _tam.y
	# Una sola pasada, con el suelo puesto: cada foto grande se separa en modelo y suelo con una plantilla de lo que tapa el modelo.
	_suelo.visible = true
	var gris: Material = _suelo.material_override
	_suelo.material_override = _croma
	var plantilla := _recortar_croma(await _foto_grande(_luces[0][0]))
	_suelo.material_override = gris
	var alfa := _reducir(plantilla)
	var suma: Array = [PackedFloat32Array(), PackedFloat32Array()]
	for buf: PackedFloat32Array in suma:
		buf.resize(n * 3)
	var figura: PackedFloat32Array = suma[0]
	var todo: PackedFloat32Array = suma[1]
	var del_modelo := PackedInt32Array()
	var del_suelo := PackedInt32Array()
	for i in n:
		if alfa[i * 4 + 3] > 0:
			del_modelo.append(i)
		if alfa[i * 4 + 3] < 255:
			del_suelo.append(i)
	var entera := Rect2i(Vector2i.ZERO, plantilla.get_size())
	for li: Array in _luces:
		var grande := await _foto_grande(li[0])
		var sola := Image.create_empty(entera.size.x, entera.size.y, false, Image.FORMAT_RGBA8)
		sola.blit_rect_mask(grande, plantilla, entera, Vector2i.ZERO)
		var d := _reducir(sola)
		var g := _reducir(grande)
		var c: Color = li[1]
		for i in del_suelo:
			todo[i * 3 + 1] += _lut[g[i * 4 + 1]] * c.g # del suelo solo se mira el verde
		for i in del_modelo:
			figura[i * 3] += _lut[d[i * 4]] * c.r
			figura[i * 3 + 1] += _lut[d[i * 4 + 1]] * c.g
			figura[i * 3 + 2] += _lut[d[i * 4 + 2]] * c.b
	suma = [figura, todo]
	_suelo.visible = false
	for m: ShaderMaterial in t.mats.values():
		m.set_shader_parameter("mascara", 1.0)
	var masc := await _foto(_luces[0][0])
	nodo.queue_free()
	var r := _revelar(suma, alfa, masc)
	if modelo.has_method("pintar"):
		modelo.pintar(r[0], clave, humo)
	r.append(t.brechas)
	r.append(t.humos)
	r.append(t.giros)
	return r


## Foto opaca de un suelo que se repite sin costuras (sin modelo encima ni sombra aparte).
func _baldosa(modelo: RefCounted, clave: String) -> Image:
	var t := Taller.new()
	modelo.construir(t, clave, 0.0)
	var nodo: Node3D = t.terminar()
	_vp.add_child(nodo)
	_suelo.visible = false
	var n := _tam.x * _tam.y
	var buf := PackedFloat32Array()
	buf.resize(n * 3)
	for li: Array in _luces:
		var d := await _foto(li[0])
		var c: Color = li[1]
		for i in n:
			buf[i * 3] += _lut[d[i * 4]] * c.r
			buf[i * 3 + 1] += _lut[d[i * 4 + 1]] * c.g
			buf[i * 3 + 2] += _lut[d[i * 4 + 2]] * c.b
	nodo.queue_free()
	var im := Image.create_empty(_tam.x, _tam.y, false, Image.FORMAT_RGBA8)
	for i in n:
		im.set_pixel(i % _tam.x, i / _tam.x, Color(_tono(buf[i * 3]), _tono(buf[i * 3 + 1]), _tono(buf[i * 3 + 2])).linear_to_srgb())
	return im


func _revelar(suma: Array, alfa: PackedByteArray, masc: PackedByteArray) -> Array:
	var n := _tam.x * _tam.y
	# Suelo sin sombra: el de las dos esquinas de arriba, lejos del edificio.
	var claro := 1000.0
	for x in 6:
		claro = minf(claro, minf(suma[1][x * 3 + 1], suma[1][(_tam.x - 1 - x) * 3 + 1]))
	claro *= 0.97
	var sal := Image.create_empty(_tam.x, _tam.y, false, Image.FORMAT_RGBA8)
	var color := Image.create_empty(_tam.x, _tam.y, false, Image.FORMAT_RGBA8)
	var medio := Vector2(_ancla.x, _tam.y - _ancla.y)
	for i in n:
		var x := i % _tam.x
		var y := i / _tam.x
		var a := alfa[i * 4 + 3] / 255.0
		# La sombra se apaga al llegar al borde de la huella: el edificio no pisa las casillas vecinas.
		var q := (Vector2(x + 0.5, y + 0.5) - _ancla).abs() / medio
		var dentro := 1.0 - (q.x if y < _ancla.y and not _en_rombo else q.x + q.y)
		if _suave:
			dentro = minf(minf(x, _tam.x - 1 - x), _tam.y - 1 - y) / 32.0
		var sombra := 0.0
		if _sin_sombra:
			dentro = 1.0
		elif a < 0.99:
			sombra = smoothstep(0.10, 0.95, 1.0 - suma[1][i * 3 + 1] / claro) * (0.24 if _en_rombo else 0.8) * smoothstep(0.0, 0.12, dentro) # las piezas de un tramo suman sus sombras
			sombra *= smoothstep(0.05, 0.45, float(y) / _tam.y)
		var total := a + sombra * (1.0 - a)
		var fuera := q.x > 1.0 or (y >= _ancla.y and q.x + q.y > 1.0) if _en_rombo and a >= 0.03 else dentro <= 0.0 # el tramo sí sube por encima del rombo
		if total < 0.03 or fuera:
			continue
		var c := Color.BLACK
		if a > 0.004:
			c = Color(_tono(suma[0][i * 3] / a), _tono(suma[0][i * 3 + 1] / a), _tono(suma[0][i * 3 + 2] / a)).linear_to_srgb()
		var k := sombra * (1.0 - a)
		sal.set_pixel(x, y, Color((c.r * a + 0.05 * k) / total, (c.g * a + 0.045 * k) / total, (c.b * a + 0.07 * k) / total, total))
		if a > 0.02 and masc[i * 4] > 4:
			color.set_pixel(x, y, Color(1, 1, 1, clampf(masc[i * 4] / 255.0 / a, 0, 1)))
	return [sal, color]


func _foto(hacia: Vector3) -> PackedByteArray:
	return _reducir(await _foto_grande(hacia))


func _foto_grande(hacia: Vector3) -> Image:
	_luz.look_at_from_position(hacia * 8, Vector3.ZERO, Vector3(0.01, 1, 0.02) if absf(hacia.y) < 0.98 else Vector3(1, 0, 0))
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var im := _vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	return im


## Quita de la foto el suelo, que se ha pintado de magenta: queda transparente todo lo que no es modelo.
func _recortar_croma(im: Image) -> Image:
	var d := im.get_data()
	for i in range(0, d.size(), 4):
		if d[i] > 250 and d[i + 1] < 5 and d[i + 2] > 250:
			d[i] = 0
			d[i + 2] = 0
			d[i + 3] = 0
	return Image.create_from_data(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8, d)


func _reducir(grande: Image) -> PackedByteArray:
	var im := grande.duplicate() as Image
	var k := SS
	while k > 1:
		im.shrink_x2()
		k /= 2
	return im.get_data()


## Curva suave: los blancos no se queman.
func _tono(x: float) -> float:
	return clampf(x * (1.0 + x * 0.12) / (1.0 + x * 0.35), 0, 1)


## Fotos ampliadas ×4 sobre hierba y con el azul del jugador, para mirarlas.
func _guardar_vista(clave: String, fotos: Array, aumento := 4) -> void:
	var lienzo := Image.create_empty(_tam.x * fotos.size(), _tam.y, false, Image.FORMAT_RGBA8)
	lienzo.fill(Color(0.36, 0.52, 0.24))
	for f in fotos.size():
		var im: Image = fotos[f][0]
		for y in _tam.y:
			for x in _tam.x:
				var c := im.get_pixel(x, y)
				var w: float = fotos[f][1].get_pixel(x, y).a
				var e := Color(0.2, 0.35, 0.8)
				c = Color(lerpf(c.r, minf(c.r * e.r * 1.6, 1), w), lerpf(c.g, minf(c.g * e.g * 1.6, 1), w), lerpf(c.b, minf(c.b * e.b * 1.6, 1), w), c.a)
				im.set_pixel(x, y, c)
		lienzo.blend_rect(im, Rect2i(Vector2i.ZERO, _tam), Vector2i(f * _tam.x, 0))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.arte"))
	var ruta := "res://.arte/%s.png" % clave.get_file()
	lienzo.resize(lienzo.get_width() * aumento, lienzo.get_height() * aumento, Image.INTERPOLATE_NEAREST)
	lienzo.save_png(ruta)
	print("míralo: ", ruta)
