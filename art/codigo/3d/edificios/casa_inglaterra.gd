extends RefCounted
## Casa de los ingleses en las seis edades: choza de cazadores de Britania, casa redonda celta, casa medieval de entramado y
## paja, casa Tudor, casas victorianas de ladrillo y casa moderna.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const TEJA := [Color(0.40, 0.165, 0.10), Color(0.44, 0.20, 0.125), Color(0.35, 0.14, 0.095), Color(0.47, 0.25, 0.16), Color(0.36, 0.185, 0.13)]
const LADRILLO := [Color(0.40, 0.19, 0.13), Color(0.34, 0.155, 0.11), Color(0.44, 0.27, 0.19)]
const PIZARRA := [Color(0.20, 0.22, 0.26), Color(0.25, 0.27, 0.31), Color(0.17, 0.19, 0.23), Color(0.28, 0.28, 0.32)]
const PIEL := [Color(0.46, 0.31, 0.19), Color(0.55, 0.40, 0.25), Color(0.38, 0.25, 0.16), Color(0.60, 0.47, 0.32)]
var T: Taller
var P: Piezas
## Momento del ciclo del humo (0-1).
var _humo := 0.0


func hojas() -> Dictionary:
	var r := {}
	for edad in range(1, 7):
		r["building/house_inglaterra" + ("" if edad == 1 else "_age%d" % edad)] = {}
	return r


func construir(taller: Taller, clave: String, humo: float) -> void:
	T = taller
	P = Piezas.new(T)
	_humo = humo
	match clave.get_slice("_age", 1) if "_age" in clave else "1":
		"1": _choza()
		"2": _casa_redonda()
		"3": _medieval()
		"4": _tudor()
		"5": _victoriana()
		"6": _moderna()


## Choza cónica de varas, con pieles atadas sobre la paja, hoguera y secadero de pescado.
func _choza() -> void:
	T.alto_muro = 0.55
	T.alto_techo = 1.30
	var c := Vector3(-0.08, 0, -0.10)
	var r := 0.68
	var alto := 1.28
	T.parte("cimiento")
	for i in 22:
		var a := TAU * i / 22
		if absf(angle_difference(a, 0.95)) > 0.30:
			T.bola("piedra", Transform3D(Basis(P.Y, a), c + Vector3(cos(a), 0.03, sin(a)) * Vector3(r + 0.05, 1, r + 0.05)), Vector3(0.085, 0.065, 0.075) * T.rng.randf_range(0.8, 1.2), T.tono(P.PIEDRA[i % 4], 0.15), 9)
	T.cilindro("tierra", c, r, r, 0.012, Color(0.24, 0.17, 0.11), 24)
	T.parte("varas")
	var varas := 13
	for i in varas: # las varas asoman por arriba
		var a := TAU * (i + 0.5) / varas
		var pie := c + Vector3(cos(a), 0, sin(a)) * r * 0.97
		var punta := c + Vector3(-cos(a) * 0.10, alto + 0.10 + T.rng.randf() * 0.10, -sin(a) * 0.10)
		for k in 6: # a trozos, para que la obra suba
			T.viga(pie.lerp(punta, k / 6.0), pie.lerp(punta, (k + 1) / 6.0), 0.034, P.TABLA)
	T.parte("armazon")
	for y: float in [0.35, 0.65, 0.92]:
		_aro(c + P.Y * y, r * (1.0 - y / alto) + 0.01, 0.022, P.TABLA * 1.2, "madera")
	T.parte("techo")
	var entrada := func(a: float, rr: float) -> bool: return absf(angle_difference(a, 0.95)) < 0.31 and rr > r * 0.66
	T.cono_paja(c + P.Y * 0.03, r, alto - 0.06, [Color(0.42, 0.36, 0.20), Color(0.36, 0.32, 0.18), Color(0.48, 0.40, 0.23)], 13, entrada)
	for i in 9: # pieles
		var a := 0.95 + 0.62 + (TAU - 1.24) * i / 8.0
		for f in 2:
			var k := 0.10 + 0.36 * f + T.rng.randf_range(-0.03, 0.03)
			_piel(c, r, alto, a + 0.30 * f, k, Vector2(0.40, 0.36) * T.rng.randf_range(0.85, 1.1), T.tono(PIEL[(i + f * 2) % 4], 0.10))
	_aro(c + P.Y * alto * 0.86, r * 0.16 + 0.05, 0.03, Color(0.62, 0.52, 0.34), "tela")
	T.parte("detalle")
	# banda pintada con el color del jugador, sobre las pieles
	for i in 44:
		var a := TAU * i / 44
		_piel(c, r + 0.055, alto + 0.06, a, 0.47, Vector2(0.062, 0.085), P.EQUIPO * (1.0 if i % 4 else 0.7), "equipo")
	# entrada: dos postes, dintel con cuerna y cortina recogida
	var d := Vector3(cos(0.95), 0, sin(0.95))
	var l := Vector3(-d.z, 0, d.x)
	var b := c + d * (r + 0.02)
	T.caja("vidrio", c + d * 0.42 - Vector3(0.13, 0, 0.13), c + d * 0.42 + Vector3(0.13, 0.40, 0.13), Color(0.03, 0.025, 0.02))
	for s: float in [-1.0, 1.0]:
		T.viga(b + l * 0.19 * s, b + l * 0.15 * s - d * 0.10 + P.Y * 0.50, 0.045, P.TABLA)
		for k in 3: # astas
			var o := b - d * 0.08 + P.Y * 0.52 + l * s * 0.03
			var q := o + l * s * (0.07 + 0.05 * k) + P.Y * (0.05 + 0.045 * k)
			T.viga(o + l * s * 0.04 * k + P.Y * 0.02 * k, q, 0.018, Color(0.80, 0.72, 0.56), "cal")
	T.viga(b - l * 0.21 - d * 0.09 + P.Y * 0.49, b + l * 0.21 - d * 0.09 + P.Y * 0.49, 0.045, P.TABLA)
	T.bloque("equipo", Transform3D(Basis(l, P.Y, l.cross(P.Y)).rotated(d, 0.16), b + l * 0.13 - d * 0.02 + P.Y * 0.24), Vector3(0.10, 0.44, 0.02), P.EQUIPO, 0.008)
	P.hoguera(Vector3(0.44, 0, 0.72), 0.095)
	# secadero de pescado
	var s0 := Vector3(-0.80, 0, 0.42)
	var s1 := Vector3(-0.34, 0, 0.74)
	var ancho := (s1 - s0).normalized().cross(P.Y)
	for q: Vector3 in [s0, s1]:
		for s: float in [-1.0, 1.0]:
			T.viga(q + ancho * 0.07 * s, q - ancho * 0.02 * s + P.Y * 0.46, 0.024, P.TABLA)
	T.viga(s0 + P.Y * 0.42 - (s1 - s0) * 0.08, s1 + P.Y * 0.42 + (s1 - s0) * 0.08, 0.022, P.TABLA * 1.2)
	for i in 6:
		var q := s0.lerp(s1, (i + 0.5) / 6.0) + P.Y * 0.32
		T.bola("acero", Transform3D(Basis(P.Y, 0.6), q), Vector3(0.030, 0.085, 0.014), T.tono(Color(0.60, 0.58, 0.52), 0.15), 8)
		T.viga(q + P.Y * 0.07, q + P.Y * 0.11, 0.008, Color(0.7, 0.6, 0.4), "tela")
	P.lena(Vector3(0.60, 0, -0.18), 2, 0.24)
	for q: Vector3 in [Vector3(-0.86, 0, -0.10), Vector3(0.72, 0, 0.14), Vector3(0.05, 0, 0.80), Vector3(0.52, 0, -0.62)]:
		T.mata(q, 0.07, Color(0.24, 0.38, 0.12), 40)
	P.humo(c + P.Y * (alto + 0.08), _humo)
	T.andamio(Vector3(-0.72, 0, 0.62), Vector3(0.50, 0, 0.62), P.Z * 0.12, 0.42)


## Aro de varas alrededor de un eje vertical.
func _aro(c: Vector3, r: float, g: float, color: Color, mat: String) -> void:
	var n := 18
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		T.viga(c + Vector3(cos(a), 0, sin(a)) * r, c + Vector3(cos(b), 0, sin(b)) * r, g, color, mat)


## Piel (o paño) tendida sobre un cono, a la fracción de altura `k` y en el ángulo `a`.
func _piel(c: Vector3, r: float, alto: float, a: float, k: float, tam: Vector2, color: Color, mat := "cuero") -> void:
	var fuera := Vector3(cos(a), 0, sin(a))
	var baja := (fuera * r - P.Y * alto).normalized()
	var lado := P.Y.cross(fuera).normalized()
	var nn := baja.cross(lado).normalized()
	if nn.y < 0:
		nn = -nn
	T.bloque(mat, Transform3D(Basis(lado, nn, lado.cross(nn)), c + fuera * r * (1.0 - k) + P.Y * alto * k + nn * 0.035), Vector3(tam.x * (1.0 - k * 0.7) if mat == "cuero" else tam.x, 0.018, tam.y), color, 0.02 if mat == "cuero" else 0.0)


## Casa redonda celta: muro de zarzo y barro, gran cubierta de paja, porche, escudos y telar.
func _casa_redonda() -> void:
	T.alto_muro = 0.46
	T.alto_techo = 1.52
	var c := Vector3(-0.10, 0, -0.10)
	var r := 0.62
	var ang := 0.80
	T.parte("cimiento")
	T.cilindro("piedra", c, r + 0.07, r + 0.05, 0.05, Color(0.40, 0.37, 0.32), 26, true)
	T.parte("muro")
	T.cilindro("cal", c, r, r, 0.46, Color(0.66, 0.52, 0.34), 30, true)
	for i in 26:
		var a := TAU * i / 26
		var p := c + Vector3(cos(a), 0, sin(a)) * (r + 0.012)
		for k in 3:
			T.viga(p + P.Y * 0.16 * k, p + P.Y * (0.16 * k + 0.16), 0.034, P.TABLA)
	for f in 4: # zarzo entre los postes, por debajo
		_aro(c + P.Y * (0.05 + f * 0.045), r + 0.016 + (0.010 if f % 2 else 0.0), 0.024, Color(0.40, 0.28, 0.16), "madera")
	T.parte("armazon")
	for i in 14:
		var a := TAU * i / 14
		T.viga(c + Vector3(cos(a), 0, sin(a)) * 0.90 + P.Y * 0.34, c + P.Y * 1.50, 0.03, P.TABLA)
	for y: float in [0.62, 0.90, 1.18]:
		_aro(c + P.Y * y, 0.90 * (1.50 - y) / 1.16, 0.02, P.TABLA * 1.2, "madera")
	T.parte("techo")
	var porche := func(a: float, rr: float) -> bool: return absf(angle_difference(a, ang)) < 0.27 and rr > 0.60
	T.cono_paja(c + P.Y * 0.34, 0.90, 1.18, P.PAJA, 14, porche)
	T.cilindro("paja", c + P.Y * 1.42, 0.095, 0.03, 0.15, P.PAJA[1], 10, true)
	_aro(c + P.Y * 1.42, 0.10, 0.026, Color(0.36, 0.25, 0.13), "tela")
	_aro(c + P.Y * 1.14, 0.292, 0.018, Color(0.36, 0.25, 0.13), "tela")
	# porche a dos aguas
	var d := Vector3(cos(ang), 0, sin(ang))
	var l := Vector3(-d.z, 0, d.x)
	var f0 := c + d * 0.93
	for s: float in [-1.0, 1.0]:
		var baja := (l * s * 0.27 - P.Y * 0.26).normalized()
		T.faldon_paja(c + d * 0.42 + P.Y * 0.80, d, baja, 0.58, 0.40, P.PAJA)
	T.parte("muro")
	for s: float in [-1.0, 1.0]:
		T.viga(f0 + l * 0.20 * s, f0 + l * 0.20 * s + P.Y * 0.44, 0.05, P.ROBLE * 1.4)
		T.viga(c + d * 0.66 + l * 0.15 * s, c + d * 0.66 + l * 0.15 * s + P.Y * 0.44, 0.045, P.ROBLE * 1.4)
	T.parte("detalle")
	T.viga(f0 - l * 0.25 + P.Y * 0.46, f0 + l * 0.25 + P.Y * 0.46, 0.045, P.ROBLE * 1.4)
	for s: float in [-1.0, 1.0]:
		T.viga(f0 + l * 0.32 * s + P.Y * 0.46, f0 - l * 0.04 * s + P.Y * 0.83, 0.036, P.TABLA)
	T.caja("vidrio", c + d * 0.60 - Vector3(0.09, 0, 0.09), c + d * 0.60 + Vector3(0.09, 0.42, 0.09), Color(0.04, 0.03, 0.02))
	T.bloque("equipo", Transform3D(Basis(l, P.Y, l.cross(P.Y)), c + d * 0.71 + l * 0.085 + P.Y * 0.21), Vector3(0.13, 0.40, 0.018), P.EQUIPO, 0.006)
	T.bloque("equipo", Transform3D(Basis(l, P.Y, l.cross(P.Y)), f0 + d * 0.02 + P.Y * 0.60), Vector3(0.17, 0.14, 0.014), P.EQUIPO, 0.0, 0.05)
	# escudos en la pared
	for a: float in [1.52, 1.98, 0.10, -0.32]:
		var n := Vector3(cos(a), 0, sin(a))
		_escudo(c + n * (r + 0.05) + P.Y * 0.24, n, 0.105)
	# telar
	var t0 := Vector3(-0.88, 0, 0.55)
	for q: float in [0.0, 0.32]:
		T.viga(t0 + Vector3(q, 0, q * 0.4), t0 + Vector3(q, 0.40, q * 0.4 - 0.06), 0.026, P.TABLA)
	T.viga(t0 + Vector3(-0.03, 0.39, -0.07), t0 + Vector3(0.35, 0.39, 0.08), 0.026, P.TABLA)
	for i in 5:
		var q := t0 + Vector3(0.05 + i * 0.055, 0.24, i * 0.022 - 0.02)
		T.bloque("equipo" if i % 2 == 0 else "tela", Transform3D(Basis(P.Y, -0.38), q), Vector3(0.056, 0.26, 0.012), P.EQUIPO if i % 2 == 0 else Color(0.78, 0.68, 0.48))
	P.tinaja(Vector3(-0.30, 0, 0.72), 0.062, Color(0.52, 0.28, 0.17))
	P.tinaja(Vector3(-0.15, 0, 0.78), 0.048, Color(0.42, 0.24, 0.16))
	P.lena(Vector3(0.60, 0, -0.42), 3, 0.26)
	P.cerca(Vector3(0.90, 0, -0.62), Vector3(0.90, 0, -0.10), 0.17)
	for q: Vector3 in [Vector3(-0.84, 0, 0.26), Vector3(0.72, 0, 0.02), Vector3(0.08, 0, 0.84), Vector3(0.62, 0, -0.62)]:
		T.mata(q, 0.07, Color(0.22, 0.37, 0.11), 40, Color(0.80, 0.70, 0.20))
	P.humo(c + P.Y * 1.55, _humo)
	T.andamio(Vector3(-0.74, 0, 0.62), Vector3(0.40, 0, 0.62), P.Z * 0.12, 0.46)


## Escudo redondo con umbo, del color del jugador.
func _escudo(p: Vector3, n: Vector3, r: float) -> void:
	var u := P.Y.cross(n).normalized()
	var b := Transform3D(Basis(u, n, u.cross(n)), p)
	T.torno("equipo", b, [[0.0, r, r], [0.012, r * 0.95, r * 0.95], [0.022, 0.001, 0.001]], P.EQUIPO, 16)
	T.torno("acero", b, [[0.012, r * 0.34, r * 0.34], [0.035, r * 0.24, r * 0.24], [0.045, 0.001, 0.001]], Color(0.55, 0.42, 0.20), 10)
	for i in 12:
		var a := TAU * i / 12
		var e := TAU * (i + 1) / 12
		T.viga(p + (u * cos(a) + P.Y * sin(a)) * r + n * 0.008, p + (u * cos(e) + P.Y * sin(e)) * r + n * 0.008, 0.016, Color(0.50, 0.38, 0.18), "acero")


## Casa medieval: zócalo de piedra, entramado sencillo con barro encalado, cubierta muy inclinada de paja y cobertizo.
func _medieval() -> void:
	T.alto_muro = 0.60
	T.alto_techo = 1.50
	var x0 := -0.78
	var x1 := 0.46
	var z0 := -0.62
	var z1 := 0.22
	var zc := (z0 + z1) / 2.0
	var h := 0.60
	var yc := 1.50
	T.parte("cimiento")
	T.caja("piedra", Vector3(x0, 0, z0), Vector3(x1, 0.10, z1), Color(0.28, 0.26, 0.23))
	T.aparejo("piedra", Vector3(x0, 0, z1), P.X, P.Z, x1 - x0, 0.13, 0.065, 0.12, P.PIEDRA, 0.03)
	T.aparejo("piedra", Vector3(x1, 0, z1), -P.Z, P.X, z1 - z0, 0.13, 0.065, 0.12, P.PIEDRA, 0.03)
	T.parte("muro")
	var barro := Color(0.80, 0.68, 0.48)
	T.caja("cal", Vector3(x0, 0.10, z0), Vector3(x1, h, z1), barro)
	P.entramado(Vector3(x0, 0.12, z1), P.X, P.Z, x1 - x0, h - 0.12, [0.0, 0.24, 0.47, 0.72, 1.0], [])
	P.entramado(Vector3(x1, 0.12, z1), -P.Z, P.X, z1 - z0, h - 0.12, [0.0, 0.5, 1.0], [])
	# hastial con el par de maderos curvos (cruck) que sostiene la casa
	var med := z1 - zc
	P.hastial(Vector3(x1 - 0.003, h, zc), -P.Z, P.X, med, yc - h - 0.10)
	for s: float in [-1.0, 1.0]:
		var antes := Vector3(x1 + 0.03, 0.06, zc + s * med * 0.98)
		for k in 6:
			var q := (k + 1) / 6.0
			var p := Vector3(x1 + 0.03, 0.06 + (yc - 0.16) * q, zc + s * med * (1.0 - q) * (1.0 + 0.55 * q))
			T.viga(antes, p, 0.055, P.ROBLE)
			antes = p
	T.parte("armazon")
	for i in 7:
		var x := lerpf(x0, x1, i / 6.0)
		for s: float in [-1.0, 1.0]:
			T.viga(Vector3(x, h, zc + s * med), Vector3(x, yc - 0.05, zc), 0.036, P.ROBLE * 1.4)
	T.viga(Vector3(x0, yc - 0.05, zc), Vector3(x1, yc - 0.05, zc), 0.04, P.ROBLE * 1.4)
	T.parte("techo")
	var pend := Vector3(0, h - yc, med).normalized()
	var bajada := Vector2(yc - h, med).length() + 0.15
	var la := x1 - x0 + 0.18
	for s: float in [1.0, -1.0]:
		var d := Vector3(0, pend.y, pend.z * s)
		T.faldon_paja(Vector3(x0 - 0.09, yc, zc), P.X, d, la, bajada, P.PAJA)
		for q: float in [0.10, 0.20]: # varas que sujetan la paja en la cumbrera
			T.viga(Vector3(x0 - 0.08, yc + 0.045, zc) + d * q, Vector3(x1 + 0.08, yc + 0.045, zc) + d * q, 0.016, P.TABLA)
		var k := 0
		while k < 13:
			var x := x0 - 0.08 + la * k / 13.0
			T.viga(Vector3(x, yc + 0.045, zc) + d * 0.10, Vector3(x + la / 13.0, yc + 0.045, zc) + d * 0.20, 0.012, P.TABLA)
			k += 1
	T.viga(Vector3(x0 - 0.10, yc + 0.025, zc), Vector3(x1 + 0.10, yc + 0.025, zc), 0.10, P.PAJA[1], "paja")
	T.parte("detalle")
	# cobertizo delante, con el telar y el banco
	P.puerta(Vector3(-0.32, 0.0, z1 + 0.02), P.X, P.Z)
	P.ventana(Vector3(0.10, 0.36, z1 + 0.02), P.X, P.Z, 0.19, 0.17, 2)
	P.ventana(Vector3(-0.60, 0.36, z1 + 0.02), P.X, P.Z, 0.15, 0.16, 2)
	P.ventana(Vector3(x1 + 0.03, 0.86, zc), -P.Z, P.X, 0.16, 0.18, 2)
	T.faldon_paja(Vector3(x1 + 0.02, 0.56, z0 + 0.02), P.Z, Vector3(0.33, -0.17, 0).normalized(), 0.62, 0.36, P.PAJA)
	for z: float in [z0 + 0.06, z0 + 0.58]:
		T.viga(Vector3(x1 + 0.31, 0, z), Vector3(x1 + 0.31, 0.40, z), 0.036, P.TABLA)
	P.lena(Vector3(x1 + 0.03, 0, z0 + 0.10), 3, 0.22)
	P.barril(Vector3(x1 + 0.17, 0, z0 + 0.46), 0.075, 0.18)
	# ropa tendida
	var a := Vector3(-0.88, 0, 0.46)
	var b := Vector3(-0.40, 0, 0.80)
	for q: Vector3 in [a, b]:
		T.viga(q, q + P.Y * 0.42, 0.024, P.TABLA)
	T.viga(a + P.Y * 0.40, b + P.Y * 0.40, 0.008, Color(0.8, 0.74, 0.6), "tela")
	for i in 3:
		var q := a.lerp(b, 0.22 + i * 0.28) + P.Y * 0.30
		T.bloque("equipo" if i != 1 else "tela", Transform3D(Basis(P.Y, -0.616), q), Vector3(0.13, 0.19, 0.012), P.EQUIPO if i != 1 else Color(0.80, 0.74, 0.60), 0.006)
	P.huerto(Vector3(-0.10, 0, 0.54), Vector3(0.40, 0, 0.84), 4, 2)
	P.cerca(Vector3(-0.12, 0, 0.88), Vector3(0.44, 0, 0.88), 0.13)
	for q: Vector3 in [Vector3(-0.80, 0, 0.30), Vector3(0.52, 0, 0.28), Vector3(-0.12, 0, 0.32), Vector3(0.86, 0, 0.02)]:
		T.mata(q, 0.07, Color(0.22, 0.36, 0.10), 42, Color(0.72, 0.30, 0.45))
	P.humo(Vector3(-0.30, yc + 0.06, zc), _humo)
	T.andamio(Vector3(x0, 0, z1), Vector3(x1, 0, z1), P.Z * 0.16, h)


## Casa Tudor: zócalo de piedra, planta volada de entramado, tejado de teja con hastial cruzado, puesto y huerto.
func _tudor() -> void:
	T.alto_muro = 1.0
	T.alto_techo = 1.66
	var x0 := -0.74; var x1 := 0.42; var z0 := -0.70; var z1 := 0.20
	# planta baja: piedra
	T.caja("piedra", Vector3(x0, 0, z0), Vector3(x1, 0.50, z1), Color(0.28, 0.26, 0.23))
	T.aparejo("piedra", Vector3(x0, 0, z1), P.X, P.Z, x1 - x0, 0.50, 0.072, 0.13, P.PIEDRA)
	T.aparejo("piedra", Vector3(x1, 0, z1), -P.Z, P.X, z1 - z0, 0.50, 0.072, 0.13, P.PIEDRA)
	# voladizo
	var v := 0.075; var a0 := x0 - v; var a1 := x1 + v; var b1 := z1 + v; var b0 := z0 - v; var y0 := 0.50; var y1 := 1.00
	var x := a0 + 0.04
	while x < a1: # canecillos
		T.viga(Vector3(x, y0 - 0.02, z1 - 0.05), Vector3(x, y0 - 0.02, b1 + 0.03), 0.042, P.ROBLE); x += 0.115
	var z := b0 + 0.04
	while z < b1:
		T.viga(Vector3(x1 - 0.05, y0 - 0.02, z), Vector3(a1 + 0.03, y0 - 0.02, z), 0.042, P.ROBLE); z += 0.115
	T.caja("cal", Vector3(a0, y0, b0), Vector3(a1, y1, b1), P.CAL)
	P.entramado(Vector3(a0, y0, b1), P.X, P.Z, a1 - a0, y1 - y0, [0.0, 0.17, 0.40, 0.66, 0.86, 1.0], [1, 3])
	P.entramado(Vector3(a1, y0, b1), -P.Z, P.X, b1 - b0, y1 - y0, [0.0, 0.26, 0.5, 0.74, 1.0], [0, 3])
	T.parte("techo")
	# tejado principal: cumbrera en x
	var zc := (b0 + b1) / 2.0; var yc := 1.66; var al := 0.10
	var med := b1 - zc; var pend := Vector3(0, y1 - yc, med).normalized(); var bajada := Vector2(yc - y1, med).length() + al
	T.parte("muro")
	P.hastial(Vector3(a1 - 0.005, y1, zc), -P.Z, P.X, med, yc - y1)
	T.parte("armazon")
	for i in 7:
		var vx := lerpf(a0, a1, i / 6.0)
		for s: float in [-1.0, 1.0]:
			T.viga(Vector3(vx, y1, zc + s * med), Vector3(vx, yc - 0.04, zc), 0.036, P.ROBLE * 1.5)
	T.viga(Vector3(a0, yc - 0.04, zc), Vector3(a1, yc - 0.04, zc), 0.04, P.ROBLE * 1.5)
	T.parte("detalle")
	T.cara("cal", [Vector3(a0, y1, b1), Vector3(a0, yc, zc), Vector3(a0, y1, b0)], P.CAL, [P.Z, P.Y, P.Z], 0.1)
	T.parte("techo")
	var la := a1 - a0 + 0.20
	for s: float in [1.0, -1.0]:
		var d := Vector3(pend.x, pend.y, pend.z * s)
		var m := Vector3(a0 - 0.10, yc, zc) + P.X * la / 2 + d * bajada / 2
		var nn := P.X.cross(d).normalized(); if nn.y < 0: nn = -nn
		T.bloque("madera", Transform3D(Basis(P.X, nn, P.X.cross(nn)), m - nn * 0.012), Vector3(la - 0.02, 0.025, bajada), P.ROBLE)
		T.faldon(Vector3(a0 - 0.10, yc, zc), P.X, d, la, bajada, TEJA)
		T.viga(Vector3(a1 + 0.095, yc + 0.0, zc), Vector3(a1 + 0.095, yc, zc) + d * bajada, 0.026, P.TABLA, "madera", 0.07)
	var k := a0 - 0.10
	while k < a1 + 0.10: # caballete
		T.bloque("teja", Transform3D(Basis(P.Z, 0.04), Vector3(k + 0.035, yc + 0.022, zc)), Vector3(0.078, 0.036, 0.075), T.tono(TEJA[0], 0.18), 0.004, 0.014); k += 0.07
	T.parte("muro")
	# hastial cruzado hacia +z
	var hx := -0.36; var hm := 0.27; var hy := 1.47; var hz := b1 + 0.07
	T.caja("cal", Vector3(hx - hm, y0 + 0.0, b1 - 0.1), Vector3(hx + hm, y1, hz), P.CAL)
	T.caja("cal", Vector3(hx - hm + 0.002, y1 - 0.001, zc), Vector3(hx - hm + 0.01, y1, hz), P.CAL)
	P.entramado(Vector3(hx - hm, y0, hz), P.X, P.Z, hm * 2, y1 - y0, [0.0, 0.22, 0.78, 1.0], [])
	T.viga(Vector3(hx + hm - 0.02, y0, hz - 0.02), Vector3(hx + hm - 0.02, y1, hz - 0.02), 0.05, P.ROBLE)
	P.hastial(Vector3(hx, y1, hz), P.X, P.Z, hm, hy - y1)
	P.ventana(Vector3(hx, y0 + 0.27, hz + 0.012), P.X, P.Z, 0.26, 0.26, 3)
	T.parte("techo")
	var hp := Vector3(hm, y1 - hy, 0).normalized(); var hb := Vector2(hm, hy - y1).length() + 0.075
	var tras := hz - zc - 0.10
	for s: float in [1.0, -1.0]:
		var d := Vector3(hp.x * s, hp.y, 0)
		var fuera := func(p: Vector3) -> bool: return p.z > b1 + al or p.y + 0.02 > yc + (p.z - zc) * pend.y / pend.z
		T.faldon(Vector3(hx, hy, hz + 0.075), -P.Z, d, tras + 0.075, hb, TEJA, 0.05, 0.055, 0.004, fuera)
		T.viga(Vector3(hx, hy, hz + 0.07), Vector3(hx, hy, hz + 0.07) + d * hb, 0.024, P.TABLA, "madera", 0.06)
	k = hz + 0.05
	while k > zc + 0.12:
		T.bloque("teja", Transform3D(Basis(), Vector3(hx, hy + 0.02, k)), Vector3(0.07, 0.034, 0.074), T.tono(TEJA[0], 0.18), 0.004, 0.012); k -= 0.066
	T.parte("detalle")
	# chimenea
	var ch := Vector3(0.20, 1.25, zc - 0.10); var cw := 0.17
	T.caja("ladrillo", ch + Vector3(-cw / 2, 0, -cw / 2), ch + Vector3(cw / 2, 0.72, cw / 2), Color(0.3, 0.2, 0.15))
	T.aparejo("ladrillo", ch + Vector3(-cw / 2, 0, cw / 2), P.X, P.Z, cw, 0.72, 0.036, 0.07, LADRILLO, 0.008, 0.1)
	T.aparejo("ladrillo", ch + Vector3(cw / 2, 0, cw / 2), -P.Z, P.X, cw, 0.72, 0.036, 0.07, LADRILLO, 0.008, 0.1)
	for q: Array in [[0.60, 0.115], [0.70, 0.125]]:
		T.caja("ladrillo", ch + Vector3(-q[1], q[0], -q[1]), ch + Vector3(q[1], q[0] + 0.04, q[1]), T.tono(LADRILLO[2], 0.1), 0.003)
	for q: float in [-0.045, 0.045]:
		T.cilindro("teja", ch + Vector3(q, 0.73, 0), 0.036, 0.028, 0.12, TEJA[3], 10); T.cilindro("vidrio", ch + Vector3(q, 0.851, 0), 0.02, 0.02, 0.001, Color(0.02, 0.02, 0.02), 8)
	# puerta y ventanas bajas
	P.puerta(Vector3(-0.36, 0.0, z1 + 0.02), P.X, P.Z)
	P.ventana(Vector3(-0.02, 0.28, z1 + 0.022), P.X, P.Z, 0.20, 0.18, 2); P.ventana(Vector3(a1 + 0.012, y0 + 0.27, zc), -P.Z, P.X, 0.27, 0.25, 3)
	P.ventana(Vector3(0.25, y0 + 0.28, b1 + 0.012), P.X, P.Z, 0.17, 0.22, 2)
	_puesto(x1 + 0.02, -0.52, 0.12)
	_detalles_tudor()



func _puesto(x: float, za: float, zb: float) -> void:
	var s := 0.30; var y := 0.47
	for z: float in [za, zb]: T.viga(Vector3(x + s, 0, z), Vector3(x + s, y - 0.12, z), 0.03, P.TABLA)
	T.viga(Vector3(x + s, y - 0.12, za - 0.03), Vector3(x + s, y - 0.12, zb + 0.03), 0.028, P.TABLA)
	var n := 9 # toldo a rayas del jugador
	for i in n:
		var z := lerpf(za - 0.04, zb + 0.04, float(i) / n); var w := (zb - za + 0.08) / n
		var raya := i % 2 == 0
		var c := P.EQUIPO if raya else Color(0.78, 0.72, 0.58)
		var tela := "equipo" if raya else "tela"
		var a := Vector3(x, y, z + w / 2); var b := Vector3(x + s + 0.04, y - 0.12, z + w / 2)
		T.viga(a, b, 0.012, c, tela, w * 0.99); T.caja(tela, b + Vector3(-0.004, -0.05 + 0.012 * (i % 2), -w / 2), b + Vector3(0.008, 0.002, w / 2), T.tono(c, 0.05))
	T.caja("madera", Vector3(x + 0.06, 0.16, za + 0.04), Vector3(x + 0.27, 0.19, zb - 0.04), P.TABLA)
	for z: float in [za + 0.08, zb - 0.08]: T.caja("madera", Vector3(x + 0.08, 0, z - 0.015), Vector3(x + 0.25, 0.16, z + 0.015), P.TABLA * 0.8)
	var frutas := [Color(0.62, 0.10, 0.05), Color(0.72, 0.42, 0.06), Color(0.24, 0.42, 0.08), Color(0.70, 0.60, 0.30)]
	for i in 4:
		var zz := lerpf(za + 0.11, zb - 0.11, i / 3.0)
		T.caja("paja", Vector3(x + 0.09, 0.19, zz - 0.052), Vector3(x + 0.25, 0.215, zz + 0.052), Color(0.42, 0.28, 0.13))
		for j in 16:
			T.bloque("tela", Transform3D(Basis.from_euler(Vector3(T.rng.randf() * 3, T.rng.randf() * 3, 0)), Vector3(x + T.rng.randf_range(0.11, 0.235), 0.225 + T.rng.randf() * 0.02, zz + T.rng.randf_range(-0.04, 0.04))), Vector3.ONE * 0.026, T.tono(frutas[i], 0.2), 0.0, 0.005)



func _detalles_tudor() -> void:
	P.barril(Vector3(-0.10, 0, 0.42), 0.075, 0.19); P.barril(Vector3(0.08, 0, 0.40), 0.07, 0.17)
	for i in 3: for j in 3 - i: # leña
		T.viga(Vector3(-0.90, 0.035 + i * 0.058, 0.30 + j * 0.066 + i * 0.033), Vector3(-0.62, 0.035 + i * 0.058, 0.30 + j * 0.066 + i * 0.033), 0.054, Color(0.36, 0.25, 0.15)); T.bloque("cal", Transform3D(Basis(), Vector3(-0.617, 0.035 + i * 0.058, 0.30 + j * 0.066 + i * 0.033)), Vector3(0.006, 0.042, 0.042), T.tono(Color(0.62, 0.46, 0.28), 0.12))
	# huerto cercado delante
	T.caja("tierra", Vector3(-0.50, 0, 0.62), Vector3(0.38, 0.025, 0.90), Color(0.20, 0.13, 0.08), 0.008)
	for i in 7:
		for j in 2: T.mata(Vector3(-0.42 + i * 0.12, 0.035, 0.69 + j * 0.13), 0.045, Color(0.20, 0.36, 0.08) if (i + j) % 3 else Color(0.32, 0.42, 0.14), 26, Color(0.70, 0.16, 0.10) if i % 2 else Color(0.8, 0.65, 0.15))
	for i in 9:
		var x := -0.54 + i * 0.12; T.viga(Vector3(x, 0, 0.945), Vector3(x + T.rng.randf_range(-0.01, 0.01), 0.13 + T.rng.randf() * 0.02, 0.945), 0.022, P.TABLA * 1.15)
	for y: float in [0.05, 0.10]: T.viga(Vector3(-0.56, y, 0.95), Vector3(0.44, y + 0.008, 0.95), 0.016, P.TABLA)
	for i in 14: # hiedra y matas al pie
		T.mata(Vector3(-0.72 + T.rng.randf() * 0.14, 0.05 + i * 0.030, 0.245), 0.05, Color(0.14, 0.27, 0.07), 22)
	for p: Vector3 in [Vector3(-0.62, 0, 0.27), Vector3(0.36, 0, 0.27), Vector3(0.50, 0, 0.24), Vector3(0.80, 0, -0.62), Vector3(0.60, 0, -0.70)]: T.mata(p, 0.07, Color(0.22, 0.36, 0.10), 45)
	for i in 6: T.bloque("piedra", Transform3D(Basis(P.Y, T.rng.randf() * 3), Vector3(-0.36 + T.rng.randf_range(-0.05, 0.05), 0.006, 0.36 + i * 0.045)), Vector3(0.12, 0.014, 0.07), T.tono(P.PIEDRA[0], 0.15), 0.01)
	T.andamio(Vector3(-0.74, 0, 0.20), Vector3(0.42, 0, 0.20), P.Z * 0.20, 1.0)
	P.humo(Vector3(0.20, 2.08, -0.35), _humo, 0.045)

## Dos casas adosadas victorianas: ladrillo, mirador de piedra, pizarra, chimeneas con muchos tubos y verja de hierro.
func _victoriana() -> void:
	T.alto_muro = 1.16
	T.alto_techo = 1.66
	var x0 := -0.80
	var x1 := 0.52
	var z0 := -0.66
	var z1 := 0.20
	var zc := (z0 + z1) / 2.0
	var h := 1.16
	var yc := 1.62
	var clara := Color(0.78, 0.72, 0.60)
	T.parte("cimiento")
	T.caja("piedra", Vector3(x0 - 0.02, 0, z0 - 0.02), Vector3(x1 + 0.02, 0.10, z1 + 0.02), T.tono(P.PIEDRA[2], 0.05))
	T.parte("muro")
	T.caja("ladrillo", Vector3(x0, 0.10, z0), Vector3(x1, h, z1), Color(0.26, 0.17, 0.13))
	T.aparejo("ladrillo", Vector3(x0, 0.10, z1), P.X, P.Z, x1 - x0, h - 0.10, 0.040, 0.085, LADRILLO, 0.008, 0.08)
	T.aparejo("ladrillo", Vector3(x1, 0.10, z1), -P.Z, P.X, z1 - z0, h - 0.10, 0.040, 0.085, LADRILLO, 0.008, 0.08)
	# hastial de ladrillo
	var filas := 11
	for f in filas:
		var m := (z1 - zc) * (1.0 - (f + 0.5) / filas)
		T.aparejo("ladrillo", Vector3(x1, h + (yc - h) * f / filas, zc + m), -P.Z, P.X, m * 2.0, (yc - h) / filas, 0.042, 0.085, LADRILLO, 0.008, 0.08)
	T.cara("ladrillo", [Vector3(x1 - 0.002, h, z1), Vector3(x1 - 0.002, h, z0), Vector3(x1 - 0.002, yc, zc)], Color(0.28, 0.17, 0.13), [P.Z, P.Y, P.X], 0.2)
	T.cara("ladrillo", [Vector3(x1 - 0.002, h, z0), Vector3(x1 - 0.002, h, z1), Vector3(x1 - 0.002, yc, zc)], Color(0.28, 0.17, 0.13), [P.Z, P.Y, P.X], 0.2)
	for y: float in [0.62, h - 0.02]: # impostas de piedra
		T.caja("cal", Vector3(x0 - 0.015, y, z1), Vector3(x1 + 0.03, y + 0.04, z1 + 0.03), clara)
		T.caja("cal", Vector3(x1, y, z0 - 0.015), Vector3(x1 + 0.03, y + 0.04, z1 + 0.03), clara)
	var y := 0.10
	while y < h - 0.05: # sillares en las esquinas
		var w := 0.10 if int(y / 0.09) % 2 else 0.065
		T.caja("cal", Vector3(x1 - w, y, z1), Vector3(x1 + 0.018, y + 0.082, z1 + 0.018), T.tono(clara, 0.07))
		T.caja("cal", Vector3(x1, y, z1 - w), Vector3(x1 + 0.018, y + 0.082, z1 + 0.017), T.tono(clara, 0.07))
		T.caja("cal", Vector3(x0 - 0.01, y, z1), Vector3(x0 + w, y + 0.082, z1 + 0.018), T.tono(clara, 0.07))
		y += 0.09
	T.parte("armazon")
	for i in 7:
		var x := lerpf(x0, x1, i / 6.0)
		for s: float in [-1.0, 1.0]:
			T.viga(Vector3(x, h, zc + s * (z1 - zc)), Vector3(x, yc - 0.04, zc), 0.034, P.TABLA)
	T.parte("techo")
	var med := z1 - zc
	var pend := Vector3(0, h - yc, med).normalized()
	var bajada := Vector2(yc - h, med).length() + 0.08
	for s: float in [1.0, -1.0]:
		var d := Vector3(0, pend.y, pend.z * s)
		T.faldon(Vector3(x0 - 0.04, yc, zc), P.X, d, x1 - x0 + 0.10, bajada, PIZARRA, 0.056, 0.052, 0.0, Callable(), "piedra")
		T.viga(Vector3(x1 + 0.055, yc, zc), Vector3(x1 + 0.055, yc, zc) + d * bajada, 0.022, clara, "cal", 0.05)
	T.viga(Vector3(x0 - 0.05, yc + 0.02, zc), Vector3(x1 + 0.07, yc + 0.02, zc), 0.045, TEJA[1], "teja")
	T.viga(Vector3(x0 - 0.04, h + 0.0, z1 + 0.075), Vector3(x1 + 0.05, h + 0.0, z1 + 0.075), 0.03, Color(0.10, 0.10, 0.11), "acero")
	T.parte("detalle")
	for casa in 2:
		var ox := x0 + 0.66 * casa
		# mirador de dos plantas
		var mx := ox + 0.20
		var mz := z1 + 0.13
		for piso: float in [0.0, 0.54]:
			T.caja("cal", Vector3(mx - 0.14, piso + (0.0 if piso == 0.0 else 0.06), z1), Vector3(mx + 0.14, piso + 0.20, mz), T.tono(clara, 0.04))
			T.caja("vidrio", Vector3(mx - 0.125, piso + 0.20, z1), Vector3(mx + 0.125, piso + 0.46, mz - 0.012), Color(0.08, 0.11, 0.15))
			for q: float in [-0.13, -0.045, 0.045, 0.13]:
				T.viga(Vector3(mx + q, piso + 0.19, mz), Vector3(mx + q, piso + 0.47, mz), 0.022, clara, "cal")
			for q: float in [-0.087, 0.0, 0.087]: # visillos y reflejo
				T.caja("vidrio", Vector3(mx + q - 0.028, piso + 0.22, mz - 0.011), Vector3(mx + q + 0.028, piso + 0.33, mz - 0.006), T.tono(Color(0.34, 0.42, 0.46), 0.25))
			T.caja("vidrio", Vector3(mx + 0.125, piso + 0.22, z1 + 0.02), Vector3(mx + 0.132, piso + 0.44, mz - 0.025), Color(0.20, 0.28, 0.32))
			T.viga(Vector3(mx + 0.13, piso + 0.19, z1 + 0.012), Vector3(mx + 0.13, piso + 0.47, z1 + 0.012), 0.022, clara, "cal")
			# toldillo con el color del jugador sobre cada ventana
			T.caja("equipo", Vector3(mx - 0.13, piso + 0.375, mz - 0.008), Vector3(mx + 0.13, piso + 0.455, mz + 0.006), P.EQUIPO)
			T.caja("cal", Vector3(mx - 0.155, piso + 0.46, z1), Vector3(mx + 0.155, piso + 0.51, mz + 0.018), clara)
		T.caja("piedra", Vector3(mx - 0.15, 1.05, z1), Vector3(mx + 0.15, 1.08, mz + 0.012), PIZARRA[1])
		# puerta con escalones y montante
		var px := ox + 0.49
		T.caja("cal", Vector3(px - 0.095, 0.10, z1), Vector3(px + 0.095, 0.60, z1 + 0.022), clara)
		T.caja("equipo", Vector3(px - 0.062, 0.12, z1 + 0.018), Vector3(px + 0.062, 0.46, z1 + 0.032), P.EQUIPO)
		for q: Array in [[-0.03, 0.17], [0.03, 0.17], [-0.03, 0.31], [0.03, 0.31]]:
			T.caja("equipo", Vector3(px + q[0] - 0.02, q[1], z1 + 0.032), Vector3(px + q[0] + 0.02, q[1] + 0.10, z1 + 0.037), P.EQUIPO * 0.72)
		T.caja("vidrio", Vector3(px - 0.062, 0.48, z1 + 0.018), Vector3(px + 0.062, 0.55, z1 + 0.026), Color(0.62, 0.52, 0.28))
		for k in 3:
			T.caja("piedra", Vector3(px - 0.10, 0, z1 + 0.02), Vector3(px + 0.10, 0.10 - k * 0.032, z1 + 0.08 + k * 0.05), T.tono(P.PIEDRA[2], 0.05))
		_guillotina(Vector3(px, 0.83, z1 + 0.012), P.X, P.Z, clara)
		# chimenea compartida
		var cz := zc - 0.06
		var cx := ox + (0.10 if casa == 0 else 0.56)
		T.aparejo("ladrillo", Vector3(cx - 0.12, 1.42, cz + 0.07), P.X, P.Z, 0.24, 0.42, 0.036, 0.07, LADRILLO, 0.008, 0.1)
		T.aparejo("ladrillo", Vector3(cx + 0.12, 1.42, cz + 0.07), -P.Z, P.X, 0.14, 0.42, 0.036, 0.07, LADRILLO, 0.008, 0.1)
		T.caja("ladrillo", Vector3(cx - 0.12, 1.40, cz - 0.07), Vector3(cx + 0.12, 1.84, cz + 0.07), LADRILLO[1])
		T.caja("cal", Vector3(cx - 0.14, 1.82, cz - 0.09), Vector3(cx + 0.14, 1.86, cz + 0.09), clara)
		for q: float in [-0.08, 0.0, 0.08]:
			T.cilindro("teja", Vector3(cx + q, 1.86, cz), 0.028, 0.022, 0.11, TEJA[3], 9)
	_guillotina(Vector3(x1 + 0.012, 0.88, zc + 0.20), -P.Z, P.X, clara)
	_guillotina(Vector3(x1 + 0.012, 0.88, zc - 0.20), -P.Z, P.X, clara)
	_guillotina(Vector3(x1 + 0.012, 0.36, zc + 0.20), -P.Z, P.X, clara)
	_guillotina(Vector3(x1 + 0.012, 0.36, zc - 0.20), -P.Z, P.X, clara)
	# verja, seto y farola
	for i in 25:
		var x := -0.86 + i * 0.052
		if not (absf(x + 0.31) < 0.11 or x > 0.24):
			T.viga(Vector3(x, 0.03, 0.55), Vector3(x, 0.19, 0.55), 0.012, Color(0.07, 0.07, 0.08), "acero")
	for q: Array in [[-0.87, -0.43], [-0.19, 0.23]]:
		T.caja("piedra", Vector3(q[0], 0, 0.53), Vector3(q[1], 0.04, 0.57), P.PIEDRA[2])
		T.viga(Vector3(q[0], 0.165, 0.55), Vector3(q[1], 0.165, 0.55), 0.013, Color(0.07, 0.07, 0.08), "acero")
	for x: float in [-0.76, -0.66, -0.56, -0.10, 0.0, 0.10]:
		T.mata(Vector3(x, 0.03, 0.46), 0.062, Color(0.16, 0.31, 0.09), 34, Color(0.80, 0.22, 0.28))
	var fa := Vector3(0.74, 0, 0.10)
	T.cilindro("acero", fa, 0.032, 0.02, 0.08, Color(0.08, 0.08, 0.09), 8)
	T.viga(fa, fa + P.Y * 0.66, 0.024, Color(0.08, 0.08, 0.09), "acero")
	T.bloque("luz", Transform3D(Basis(), fa + P.Y * 0.72), Vector3(0.062, 0.09, 0.062), Color(1.0, 0.86, 0.50))
	T.cilindro("acero", fa + P.Y * 0.765, 0.055, 0.004, 0.055, Color(0.08, 0.08, 0.09), 8)
	for q: Vector3 in [Vector3(0.62, 0, -0.62), Vector3(0.64, 0, -0.40), Vector3(0.62, 0, -0.18)]:
		T.mata(q, 0.075, Color(0.18, 0.33, 0.10), 40)
	P.humo(Vector3(x0 + 0.10, 1.94, zc - 0.06), _humo, 0.045)
	T.andamio(Vector3(x0, 0, z1), Vector3(x1, 0, z1), P.Z * 0.16, h)


## Ventana de guillotina con dintel y alféizar de piedra.
func _guillotina(c: Vector3, u: Vector3, n: Vector3, clara: Color) -> void:
	var b := Basis(u, P.Y, u.cross(P.Y))
	T.bloque("vidrio", Transform3D(b, c), Vector3(0.14, 0.24, 0.02), Color(0.08, 0.11, 0.15))
	for q: Vector2 in [Vector2(-0.033, 0.055), Vector2(0.033, 0.055), Vector2(-0.033, -0.055), Vector2(0.033, -0.055)]:
		if T.rng.randf() < 0.7:
			T.bloque("vidrio", Transform3D(b, c + u * q.x + P.Y * q.y + n * 0.011), Vector3(0.05, 0.085, 0.003), T.tono(Color(0.26, 0.35, 0.40), 0.35))
	for q: float in [-0.07, 0.0, 0.07]:
		T.viga(c + u * q - P.Y * 0.12 + n * 0.012, c + u * q + P.Y * 0.12 + n * 0.012, 0.014, clara, "cal")
	for q: float in [-0.12, 0.0, 0.12]:
		T.viga(c - u * 0.07 + P.Y * q + n * 0.012, c + u * 0.07 + P.Y * q + n * 0.012, 0.014, clara, "cal")
	T.bloque("cal", Transform3D(b, c + P.Y * 0.145), Vector3(0.20, 0.045, 0.035), clara)
	T.bloque("cal", Transform3D(b, c - P.Y * 0.14 + n * 0.01), Vector3(0.19, 0.03, 0.05), clara)


## Casa moderna: planta baja de ladrillo, caja blanca volada con madera, grandes cristales, placas solares y coche.
func _moderna() -> void:
	T.alto_muro = 1.28
	T.alto_techo = 1.40
	var x0 := -0.80
	var x1 := 0.36
	var z0 := -0.74
	var z1 := 0.14
	var blanco := Color(0.88, 0.87, 0.84)
	var gris := Color(0.20, 0.21, 0.23)
	T.parte("cimiento")
	T.caja("cal", Vector3(x0 - 0.06, 0, z0 - 0.04), Vector3(0.86, 0.03, 0.86), Color(0.56, 0.55, 0.53))
	T.parte("muro")
	T.caja("ladrillo", Vector3(x0, 0.03, z0), Vector3(x1, 0.62, z1), Color(0.34, 0.27, 0.22))
	var claros := [Color(0.62, 0.48, 0.36), Color(0.56, 0.42, 0.31), Color(0.66, 0.53, 0.41)]
	T.aparejo("ladrillo", Vector3(x0, 0.03, z1), P.X, P.Z, x1 - x0, 0.59, 0.036, 0.09, claros, 0.006, 0.05)
	T.aparejo("ladrillo", Vector3(x1, 0.03, z1), -P.Z, P.X, z1 - z0, 0.59, 0.036, 0.09, claros, 0.006, 0.05)
	# planta alta volada
	var a := Vector3(-0.62, 0.62, z0 - 0.02)
	var b := Vector3(0.52, 1.28, 0.30)
	T.caja("cal", a, b, blanco)
	T.caja("ladrillo", Vector3(x0, 0.62, z0), Vector3(-0.62, 0.80, z1), Color(0.50, 0.40, 0.32))
	for i in 17: # revestimiento de madera en un tercio
		T.caja("madera", Vector3(-0.62 + i * 0.026, 0.63, b.z), Vector3(-0.62 + i * 0.026 + 0.021, 1.27, b.z + 0.016), T.tono(Color(0.56, 0.35, 0.18), 0.12))
	T.parte("armazon")
	for i in 5:
		T.viga(Vector3(-0.55 + i * 0.25, 1.32, z0), Vector3(-0.55 + i * 0.25, 1.32, 0.28), 0.03, gris, "acero")
	T.parte("techo")
	T.caja("cal", a + P.Y * 0.655 + Vector3(-0.03, 0, -0.03), Vector3(b.x + 0.03, 1.325, b.z + 0.03), gris * 1.2)
	T.caja("cal", a + P.Y * 0.70, Vector3(b.x, 1.33, b.z), Color(0.60, 0.60, 0.58))
	T.parte("detalle")
	for i in 3: # placas solares
		for j in 2:
			var c := Vector3(-0.38 + i * 0.27, 1.42, -0.48 + j * 0.36)
			var g := Basis(P.X, 0.38)
			T.bloque("acero", Transform3D(g, c), Vector3(0.24, 0.014, 0.27), Color(0.60, 0.62, 0.64))
			for k in 3:
				for m in 3:
					T.bloque("vidrio", Transform3D(g, c + g * Vector3((k - 1) * 0.075, 0.010, (m - 1) * 0.084)), Vector3(0.069, 0.006, 0.077), T.tono(Color(0.07, 0.13, 0.30), 0.18))
			T.viga(c + Vector3(0, -0.09, -0.10), c + Vector3(0, 0.03, -0.10), 0.014, gris, "acero")
	T.caja("acero", Vector3(0.34, 1.33, -0.62), Vector3(0.48, 1.44, -0.46), Color(0.62, 0.63, 0.64)) # climatización
	# cristales
	_cristal(Vector3(0.18, 0.95, b.z + 0.004), P.X, P.Z, 0.52, 0.42, 3)
	_cristal(Vector3(b.x + 0.004, 0.95, -0.02), -P.Z, P.X, 0.44, 0.42, 2)
	_cristal(Vector3(b.x + 0.004, 0.98, -0.52), -P.Z, P.X, 0.22, 0.30, 1)
	_cristal(Vector3(-0.48, 0.32, z1 + 0.010), P.X, P.Z, 0.46, 0.44, 3)
	_cristal(Vector3(x1 + 0.010, 0.36, -0.44), -P.Z, P.X, 0.34, 0.26, 2)
	# estores y barandilla con el color del jugador
	T.caja("equipo", Vector3(-0.07, 1.07, b.z + 0.012), Vector3(0.43, 1.16, b.z + 0.024), P.EQUIPO)
	T.caja("equipo", Vector3(b.x + 0.012, 1.07, -0.23), Vector3(b.x + 0.024, 1.16, 0.19), P.EQUIPO)
	T.caja("equipo", Vector3(-0.62, 0.595, b.z), Vector3(b.x + 0.012, 0.635, b.z + 0.024), P.EQUIPO)
	T.caja("equipo", Vector3(b.x, 0.595, z0 + 0.02), Vector3(b.x + 0.024, 0.635, b.z + 0.024), P.EQUIPO)
	# entrada
	T.caja("equipo", Vector3(-0.10, 0.03, z1 + 0.008), Vector3(0.10, 0.50, z1 + 0.026), P.EQUIPO)
	T.caja("vidrio", Vector3(0.045, 0.10, z1 + 0.026), Vector3(0.075, 0.44, z1 + 0.030), Color(0.25, 0.33, 0.38))
	T.viga(Vector3(-0.065, 0.20, z1 + 0.036), Vector3(-0.065, 0.34, z1 + 0.036), 0.012, Color(0.75, 0.75, 0.75), "acero")
	T.viga(Vector3(0.47, 0.03, 0.25), Vector3(0.47, 0.62, 0.25), 0.032, gris, "acero")
	for i in 5: # losas del camino
		T.caja("piedra", Vector3(-0.12, 0.03, 0.26 + i * 0.115), Vector3(0.12, 0.042, 0.35 + i * 0.115), T.tono(Color(0.66, 0.64, 0.60), 0.05))
	T.caja("hoja", Vector3(-0.84, 0.03, 0.28), Vector3(-0.20, 0.04, 0.84), Color(0.26, 0.42, 0.13))
	for i in 9:
		T.mata(Vector3(-0.80 + i * 0.075, 0.06, 0.80), 0.065, Color(0.15, 0.30, 0.09), 34)
	var tr := Vector3(-0.58, 0.03, 0.52)
	T.viga(tr, tr + P.Y * 0.32, 0.03, P.TABLA)
	for q: Vector3 in [Vector3(0, 0.42, 0), Vector3(0.08, 0.36, 0.05), Vector3(-0.08, 0.38, -0.03), Vector3(0.0, 0.50, 0.0)]:
		T.mata(tr + q, 0.12, Color(0.24, 0.42, 0.12), 60)
	_coche(Vector3(0.58, 0.03, 0.46))
	T.andamio(Vector3(x0, 0, z1), Vector3(x1, 0, z1), P.Z * 0.26, 1.0)


## Paño de cristal con marco oscuro y cielo reflejado.
func _cristal(c: Vector3, u: Vector3, n: Vector3, w: float, h: float, hojas_: int) -> void:
	var b := Basis(u, P.Y, u.cross(P.Y))
	T.bloque("vidrio", Transform3D(b, c), Vector3(w, h, 0.012), Color(0.13, 0.20, 0.25))
	for i in hojas_:
		var x := (i + 0.5) / hojas_ - 0.5
		T.bloque("vidrio", Transform3D(b, c + u * w * x + P.Y * h * 0.14 + n * 0.007), Vector3(w / hojas_ - 0.03, h * 0.62, 0.003), T.tono(Color(0.36, 0.50, 0.58), 0.10))
		T.bloque("vidrio", Transform3D(b.rotated(n, 0.0), c + u * (w * x - w / hojas_ * 0.18) + P.Y * h * 0.02 + n * 0.009), Vector3(0.022, h * 0.74, 0.003), Color(0.58, 0.70, 0.76))
	for i in hojas_ + 1:
		var p := c + u * w * (float(i) / hojas_ - 0.5) + n * 0.01
		T.viga(p - P.Y * h / 2, p + P.Y * h / 2, 0.016, Color(0.12, 0.12, 0.13), "acero")
	for q: float in [-0.5, 0.5]:
		T.viga(c - u * w / 2 + P.Y * h * q + n * 0.01, c + u * w / 2 + P.Y * h * q + n * 0.01, 0.018, Color(0.12, 0.12, 0.13), "acero")


## Coche pequeño, aparcado a lo largo de z y del color del jugador.
func _coche(p: Vector3) -> void:
	var w := 0.115
	T.bloque("equipo", Transform3D(Basis(), p + P.Y * 0.095), Vector3(w * 2, 0.085, 0.54), P.EQUIPO, 0.0, 0.018)
	T.bloque("vidrio", Transform3D(Basis(), p + Vector3(0, 0.170, -0.03)), Vector3(w * 1.86, 0.075, 0.32), Color(0.12, 0.17, 0.21), 0.0, 0.030)
	T.bloque("equipo", Transform3D(Basis(), p + Vector3(0, 0.213, -0.03)), Vector3(w * 1.62, 0.014, 0.25), P.EQUIPO, 0.0, 0.006)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.17, 0.17]:
			var rueda := Transform3D(Basis(P.Z, PI / 2), p + Vector3(s * w + 0.012, 0.052, z))
			T.torno("cuero", rueda, [[0.0, 0.0, 0.0], [0.0, 0.052, 0.052], [0.025, 0.052, 0.052], [0.025, 0.0, 0.0]], Color(0.05, 0.05, 0.055), 12)
			T.torno("acero", rueda, [[-0.004, 0.0, 0.0], [-0.004, 0.028, 0.028], [0.03, 0.028, 0.028], [0.03, 0.0, 0.0]], Color(0.70, 0.70, 0.72), 10)
		T.caja("luz", p + Vector3(s * 0.085 - 0.022, 0.095, 0.268), p + Vector3(s * 0.085 + 0.022, 0.122, 0.276), Color(1.0, 0.95, 0.75))
	T.caja("acero", p + Vector3(-0.06, 0.066, 0.268), p + Vector3(0.06, 0.088, 0.274), Color(0.15, 0.15, 0.16))
