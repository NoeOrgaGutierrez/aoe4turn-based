extends RefCounted
## Animales de tiro, armas, vehículos y herramientas que acompañan a los edificios.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const HIERRO := Color(0.13, 0.13, 0.14)
const VERDE := Color(0.27, 0.31, 0.19)
var T: Taller
var P: Piezas
var edad := 1


func _init(taller: Taller, piezas: Piezas, edad_: int) -> void:
	T = taller
	P = piezas
	edad = edad_


## Caballo pastando o quieto, mirando a `ang` (0 = +x).
func caballo(p: Vector3, ang: float, c: Color) -> void:
	T.tamano(p, 1.4)
	var b := Basis(Y, -ang)
	var f := func(q: Vector3) -> Vector3: return p + b * (q * 0.92)
	T.bola("cuero", Transform3D(b, f.call(Vector3(0, 0.33, 0))), Vector3(0.20, 0.095, 0.085), c, 14)
	T.bola("cuero", Transform3D(b, f.call(Vector3(-0.12, 0.345, 0))), Vector3(0.105, 0.105, 0.092), c, 12)
	T.miembro("cuero", f.call(Vector3(0.13, 0.36, 0)), f.call(Vector3(0.25, 0.53, 0)), 0.068, 0.042, c)
	T.miembro("cuero", f.call(Vector3(0.24, 0.54, 0)), f.call(Vector3(0.36, 0.46, 0)), 0.040, 0.024, c)
	for s: float in [-1.0, 1.0]:
		T.miembro("cuero", f.call(Vector3(0.24, 0.57, 0.018 * s)), f.call(Vector3(0.235, 0.615, 0.022 * s)), 0.012, 0.004, c)
		for x: float in [-0.15, 0.14]:
			var d := 0.02 * s * (1.0 if x > 0 else -1.0)
			T.miembro("cuero", f.call(Vector3(x, 0.31, 0.050 * s)), f.call(Vector3(x + d, 0.15, 0.050 * s)), 0.036, 0.020, c)
			T.miembro("cuero", f.call(Vector3(x + d, 0.15, 0.050 * s)), f.call(Vector3(x + d * 0.6, 0.015, 0.050 * s)), 0.019, 0.021, c * 0.6)
	var crin := Color(0.10, 0.07, 0.05) if c.r < 0.5 else Color(0.78, 0.74, 0.68)
	T.miembro("cuero", f.call(Vector3(-0.21, 0.38, 0)), f.call(Vector3(-0.27, 0.17, 0)), 0.026, 0.012, crin)
	for i in 5:
		T.bola("cuero", Transform3D(b, f.call(Vector3(0.10 + i * 0.030, 0.43 + i * 0.038, 0))), Vector3(0.030, 0.030, 0.014), crin, 6)
	T.tamano()


## Cabeza de caballo que asoma de su cuadra hacia +z.
func cabeza_caballo(p: Vector3, c: Color) -> void:
	T.tamano(p, 1.35)
	T.miembro("cuero", p + Vector3(0, 0.0, 0.0), p + Vector3(0, 0.20, 0.08), 0.062, 0.045, c)
	T.miembro("cuero", p + Vector3(0, 0.21, 0.08), p + Vector3(0.01, 0.12, 0.19), 0.042, 0.027, c)
	T.miembro("tela", p + Vector3(0, 0.19, 0.11), p + Vector3(0.005, 0.15, 0.165), 0.030, 0.014, Color(0.86, 0.82, 0.74))
	for s: float in [-1.0, 1.0]:
		T.miembro("cuero", p + Vector3(0.022 * s, 0.24, 0.07), p + Vector3(0.028 * s, 0.29, 0.065), 0.014, 0.004, c)
	T.tamano()


func rueda(p: Vector3, eje: Vector3, r: float) -> void:
	var u := Y.cross(eje).normalized()
	if edad == 6: # neumático
		var t := Transform3D(Basis(u, eje, u.cross(eje)), p)
		T.torno("cuero", t, [[-0.03, r * 0.6, r * 0.6], [-0.028, r, r], [0.028, r, r], [0.03, r * 0.6, r * 0.6]], Color(0.07, 0.07, 0.07), 16)
		for s: float in [-1.0, 1.0]:
			T.torno("acero", t, [[0.029 * s, r * 0.6, r * 0.6], [0.031 * s, 0.001, 0.001]], VERDE * 1.3, 14)
		return
	var n := 14
	for i in n:
		var a := TAU * i / n
		var e := TAU * (i + 1) / n
		T.viga(p + (u * cos(a) + Y * sin(a)) * r, p + (u * cos(e) + Y * sin(e)) * r, r * 0.16, Piezas.TABLA, "madera", 0.035)
	for i in 6:
		var a := TAU * i / 6
		T.viga(p, p + (u * cos(a) + Y * sin(a)) * r, r * 0.12, Piezas.TABLA * 1.25)
	T.viga(p - eje * 0.03, p + eje * 0.03, r * 0.32, HIERRO, "acero")


## Cañón sobre cureña de dos ruedas, apuntando a `ang`.
func canon(p: Vector3, ang: float, k := 1.0) -> void:
	var d := Vector3(cos(ang), 0, sin(ang))
	var l := Y.cross(d)
	for s: float in [-1.0, 1.0]:
		rueda(p + l * 0.13 * s * k + Y * 0.13 * k, l, 0.13 * k)
		T.viga(p + l * 0.06 * s * k + d * 0.08 * k + Y * 0.17 * k, p + l * 0.04 * s * k - d * 0.34 * k + Y * 0.03, 0.040 * k, Piezas.TABLA)
	T.viga(p - l * 0.15 * k + Y * 0.13 * k, p + l * 0.15 * k + Y * 0.13 * k, 0.03 * k, HIERRO, "acero")
	var a := p - d * 0.14 * k + Y * 0.19 * k
	var b := p + d * 0.32 * k + Y * 0.25 * k
	var c := Color(0.46, 0.33, 0.14) if edad == 4 else Color(0.20, 0.21, 0.22)
	T.miembro("acero", a, b, 0.055 * k, 0.038 * k, c)
	T.miembro("acero", b - (b - a) * 0.06, b, 0.048 * k, 0.046 * k, c)
	T.bola("vidrio", Transform3D(Basis(), b + d * 0.045 * k), Vector3.ONE * 0.026 * k, Color(0.02, 0.02, 0.02), 8)


## Vehículo blindado mirando a +z (girado `ang`); con `oruga`, carro de combate con cadenas y torreta grande.
func blindado(p: Vector3, ang: float, oruga := false) -> void:
	T.tamano(p, 1.3)
	var b := Basis(Y, ang)
	var t := func(q: Vector3) -> Transform3D: return Transform3D(b, p + b * q)
	if oruga:
		for s: float in [-1.0, 1.0]:
			T.bloque("cuero", t.call(Vector3(0.155 * s, 0.075, 0)), Vector3(0.085, 0.13, 0.60), Color(0.09, 0.09, 0.09), 0.0, 0.012)
			for i in 5:
				T.torno("acero", Transform3D(b * Basis(Z, -PI / 2 * s), p + b * Vector3(0.200 * s, 0.065, -0.22 + i * 0.11)), [[0.0, 0.045, 0.045], [0.006, 0.045, 0.045], [0.007, 0.001, 0.001]], VERDE * 1.2, 10)
			T.bloque("acero", t.call(Vector3(0.155 * s, 0.150, 0)), Vector3(0.10, 0.018, 0.62), VERDE)
		T.bloque("acero", t.call(Vector3(0, 0.145, 0)), Vector3(0.24, 0.10, 0.54), VERDE, 0.0, 0.02)
		T.bloque("acero", t.call(Vector3(0, 0.235, -0.03)), Vector3(0.25, 0.09, 0.28), VERDE * 1.12, 0.0, 0.035)
		T.bloque("equipo", t.call(Vector3(0, 0.283, -0.05)), Vector3(0.12, 0.008, 0.12), Piezas.EQUIPO)
		T.viga(p + b * Vector3(0, 0.24, 0.10), p + b * Vector3(0, 0.255, 0.46), 0.030, VERDE * 0.9, "acero")
		T.viga(p + b * Vector3(0, 0.255, 0.43), p + b * Vector3(0, 0.257, 0.48), 0.042, VERDE * 0.7, "acero")
		T.tamano()
		return
	T.bloque("acero", t.call(Vector3(0, 0.125, 0)), Vector3(0.25, 0.11, 0.52), VERDE, 0.0, 0.03)
	T.bloque("acero", t.call(Vector3(0, 0.205, -0.05)), Vector3(0.21, 0.09, 0.32), VERDE * 1.12, 0.0, 0.035)
	T.bloque("equipo", t.call(Vector3(0, 0.254, -0.07)), Vector3(0.14, 0.008, 0.18), Piezas.EQUIPO)
	T.bloque("vidrio", t.call(Vector3(0, 0.205, 0.115)), Vector3(0.16, 0.045, 0.02), Color(0.10, 0.16, 0.20))
	for s: float in [-1.0, 1.0]:
		T.bloque("luz", t.call(Vector3(0.085 * s, 0.13, 0.262)), Vector3(0.035, 0.025, 0.008), Color(1.0, 0.94, 0.75))
		for z: float in [-0.17, 0.17]:
			var e := Transform3D(b * Basis(Z, -PI / 2 * s), p + b * Vector3(0.108 * s, 0.065, z))
			T.torno("cuero", e, [[0.0, 0.065, 0.065], [0.045, 0.065, 0.065], [0.046, 0.034, 0.034]], Color(0.07, 0.07, 0.07), 12)
			T.torno("acero", e, [[0.046, 0.034, 0.034], [0.047, 0.001, 0.001]], VERDE * 1.2, 10)
	T.tamano()


func sacos(p: Vector3, l: float) -> void:
	for j in 3:
		for i in (2 if j < 2 else 1):
			T.bola("tela", Transform3D(Basis(Y, T.rng.randf_range(-0.12, 0.12)), p + Vector3((i - 0.5) * l * 0.9 if j < 2 else 0.0, 0.032 + j * 0.050, 0)), Vector3(l * 0.52, 0.034, 0.055), T.tono(Color(0.58, 0.50, 0.34), 0.08), 9)


func bidon(p: Vector3, c: Color) -> void:
	T.cilindro("acero", p, 0.055, 0.055, 0.16, c, 12)
	for y: float in [0.05, 0.10]:
		T.cilindro("acero", p + Y * y, 0.058, 0.058, 0.010, c * 0.8, 12)


func yunque(p: Vector3) -> void:
	T.cilindro("madera", p, 0.085, 0.080, 0.13, Piezas.TABLA, 12, true)
	T.caja("acero", p + Vector3(-0.05, 0.13, -0.03), p + Vector3(0.05, 0.17, 0.03), HIERRO)
	T.caja("acero", p + Vector3(-0.09, 0.17, -0.04), p + Vector3(0.08, 0.215, 0.04), HIERRO * 1.5)
	T.miembro("acero", p + Vector3(0.08, 0.195, 0), p + Vector3(0.16, 0.20, 0), 0.026, 0.006, HIERRO * 1.5)
	T.viga(p + Vector3(-0.03, 0.225, 0.05), p + Vector3(0.02, 0.235, -0.12), 0.016, Piezas.TABLA * 1.4)
	T.bloque("luz", Transform3D(Basis(), p + Vector3(0.02, 0.222, 0)), Vector3(0.09, 0.012, 0.018), Color(1.0, 0.45, 0.10))


## Avión de reacción con el morro hacia +z girado `ang`; `k` es su tamaño.
func avion(p: Vector3, ang: float, k := 1.0) -> void:
	var b := Basis(Y, ang).scaled(Vector3.ONE * k)
	var f := func(q: Vector3) -> Vector3: return p + b * q
	var g := Color(0.62, 0.66, 0.70)
	var y := 0.17
	T.miembro("acero", f.call(Vector3(0, y, -0.55)), f.call(Vector3(0, y, 0.45)), 0.075 * k, 0.070 * k, g)
	T.miembro("acero", f.call(Vector3(0, y, 0.45)), f.call(Vector3(0, y - 0.015, 0.78)), 0.066 * k, 0.014 * k, g * 0.85)
	T.bola("vidrio", Transform3D(Basis(Y, ang), f.call(Vector3(0, y + 0.065, 0.34))), Vector3(0.042, 0.045, 0.14) * k, Color(0.10, 0.18, 0.24), 12)
	for s: float in [-1.0, 1.0]:
		var ala: Array = [Vector3(0.05 * s, y, 0.26), Vector3(0.56 * s, y, -0.26), Vector3(0.56 * s, y, -0.38), Vector3(0.05 * s, y, -0.34)]
		_plano(ala.map(func(q: Vector3) -> Vector3: return f.call(q)), 0.018 * k, g * 1.05, "acero")
		_plano([Vector3(0.44 * s, y + 0.012, -0.14), Vector3(0.56 * s, y + 0.012, -0.26), Vector3(0.56 * s, y + 0.012, -0.38), Vector3(0.44 * s, y + 0.012, -0.36)].map(func(q: Vector3) -> Vector3: return f.call(q)), 0.012 * k, Piezas.EQUIPO, "equipo")
		_plano([Vector3(0.04 * s, y, -0.42), Vector3(0.25 * s, y, -0.60), Vector3(0.25 * s, y, -0.67), Vector3(0.04 * s, y, -0.62)].map(func(q: Vector3) -> Vector3: return f.call(q)), 0.014 * k, g, "acero")
		T.miembro("acero", f.call(Vector3(0.075 * s, y - 0.01, 0.16)), f.call(Vector3(0.075 * s, y - 0.01, -0.50)), 0.045 * k, 0.045 * k, g * 0.8)
		T.miembro("cuero", f.call(Vector3(0.12 * s, 0.03, -0.10)), f.call(Vector3(0.13 * s, 0.03, -0.10)), 0.032 * k, 0.032 * k, Color(0.06, 0.06, 0.06))
		T.viga(f.call(Vector3(0.12 * s, 0.03, -0.10)), f.call(Vector3(0.09 * s, y, -0.10)), 0.014 * k, g, "acero")
	var cola: Array = [Vector3(0, y + 0.06, -0.36), Vector3(0, y + 0.32, -0.62), Vector3(0, y + 0.32, -0.70), Vector3(0, y + 0.05, -0.62)].map(func(q: Vector3) -> Vector3: return f.call(q))
	_plano(cola, 0.016 * k, Piezas.EQUIPO, "equipo")
	T.miembro("cuero", f.call(Vector3(0, 0.025, 0.40)), f.call(Vector3(0.01, 0.025, 0.40)), 0.027 * k, 0.027 * k, Color(0.06, 0.06, 0.06))
	T.viga(f.call(Vector3(0, 0.03, 0.40)), f.call(Vector3(0, y, 0.40)), 0.014 * k, g, "acero")


## Placa plana de cuatro esquinas, visible por las dos caras.
func _plano(q: Array, _grosor: float, c: Color, mat: String) -> void:
	T.cara(mat, q, c, q, 0.4)
	T.cara(mat, [q[3], q[2], q[1], q[0]], c, q, 0.4)
