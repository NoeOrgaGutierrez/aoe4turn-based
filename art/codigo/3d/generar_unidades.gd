extends SceneTree
## Hojas de unidades (`unidades/`): columnas = fotogramas, filas = las 8 direcciones. Se fotografía la hoja entera de una vez, con la misma
## luz que los edificios, y se guarda con su máscara de color y su entrada en el catálogo (docs/ART.md).
##
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script art/codigo/3d/generar_unidades.gd -- inglaterra [clave...] [--vista]
##
## `clave`: solo las hojas cuyo nombre contenga alguna (con `@` al final, acaba ahí). `--vista`: no guarda, solo deja la hoja ampliada en `.arte/`.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Escalas := preload("res://art/codigo/3d/escalas.gd")
const Hoja := preload("res://art/codigo/lib/hoja.gd")
const PX := 45.2548
const SS := 4
const SOLES := 8
const CIELOS := 26

var _vp: SubViewport
var _luz: DirectionalLight3D
var _luces: Array = []
var _lut := PackedFloat32Array()


func _initialize() -> void:
	_trabajar.call_deferred()


func _trabajar() -> void:
	var pedidos: Array = Array(OS.get_cmdline_user_args())
	var vista: bool = "--vista" in pedidos
	pedidos.erase("--vista")
	var modelo: RefCounted = load("res://art/codigo/3d/unidades/%s.gd" % pedidos[0]).new()
	_preparar_luces()
	var hojas: Dictionary = modelo.hojas()
	for clave: String in hojas:
		if pedidos.size() > 1 and not pedidos.slice(1).any(func(p: String) -> bool: return (clave + "@").contains(p)):
			continue
		var h: Dictionary = (hojas[clave] as Dictionary).duplicate()
		var k := Escalas.unidad(clave)
		if k != 1.0: # la celda crece con el vehículo
			h["tamano"] = Vector2i((Vector2(h["tamano"]) * k / 8.0).ceil() * 8.0)
			h["ancla"] = Vector2i(h["tamano"].x / 2, roundi(h["ancla"].y * k))
		var r: Array = await _hoja(modelo, clave, h)
		if vista:
			_guardar_vista(clave, r[0], r[1])
			continue
		var t: Vector2i = h.get("tamano", Vector2i(64, 72))
		var ancla: Vector2i = h.get("ancla", Vector2i(32, 56))
		var ruta := "res://assets/art/%s.png" % clave
		var entrada := {"sheet": ruta, "mask": ruta.replace(".png", "_mask.png"), "frame_size": [t.x, t.y], "frames": h["cuadros"], "directions": 8,
			"fps": float(h["fps"]), "loop": bool(h["bucle"]), "anchor": [ancla.x, ancla.y], "render": "3d"}
		if "_idle" in clave: # cómo se encadenan sus poses
			entrada["rest"] = "orbit" if h.get("vuela", false) else "poses"
		var error := Hoja.guardar(clave, {"hoja": r[0], "mascara": r[1], "entrada": entrada})
		print("%s: %s" % [clave, "hecho" if error == "" else error])
	quit()


## Sol y cielo repartidos en muchas luces, como en los edificios.
func _preparar_luces() -> void:
	RenderingServer.render_loop_enabled = false
	for i in 256:
		_lut.append(Color8(i, i, i).srgb_to_linear().r)
	var sol := Vector3(-0.42, 0.95, 0.80).normalized()
	for i in SOLES:
		var a := i * 2.399
		_luces.append([(sol + Vector3(cos(a), 0, sin(a)) * 0.06 * sqrt(float(i) / SOLES)).normalized(), Color(1.0, 0.90, 0.72) * 2.5 / SOLES])
	for i in CIELOS:
		var y := (i + 0.5) / CIELOS
		var a := i * 2.399963
		var q := sqrt(1 - y * y)
		_luces.append([Vector3(cos(a) * q, y + 0.12, sin(a) * q).normalized(), Color(0.74, 0.82, 1.0) * 3.0 / CIELOS])


## `vuela` en la hoja: la figura va por el aire; con `sin_sombra`, no se ve suelo ninguno.
func _hoja(modelo: RefCounted, clave: String, h: Dictionary) -> Array:
	var n: int = h["cuadros"]
	var t: Vector2i = h.get("tamano", Vector2i(64, 72))
	var ancla := Vector2(h.get("ancla", Vector2i(32, 56)))
	var s := Vector2i(t.x * n, t.y * 8)
	_estudio(s)
	var cam := _vp.get_camera_3d()
	var der := cam.basis.x
	var aba := Vector3(1, 0, 1).normalized() * 2.0 # un paso hacia abajo en pantalla, sobre el suelo
	var mats: Array = []
	for i in n:
		var cuerpo: Node3D = null
		for d in 8:
			if cuerpo == null or modelo.get("claves") != null: # las 8 direcciones comparten malla, salvo en los retratos (una tropa por celda)
				var taller := Taller.new()
				taller.parte("cimiento") # las unidades no tienen fases de obra
				modelo.construir(taller, clave, i, n)
				cuerpo = taller.terminar()
				cuerpo.transform = Transform3D(Basis().scaled(Vector3.ONE * Escalas.unidad(clave)), Vector3.ZERO) * taller.postura
				mats.append_array(taller.mats.values())
			else:
				cuerpo = cuerpo.duplicate()
			var nodo := Node3D.new()
			nodo.add_child(cuerpo)
			nodo.rotation.y = -d * PI / 4
			_vp.add_child(nodo)
			var px := Vector2(i * t.x + ancla.x, d * t.y + ancla.y) - Vector2(s) / 2.0
			nodo.position = der * px.x / PX + aba * px.y / PX
	var suelo := MeshInstance3D.new()
	suelo.mesh = PlaneMesh.new()
	suelo.mesh.size = Vector2(120, 120)
	var gris := StandardMaterial3D.new()
	gris.albedo_color = Color(0.735, 0.735, 0.735)
	gris.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	suelo.material_override = gris
	_vp.add_child(suelo)
	var total := s.x * s.y
	var suma: Array = []
	var alfa := PackedByteArray()
	var sin_suelo: bool = h.get("sin_sombra", false)
	for pasada in (1 if sin_suelo else 2): # 0: las figuras; 1: con el suelo, para saber cuánta sombra le dan
		suelo.visible = pasada == 1
		var buf := PackedFloat32Array()
		buf.resize(total * 3)
		for li: Array in _luces:
			var d := await _foto(li[0])
			var c: Color = li[1]
			for i in total:
				if pasada == 1:
					buf[i * 3 + 1] += _lut[d[i * 4 + 1]] * c.g
				elif d[i * 4 + 3] > 0:
					buf[i * 3] += _lut[d[i * 4]] * c.r
					buf[i * 3 + 1] += _lut[d[i * 4 + 1]] * c.g
					buf[i * 3 + 2] += _lut[d[i * 4 + 2]] * c.b
			if pasada == 0:
				alfa = d
		suma.append(buf)
	suelo.visible = false
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("mascara", 1.0)
	var masc := await _foto(_luces[0][0])
	_vp.queue_free()
	return _revelar(suma, alfa, masc, s, t, (Vector2.ONE * -9999.0 if sin_suelo else ancla) if h.get("vuela", false) else Vector2.INF, Escalas.unidad(clave))


func _estudio(s: Vector2i) -> void:
	_vp = SubViewport.new()
	_vp.size = s * SS
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = s.y / PX
	cam.near = 0.1
	cam.far = 90
	_vp.add_child(cam)
	cam.look_at_from_position(Vector3(cos(PI / 6) / sqrt(2), 0.5, cos(PI / 6) / sqrt(2)) * 44, Vector3.ZERO)
	var mundo := WorldEnvironment.new()
	mundo.environment = Environment.new()
	mundo.environment.background_mode = Environment.BG_COLOR
	mundo.environment.background_color = Color.BLACK
	mundo.environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	_vp.add_child(mundo)
	_luz = DirectionalLight3D.new()
	_luz.shadow_enabled = true
	_luz.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_luz.directional_shadow_max_distance = 85
	_luz.shadow_bias = 0.02
	_luz.shadow_normal_bias = 0.5
	_vp.add_child(_luz)


func _foto(hacia: Vector3) -> PackedByteArray:
	_luz.look_at_from_position(hacia * 8, Vector3.ZERO, Vector3(0.01, 1, 0.02) if absf(hacia.y) < 0.98 else Vector3(1, 0, 0))
	RenderingServer.render_loop_enabled = true
	await process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	var im := _vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.shrink_x2()
	im.shrink_x2()
	return im.get_data()


func _revelar(suma: Array, alfa: PackedByteArray, masc: PackedByteArray, s: Vector2i, t: Vector2i, bajo: Vector2, k_sombra := 1.0) -> Array:
	var claros := {} # suelo sin sombra de cada celda: las figuras vecinas tapan algo de cielo
	for i in (s.x * s.y if suma.size() > 1 else 0):
		if alfa[i * 4 + 3] > 0: # solo cuenta el suelo: un acero o un humo más claros lo harían parecer en sombra
			continue
		var celda := Vector2i(i % s.x / t.x, i / s.x / t.y)
		claros[celda] = maxf(claros.get(celda, 0.0), suma[1][i * 3 + 1])
	var sal := Image.create_empty(s.x, s.y, false, Image.FORMAT_RGBA8)
	var color := Image.create_empty(s.x, s.y, false, Image.FORMAT_RGBA8)
	for i in s.x * s.y:
		var x := i % s.x
		var y := i / s.x
		var a := alfa[i * 4 + 3] / 255.0
		var fx := float(x % t.x) / t.x
		var fy := float(y % t.y) / t.y
		var sombra := 0.0
		if a < 0.99 and suma.size() > 1:
			sombra = smoothstep(0.34, 0.85, 1.0 - suma[1][i * 3 + 1] / claros[Vector2i(x / t.x, y / t.y)]) * 0.62 * smoothstep(0.0, 0.16, minf(minf(fx - 0.04, 0.98 - fx), minf(fy - 0.30, 0.98 - fy)))
			if a < 0.6: # contorno suave, para que la figura se despegue del suelo
				var filo := 0.0
				for q: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var p := Vector2i(x, y) + q
					if p.x >= 0 and p.y >= 0 and p.x < s.x and p.y < s.y:
						filo = maxf(filo, alfa[(p.y * s.x + p.x) * 4 + 3] / 255.0)
				sombra = maxf(sombra, filo * 0.55)
		if bajo != Vector2.INF: # lo que vuela lleva una sombra redonda debajo; la suya caería en la casilla de al lado
			sombra = 0.42 * smoothstep(1.0, 0.25, ((Vector2(x % t.x, y % t.y) - bajo) / (Vector2(27, 12) * k_sombra)).length()) if a < 0.99 else 0.0
		var total := a + sombra * (1.0 - a)
		if total < 0.03:
			continue
		var c := Color.BLACK
		if a > 0.004:
			c = Color(_tono(suma[0][i * 3] / a), _tono(suma[0][i * 3 + 1] / a), _tono(suma[0][i * 3 + 2] / a)).linear_to_srgb()
		var k := sombra * (1.0 - a)
		sal.set_pixel(x, y, Color((c.r * a + 0.06 * k) / total, (c.g * a + 0.05 * k) / total, (c.b * a + 0.07 * k) / total, total))
		if a > 0.02 and masc[i * 4] > 4:
			color.set_pixel(x, y, Color(1, 1, 1, clampf(masc[i * 4] / 255.0 / a, 0, 1)))
	return [sal, color]


## Curva suave: los blancos no se queman.
func _tono(x: float) -> float:
	return clampf(x * (1.0 + x * 0.12) / (1.0 + x * 0.35), 0, 1)


## Hoja ampliada ×3 sobre hierba y con el azul del jugador, para mirarla.
func _guardar_vista(clave: String, im: Image, masc: Image) -> void:
	var lienzo := Image.create_empty(im.get_width(), im.get_height(), false, Image.FORMAT_RGBA8)
	lienzo.fill(Color(0.36, 0.52, 0.24))
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			var w: float = masc.get_pixel(x, y).a
			im.set_pixel(x, y, Color(lerpf(c.r, minf(c.r * 0.32, 1), w), lerpf(c.g, minf(c.g * 0.56, 1), w), lerpf(c.b, minf(c.b * 1.28, 1), w), c.a))
	lienzo.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.arte"))
	lienzo.resize(lienzo.get_width() * 3, lienzo.get_height() * 3, Image.INTERPOLATE_NEAREST)
	var ruta := "res://.arte/%s.png" % clave.get_file()
	lienzo.save_png(ruta)
	print("míralo: ", ruta)
