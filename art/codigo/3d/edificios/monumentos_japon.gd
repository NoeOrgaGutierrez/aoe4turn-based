extends RefCounted
## Monumentos japoneses, uno por cada edad a la que dan paso: torre de Yoshinogari, templo Tōdai-ji, castillo de Himeji, hilandería de
## Tomioka y torre de Tokio.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
var T: Taller
var P: Piezas
var E: Estilo


func hojas() -> Dictionary:
	var r := {}
	for e in range(2, 7):
		r["building/monument_japon_age%d" % e] = {"tamano": Vector2i(192, 288), "ancla": Vector2i(96, 240)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_yoshinogari", "_todaiji", "_himeji", "_tomioka", "_tokio"][E.edad - 2])


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40, flor)



## Escalinata hacia +z: `c` es el centro del borde de arriba.
func _gradas(c: Vector3, w: float, alto: float, col: Color, k := 5, paso := 0.05) -> void:
	for i in k:
		T.caja("piedra", Vector3(c.x - w / 2, c.y - alto, c.z), Vector3(c.x + w / 2, c.y - alto * (i + 0.6) / (k + 0.2), c.z + paso * (i + 1)), T.tono(col, 0.04))

func _ciruelo(p: Vector3, alto: float, flor := Color(0.90, 0.50, 0.56)) -> void:
	T.miembro("madera", p, p + Vector3(0.03, alto * 0.5, 0.02), 0.032, 0.022, Color(0.24, 0.16, 0.12))
	for i in 4:
		var a := i * 1.7
		var q := p + Vector3(cos(a) * alto * 0.26, alto * (0.66 + 0.09 * i), sin(a) * alto * 0.26)
		T.miembro("madera", p + Vector3(0.03, alto * 0.45, 0.02), q, 0.018, 0.008, Color(0.24, 0.16, 0.12))
		T.mata(q, alto * 0.22, T.tono(flor, 0.10), 46, flor * 1.12)


func _bambu(p: Vector3, alto: float) -> void:
	for i in 7:
		var q := p + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.018 * i
		var h := alto * (0.7 + 0.3 * absf(sin(i * 1.9)))
		T.miembro("hoja", q, q + Vector3(cos(i * 1.3) * 0.05, h, sin(i * 1.3) * 0.05), 0.013, 0.008, Color(0.45, 0.55, 0.20))
		for k in 3:
			T.mata(q + Vector3(cos(i * 1.3) * 0.05, h * (0.6 + k * 0.2), sin(i * 1.3) * 0.05), 0.075, T.tono(Color(0.32, 0.48, 0.14), 0.12), 18)


func _pino(p: Vector3, alto: float) -> void: # pino de copas en nubes
	var antes := p
	for i in 4:
		var q := p + Vector3(0.07 * sin(i * 2.0 + 1.0), alto * (i + 1) / 4.6, 0.05 * cos(i * 1.7))
		T.miembro("madera", antes, q, 0.034 - i * 0.006, 0.028 - i * 0.006, Color(0.30, 0.20, 0.14))
		antes = q
	for i in 5:
		var a := i * 2.2
		var q := p + Vector3(cos(a) * alto * 0.24 * (1.0 if i < 4 else 0.0), alto * (0.48 + 0.12 * i), sin(a) * alto * 0.24 * (1.0 if i < 4 else 0.0))
		for k in 3:
			T.mata(q + Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * alto * 0.09, alto * 0.13, T.tono(Color(0.16, 0.32, 0.14), 0.10), 30)


func _linterna(p: Vector3, k := 1.0) -> void: # linterna de piedra
	var c := Color(0.56, 0.56, 0.53)
	T.cilindro("piedra", p, 0.055 * k, 0.045 * k, 0.03 * k, c, 6)
	T.cilindro("piedra", p + Y * 0.03 * k, 0.022 * k, 0.020 * k, 0.12 * k, c, 8)
	T.cilindro("piedra", p + Y * 0.15 * k, 0.05 * k, 0.05 * k, 0.015 * k, c, 6)
	T.cilindro("luz", p + Y * 0.165 * k, 0.030 * k, 0.030 * k, 0.05 * k, Color(0.95, 0.74, 0.36), 6)
	T.cilindro("piedra", p + Y * 0.215 * k, 0.075 * k, 0.012 * k, 0.05 * k, c * 0.9, 6)


## Gran atalaya de madera de tres pisos con cubierta de paja, foso, empalizada y casas de foso.
func _yoshinogari() -> void:
	T.alto_muro = 1.7
	T.alto_techo = 2.9
	T.parte("cimiento")
	T.cilindro("tierra", Vector3.ZERO, 1.42, 1.40, 0.04, Color(0.40, 0.31, 0.20), 40)
	T.cilindro("vidrio", Y * 0.04, 1.30, 1.30, 0.004, Color(0.20, 0.30, 0.28), 40) # foso
	T.cilindro("tierra", Y * 0.03, 1.12, 1.06, 0.07, Color(0.56, 0.46, 0.31), 40, true)
	T.parte("muro")
	for i in 56: # empalizada
		var a := TAU * i / 56
		var d := Vector3(cos(a), 0, sin(a))
		if absf(angle_difference(a, 1.75)) < 0.16 or d.x + d.z < -0.9:
			continue
		T.cilindro("madera", d * 1.04 + Y * 0.06, 0.034, 0.028, T.rng.randf_range(0.24, 0.32), T.tono(E.S.muro_c[i % 3], 0.14), 7)
	var c := Vector3(-0.04, 0.09, -0.24)
	var poste := Color(0.44, 0.29, 0.16)
	for x: float in [-0.36, 0.0, 0.36]:
		for z: float in [-0.36, 0.0, 0.36]:
			T.cilindro("madera", c + Vector3(x, 0, z), 0.052, 0.040, 1.66, poste, 9, true)
	for q: Array in [[0.46, 0.46], [1.02, 0.46]]: # forjados con barandilla
		var y: float = q[0]
		var r: float = q[1]
		T.caja("madera", c + Vector3(-r, y, -r), c + Vector3(r, y + 0.05, r), E.S.muro_c[1])
		for k: float in [0.12, 0.20]:
			T.viga(c + Vector3(-r, y + k, r), c + Vector3(r, y + k, r), 0.020, poste)
			T.viga(c + Vector3(r, y + k, r), c + Vector3(r, y + k, -r), 0.020, poste)
	E.cuerpo(c + Vector3(-0.32, 1.07, -0.32), c + Vector3(0.32, 1.58, 0.32))
	T.parte("detalle")
	for f: Array in [[X, Z], [-Z, X]]: # riostras
		var u: Vector3 = f[0]
		var n: Vector3 = f[1]
		for y: float in [0.0, 0.51]:
			for s: float in [-1.0, 1.0]:
				T.viga(c + n * 0.37 + u * 0.36 * s + Y * y, c + n * 0.37 + Y * (y + 0.46), 0.030, poste * 1.1)
		E.ventana(c + n * 0.335 + u * 0.16 + Y * 1.36, u, n, 0.16, 0.16)
		E.tapiz(c + n * 0.34 - u * 0.16 + Y * 1.52, u, n, 0.14, 0.38)
	E.tejado(c + Vector3(-0.38, 1.58, -0.38), c + Vector3(0.38, 1.58, 0.38), X, 0.68, 0.10, 0.14)
	T.parte("detalle")
	T.cara("madera", [c + Vector3(0.39, 1.58, 0.36), c + Vector3(0.39, 1.58, -0.36), c + Vector3(0.39, 2.20, 0)], E.S.muro_c[0], [X, Y, Z], 0.3)
	E.placa("equipo", c + Vector3(0.40, 1.76, 0), -Z, X, 0.20, 0.17, 0.02, Piezas.EQUIPO)
	for i in 9: # escala
		T.viga(c + Vector3(-0.28, 0.06 + i * 0.055, 0.62 - i * 0.022), c + Vector3(-0.10, 0.06 + i * 0.055, 0.62 - i * 0.022), 0.018, poste * 1.2)
	for x: float in [-0.28, -0.10]:
		T.viga(c + Vector3(x, 0, 0.64), c + Vector3(x, 0.54, 0.44), 0.024, poste * 1.2)
	E.S.choza = "foso"
	E.S.marco = Color(0.34, 0.22, 0.13)
	E.S.chigi = false
	E.choza(Vector3(0.62, 0.09, 0.34), 0.28, 0.56, 1.2, false)
	T.parte("detalle")
	P.hoguera(Vector3(0.10, 0.09, 0.72), 0.08)
	for i in 5: # puente del foso
		T.caja("madera", Vector3(-0.32, 0.075, 0.98 + i * 0.08), Vector3(-0.06, 0.095, 1.05 + i * 0.08), T.tono(E.S.muro_c[2], 0.08))
	for x: float in [-0.36, -0.02]: # postes con pájaros
		T.viga(Vector3(x, 0.05, 1.02), Vector3(x, 0.58, 1.02), 0.036, poste)
	T.viga(Vector3(-0.42, 0.56, 1.02), Vector3(0.04, 0.56, 1.02), 0.032, poste)
	for x: float in [-0.30, -0.08]:
		T.bola("madera", Transform3D(Basis(), Vector3(x, 0.61, 1.02)), Vector3(0.05, 0.028, 0.024), Color(0.70, 0.54, 0.34), 8)
	E.bandera(Vector3(-0.70, 0.09, 0.50), 0.62)
	_matas([Vector2(0.98, 0.86), Vector2(1.36, 0.1), Vector2(-0.94, 1.00), Vector2(0.40, 1.34)])
	T.andamio(c + Vector3(-0.4, 0, 0.42), c + Vector3(0.4, 0, 0.42), Z * 0.16, 1.5)


## Gran salón del buda: doble cubierta con cuernos dorados, frontón curvo sobre la puerta, galería y linterna de bronce.
func _todaiji() -> void:
	T.alto_muro = 1.4
	T.alto_techo = 2.6
	E.S.techo = "teja"
	E.S.canal = true
	E.S.techo_c = [Color(0.25, 0.27, 0.29), Color(0.22, 0.24, 0.26), Color(0.38, 0.41, 0.43)]
	E.S.lima_c = Color(0.46, 0.49, 0.50)
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.40, 0, -1.40), Vector3(1.40, 0.03, 1.40), Color(0.72, 0.69, 0.60))
	T.caja("piedra", Vector3(-1.24, 0.03, -1.26), Vector3(1.24, 0.17, 0.42), Color(0.60, 0.58, 0.52))
	T.aparejo("piedra", Vector3(-1.24, 0.03, 0.42), X, Z, 2.48, 0.14, 0.07, 0.22, Piezas.PIEDRA, 0.01)
	T.aparejo("piedra", Vector3(1.24, 0.03, 0.42), -Z, X, 1.68, 0.14, 0.07, 0.22, Piezas.PIEDRA, 0.01)
	T.parte("muro")
	E.cuerpo(Vector3(-1.02, 0.17, -1.04), Vector3(1.02, 0.86, 0.16))
	E.galeria(Vector3(-1.02, 0.17, 0.16), X, Z, 2.04, 0.60, 7, 0.10)
	E.curva(Vector3(-1.04, 0.85, -1.06), Vector3(1.04, 0.85, 0.20), 0.30, 0.18, 0.08, 0.10)
	E.faldones(Vector3(-1.04, 0.85, -1.06), Vector3(1.04, 0.85, 0.20), 0.30, 0.20, 0.18)
	E.recta()
	T.parte("muro")
	E.cuerpo(Vector3(-0.78, 1.10, -0.84), Vector3(0.78, 1.42, -0.04))
	E.S.forma = "irimoya"
	E.cubierta(Vector3(-0.78, 1.42, -0.84), Vector3(0.78, 1.42, -0.04), X, 0.80)
	T.parte("detalle")
	for s: float in [-1.0, 1.0]: # cuernos dorados
		var p := Vector3(0.62 * s, 2.22, -0.44)
		T.miembro("oro", p, p + Vector3(0.02 * s, 0.13, 0), 0.050, 0.044, E.ORO)
		T.miembro("oro", p + Vector3(0.02 * s, 0.13, 0), p + Vector3(-0.07 * s, 0.22, 0), 0.044, 0.010, E.ORO)
	T.parte("techo")
	for i in 12: # frontón curvo sobre la entrada
		var a := -1.0 + i / 6.0
		var b := a + 1.0 / 6.0
		var pa := Vector3(a * 0.36, 0.92 + 0.17 * (0.5 + 0.5 * cos(a * PI)), 0.42)
		var pb := Vector3(b * 0.36, 0.92 + 0.17 * (0.5 + 0.5 * cos(b * PI)), 0.42)
		T.cara("teja", [pa, pb, pb - Z * 0.40, pa - Z * 0.40], E.S.techo_c[i % 2], [X, Y, Z, X], 0.3)
		T.viga(pa, pb, 0.040, E.S.lima_c, "teja")
		T.miembro("teja", (pa + pb) / 2.0 + Y * 0.012, (pa + pb) / 2.0 + Y * 0.012 - Z * 0.36, 0.018, 0.018, E.S.techo_c[2])
	T.parte("detalle")
	E.placa("cal", Vector3(0, 0.95, 0.40), X, Z, 0.44, 0.10, 0.02, Color(0.88, 0.85, 0.77))
	E.placa("equipo", Vector3(0, 0.96, 0.41), X, Z, 0.24, 0.09, 0.02, Piezas.EQUIPO)
	for i in 7:
		var x := -0.874 + i * 0.2914
		if absf(x) < 0.32:
			E.puerta(Vector3(x, 0.17, 0.175), X, Z, 0.22, 0.52)
		else:
			E.ventana(Vector3(x, 0.44, 0.17), X, Z, 0.20, 0.36)
		E.ventana(Vector3(x * 0.74, 1.24, -0.03), X, Z, 0.14, 0.14)
	for i in 4:
		E.ventana(Vector3(1.035, 0.46, 0.0 - i * 0.29), -Z, X, 0.19, 0.36)
		if i < 3:
			E.ventana(Vector3(0.795, 1.24, -0.20 - i * 0.24), -Z, X, 0.14, 0.14)
	for x: float in [-0.60, 0.60]:
		E.tapiz(Vector3(x, 0.74, 0.285), X, Z, 0.24, 0.24)
	_gradas(Vector3(0, 0.17, 0.42), 0.62, 0.14, Color(0.64, 0.62, 0.55), 4, 0.06)
	T.caja("piedra", Vector3(-0.20, 0.03, 0.66), Vector3(0.20, 0.040, 1.40), Color(0.58, 0.56, 0.50))
	var l := Vector3(0, 0.04, 0.98) # linterna de bronce
	var br := Color(0.34, 0.42, 0.33)
	T.cilindro("oro", l, 0.12, 0.10, 0.05, br, 8)
	T.cilindro("oro", l + Y * 0.05, 0.035, 0.035, 0.20, br, 10)
	T.cilindro("oro", l + Y * 0.25, 0.11, 0.11, 0.03, br, 8)
	T.cilindro("luz", l + Y * 0.28, 0.075, 0.075, 0.13, Color(0.95, 0.72, 0.32), 8)
	T.torno("oro", Transform3D(Basis(), l + Y * 0.41), [[0.0, 0.15, 0.15], [0.03, 0.10, 0.10], [0.08, 0.03, 0.03], [0.12, 0.035, 0.035], [0.16, 0.005, 0.005]], br, 8)
	for x: float in [-0.62, 0.62]:
		_linterna(Vector3(x, 0.03, 0.74), 1.5)
		E.bandera(Vector3(x * 1.55, 0.03, 0.66), 0.80)
	_ciruelo(Vector3(-1.10, 0.03, 1.06), 0.62)
	_ciruelo(Vector3(1.12, 0.03, 1.10), 0.56, Color(0.68, 0.16, 0.08))
	_pino(Vector3(0.62, 0.03, 1.20), 0.56)
	_pino(Vector3(-0.60, 0.03, 1.22), 0.50)
	var cv := Vector3(-0.36, 0.03, 1.08) # ciervo
	T.bola("cuero", Transform3D(Basis(), cv + Y * 0.13), Vector3(0.07, 0.036, 0.032), Color(0.52, 0.34, 0.20), 9)
	T.miembro("cuero", cv + Vector3(0.055, 0.14, 0), cv + Vector3(0.09, 0.21, 0), 0.020, 0.016, Color(0.52, 0.34, 0.20))
	T.bola("cuero", Transform3D(Basis(), cv + Vector3(0.105, 0.22, 0)), Vector3(0.030, 0.018, 0.018), Color(0.52, 0.34, 0.20), 7)
	for q: Vector2 in [Vector2(-0.045, 0.018), Vector2(0.045, 0.018), Vector2(-0.045, -0.018), Vector2(0.045, -0.018)]:
		T.viga(cv + Vector3(q.x, 0, q.y), cv + Vector3(q.x, 0.11, q.y), 0.014, Color(0.42, 0.27, 0.16), "cuero")
	T.andamio(Vector3(-1.0, 0.1, 0.30), Vector3(1.0, 0.1, 0.30), Z * 0.12, 1.2)


## Base de piedra en talud.
func _talud(a: Vector3, b: Vector3, h: float, mete: float) -> void:
	var k := int(round(h / 0.085))
	for f in k:
		var m := mete * sqrt((f + 0.0) / k)
		var p := a + Vector3(m, h * f / k, m)
		var q := Vector3(b.x - m, a.y + h * (f + 1) / k, b.z - m)
		T.caja("piedra", p, q, (Piezas.PIEDRA[1] as Color) * 0.65)
		T.aparejo("piedra", Vector3(p.x, p.y, q.z), X, Z, q.x - p.x, h / k, h / k, 0.15, Piezas.PIEDRA, 0.022)
		T.aparejo("piedra", Vector3(q.x, p.y, q.z), -Z, X, q.z - p.z, h / k, h / k, 0.15, Piezas.PIEDRA, 0.022)


## Un piso del castillo: muro blanco con troneras y alero de teja; `corona`, con la cubierta entera.
func _piso(c: Vector3, m: Vector2, h: float, corona := 0.0) -> void:
	T.parte("muro")
	T.caja("cal", c + Vector3(-m.x, 0, -m.y), c + Vector3(m.x, h, m.y), E.S.muro_c[0])
	T.parte("detalle")
	for f: Array in [[X, Z, m.x, m.y], [-Z, X, m.y, m.x]]:
		var u: Vector3 = f[0]
		var n: Vector3 = f[1]
		var k := maxi(2, int(float(f[2]) / 0.13))
		for i in k:
			var p := c + n * float(f[3]) + u * float(f[2]) * ((i + 0.5) * 2.0 / k - 1.0) + Y * h * 0.52
			E.placa("vidrio", p, u, n, 0.085, h * 0.40, 0.010, Color(0.13, 0.12, 0.13))
			for s: float in [-0.022, 0.022]:
				E.placa("cal", p + u * s, u, n, 0.014, h * 0.40, 0.016, E.S.muro_c[0])
	if corona > 0.0:
		E.S.forma = "irimoya"
		E.cubierta(c + Vector3(-m.x, h, -m.y), c + Vector3(m.x, h, m.y), X, corona)
	else:
		E.curva(c + Vector3(-m.x, h - 0.01, -m.y), c + Vector3(m.x, h - 0.01, m.y), 0.14, 0.10, 0.05, 0.06)
		E.faldones(c + Vector3(-m.x, h - 0.01, -m.y), c + Vector3(m.x, h - 0.01, m.y), 0.14, 0.09, 0.10)
		E.recta()


func _hastial(c: Vector3, u: Vector3, n: Vector3, m: float, h: float) -> void: # hastial decorativo sobre un alero
	T.parte("techo")
	for s: float in [-1.0, 1.0]:
		T.faldon(c + Y * h + n * 0.02 - n * 0.24, n, (u * s * m - Y * h).normalized(), 0.24, Vector2(m, h).length() + 0.03, E.S.techo_c, 0.05, 0.05)
		T.viga(c + Y * h + n * 0.03, c + u * s * m * 1.12 - Y * h * 0.12 + n * 0.03, 0.030, E.S.lima_c, "teja")
	T.parte("detalle")
	for q: Array in [[c - u * m, c + u * m, c + Y * h], [c + u * m, c - u * m, c + Y * h]]:
		T.cara("cal", q, E.S.muro_c[0], [X, Y, Z], 0.2)


## Castillo blanco: gran basamento de piedra, torre mayor de cinco cubiertas, torres menores unidas y puerta fortificada.
func _himeji() -> void:
	T.alto_muro = 1.9
	T.alto_techo = 3.2
	T.parte("cimiento")
	T.caja("hoja", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.28, 0.42, 0.16))
	T.parte("muro")
	_talud(Vector3(-1.30, 0.03, -1.30), Vector3(1.14, 0.03, 0.96), 0.40, 0.14)
	_talud(Vector3(-1.02, 0.43, -1.06), Vector3(0.44, 0.43, 0.30), 0.30, 0.12)
	var c := Vector3(-0.29, 0.73, -0.38)
	_piso(c, Vector2(0.56, 0.52), 0.40)
	_piso(c + Y * 0.52, Vector2(0.46, 0.42), 0.38)
	_piso(c + Y * 1.02, Vector2(0.37, 0.33), 0.35)
	_piso(c + Y * 1.49, Vector2(0.28, 0.24), 0.32, 0.42)
	_hastial(c + Vector3(0, 0.42, 0.60), X, Z, 0.26, 0.22)
	_hastial(c + Vector3(0.64, 0.42, 0), -Z, X, 0.26, 0.22)
	_hastial(c + Vector3(-0.16, 0.92, 0.50), X, Z, 0.17, 0.15)
	_hastial(c + Vector3(0.16, 0.92, 0.50), X, Z, 0.17, 0.15)
	_hastial(c + Vector3(0, 1.39, 0.41), X, Z, 0.19, 0.15)
	T.parte("detalle")
	for s: float in [-1.0, 1.0]: # peces dorados
		var p := c + Vector3(0.22 * s, 2.22, 0)
		T.miembro("oro", p, p + Vector3(0.01 * s, 0.07, 0), 0.030, 0.026, E.ORO)
		T.miembro("oro", p + Vector3(0.01 * s, 0.07, 0), p + Vector3(-0.04 * s, 0.14, 0), 0.026, 0.006, E.ORO)
	# torre menor y galería
	var d := Vector3(0.74, 0.43, -0.78)
	_talud(d + Vector3(-0.32, 0, -0.32), d + Vector3(0.32, 0, 0.32), 0.16, 0.05)
	_piso(d + Y * 0.16, Vector2(0.26, 0.26), 0.36)
	_piso(d + Y * 0.64, Vector2(0.20, 0.20), 0.30, 0.30)
	T.parte("muro")
	T.caja("cal", Vector3(0.20, 0.43, -0.92), Vector3(0.56, 0.90, -0.64), E.S.muro_c[0])
	E.tejado(Vector3(0.24, 0.90, -0.94), Vector3(0.52, 0.90, -0.62), X, 0.14, 0.05, 0.0)
	# muro almenado y puerta
	T.parte("muro")
	for q: Array in [[Vector3(-1.10, 0.43, 0.70), Vector3(0.40, 0.68, 0.78)], [Vector3(0.88, 0.43, -0.42), Vector3(0.96, 0.68, 0.78)]]:
		T.caja("cal", q[0], q[1], E.S.muro_c[0])
	T.parte("techo")
	for q: Array in [[Vector3(-1.12, 0.72, 0.74), X, 1.54], [Vector3(0.92, 0.72, -0.44), Z, 1.24]]:
		for s: float in [-1.0, 1.0]:
			var v: Vector3 = X if q[1] == Z else Z
			T.faldon(q[0], q[1], (v * s - Y * 0.7).normalized(), q[2], 0.09, E.S.techo_c, 0.05, 0.045)
	T.parte("detalle")
	for i in 8:
		E.placa("vidrio", Vector3(-0.98 + i * 0.19, 0.56, 0.78), X, Z, 0.030, 0.045, 0.008, E.NEGRO)
	for i in 5:
		E.placa("vidrio", Vector3(0.96, 0.56, 0.62 - i * 0.20), -Z, X, 0.030, 0.045, 0.008, E.NEGRO)
	E.S.muro = "edo"
	E.S.forma = "irimoya"
	E.nave(Vector3(0.36, 0.43, 0.46), Vector3(0.92, 0.86, 0.82), X, 1.0)
	T.parte("detalle")
	E.puerta(Vector3(0.64, 0.43, 0.835), X, Z, 0.24, 0.32)
	_gradas(Vector3(0.64, 0.43, 0.92), 0.30, 0.40, Color(0.56, 0.54, 0.49), 6, 0.075)
	E.tapiz(c + Vector3(-0.42, 0.30, 0.54), X, Z, 0.11, 0.30)
	E.tapiz(c + Vector3(0.42, 0.30, 0.54), X, Z, 0.11, 0.30)
	E.tapiz(c + Vector3(0.58, 0.30, -0.38), -Z, X, 0.11, 0.30)
	for x: float in [-0.80, -0.36, 0.08]:
		E.tapiz(Vector3(x, 0.40, 0.93), X, Z, 0.13, 0.28)
	for q: Array in [[Vector2(-1.18, 1.16), 0.62], [Vector2(-0.62, 1.24), 0.56], [Vector2(-0.06, 1.20), 0.58], [Vector2(1.24, 0.40), 0.60], [Vector2(1.26, -0.34), 0.56]]:
		_ciruelo(Vector3(q[0].x, 0.03, q[0].y), q[1])
	_pino(Vector3(1.16, 0.03, 1.14), 0.66)
	_pino(Vector3(0.60, 0.43, 0.20), 0.50)
	T.andamio(Vector3(-0.8, 0.7, 0.2), Vector3(0.3, 0.7, 0.2), Z * 0.12, 1.4)


## Hilandería de seda: nave larga de armazón de madera y ladrillo con linterna de ventilación, almacén, chimenea y capullos al sol.
func _tomioka() -> void:
	T.alto_muro = 1.0
	T.alto_techo = 2.3
	var lad := [Color(0.62, 0.32, 0.20), Color(0.57, 0.28, 0.17), Color(0.67, 0.38, 0.25)]
	var madera := Color(0.72, 0.66, 0.54)
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.66, 0.60, 0.48))
	E.S.forma = "dos"
	E.S.muro = "ladrillo"
	E.S.muro_c = lad
	E.S.marco = madera
	for q: Array in [[Vector3(-1.30, 0.03, -1.10), Vector3(1.02, 0.86, -0.30), X], [Vector3(-1.30, 0.03, -0.22), Vector3(-0.66, 0.74, 1.20), Z]]:
		var a: Vector3 = q[0]
		var b: Vector3 = q[1]
		E.zocalo(a, b, 0.09)
		E.nave(a + Y * 0.07, b, q[2], 0.95)
		T.parte("muro") # armazón a la vista
		for f: Array in [[Vector3(a.x, a.y, b.z), X, Z, b.x - a.x], [Vector3(b.x, a.y, b.z), -Z, X, b.z - a.z]]:
			var k := int(round(float(f[3]) / 0.26))
			for i in k + 1:
				var p: Vector3 = f[0] + (f[1] as Vector3) * clampf(float(f[3]) * i / k, 0.02, float(f[3]) - 0.02) + (f[2] as Vector3) * 0.014
				T.viga(p, p + Y * (b.y - a.y), 0.038, madera)
				if i < k:
					E.ventana(p + (f[1] as Vector3) * float(f[3]) / k * 0.5 + Y * (b.y - a.y) * 0.62, f[1], f[2], 0.13, 0.24)
			for y: float in [0.38, 0.97]:
				T.viga(f[0] + Y * (b.y - a.y) * y + (f[2] as Vector3) * 0.014, f[0] + (f[1] as Vector3) * float(f[3]) + Y * (b.y - a.y) * y + (f[2] as Vector3) * 0.014, 0.038, madera)
	# linterna de ventilación
	T.parte("muro")
	T.caja("madera", Vector3(-0.90, 1.12, -0.80), Vector3(0.62, 1.32, -0.60), madera * 0.8)
	E.tejado(Vector3(-0.92, 1.32, -0.83), Vector3(0.64, 1.32, -0.57), X, 0.13, 0.05, 0.03)
	T.parte("detalle")
	for i in 14:
		E.placa("vidrio", Vector3(-0.84 + i * 0.106, 1.245, -0.60), X, Z, 0.070, 0.07, 0.01, Color(0.20, 0.17, 0.14))
	E.puerta(Vector3(-0.14, 0.03, -0.27), X, Z, 0.24, 0.40)
	T.caja("equipo", Vector3(-0.32, 0.47, -0.30), Vector3(0.04, 0.50, -0.08), Piezas.EQUIPO)
	E.puerta(Vector3(-0.98, 0.03, 1.23), X, Z, 0.24, 0.38)
	E.placa("equipo", Vector3(-0.98, 0.84, 1.225), X, Z, 0.24, 0.15, 0.02, Piezas.EQUIPO)
	E.tapiz(Vector3(0.44, 0.80, -0.27), X, Z, 0.12, 0.40)
	E.tapiz(Vector3(0.82, 0.80, -0.27), X, Z, 0.12, 0.40)
	# chimenea y caldera
	T.parte("techo")
	var h := Vector3(1.18, 0.03, -0.66)
	T.caja("ladrillo", h - Vector3(0.14, 0, 0.14), h + Vector3(0.14, 0.30, 0.14), lad[0])
	E.rollo(h + Y * 0.30, 0.10, 0.065, 1.72, lad, "ladrillo", 0.046, 0.10)
	T.cilindro("equipo", h + Y * 1.62, 0.080, 0.078, 0.11, Piezas.EQUIPO, 16)
	T.cilindro("cal", h + Y * 2.0, 0.088, 0.095, 0.05, madera, 16, true)
	P.humo(h + Y * 2.08, 0.10)
	T.parte("detalle")
	T.torno("acero", Transform3D(Basis(Z, PI / 2), Vector3(1.32, 0.22, -0.20)), [[0.0, 0.12, 0.12], [0.02, 0.16, 0.16], [0.40, 0.16, 0.16], [0.42, 0.12, 0.12]], Color(0.26, 0.27, 0.29), 16)
	# bandejas de capullos
	for i in 3:
		for j in 2:
			var p := Vector3(-0.26 + i * 0.36, 0.03, 0.38 + j * 0.34)
			for q: Vector2 in [Vector2(-0.12, -0.10), Vector2(0.12, -0.10), Vector2(-0.12, 0.10), Vector2(0.12, 0.10)]:
				T.viga(p + Vector3(q.x, 0, q.y), p + Vector3(q.x, 0.13, q.y), 0.016, Piezas.TABLA)
			T.caja("madera", p + Vector3(-0.15, 0.13, -0.13), p + Vector3(0.15, 0.15, 0.13), Color(0.62, 0.47, 0.28))
			for k in 12:
				T.bola("tela", Transform3D(Basis(Y, k), p + Vector3(-0.11 + (k % 4) * 0.074, 0.165, -0.08 + int(k / 4.0) * 0.08)), Vector3(0.032, 0.022, 0.022), Color(0.94, 0.92, 0.84), 7)
	for q: Array in [[Vector3(1.14, 0.03, 0.30), 0.46], [Vector3(1.20, 0.03, 0.72), 0.42], [Vector3(1.10, 0.03, 1.14), 0.46], [Vector3(0.66, 0.03, 1.20), 0.42]]: # moreras
		E.arbol(q[0], q[1], Color(0.30, 0.48, 0.14))
	for q: Vector3 in [Vector3(-0.42, 0.03, 1.14), Vector3(-0.20, 0.03, 1.20)]: # fardos de seda
		T.caja("tela", q, q + Vector3(0.17, 0.13, 0.13), Color(0.90, 0.86, 0.74))
		T.viga(q + Vector3(0.085, 0.13, 0), q + Vector3(0.085, 0.13, 0.135), 0.014, Piezas.TABLA, "tela")
	_ciruelo(Vector3(0.24, 0.03, 1.22), 0.44)
	E.farola(Vector3(0.44, 0.03, 0.02))
	T.andamio(Vector3(-0.6, 0, -0.26), Vector3(1.0, 0, -0.26), Z * 0.12, 0.8)


## Torre de celosía roja y blanca con dos miradores, edificio al pie y jardín.
func _tokio() -> void:
	T.alto_muro = 2.3
	T.alto_techo = 3.3
	var rojo := Color(0.80, 0.20, 0.08)
	var blanco := Color(0.92, 0.91, 0.88)
	T.parte("cimiento")
	T.caja("hoja", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.27, 0.43, 0.17))
	T.caja("cal", Vector3(-1.10, 0.03, -1.10), Vector3(1.10, 0.045, 1.10), Color(0.64, 0.63, 0.60))
	T.caja("cal", Vector3(-0.20, 0.03, 1.0), Vector3(0.20, 0.046, 1.42), Color(0.64, 0.63, 0.60))
	T.parte("muro")
	T.caja("cal", Vector3(-0.44, 0.04, -0.44), Vector3(0.44, 0.40, 0.44), Color(0.84, 0.82, 0.77))
	var ancho := func(y: float) -> float: # media anchura de la torre a cada altura
		return 0.055 + 0.80 * pow(1.0 - clampf(y / 2.75, 0.0, 1.0), 2.6)
	var tramos := [0.0, 0.26, 0.50, 0.72, 0.92, 1.10, 1.27, 1.43, 1.58, 1.72, 1.86, 2.0, 2.14, 2.28, 2.42, 2.56, 2.70]
	for i in tramos.size() - 1:
		var y0: float = tramos[i]
		var y1: float = tramos[i + 1]
		var r0: float = ancho.call(y0)
		var r1: float = ancho.call(y1)
		var col: Color = blanco if i in [5, 6, 10, 11, 14] else rojo
		var g := lerpf(0.066, 0.026, i / 15.0)
		T.parte("muro")
		var esq := [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]
		for k in 4:
			var a: Vector2 = esq[k]
			var b: Vector2 = esq[(k + 1) % 4]
			var o := Vector3(0, 0.04, 0)
			var a0 := o + Vector3(a.x * r0, y0, a.y * r0)
			var a1 := o + Vector3(a.x * r1, y1, a.y * r1)
			var b0 := o + Vector3(b.x * r0, y0, b.y * r0)
			var b1 := o + Vector3(b.x * r1, y1, b.y * r1)
			T.viga(a0, a1, g, col, "acero")
			T.viga(a1, b1, g * 0.55, col, "acero")
			if i == 0: # arco entre las patas
				T.viga(a0.lerp(a1, 0.35), a1.lerp(b1, 0.28), g * 0.6, col, "acero")
				T.viga(b0.lerp(b1, 0.35), b1.lerp(a1, 0.28), g * 0.6, col, "acero")
			else:
				T.viga(a0, b1, g * 0.42, col, "acero")
				T.viga(b0, a1, g * 0.42, col, "acero")
	T.parte("techo")
	var m := Vector3(0, 1.16, 0) # mirador grande
	T.caja("cal", m + Vector3(-0.27, 0, -0.27), m + Vector3(0.27, 0.05, 0.27), blanco)
	T.caja("vidrio", m + Vector3(-0.25, 0.05, -0.25), m + Vector3(0.25, 0.19, 0.25), Color(0.16, 0.26, 0.34))
	T.caja("equipo", m + Vector3(-0.27, 0.105, -0.27), m + Vector3(0.27, 0.135, 0.27), Piezas.EQUIPO)
	T.caja("cal", m + Vector3(-0.28, 0.19, -0.28), m + Vector3(0.28, 0.25, 0.28), blanco)
	var s := Vector3(0, 2.02, 0) # mirador alto
	T.cilindro("cal", s, 0.125, 0.14, 0.035, blanco, 16)
	T.cilindro("vidrio", s + Y * 0.035, 0.13, 0.13, 0.075, Color(0.16, 0.26, 0.34), 16)
	T.cilindro("equipo", s + Y * 0.11, 0.145, 0.13, 0.035, Piezas.EQUIPO, 16)
	T.parte("detalle")
	var y := 2.74
	for q: Array in [[0.034, 0.16, blanco], [0.022, 0.18, rojo], [0.012, 0.18, blanco]]:
		T.cilindro("acero", Y * y, q[0], float(q[0]) * 0.8, q[1], q[2], 9)
		y += float(q[1])
	T.bloque("luz", Transform3D(Basis(), Y * y), Vector3.ONE * 0.028, Color(1.0, 0.15, 0.08))
	for f in 2: # edificio del pie
		for x: float in [-0.26, 0.0, 0.26]:
			P.cristal(Vector3(x, 0.13 + f * 0.16, 0.455), X, Z, 0.20, 0.10, 2) if not (f == 0 and x == 0.0) else null
			P.cristal(Vector3(0.455, 0.13 + f * 0.16, x), -Z, X, 0.20, 0.10, 2)
	E.puerta(Vector3(0, 0.04, 0.455), X, Z, 0.18, 0.17)
	T.caja("equipo", Vector3(-0.45, 0.375, -0.45), Vector3(0.45, 0.41, 0.45), Piezas.EQUIPO)
	for q: Vector2 in [Vector2(-1.22, 1.20), Vector2(-0.76, 1.26), Vector2(0.72, 1.24), Vector2(1.24, 1.16), Vector2(1.26, 0.52), Vector2(1.24, -0.20)]:
		_ciruelo(Vector3(q.x, 0.03, q.y), 0.46)
	for q: Vector2 in [Vector2(-1.26, 0.30), Vector2(1.24, -0.86)]:
		_pino(Vector3(q.x, 0.03, q.y), 0.50)
	E.bandera(Vector3(-0.32, 0.04, 1.20), 0.56)
	E.bandera(Vector3(0.32, 0.04, 1.20), 0.56)
	T.caja("cal", Vector3(0.50, 0.045, 0.90), Vector3(0.88, 0.24, 1.02), blanco) # autobús
	T.caja("vidrio", Vector3(0.52, 0.14, 0.895), Vector3(0.885, 0.20, 1.025), Color(0.12, 0.18, 0.23))
	T.caja("equipo", Vector3(0.495, 0.08, 0.895), Vector3(0.885, 0.115, 1.025), Piezas.EQUIPO)
	T.andamio(Vector3(-0.44, 0, 0.50), Vector3(0.44, 0, 0.50), Z * 0.12, 0.6)
