extends RefCounted
## Casa de los alemanes en las seis edades: choza abovedada, casa larga germánica, casa de entramado, casa gremial de hastial
## escalonado, casa de vecinos de ladrillo y vivienda de líneas puras de los años veinte.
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
	for e in range(1, 7):
		r["building/house_alemania" + ("" if e == 1 else "_age%d" % e)] = {}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_choza", "_larga", "_entramado", "_gremial", "_vecinos", "_cubos"][E.edad - 1])


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40, flor)



## Choza abovedada, secadero de pieles, marmita sobre trípode y leña.
func _choza() -> void:
	T.alto_muro = 0.5
	T.alto_techo = 1.0
	E.choza(Vector3(-0.14, 0, -0.18), 0.68, 1.12, 0.72)
	T.parte("detalle")
	var c := Vector3(0.42, 0, 0.62)
	P.hoguera(c, 0.10)
	for i in 3:
		var a := TAU * i / 3 + 0.5
		T.viga(c + Vector3(cos(a), 0, sin(a)) * 0.17, c + Vector3(-cos(a) * 0.03, 0.44, -sin(a) * 0.03), 0.024, Piezas.TABLA)
	T.bola("cuero", Transform3D(Basis(), c + Y * 0.23), Vector3(0.075, 0.065, 0.075), Color(0.34, 0.22, 0.14), 10)
	T.viga(c + Y * 0.28, c + Y * 0.42, 0.010, Color(0.6, 0.5, 0.35), "tela")
	var a0 := Vector3(-0.88, 0, 0.78)
	var a1 := Vector3(-0.50, 0, 0.44)
	for q: Vector3 in [a0, a1]:
		T.viga(q, q + Y * 0.50, 0.030, Piezas.TABLA)
	for y: float in [0.08, 0.47]:
		T.viga(a0 + Y * y, a1 + Y * y, 0.026, Piezas.TABLA)
	var u := (a1 - a0).normalized()
	T.bloque("cuero", Transform3D(Basis(u, Y, u.cross(Y)), (a0 + a1) / 2 + Y * 0.275), Vector3(0.36, 0.31, 0.014), Color(0.50, 0.37, 0.25), 0.022)
	T.bloque("equipo", Transform3D(Basis(u, Y, u.cross(Y)), (a0 + a1) / 2 + Y * 0.275), Vector3(0.13, 0.13, 0.020), Piezas.EQUIPO, 0.008)
	P.lena(Vector3(0.64, 0, 0.06), 3, 0.24)
	T.penasco(Vector3(0.70, 0, -0.52), Vector3(0.16, 0.22, 0.14), Color(0.42, 0.42, 0.38))
	T.cilindro("madera", Vector3(-0.06, 0, 0.72), 0.075, 0.07, 0.10, Piezas.TABLA * 1.3, 10)
	T.viga(Vector3(-0.06, 0.10, 0.72), Vector3(0.04, 0.27, 0.70), 0.022, Piezas.TABLA)
	T.bloque("piedra", Transform3D(Basis(Z, 0.5), Vector3(0.04, 0.27, 0.70)), Vector3(0.09, 0.04, 0.035), Color(0.36, 0.36, 0.36), 0.006)
	_matas([Vector2(-0.88, 0.10), Vector2(0.86, 0.36), Vector2(0.16, 0.84), Vector2(0.54, -0.72)])
	P.humo(Vector3(-0.14, 0.88, -0.18), 0.06)
	T.andamio(Vector3(-0.72, 0, 0.46), Vector3(0.40, 0, 0.46), Z * 0.12, 0.42)


## Casa larga de tablas con cabezas de caballo cruzadas en el hastial, colmenas y cercado.
func _larga() -> void:
	T.alto_muro = 0.50
	T.alto_techo = 1.32
	E.pabellon(Vector3(-0.82, 0, -0.66), Vector3(0.52, 0.48, 0.18), X)
	T.parte("detalle")
	var g := Vector3(0.62, 1.10, -0.24)
	for s: float in [-1.0, 1.0]: # par cruzado sobre el hastial
		T.viga(g + Vector3(0, -0.10, -0.12 * s), g + Vector3(0, 0.18, 0.13 * s), 0.036, Piezas.ROBLE * 1.5)
		T.viga(g + Vector3(0, 0.18, 0.13 * s), g + Vector3(0, 0.16, 0.22 * s), 0.034, Piezas.ROBLE * 1.5)
	E.puerta(Vector3(-0.30, 0.02, 0.20), X, Z, 0.24, 0.38)
	for x: float in [-0.64, 0.10, 0.34]:
		E.ventana(Vector3(x, 0.30, 0.195), X, Z, 0.14, 0.14)
	E.placa("equipo", Vector3(0.545, 0.66, -0.24), -Z, X, 0.20, 0.18, 0.02, Piezas.EQUIPO)
	E.ventana(Vector3(0.54, 0.30, -0.24), -Z, X, 0.18, 0.15)
	for z: float in [-0.52, 0.04]:
		P.escudo(Vector3(0.56, 0.28, z), X, 0.085)
	T.viga(Vector3(-0.92, 0.03, 0.72), Vector3(-0.30, 0.03, 0.72), 0.05, Piezas.TABLA) # banco con colmenas de paja
	for i in 3:
		var q := Vector3(-0.80 + i * 0.20, 0.06, 0.72)
		T.torno("paja", Transform3D(Basis(), q), [[0.0, 0.075, 0.075], [0.06, 0.08, 0.08], [0.12, 0.06, 0.06], [0.17, 0.02, 0.02], [0.18, 0.002, 0.002]], Color(0.66, 0.50, 0.24), 12)
		T.bola("vidrio", Transform3D(Basis(), q + Vector3(0, 0.035, 0.076)), Vector3(0.018, 0.014, 0.008), E.NEGRO, 6)
	P.cerca(Vector3(0.26, 0, 0.88), Vector3(0.88, 0, 0.88), 0.17)
	P.cerca(Vector3(0.88, 0, 0.88), Vector3(0.88, 0, 0.34), 0.17)
	P.huerto(Vector3(0.32, 0, 0.44), Vector3(0.80, 0, 0.80), 5, 3, Color(0.42, 0.55, 0.25))
	P.tinaja(Vector3(0.0, 0, 0.36), 0.06, Color(0.36, 0.26, 0.19))
	P.lena(Vector3(0.72, 0, -0.44), 3, 0.26)
	E.muneco(Vector3(-0.02, 0, 0.74))
	_matas([Vector2(-0.88, 0.34), Vector2(0.80, 0.0), Vector2(-0.10, 0.86)], Color(0.78, 0.70, 0.30))
	P.humo(Vector3(-0.2, 1.18, -0.24))
	T.andamio(Vector3(-0.82, 0, 0.20), Vector3(0.52, 0, 0.20), Z * 0.14, 0.46)


## Casa de entramado de tres alturas con plantas voladas, polea en el hastial y taller en los bajos.
func _entramado() -> void:
	T.alto_muro = 1.16
	T.alto_techo = 1.86
	var x0 := -0.62
	var x1 := 0.42
	var z0 := -0.72
	var z1 := 0.26
	T.parte("cimiento")
	E.zocalo(Vector3(x0, 0, z0), Vector3(x1, 0, z1), 0.14)
	T.parte("muro")
	E.S.muro = "mamposteria"
	E.S.muro_c = Piezas.PIEDRA
	E.cuerpo(Vector3(x0, 0.10, z0), Vector3(x1, 0.46, z1))
	E.S.muro = "entramado"
	E.S.muro_c = [Color(0.88, 0.84, 0.75)]
	for k in 2: # plantas voladas, con las cabezas de las vigas a la vista
		var v := 0.06 * (k + 1)
		var y := 0.46 + k * 0.36
		for i in 9:
			T.viga(Vector3(lerpf(x0, x1, i / 8.0), y, z1 - 0.04), Vector3(lerpf(x0, x1, i / 8.0), y, z1 + v + 0.03), 0.042, E.S.marco)
			T.viga(Vector3(x1 - 0.04, y, lerpf(z0, z1, i / 8.0)), Vector3(x1 + v + 0.03, y, lerpf(z0, z1, i / 8.0)), 0.042, E.S.marco)
		if k == 0:
			E.cuerpo(Vector3(x0 - v, y + 0.02, z0), Vector3(x1 + v, y + 0.36, z1 + v))
		else:
			E.nave(Vector3(x0 - v, y + 0.02, z0), Vector3(x1 + v, y + 0.36, z1 + v), Z)
	T.parte("detalle")
	E.puerta(Vector3(-0.36, 0.0, z1 + 0.012), X, Z, 0.24, 0.36)
	E.arco(Vector3(0.10, 0.02, z1 + 0.012), X, Z, 0.36, 0.38, Color(0.09, 0.07, 0.06), false, "vidrio", Piezas.PIEDRA[2])
	for x: float in [-0.46, -0.10, 0.26]:
		E.ventana(Vector3(x, 0.66, z1 + 0.07), X, Z, 0.15, 0.20)
	for x: float in [-0.40, 0.20]:
		E.ventana(Vector3(x, 1.03, z1 + 0.13), X, Z, 0.15, 0.20)
	E.ventana(Vector3(-0.10, 1.42, z1 + 0.125), X, Z, 0.17, 0.22)
	for z: float in [0.0, -0.44]:
		E.ventana(Vector3(x1 + 0.07, 0.66, z), -Z, X, 0.15, 0.20)
		E.ventana(Vector3(x1 + 0.13, 1.03, z), -Z, X, 0.15, 0.20)
	for i in 3: # flores en las ventanas
		T.mata(Vector3(-0.46 + i * 0.36, 0.545, z1 + 0.11), 0.055, Color(0.22, 0.38, 0.12), 22, Color(0.78, 0.14, 0.14))
	T.viga(Vector3(-0.10, 1.78, 0.30), Vector3(-0.10, 1.78, 0.62), 0.040, E.S.marco) # polea
	T.viga(Vector3(-0.10, 1.76, 0.58), Vector3(-0.10, 1.16, 0.58), 0.010, Color(0.75, 0.65, 0.45), "tela")
	E.saco(Vector3(-0.10, 1.08, 0.58), 0.06)
	T.viga(Vector3(-0.60, 0.52, z1 + 0.02), Vector3(-0.60, 0.52, z1 + 0.30), 0.018, E.HIERRO, "acero") # muestra del gremio
	E.placa("equipo", Vector3(-0.60, 0.40, z1 + 0.22), Z, X, 0.15, 0.17, 0.016, Piezas.EQUIPO)
	E.chimenea(Vector3(0.24, 1.36, -0.44), 0.56, 0.17, 1)
	P.barril(Vector3(0.42, 0, 0.56), 0.085, 0.20)
	P.barril(Vector3(0.62, 0, 0.50), 0.08, 0.19)
	P.barril(Vector3(0.54, 0, 0.70), 0.08, 0.19)
	E.caja(Vector3(-0.72, 0, 0.62))
	E.saco(Vector3(-0.54, 0, 0.70))
	P.lena(Vector3(0.68, 0, -0.40), 3, 0.24)
	_matas([Vector2(-0.80, 0.28), Vector2(0.80, 0.14), Vector2(0.10, 0.84)], Color(0.75, 0.30, 0.42))
	P.humo(Vector3(0.24, 1.94, -0.44))
	T.andamio(Vector3(x0, 0, z1), Vector3(x1, 0, z1), Z * 0.24, 1.0)


## Casa gremial: hastial escalonado a la calle, mirador de dos plantas, portada labrada y fuente.
func _gremial() -> void:
	T.alto_muro = 1.10
	T.alto_techo = 1.86
	var a := Vector3(-0.66, 0, -0.74)
	var b := Vector3(0.42, 1.10, 0.22)
	T.parte("cimiento")
	E.zocalo(a, b, 0.12, [E.S.marco, E.S.marco * 0.9])
	E.nave(a + Y * 0.10, b, Z, 1.35)
	T.parte("muro")
	for y: float in [0.46, 0.82]:
		T.caja("cal", Vector3(a.x - 0.01, y, b.z - 0.01), Vector3(b.x + 0.025, y + 0.03, b.z + 0.025), E.S.marco)
		T.caja("cal", Vector3(b.x - 0.01, y, a.z), Vector3(b.x + 0.025, y + 0.03, b.z + 0.025), E.S.marco)
	for i in 5: # sillares de esquina
		var w := 0.10 if i % 2 else 0.065
		E.placa("piedra", Vector3(b.x - w / 2, 0.18 + i * 0.20, b.z), X, Z, w, 0.095, 0.018, E.S.marco)
		E.placa("piedra", Vector3(b.x, 0.18 + i * 0.20, b.z - (0.165 - w) / 2), -Z, X, 0.165 - w, 0.095, 0.018, E.S.marco)
	# mirador
	var m := -0.32
	T.caja("cal", Vector3(m - 0.15, 0.50, b.z), Vector3(m + 0.15, 1.12, b.z + 0.15), E.S.marco)
	T.torno("cal", Transform3D(Basis(), Vector3(m, 0.34, b.z + 0.02)), [[0.0, 0.03, 0.03], [0.10, 0.11, 0.10], [0.16, 0.15, 0.13]], E.S.marco * 0.92, 12)
	E.faldones(Vector3(m - 0.15, 1.12, b.z - 0.10), Vector3(m + 0.15, 1.12, b.z + 0.15), 0.24, -1.0, 0.04)
	T.parte("detalle")
	for y: float in [0.65, 0.96]:
		for s: float in [-1.0, 1.0]:
			E.placa("vidrio", Vector3(m + 0.07 * s, y, b.z + 0.15), X, Z, 0.10, 0.20, 0.012, Color(0.10, 0.14, 0.19))
		E.placa("vidrio", Vector3(m + 0.15, y, b.z + 0.08), -Z, X, 0.09, 0.20, 0.012, Color(0.10, 0.14, 0.19))
	E.placa("equipo", Vector3(m, 0.805, b.z + 0.152), X, Z, 0.30, 0.07, 0.014, Piezas.EQUIPO)
	E.puerta(Vector3(0.12, 0.0, b.z + 0.012), X, Z, 0.24, 0.36)
	E.ventana(Vector3(-0.32, 0.26, b.z), X, Z, 0.20, 0.18)
	for y: float in [0.65, 0.98]:
		E.ventana(Vector3(0.13, y, b.z), X, Z, 0.17, 0.22)
	E.ventana(Vector3(-0.12, 1.32, b.z + 0.025), X, Z, 0.16, 0.22)
	E.placa("oro", Vector3(-0.12, 1.56, b.z + 0.03), X, Z, 0.07, 0.07, 0.014, E.ORO)
	for z: float in [0.02, -0.26, -0.54]:
		for y: float in [0.28, 0.65, 0.98]:
			E.ventana(Vector3(b.x, y, z), -Z, X, 0.14, 0.20)
	E.chimenea(Vector3(0.18, 1.30, -0.44), 0.52, 0.17, 2)
	# fuente con columna
	var f := Vector3(0.56, 0, 0.62)
	T.cilindro("piedra", f, 0.19, 0.19, 0.14, E.S.marco * 0.95, 8)
	T.cilindro("vidrio", f + Y * 0.141, 0.155, 0.155, 0.004, Color(0.10, 0.28, 0.36), 8)
	T.cilindro("piedra", f + Y * 0.14, 0.035, 0.03, 0.34, E.S.marco, 10)
	T.miembro("oro", f + Y * 0.48, f + Y * 0.58, 0.032, 0.022, E.ORO)
	P.barril(Vector3(-0.78, 0, 0.44), 0.08, 0.19)
	E.puesto(Vector3(-0.74, 0, 0.56), 0.38)
	E.arbol(Vector3(0.72, 0, -0.34), 0.44)
	_matas([Vector2(-0.84, 0.10), Vector2(0.80, 0.14), Vector2(0.10, 0.82)], Color(0.80, 0.72, 0.30))
	P.humo(Vector3(0.18, 1.96, -0.44))
	T.andamio(a * Vector3(1, 0, 0) + Z * b.z, Vector3(b.x, 0, b.z), Z * 0.22, 1.0)


## Casa de vecinos de ladrillo con torreta de esquina y cúpula verde, comercios y farolas.
func _vecinos() -> void:
	T.alto_muro = 1.26
	T.alto_techo = 1.85
	var a := Vector3(-0.80, 0.0, -0.78)
	var b := Vector3(0.50, 1.26, 0.18)
	T.parte("cimiento")
	T.caja("piedra", Vector3(-0.90, 0, -0.86), Vector3(0.90, 0.03, 0.90), Color(0.44, 0.43, 0.42))
	E.nave(a, b, X)
	T.parte("muro")
	T.caja("cal", Vector3(a.x - 0.012, 0.03, b.z - 0.01), Vector3(b.x + 0.012, 0.40, b.z + 0.012), E.S.marco * 0.95)
	T.caja("cal", Vector3(b.x - 0.01, 0.03, a.z), Vector3(b.x + 0.012, 0.40, b.z + 0.012), E.S.marco * 0.95)
	for y: float in [0.40, 0.80, 1.20]:
		T.caja("cal", Vector3(a.x - 0.02, y, b.z - 0.01), Vector3(b.x + 0.035, y + 0.035, b.z + 0.035), E.S.marco)
		T.caja("cal", Vector3(b.x - 0.01, y, a.z - 0.02), Vector3(b.x + 0.035, y + 0.035, b.z + 0.035), E.S.marco)
	var c := Vector3(b.x + 0.01, 0.42, b.z + 0.01) # torreta
	T.torno("cal", Transform3D(Basis(), c - Y * 0.18), [[0.0, 0.03, 0.03], [0.10, 0.13, 0.13], [0.18, 0.20, 0.20]], E.S.marco, 16)
	E.rollo(c, 0.20, 0.20, 1.02, E.S.muro_c, "ladrillo", 0.044, 0.095)
	for y: float in [0.38, 0.78, 1.0]:
		T.cilindro("cal", c + Y * y, 0.225, 0.225, 0.035, E.S.marco, 20)
	E.domo(c + Y * 1.03, 0.23, 0.36, Color(0.30, 0.46, 0.40), "acero", 1.25, 8)
	T.parte("detalle")
	for g: float in [0.20, 0.785, 1.37]:
		var d := Vector3(cos(g), 0, sin(g))
		for y: float in [0.20, 0.60]:
			E.placa("vidrio", c + d * 0.20 + Y * y, Vector3(d.z, 0, -d.x), d, 0.075, 0.22, 0.02, Color(0.11, 0.15, 0.19))
			E.placa("cal", c + d * 0.20 + Y * (y - 0.13), Vector3(d.z, 0, -d.x), d, 0.10, 0.025, 0.035, E.S.marco)
	for y: float in [0.62, 1.01]:
		for i in 4:
			E.ventana(Vector3(-0.66 + i * 0.29, y, b.z + 0.003), X, Z, 0.14, 0.24)
		for i in 3:
			E.ventana(Vector3(b.x + 0.003, y, -0.12 - i * 0.26), -Z, X, 0.14, 0.24)
	E.puerta(Vector3(-0.42, 0.03, b.z + 0.014), X, Z, 0.18, 0.28)
	for x: float in [-0.67, 0.0]:
		E.placa("vidrio", Vector3(x, 0.20, b.z + 0.012), X, Z, 0.24 if x < 0 else 0.44, 0.25, 0.014, Color(0.32, 0.31, 0.24))
	E.toldo(Vector3(-0.24, 0.37, b.z + 0.03), X, Z, 0.50, 0.20, 0.10)
	E.placa("equipo", Vector3(-0.66, 0.36, b.z + 0.012), X, Z, 0.26, 0.055, 0.03, Piezas.EQUIPO)
	E.placa("vidrio", Vector3(b.x + 0.012, 0.20, -0.36), -Z, X, 0.52, 0.25, 0.014, Color(0.32, 0.31, 0.24))
	E.placa("equipo", Vector3(b.x + 0.012, 0.36, -0.36), -Z, X, 0.56, 0.055, 0.03, Piezas.EQUIPO)
	for x: float in [-0.56, 0.10]:
		E.chimenea(Vector3(x, 1.40, -0.44), 0.44, 0.17, 3)
	T.parte("detalle")
	E.farola(Vector3(-0.60, 0.03, 0.70))
	E.farola(Vector3(0.74, 0.03, 0.44))
	E.arbol(Vector3(-0.10, 0.03, 0.70), 0.48)
	for x: float in [0.32, 0.50]: # cajas de cerveza y barril
		P.barril(Vector3(x, 0.03, 0.62), 0.07, 0.17)
	T.caja("madera", Vector3(-0.86, 0.03, 0.44), Vector3(-0.72, 0.11, 0.62), Piezas.TABLA * 1.2)
	P.humo(Vector3(-0.56, 1.92, -0.44), 0.06)
	T.andamio(Vector3(-0.80, 0, 0.20), Vector3(0.40, 0, 0.20), Z * 0.20, 1.1)


## Vivienda de cubos blancos desplazados, con esquina de cristal, terrazas de barandilla fina y pinos.
func _cubos() -> void:
	T.alto_muro = 1.24
	T.alto_techo = 1.28
	var blanco: Color = E.S.muro_c[0]
	var negro: Color = E.S.marco
	T.parte("cimiento")
	T.caja("hoja", Vector3(-0.90, 0, -0.90), Vector3(0.90, 0.022, 0.90), Color(0.24, 0.38, 0.13))
	T.caja("cal", Vector3(-0.90, 0.0, 0.30), Vector3(0.10, 0.030, 0.56), Color(0.56, 0.56, 0.55))
	for i in 5:
		T.caja("piedra", Vector3(-0.52, 0.022, 0.60 + i * 0.062), Vector3(-0.28, 0.032, 0.645 + i * 0.062), Color(0.62, 0.62, 0.60))
	T.parte("muro")
	T.caja("cal", Vector3(-0.72, 0.02, -0.72), Vector3(0.20, 0.62, 0.24), blanco)
	T.caja("cal", Vector3(-0.30, 0.62, -0.72), Vector3(0.58, 1.22, 0.06), blanco)
	T.caja("cal", Vector3(0.20, 0.02, -0.72), Vector3(0.50, 0.62, -0.02), Color(0.30, 0.31, 0.32))
	T.parte("detalle")
	for f: Array in [[Vector3(0.36, 0.92, 0.06), X, Z, 0.42, 5], [Vector3(0.58, 0.92, -0.14), -Z, X, 0.40, 5]]: # esquina de cristal
		E.placa("vidrio", f[0], f[1], f[2], f[3], 0.46, 0.012, Color(0.20, 0.31, 0.38))
		for i in int(f[4]) + 1:
			E.placa("acero", f[0] + f[1] * float(f[3]) * (float(i) / int(f[4]) - 0.5), f[1], f[2], 0.012, 0.48, 0.022, negro)
		for j in 5:
			E.placa("acero", f[0] + Y * (j / 4.0 - 0.5) * 0.47, f[1], f[2], float(f[3]) + 0.01, 0.012, 0.022, negro)
	P.cristal(Vector3(0.0, 0.92, 0.074), X, Z, 0.24, 0.30, 2)
	P.cristal(Vector3(0.594, 0.96, -0.56), -Z, X, 0.18, 0.20, 1)
	P.cristal(Vector3(0.514, 0.34, -0.36), -Z, X, 0.44, 0.30, 4)
	P.cristal(Vector3(-0.06, 0.34, 0.254), X, Z, 0.34, 0.30, 4)
	E.puerta(Vector3(-0.42, 0.03, 0.246), X, Z, 0.20, 0.36)
	E.placa("equipo", Vector3(-0.42, 0.51, 0.24), X, Z, 0.40, 0.035, 0.18, Piezas.EQUIPO)
	E.placa("equipo", Vector3(0.14, 0.665, 0.062), X, Z, 0.86, 0.035, 0.016, Piezas.EQUIPO)
	E.placa("equipo", Vector3(0.582, 0.665, -0.33), -Z, X, 0.76, 0.035, 0.016, Piezas.EQUIPO)
	# terraza
	T.caja("cal", Vector3(-0.74, 0.62, -0.74), Vector3(-0.30, 0.645, 0.26), Color(0.62, 0.62, 0.60))
	T.caja("cal", Vector3(-0.30, 0.62, 0.06), Vector3(0.22, 0.645, 0.26), Color(0.62, 0.62, 0.60))
	for y: float in [0.72, 0.78, 0.84]:
		T.viga(Vector3(-0.72, y, 0.245), Vector3(0.20, y, 0.245), 0.010, negro, "acero")
		T.viga(Vector3(0.205, y, 0.245), Vector3(0.205, y, 0.06), 0.010, negro, "acero")
	for x: float in [-0.72, -0.48, -0.24, 0.0, 0.20]:
		T.viga(Vector3(x, 0.63, 0.245), Vector3(x, 0.85, 0.245), 0.012, negro, "acero")
	T.caja("madera", Vector3(-0.62, 0.70, -0.40), Vector3(-0.42, 0.72, -0.04), Color(0.56, 0.38, 0.20))
	E.azotea(Vector3(-0.30, 1.22, -0.72), Vector3(0.58, 1.22, 0.06), Color(0.42, 0.42, 0.41), 0.05)
	T.parte("detalle")
	T.caja("cal", Vector3(-0.10, 1.24, -0.52), Vector3(0.10, 1.38, -0.32), blanco)
	for i in 3:
		T.bloque("vidrio", Transform3D(Basis(X, 0.45), Vector3(0.24 + i * 0.12, 1.29, -0.42)), Vector3(0.10, 0.012, 0.24), Color(0.07, 0.12, 0.28))
	P.coche(Vector3(-0.72, 0.03, 0.56))
	for q: Array in [[Vector3(0.52, 0.02, 0.56), 0.70], [Vector3(0.74, 0.02, 0.26), 0.56], [Vector3(0.26, 0.02, 0.74), 0.48]]: # abetos
		T.viga(q[0], q[0] + Y * 0.14, 0.035, Piezas.TABLA)
		for k in 4:
			T.cilindro("hoja", q[0] + Y * (0.10 + k * float(q[1]) * 0.21), 0.15 * (1.0 - k * 0.2), 0.02, float(q[1]) * 0.34, T.tono(Color(0.11, 0.25, 0.12), 0.08), 11)
	T.andamio(Vector3(-0.72, 0, 0.26), Vector3(0.2, 0, 0.26), Z * 0.16, 0.9)
