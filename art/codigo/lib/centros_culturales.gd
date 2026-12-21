extends RefCounted
## Piezas de obra y cubiertas para los centros culturales. Medidas en casillas y alturas en píxeles.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")


static func hojas(civilizacion: String, edad: int) -> Dictionary:
	var clave := "building/town_center_" + civilizacion + ("_age%d" % edad if edad > 1 else "")
	return {clave: {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": Vector2i(192, 192), "ancla": Vector2i(96, 144)},
		clave + "_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
		"tamano": Vector2i(192, 192), "ancla": Vector2i(96, 144)}}


static func materiales(l: Lienzo) -> Dictionary:
	var m := A.materiales(l)
	m["paja_radial"] = l.material([Color8(96, 68, 34), Color8(146, 104, 48), Color8(188, 148, 72),
		Color8(222, 186, 108), Color8(244, 216, 152)], false, false, A.paja_cono(2.0, 7.0))
	m["fieltro"] = l.material([Color8(108, 96, 84), Color8(156, 142, 120), Color8(200, 190, 166),
		Color8(230, 222, 200), Color8(246, 240, 218)], false, false, A.pieles_cono(4.0, 14.0))
	m["laca"] = l.material([Color8(52, 22, 24), Color8(94, 30, 28), Color8(138, 44, 32),
		Color8(180, 62, 42), Color8(210, 94, 56)])
	m["teja_gris"] = l.material([Color8(32, 36, 44), Color8(54, 60, 68), Color8(82, 88, 94),
		Color8(116, 122, 126), Color8(152, 156, 156)], false, false, A.Texturas.tejas(5.0, 3.0))
	return m


static func altura(fase: int, z: float, base: float = 4.0) -> float:
	return base if fase == 0 else (lerpf(base, z, 0.38) if fase == 1 else z)


static func muro(l: Lienzo, m: Dictionary, f: int, x0: float, x1: float, y0: float, y1: float,
		z: float, material: String, base: float = 4.0) -> void:
	E.caja(l, x0, x1, y0, y1, 0.0, base, m["piedra"], "cimiento")
	if f > 0:
		E.caja(l, x0, x1, y0, y1, base, altura(f, z, base), m[material], "muro")


static func viga(l: Lienzo, m: Dictionary, a: Vector3, b: Vector3, material: String = "madera_oscura",
		r: float = 1.0) -> void:
	A.vara(l, a, b, r, m[material], "estructura")


static func panel(l: Lienzo, m: Dictionary, x: float, y: float, z: float = 3.0) -> void:
	E.hueco(l, true, x, 0.12, z, z + 10.0, m["equipo"], "panel_equipo", y)


static func puerta(l: Lienzo, m: Dictionary, x: float, y: float, z: float = 29.0) -> void:
	A.puerta(l, m, true, x, 0.15, z, y, "equipo")


static func ventanas(l: Lienzo, m: Dictionary, xs: Array, y: float, z: float, alto: float = 13.0,
		marco: String = "piedra_clara", ancho: float = 0.065) -> void:
	for x: float in xs:
		A.ventana(l, m, true, x, ancho, z, z + alto, y, "cristal_vano", marco)


static func humo(l: Lienzo, m: Dictionary, x: float, y: float, z: float, t: int) -> void:
	E.humo(l, Lienzo.casilla(x, y, z), m["humo"], float(t) / 3.0, 2, 4.0)


static func indicador(l: Lienzo, m: Dictionary, x: float, y: float, z: float, t: int) -> void:
	E.hueco(l, true, x, 0.02, z, z + 3.0, m["ventana_luz" if t == 1 else "hierro"],
		"indicador", y)


static func tejado(l: Lienzo, m: Dictionary, f: int, x0: float, x1: float, y0: float, y1: float,
		z: float, cima: float, material: String, eje_x: bool = true, hastial: String = "") -> void:
	if f < 2:
		return
	if f == 3:
		A.tejado(l, m, x0, x1, y0, y1, 0.04, z, cima, eje_x, material, "madera_oscura", hastial)
		return
	for t: float in [0.0, 0.33, 0.66, 1.0]:
		for lado: float in [-1.0, 1.0]:
			if eje_x:
				var x := lerpf(x0, x1, t)
				viga(l, m, Vector3(x, y1 if lado > 0 else y0, z), Vector3(x, (y0 + y1) / 2.0, cima))
			else:
				var y := lerpf(y0, y1, t)
				viga(l, m, Vector3(x1 if lado > 0 else x0, y, z), Vector3((x0 + x1) / 2.0, y, cima))
	if eje_x:
		viga(l, m, Vector3(x0, (y0 + y1) / 2.0, cima), Vector3(x1, (y0 + y1) / 2.0, cima))
	else:
		viga(l, m, Vector3((x0 + x1) / 2.0, y0, cima), Vector3((x0 + x1) / 2.0, y1, cima))


static func pabellon(l: Lienzo, m: Dictionary, f: int, x: float, y: float, sx: float, sy: float,
		z: float, cima: float, material: String) -> void:
	if f < 2:
		return
	if f == 3:
		A.pabellon(l, m, x - sx, x + sx, y - sy, y + sy, 0.04, z, cima, material)
	else:
		for dx: float in [-sx, sx]:
			for dy: float in [-sy, sy]:
				viga(l, m, Vector3(x + dx, y + dy, z), Vector3(x, y, cima))


static func circular(l: Lienzo, m: Dictionary, f: int, x: float, y: float, radio: float, z: float,
		material: String, cubierta: String, cima: float) -> void:
	A.giro(l, x, y, 0.0, [[0.0, radio + 1.0], [4.0, radio + 1.0]], m["roca"], "cimiento")
	if f > 0:
		A.giro(l, x, y, 4.0, [[0.0, radio], [altura(f, z) - 4.0, radio]], m[material], "muro")
	if f == 2:
		for j in 12:
			var angulo := float(j) * TAU / 12.0
			var r := radio / (32.0 * sqrt(2.0))
			viga(l, m, Vector3(x + cos(angulo) * r, y + sin(angulo) * r, z), Vector3(x, y, cima))
	if f == 3:
		A.giro(l, x, y, z, [[0.0, radio + 3.0], [4.0, radio + 2.0],
			[(cima - z) * 0.78, radio * 0.28], [cima - z, 3.0]], m[cubierta], "cubierta")


static func anillos(l: Lienzo, m: Dictionary, x: float, y: float, z: float, radio: float, material: String,
		perfil: Array) -> void:
	var puntos: Array = []
	for p: Array in perfil:
		puntos.append([p[0], float(p[1]) * radio])
	A.giro(l, x, y, z, puntos, m[material], "cupula")


static func oriental(l: Lienzo, m: Dictionary, f: int, x: float, y: float, sx: float, sy: float,
		z: float, cima: float, material: String = "teja_gris") -> void:
	if f < 2:
		return
	if f == 2:
		for dx: float in [-sx, 0.0, sx]:
			for dy: float in [-sy, sy]:
				viga(l, m, Vector3(x + dx, y + dy, z), Vector3(x + dx * 0.50, y, cima))
		viga(l, m, Vector3(x - sx * 0.5, y, cima), Vector3(x + sx * 0.5, y, cima))
		return
	var perfiles: Array = [[sx, sy, z + 4.0], [sx - 0.12, sy - 0.10, z],
		[sx * 0.73, sy * 0.58, z + (cima - z) * 0.50], [sx * 0.52, 0.015, cima]]
	for j in perfiles.size() - 1:
		var a: Array = perfiles[j]
		var b: Array = perfiles[j + 1]
		var ra: Array[Vector3] = []
		var rb: Array[Vector3] = []
		for d: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			ra.append(Lienzo.casilla(x + d.x * a[0], y + d.y * a[1], a[2]))
			rb.append(Lienzo.casilla(x + d.x * b[0], y + d.y * b[1], b[2]))
		for k in 4:
			l.cara([ra[k], ra[(k + 1) % 4], rb[(k + 1) % 4], rb[k]], m[material], "cubierta")
	viga(l, m, Vector3(x - sx * 0.56, y, cima + 1.0), Vector3(x + sx * 0.56, y, cima + 1.0),
		material, 1.7)


static func mansarda(l: Lienzo, m: Dictionary, f: int, x0: float, x1: float, y0: float, y1: float,
		z: float, cima: float) -> void:
	if f < 2:
		return
	if f == 2:
		tejado(l, m, f, x0, x1, y0, y1, z, cima, "pizarra")
		return
	var exterior: Array[Vector3] = []
	var interior: Array[Vector3] = []
	for p: Vector2 in [Vector2(x0, y1), Vector2(x1, y1), Vector2(x1, y0), Vector2(x0, y0)]:
		exterior.append(Lienzo.casilla(p.x, p.y, z))
		interior.append(Lienzo.casilla(lerpf(p.x, (x0 + x1) / 2.0, 0.30),
			lerpf(p.y, (y0 + y1) / 2.0, 0.35), cima))
	for k in 4:
		l.cara([exterior[k], exterior[(k + 1) % 4], interior[(k + 1) % 4], interior[k]],
			m["pizarra"], "mansarda")
	l.cara(interior, m["chapa"], "cubierta")


static func columnas(l: Lienzo, m: Dictionary, f: int, xs: Array, y: float, base: float, z: float,
		material: String = "piedra_clara") -> void:
	if f == 0:
		return
	for x: float in xs:
		A.poste(l, x, y, base, altura(f, z, base), 1.9, m[material], "columna")
		if f >= 2:
			E.caja(l, x - 0.06, x + 0.06, y - 0.06, y + 0.06, z - 3.0, z, m[material], "capitel")


static func jardin(l: Lienzo, m: Dictionary, x: float, y: float) -> void:
	E.caja(l, x - 0.15, x + 0.15, y - 0.10, y + 0.10, 0.0, 6.0, m["piedra_clara"], "jardinera")
	E.matas(l, [[x, y, 4.5]], m["mata"])
