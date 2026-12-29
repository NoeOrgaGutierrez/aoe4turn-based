extends RefCounted
## Murallas, puertas y torres (desde la edad 3).
##
## Muralla y puerta se guardan por piezas (`_tramos`): 0-7, un brazo hacia cada vecino (orden de `Pathfinder.NEIGHBORS`);
## 8, el centro de un lienzo a lo largo de x; 9, a lo largo de z.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const Maquinas := preload("res://art/codigo/3d/maquinas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const DIRS: Array[Vector3] = [Vector3(0, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1), Vector3(-1, 0, 1), Vector3(-1, 0, 0), Vector3(-1, 0, -1)]
## Alto y grueso del lienzo en cada edad desde la 3.
const LIENZO := [Vector2(1.46, 0.40), Vector2(1.34, 0.46), Vector2(1.24, 0.30), Vector2(1.42, 0.20)]
## Alto del paso de la puerta: cabe un jinete.
const PASO := 1.30
const AMARILLO := Color(0.80, 0.55, 0.08)
var T: Taller
var P: Piezas
var E: Estilo
var M: Maquinas
var alto := 0.6
var grueso := 0.28
var col: Array


func hojas() -> Dictionary:
	var r := Estilo.hojas("tower", {"tamano": Vector2i(128, 224), "ancla": Vector2i(64, 192)}, 3)
	for tipo: String in ["wall", "gate"]:
		r.merge(Estilo.hojas(tipo, {"tamano": Vector2i(64, 144), "ancla": Vector2i(32, 128), "tramos": 10}, 3))
	return r


func construir(taller: Taller, clave: String, momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	M = Maquinas.new(T, P, E.edad)
	alto = LIENZO[E.edad - 3].x
	grueso = LIENZO[E.edad - 3].y
	col = E.S.muro_c if E.S.muro in ["mamposteria", "sillar", "ladrillo"] else [Color(0.42, 0.21, 0.14), Color(0.36, 0.17, 0.12), Color(0.46, 0.28, 0.20)]
	T.alto_muro = alto
	T.alto_techo = alto + 0.2
	if clave.contains("/tower_"):
		_torre()
		return
	var puerta := clave.contains("/gate_")
	if clave.ends_with("_tramos"):
		_pieza(int(momento), puerta)
		return
	for i: int in [6, 8, 2]:
		_pieza(i, puerta)
	T.andamio(Vector3(-0.32, 0, grueso / 2 + 0.02), Vector3(0.32, 0, grueso / 2 + 0.02), Z * 0.12, 0.9)


func _pieza(i: int, puerta: bool) -> void:
	if i < 8:
		var d: Vector3 = DIRS[i].normalized()
		_brazo(d, 0.27 if puerta else 0.0, 0.5 * DIRS[i].length())
	elif puerta:
		_porton(X if i == 8 else Z)
	else:
		_nudo(X if i == 8 else Z)


func _obra(o: Vector3, u: Vector3, n: Vector3, l: float, h: float) -> void:
	if E.edad == 6:
		return
	if E.edad == 3:
		T.aparejo("piedra", o, u, n, l, h, 0.080, 0.15, col, 0.016)
	else:
		T.aparejo("ladrillo", o, u, n, l, h, 0.042, 0.095, col, 0.008, 0.08)


func _base(u: Vector3) -> Basis:
	return Basis(u, Y, u.cross(Y))


## Lienzo desde `desde` hasta `hasta` en la dirección `d`.
func _brazo(d: Vector3, desde: float, hasta: float) -> void:
	var n := d.cross(Y)
	var l := hasta - desde
	var c := d * (desde + hasta) / 2.0
	T.parte("muro")
	match E.edad:
		6:
			T.bloque("cal", Transform3D(_base(d), c + Y * 0.05), Vector3(l, 0.10, grueso * 2.0), Color(0.56, 0.55, 0.53))
			T.bloque("cal", Transform3D(_base(d), c + Y * minf(alto, T._corte()) / 2), Vector3(l, minf(alto, T._corte()), grueso), Color(0.64, 0.63, 0.60))
			T.parte("detalle")
			for s: float in [-1.0, 1.0]:
				for k: float in [desde + 0.004, (desde + hasta) / 2]:
					T.bloque("vidrio", Transform3D(_base(d), d * k + n * s * (grueso / 2 + 0.001) + Y * alto / 2), Vector3(0.010, alto * 0.98, 0.004), Color(0.26, 0.26, 0.25))
				T.bloque("cal", Transform3D(_base(d), c + n * s * (grueso / 2 + 0.002) + Y * 0.17), Vector3(l, 0.05, 0.004), AMARILLO)
			_alambre(d, desde, hasta)
			return
	var h := minf(alto, T._corte())
	T.bloque("piedra" if E.edad == 3 else "ladrillo", Transform3D(_base(d), c + Y * h / 2), Vector3(l, h, grueso - 0.01), (col[0] as Color) * 0.72)
	for s: float in [-1.0, 1.0]:
		_obra(d * desde + n * s * grueso / 2, d, n * s, l, alto)
		T.parte("cimiento")
		T.bloque("piedra", Transform3D(_base(d), c + n * s * (grueso / 2 + 0.015) + Y * 0.045), Vector3(l, 0.09, 0.05), Piezas.PIEDRA[0], 0.0, 0.008)
		T.parte("muro")
	T.parte("detalle")
	match E.edad:
		3:
			T.bloque("piedra", Transform3D(_base(d), c + Y * (alto + 0.012)), Vector3(l, 0.028, grueso + 0.05), Piezas.PIEDRA[1] * 0.9)
			for s: float in [-1.0, 1.0]:
				T.bloque("piedra", Transform3D(_base(d), c + n * s * grueso / 2 + Y * (alto + 0.05)), Vector3(l, 0.055, 0.06), Piezas.PIEDRA[2])
				var k := 0.125
				while k < hasta - 0.05:
					if k > desde + 0.05:
						T.bloque("piedra", Transform3D(_base(d), d * k + n * s * grueso / 2 + Y * (alto + 0.15)), Vector3(0.14, 0.18, 0.065), T.tono(Piezas.PIEDRA[2], 0.08), 0.003, 0.006)
					k += 0.25
		4: # albardilla de piedra inclinada y troneras
			T.bloque("piedra", Transform3D(_base(d), c + Y * (alto + 0.02)), Vector3(l, 0.05, grueso + 0.07), Color(0.62, 0.56, 0.45), 0.0, 0.0)
			T.bloque("piedra", Transform3D(_base(d), c + Y * (alto + 0.075)), Vector3(l, 0.07, grueso + 0.02), Color(0.66, 0.60, 0.48), 0.0, 0.05 if desde > 0.0 else 0.0)
			for s: float in [-1.0, 1.0]:
				var q := d * ((desde + hasta) / 2 + 0.02) + n * s * (grueso / 2 + 0.006) + Y * alto * 0.62
				T.bloque("piedra", Transform3D(_base(d), q), Vector3(0.15, 0.13, 0.014), Color(0.62, 0.56, 0.45))
				T.bloque("vidrio", Transform3D(_base(d), q), Vector3(0.09, 0.06, 0.022), Estilo.NEGRO)
				T.bloque("piedra", Transform3D(_base(d), c + n * s * (grueso / 2 + 0.008) + Y * alto * 0.30), Vector3(l, 0.03, 0.02), Color(0.62, 0.56, 0.45))
		5: # tapia victoriana con verja
			T.bloque("cal", Transform3D(_base(d), c + Y * (alto * 0.99)), Vector3(l, 0.05, grueso + 0.07), Color(0.74, 0.68, 0.56))
			var k := desde + 0.05
			while k < hasta:
				T.viga(d * k + Y * alto, d * k + Y * (alto + 0.17), 0.014, Estilo.HIERRO, "acero")
				T.bola("acero", Transform3D(Basis(), d * k + Y * (alto + 0.18)), Vector3(0.012, 0.026, 0.012), Color(0.30, 0.29, 0.28), 6)
				k += 0.072
			T.viga(d * desde + Y * (alto + 0.125), d * hasta + Y * (alto + 0.125), 0.013, Estilo.HIERRO, "acero")


func _alambre(d: Vector3, desde: float, hasta: float) -> void:
	var n := d.cross(Y)
	var pasos := int((hasta - desde) / 0.013)
	var antes := Vector3.ZERO
	for i in pasos + 1:
		var a := i * 0.85
		var p := d * lerpf(desde, hasta, float(i) / pasos) + (n * cos(a) + Y * sin(a)) * 0.055 + Y * (alto + 0.06)
		if i > 0:
			T.viga(antes, p, 0.008, Color(0.62, 0.63, 0.65), "acero")
		antes = p


## Centro de una casilla de muralla: une los brazos y lleva el color del jugador.
func _nudo(u: Vector3) -> void:
	var n := u.cross(Y)
	T.parte("muro")
	var r := grueso / 2
	match E.edad:
		6:
			T.cilindro("cal", Vector3.ZERO, r * 1.9, r * 1.9, 0.10, Color(0.56, 0.55, 0.53), 12)
			T.caja("cal", Vector3(-r * 1.1, 0, -r * 1.1), Vector3(r * 1.1, alto + 0.02, r * 1.1), Color(0.66, 0.65, 0.62))
			T.parte("detalle")
			T.caja("equipo", Vector3(-r * 1.12, alto * 0.60, -r * 1.12), Vector3(r * 1.12, alto * 0.82, r * 1.12), Piezas.EQUIPO)
		5:
			for q: Vector3 in [X, Z]:
				_obra(Vector3(-r * 1.25, 0, r * 1.25) if q == X else Vector3(r * 1.25, 0, r * 1.25), X if q == X else -Z, Z if q == X else X, r * 2.5, alto + 0.12)
			T.caja("ladrillo", Vector3(-r * 1.25, 0, -r * 1.25), Vector3(r * 1.25, alto + 0.12, r * 1.25), (col[0] as Color) * 0.8)
			T.parte("detalle")
			T.caja("cal", Vector3(-r * 1.6, alto + 0.12, -r * 1.6), Vector3(r * 1.6, alto + 0.17, r * 1.6), Color(0.74, 0.68, 0.56))
			T.bola("cal", Transform3D(Basis(), Y * (alto + 0.23)), Vector3.ONE * 0.065, Color(0.74, 0.68, 0.56), 12)
			T.caja("equipo", Vector3(-r * 1.52, alto * 0.60, -r * 1.52), Vector3(r * 1.52, alto * 0.76, r * 1.52), Piezas.EQUIPO)
		_:
			E.rollo(Vector3.ZERO, r, r, alto, col, "piedra" if E.edad == 3 else "ladrillo", 0.08 if E.edad == 3 else 0.042, 0.13 if E.edad == 3 else 0.095)
			T.parte("detalle")
			var piedra := Color(0.66, 0.60, 0.48)
			if E.edad == 3:
				T.cilindro("piedra", Y * alto, r + 0.02, r + 0.02, 0.026, Piezas.PIEDRA[1] * 0.9, 16)
			else:
				T.cilindro("piedra", Y * (alto - 0.005), r + 0.035, r + 0.035, 0.05, Color(0.62, 0.56, 0.45), 16)
				T.cilindro("piedra", Y * (alto + 0.045), r + 0.01, r - 0.03, 0.065, piedra, 16)
			for s: float in [-1.0, 1.0]: # paño con el color del jugador, en las dos caras
				T.bloque("equipo", Transform3D(_base(u), n * s * (r + 0.036) + Y * (alto - 0.32)), Vector3(0.18, 0.56, 0.010), Piezas.EQUIPO)
				T.bloque("oro", Transform3D(_base(u), n * s * (r + 0.042) + Y * (alto - 0.26)), Vector3(0.08, 0.08, 0.012), Estilo.ORO)
				T.bloque("oro", Transform3D(_base(u), n * s * (r + 0.042) + Y * (alto - 0.03)), Vector3(0.23, 0.025, 0.016), Estilo.ORO)


## Puerta cuyo lienzo corre a lo largo de `u`: dos cuerpos con el paso en medio.
func _porton(u: Vector3) -> void:
	var n := u.cross(Y)
	var t := func(q: Vector3) -> Vector3: return u * q.x + Y * q.y + n * q.z
	T.alto_muro = alto + 0.5
	if E.edad == 6:
		T.parte("cimiento")
		T.bloque("cal", Transform3D(_base(u), Y * 0.012), Vector3(0.62, 0.024, 0.9), Color(0.36, 0.36, 0.36))
		for s: float in [-1.0, 1.0]:
			T.parte("muro")
			T.bloque("cal", Transform3D(_base(u), t.call(Vector3(0.38 * s, 0.90, 0))), Vector3(0.16, 1.80, 0.28), Color(0.66, 0.65, 0.62))
			T.parte("detalle")
			T.bloque("equipo", Transform3D(_base(u), t.call(Vector3(0.38 * s, 1.44, 0))), Vector3(0.17, 0.26, 0.29), Piezas.EQUIPO)
			T.bloque("luz", Transform3D(Basis(), t.call(Vector3(0.38 * s, 1.84, 0))), Vector3(0.07, 0.08, 0.07), Color(1.0, 0.35, 0.08))
			for i in 8: # barrera a rayas
				T.bloque("cal", Transform3D(_base(u), t.call(Vector3(-0.29 + i * 0.083, 0.46, 0.20 * s))), Vector3(0.083, 0.06, 0.025), Color(0.72, 0.08, 0.05) if i % 2 else Color(0.90, 0.90, 0.88))
		T.bloque("acero", Transform3D(_base(u), Y * 0.70), Vector3(0.60, 1.32, 0.04), Color(0.34, 0.37, 0.40)) # hoja corredera
		for i in 7:
			for s: float in [-1.0, 1.0]:
				T.bloque("acero", Transform3D(_base(u), t.call(Vector3(-0.27 + i * 0.09, 0.70, 0.024 * s))), Vector3(0.018, 1.30, 0.014), Color(0.46, 0.49, 0.52))
		T.bloque("acero", Transform3D(_base(u), Y * 1.62), Vector3(0.62, 0.08, 0.09), AMARILLO)
		return
	var h := alto + (0.50 if E.edad < 5 else 0.40)
	var mat := "piedra" if E.edad == 3 else "ladrillo"
	T.parte("muro")
	var paso := 0.22
	var sobre := PASO + 0.02 # donde acaba el arco
	if E.edad < 5:
		for s: float in [-1.0, 1.0]:
			E.rollo(u * 0.36 * s, 0.165, 0.155, h, col, mat, 0.08 if E.edad == 3 else 0.042, 0.13 if E.edad == 3 else 0.095)
		for s: float in [-1.0, 1.0]: # paño sobre el arco
			_obra(t.call(Vector3(-0.24, sobre, 0.17 * s)), u, n * s, 0.48, h - sobre - 0.06)
		T.bloque(mat, Transform3D(_base(u), Y * (sobre + (h - sobre - 0.06) / 2)), Vector3(0.48, h - sobre - 0.06, 0.33), (col[0] as Color) * 0.75)
		T.parte("detalle")
		T.bloque("vidrio", Transform3D(_base(u), Y * PASO / 2), Vector3(0.44, PASO, 0.05), Estilo.NEGRO)
		for s: float in [-1.0, 1.0]:
			E.arco(n * s * 0.06, u if s > 0 else -u, n * s, paso * 2, PASO - 0.02, Piezas.EQUIPO, E.edad == 3, "equipo")
			for i in 5: # rastrillo o tablones
				T.bloque("acero" if E.edad == 3 else "madera", Transform3D(_base(u), t.call(Vector3(-0.16 + i * 0.08, 0.53, 0.105 * s))), Vector3(0.016, 1.06, 0.016), Estilo.HIERRO if E.edad == 3 else Piezas.ROBLE)
			for y: float in [0.16, 0.46, 0.76]:
				T.bloque("acero", Transform3D(_base(u), t.call(Vector3(0, y, 0.105 * s))), Vector3(0.43, 0.020, 0.018), Estilo.HIERRO)
			T.bloque("equipo", Transform3D(_base(u), t.call(Vector3(0, h - 0.29, 0.208 * s))), Vector3(0.20, 0.34, 0.012), Piezas.EQUIPO)
			T.bloque("oro", Transform3D(_base(u), t.call(Vector3(0, h - 0.27, 0.216 * s))), Vector3(0.09, 0.09, 0.012), Estilo.ORO)
		for s: float in [-1.0, 1.0]:
			if E.edad == 3:
				E.corona(u * 0.36 * s + Y * h, 0.160, Piezas.PIEDRA, 0.17)
			else:
				T.cilindro("piedra", u * 0.36 * s + Y * h, 0.18, 0.18, 0.04, Color(0.66, 0.60, 0.48), 16)
				T.torno("acero", Transform3D(Basis(), u * 0.36 * s + Y * (h + 0.04)), [[0.0, 0.155, 0.155], [0.09, 0.15, 0.15], [0.17, 0.10, 0.10], [0.23, 0.035, 0.035], [0.34, 0.004, 0.004]], Color(0.30, 0.38, 0.36), 14)
		for i in 3:
			for s: float in [-1.0, 1.0]:
				T.bloque("piedra", Transform3D(_base(u), t.call(Vector3(-0.13 + i * 0.13, h + 0.02, 0.15 * s))), Vector3(0.08, 0.16, 0.06), T.tono(Piezas.PIEDRA[2], 0.08), 0.003)
		return
	# verja de hierro entre pilares de ladrillo con farol
	for s: float in [-1.0, 1.0]:
		var c := u * 0.35 * s
		T.parte("muro")
		T.caja("ladrillo", c - Vector3(0.10, 0, 0.10), c + Vector3(0.10, h, 0.10), (col[0] as Color) * 0.8)
		_obra(c + Vector3(-0.10, 0, 0.10), X, Z, 0.20, h)
		_obra(c + Vector3(0.10, 0, 0.10), -Z, X, 0.20, h)
		T.parte("detalle")
		T.caja("cal", c + Vector3(-0.13, h, -0.13), c + Vector3(0.13, h + 0.05, 0.13), Color(0.74, 0.68, 0.56))
		T.caja("equipo", c + Vector3(-0.118, h * 0.62, -0.118), c + Vector3(0.118, h * 0.80, 0.118), Piezas.EQUIPO)
		T.bloque("luz", Transform3D(Basis(), c + Y * (h + 0.14)), Vector3(0.09, 0.15, 0.09), Color(1.0, 0.86, 0.50))
		T.cilindro("acero", c + Y * (h + 0.21), 0.075, 0.005, 0.07, Estilo.HIERRO, 8)
	for i in 9:
		var x := -0.24 + i * 0.06
		var y := PASO + 0.20 * (1.0 - pow(x / 0.24, 2))
		T.bloque("acero", Transform3D(_base(u), u * x + Y * y / 2), Vector3(0.014, y, 0.014), Estilo.HIERRO)
		T.bola("oro", Transform3D(Basis(), u * x + Y * (y + 0.012)), Vector3(0.011, 0.024, 0.011), Estilo.ORO, 6)
	for y: float in [0.08, 0.66, 1.24]:
		T.bloque("acero", Transform3D(_base(u), Y * y), Vector3(0.50, 0.02, 0.018), Estilo.HIERRO)
	T.bloque("equipo", Transform3D(_base(u), Y * 0.94), Vector3(0.22, 0.26, 0.03), Piezas.EQUIPO)
	T.bloque("oro", Transform3D(_base(u), Y * 0.94), Vector3(0.09, 0.10, 0.036), Estilo.ORO)


# --- Torre ---


func _matas(puntos: Array) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.07, Color(0.22, 0.36, 0.11), 36)


func _torre() -> void:
	var propia := "_torre_%s_%d" % [E.civ, E.edad] # la civilización que la tiene, dibuja la suya
	if has_method(propia):
		call(propia)
		T.andamio(Vector3(-0.6, 0, 0.66), Vector3(0.5, 0, 0.66), Z * 0.14, 0.7)
		return
	match E.edad:
		3:
			_torreon()
		4:
			_baluarte()
		5:
			_martello()
		6:
			_control()
	T.parte("detalle")
	T.andamio(Vector3(-0.6, 0, 0.62), Vector3(0.5, 0, 0.62), Z * 0.14, 0.7)


## Torre redonda con matacanes, chapitel de pizarra y torrecilla de escalera.
func _torre_francia_3() -> void:
	T.alto_muro = 2.0
	T.alto_techo = 3.0
	T.parte("cimiento")
	T.cilindro("piedra", Vector3.ZERO, 0.78, 0.70, 0.16, col[1], 28, true)
	T.parte("muro")
	E.rollo(Y * 0.16, 0.62, 0.56, 1.74, col, "piedra", 0.085, 0.16)
	T.cilindro("piedra", Y * 1.04, 0.62, 0.62, 0.05, col[2], 28, true)
	T.parte("detalle")
	for i in 22: # canes de los matacanes
		var a := TAU * i / 22
		var d := Vector3(cos(a), 0, sin(a))
		T.bloque("piedra", Transform3D(Basis(Vector3(-d.z, 0, d.x), Y, -d), d * 0.62 + Y * 1.86), Vector3(0.05, 0.13, 0.15), T.tono(col[2], 0.06))
	T.parte("muro")
	E.rollo(Y * 1.92, 0.69, 0.69, 0.22, col, "piedra", 0.075, 0.15)
	T.parte("detalle")
	E.corona(Y * 2.14, 0.66, col, 0.14)
	E.torreon(Y * 2.10, 0.44, 0.24, 0.92)
	E.torreon(Vector3(0.50, 0.0, -0.44), 0.19, 2.42, 0.56)
	T.parte("detalle")
	var f := Vector3(0.707, 0, 0.707)
	var u := Vector3(0.707, 0, -0.707)
	E.puerta(f * 0.625 + Y * 0.12, u, f, 0.26, 0.42)
	E.tapiz(f * 0.595 + Y * 1.76, u, f, 0.20, 0.56)
	for a: float in [0.12, 1.45, 1.95]:
		var d := Vector3(cos(a), 0, sin(a))
		for y: float in [0.72, 1.44]:
			E.placa("piedra", d * (0.60 - y * 0.02) + Y * y, Vector3(d.z, 0, -d.x), d, 0.10, 0.28, 0.03, col[2])
			E.placa("vidrio", d * (0.60 - y * 0.02) + Y * y, Vector3(d.z, 0, -d.x), d, 0.036, 0.22, 0.04, Estilo.NEGRO)
	E.bandera(Y * 3.24, 0.34)
	P.barril(Vector3(-0.30, 0, 0.78), 0.07, 0.18)
	M.sacos(Vector3(0.80, 0, 0.10), 0.10)
	_matas([Vector2(-0.80, 0.30), Vector2(0.30, 0.84), Vector2(0.84, 0.34)])


## Torre alta y esbelta de piedra con cuerpo volado de entramado, cubierta de teja muy inclinada y cuatro garitas.
func _torre_alemania_3() -> void:
	T.alto_muro = 2.2
	T.alto_techo = 3.2
	var ped: Array = Piezas.PIEDRA
	var antes: Dictionary = E.S.duplicate()
	E.S.muro = "mamposteria"
	E.S.muro_c = ped
	T.parte("cimiento")
	T.caja("piedra", Vector3(-0.64, 0, -0.64), Vector3(0.60, 0.05, 0.60), ped[1] * 0.85)
	E.zocalo(Vector3(-0.50, 0.04, -0.50), Vector3(0.46, 0.04, 0.46), 0.20)
	T.parte("muro")
	E.cuerpo(Vector3(-0.46, 0.04, -0.46), Vector3(0.42, 1.52, 0.42))
	for q: Vector2 in [Vector2(-0.46, 0.42), Vector2(0.42, 0.42), Vector2(0.42, -0.46)]:
		for i in 13:
			var w := 0.17 if i % 2 else 0.11
			E.placa("piedra", Vector3(q.x + (w / 2 if q.x < 0 else -w / 2), 0.16 + i * 0.108, 0.42), X, Z, w, 0.09, 0.03, T.tono(ped[2], 0.06))
			if q.x > 0:
				E.placa("piedra", Vector3(0.42, 0.16 + i * 0.108, q.y + (0.14 - w / 2 - 0.07 if q.y > 0 else w / 2) - (w / 2 if q.y > 0 else 0.0)), -Z, X, w, 0.09, 0.03, T.tono(ped[2], 0.06))
	T.parte("detalle")
	for i in 7: # jabalcones
		var t := lerpf(-0.44, 0.40, i / 6.0)
		T.viga(Vector3(t, 1.36, 0.43), Vector3(t, 1.52, 0.56), 0.036, antes.marco)
		T.viga(Vector3(0.43, 1.36, t), Vector3(0.56, 1.52, t), 0.036, antes.marco)
	E.S = antes
	T.parte("muro")
	E.cuerpo(Vector3(-0.58, 1.52, -0.58), Vector3(0.54, 1.94, 0.54))
	E.piramide(Vector3(-0.58, 1.94, -0.58), Vector3(0.54, 1.94, 0.54), 1.02, 0.08)
	for q: Vector2 in [Vector2(-0.56, 0.52), Vector2(0.52, 0.52), Vector2(0.52, -0.56)]: # garitas
		T.parte("techo")
		T.cilindro("cal", Vector3(q.x, 1.74, q.y), 0.10, 0.12, 0.34, E.S.muro_c[0], 10, true)
		T.cilindro("teja", Vector3(q.x, 2.08, q.y), 0.17, 0.005, 0.42, E.S.techo_c[0], 10, true)
	T.parte("detalle")
	E.puerta(Vector3(-0.02, 0.05, 0.435), X, Z, 0.24, 0.40)
	for f: Array in [[X, Z, 0.435], [-Z, X, 0.435]]:
		for y: float in [0.80, 1.20]:
			E.placa("piedra", f[1] * float(f[2]) + f[0] * 0.18 + Y * y, f[0], f[1], 0.13, 0.26, 0.016, ped[2])
			E.placa("vidrio", f[1] * float(f[2]) + f[0] * 0.18 + Y * y, f[0], f[1], 0.05, 0.20, 0.022, Estilo.NEGRO)
		E.tapiz(f[1] * float(f[2]) - f[0] * 0.14 + Y * 1.34, f[0], f[1], 0.18, 0.50)
		for t: float in [-0.28, 0.0, 0.28]:
			E.placa("vidrio", f[1] * 0.555 + f[0] * t + Y * 1.76, f[0], f[1], 0.12, 0.14, 0.03, Estilo.NEGRO)
	E.bandera(Vector3(-0.02, 2.92, -0.02), 0.36)
	M.sacos(Vector3(0.70, 0, 0.30), 0.10)
	P.barril(Vector3(0.30, 0, 0.72), 0.07, 0.18)
	_matas([Vector2(-0.78, 0.30), Vector2(0.78, -0.40), Vector2(-0.34, 0.80)])


## Torre del tambor Song: basamento de ladrillo ataluzado con paso en arco y pabellón rojo de doble alero gris.
func _torre_china_3() -> void:
	T.alto_muro = 1.6
	T.alto_techo = 2.7
	var c := Vector3(-0.02, 0, -0.02)
	var gris := [Color(0.50, 0.49, 0.46), Color(0.45, 0.44, 0.41), Color(0.55, 0.54, 0.50)]
	T.parte("muro")
	for f in 13: # talud
		var r := 0.60 - f * 0.0105
		var y := f * 0.088
		T.caja("ladrillo", c + Vector3(-r, y, -r), c + Vector3(r, y + 0.088, r), (gris[0] as Color) * 0.72)
		T.aparejo("ladrillo", c + Vector3(-r, y, r), X, Z, r * 2, 0.088, 0.044, 0.105, gris, 0.008, 0.08)
		T.aparejo("ladrillo", c + Vector3(r, y, r), -Z, X, r * 2, 0.088, 0.044, 0.105, gris, 0.008, 0.08)
	var h := 13 * 0.088
	T.caja("piedra", c + Vector3(-0.53, h, -0.53), c + Vector3(0.53, h + 0.04, 0.53), Color(0.60, 0.57, 0.50))
	for i in 6: # merlones
		var t := -0.46 + i * 0.184
		T.caja("ladrillo", c + Vector3(t - 0.055, h + 0.04, 0.46), c + Vector3(t + 0.055, h + 0.16, 0.52), gris[i % 3])
		T.caja("ladrillo", c + Vector3(0.46, h + 0.04, t - 0.055), c + Vector3(0.52, h + 0.16, t + 0.055), gris[i % 3])
	E.cuerpo(c + Vector3(-0.32, h + 0.04, -0.32), c + Vector3(0.32, h + 0.48, 0.32))
	E.curva(c + Vector3(-0.32, h + 0.46, -0.32), c + Vector3(0.32, h + 0.46, 0.32), 0.17, 0.16, 0.08, 0.07)
	E.faldones(c + Vector3(-0.32, h + 0.46, -0.32), c + Vector3(0.32, h + 0.46, 0.32), 0.17, 0.10, 0.16)
	E.recta()
	T.parte("muro")
	E.cuerpo(c + Vector3(-0.23, h + 0.60, -0.23), c + Vector3(0.23, h + 0.82, 0.23))
	E.curva(c + Vector3(-0.23, h + 0.82, -0.23), c + Vector3(0.23, h + 0.82, 0.23), 0.42, 0.15, 0.14, 0.08)
	E.piramide(c + Vector3(-0.23, h + 0.82, -0.23), c + Vector3(0.23, h + 0.82, 0.23), 0.42, 0.15)
	E.recta()
	T.parte("detalle")
	T.torno("oro", Transform3D(Basis(), c + Y * (h + 1.22)), [[0.0, 0.04, 0.04], [0.05, 0.05, 0.05], [0.11, 0.015, 0.015], [0.17, 0.004, 0.004]], Estilo.ORO, 10)
	for s: float in [-0.17, 0.17]:
		E.ventana(c + Vector3(s, h + 0.24, 0.325), X, Z, 0.13, 0.20)
		E.ventana(c + Vector3(0.325, h + 0.24, s), -Z, X, 0.13, 0.20)
	E.puerta(c + Vector3(0, h + 0.04, 0.33), X, Z, 0.14, 0.30)
	E.arco(c + Vector3(0, 0, 0.605), X, Z, 0.30, 0.56, Piezas.EQUIPO, false, "equipo", Color(0.62, 0.59, 0.52))
	E.placa("vidrio", c + Vector3(0, 0.26, 0.60), X, Z, 0.010, 0.50, 0.04, Estilo.NEGRO)
	for s: float in [-0.36, 0.36]:
		E.tapiz(c + Vector3(s, 0.96, 0.53), X, Z, 0.12, 0.50)
	E.tapiz(c + Vector3(0.53, 0.96, 0.0), -Z, X, 0.15, 0.54)
	for s: float in [-0.30, 0.30]:
		E.farol(c + Vector3(s, h + 0.34, 0.44), 0.036)
	E.armero(Vector3(0.74, 0, 0.30), -Z, X, 0.34)
	P.barril(Vector3(-0.50, 0, 0.74), 0.07, 0.18)
	_matas([Vector2(-0.78, 0.40), Vector2(0.80, -0.50), Vector2(0.50, 0.80)])


## Atalaya samurái: basamento de piedra en curva, cuerpo de tabla y cal, y piso de guardia con barandilla y cubierta de corteza.
func _torre_japon_3() -> void:
	T.alto_muro = 1.9
	T.alto_techo = 2.8
	var c := Vector3(-0.02, 0, -0.02)
	T.parte("muro")
	for f in 8:
		var r := 0.62 - 0.17 * sqrt(f / 7.0)
		T.caja("piedra", c + Vector3(-r, f * 0.09, -r), c + Vector3(r, f * 0.09 + 0.09, r), (Piezas.PIEDRA[1] as Color) * 0.65)
		T.aparejo("piedra", c + Vector3(-r, f * 0.09, r), X, Z, r * 2, 0.09, 0.09, 0.16, Piezas.PIEDRA, 0.022)
		T.aparejo("piedra", c + Vector3(r, f * 0.09, r), -Z, X, r * 2, 0.09, 0.09, 0.16, Piezas.PIEDRA, 0.022)
	E.S.muro = "edo"
	E.cuerpo(c + Vector3(-0.38, 0.72, -0.38), c + Vector3(0.38, 1.40, 0.38))
	E.S.muro = "columnas"
	T.caja("madera", c + Vector3(-0.50, 1.40, -0.50), c + Vector3(0.50, 1.45, 0.50), Color(0.44, 0.29, 0.18))
	T.parte("detalle")
	for i in 7:
		var t := -0.48 + i * 0.16
		T.viga(c + Vector3(t, 1.30, 0.38), c + Vector3(t, 1.40, 0.49), 0.026, E.S.marco)
		T.viga(c + Vector3(0.38, 1.30, t), c + Vector3(0.49, 1.40, t), 0.026, E.S.marco)
		T.viga(c + Vector3(t, 1.45, 0.48), c + Vector3(t, 1.61, 0.48), 0.020, E.S.marco)
		T.viga(c + Vector3(0.48, 1.45, t), c + Vector3(0.48, 1.61, t), 0.020, E.S.marco)
	for y: float in [1.53, 1.61]:
		T.viga(c + Vector3(-0.50, y, 0.48), c + Vector3(0.50, y, 0.48), 0.022, E.S.marco)
		T.viga(c + Vector3(0.48, y, 0.50), c + Vector3(0.48, y, -0.50), 0.022, E.S.marco)
	T.parte("muro")
	E.cuerpo(c + Vector3(-0.32, 1.45, -0.32), c + Vector3(0.32, 1.90, 0.32))
	E.cubierta(c + Vector3(-0.32, 1.90, -0.32), c + Vector3(0.32, 1.90, 0.32), X, 0.56)
	T.parte("detalle")
	for s: float in [-0.17, 0.17]:
		E.ventana(c + Vector3(s, 1.70, 0.325), X, Z, 0.14, 0.20)
		E.ventana(c + Vector3(0.325, 1.70, s), -Z, X, 0.14, 0.20)
		E.placa("vidrio", c + Vector3(s, 1.20, 0.39), X, Z, 0.12, 0.09, 0.02, Estilo.NEGRO)
	E.tapiz(c + Vector3(0, 1.60, 0.50), X, Z, 0.22, 0.52)
	E.tapiz(c + Vector3(0.50, 1.60, 0), -Z, X, 0.22, 0.52)
	E.puerta(c + Vector3(-0.10, 0.0, 0.625), X, Z, 0.24, 0.38)
	E.bandera(Vector3(-0.72, 0, 0.60), 1.0)
	E.bandera(Vector3(0.66, 0, -0.70), 1.0)
	E.armero(Vector3(0.76, 0, 0.26), -Z, X, 0.34)
	P.barril(Vector3(0.40, 0, 0.76), 0.07, 0.17)
	_matas([Vector2(-0.80, 0.28), Vector2(0.82, -0.40), Vector2(0.10, 0.84)])


## Torre rus de troncos en ocho caras sobre zócalo de piedra, con cadalso volado y chapitel de tablillas.
func _torre_rus_3() -> void:
	T.alto_muro = 2.0
	T.alto_techo = 3.1
	var c := Vector3(-0.02, 0, -0.02)
	T.parte("cimiento")
	T.cilindro("piedra", c, 0.60, 0.56, 0.05, (Piezas.PIEDRA[1] as Color) * 0.8, 8, true)
	E.rollo(c + Y * 0.03, 0.52, 0.50, 0.24, Piezas.PIEDRA)
	T.parte("muro")
	for q: Array in [[0.46, 0.26, 17], [0.58, 1.66, 4]]: # caña y cadalso
		var r: float = q[0]
		T.cilindro("madera", c + Y * float(q[1]), r, r, int(q[2]) * 0.084, (E.S.muro_c[0] as Color) * 0.55, 8)
		for f in int(q[2]):
			for i in 8:
				var g := TAU * (i + 0.5) / 8
				var n := Vector3(cos(g), 0, sin(g))
				if n.x + n.z < -0.4:
					continue
				var v := Vector3(-n.z, 0, n.x) * r * 0.42
				var p := c + n * r * 0.93 + Y * (float(q[1]) + 0.04 + f * 0.084)
				T.miembro("madera", p - v, p + v, 0.047, 0.044, T.tono(E.S.muro_c[f % 3], 0.13))
	T.parte("detalle")
	for i in 16: # jabalcones y suelo del cadalso
		var g := TAU * i / 16
		var n := Vector3(cos(g), 0, sin(g))
		T.viga(c + n * 0.44 + Y * 1.44, c + n * 0.58 + Y * 1.64, 0.038, Piezas.TABLA)
	T.parte("techo")
	T.cilindro("madera", c + Y * 2.0, 0.70, 0.02, 0.98, (E.S.techo_c[1] as Color) * 0.7, 8)
	T.cono_paja(c + Y * 2.0, 0.72, 1.0, E.S.techo_c, 13, Callable(), "madera")
	T.parte("detalle")
	for g: float in [0.393, 1.178, 1.963, -0.393]:
		var n := Vector3(cos(g), 0, sin(g))
		var u := Vector3(n.z, 0, -n.x)
		E.placa("vidrio", c + n * 0.565 + Y * 1.86, u, n, 0.16, 0.12, 0.03, Estilo.NEGRO)
		E.placa("vidrio", c + n * 0.46 + Y * 1.10, u, n, 0.05, 0.18, 0.03, Estilo.NEGRO)
	for g: float in [0.393, 1.178]:
		var n := Vector3(cos(g), 0, sin(g))
		E.tapiz(c + n * 0.60 + Y * 1.76, Vector3(n.z, 0, -n.x), n, 0.17, 0.44)
	var n := Vector3(cos(1.178), 0, sin(1.178))
	E.puerta(c + n * 0.475 + Y * 0.05, Vector3(n.z, 0, -n.x), n, 0.22, 0.40)
	E.bandera(c + Y * 2.94, 0.36)
	M.sacos(Vector3(0.72, 0, 0.26), 0.10)
	P.lena(Vector3(-0.40, 0, 0.72), 3, 0.24)
	P.barril(Vector3(0.40, 0, 0.66), 0.07, 0.18)
	_matas([Vector2(-0.78, 0.30), Vector2(0.78, -0.40), Vector2(0.0, 0.84)])


## Torreón cuadrado con cadalso de madera, almenas y escalera de acceso.
func _torreon() -> void:
	T.alto_muro = 2.0
	T.alto_techo = 2.6
	T.parte("cimiento")
	T.caja("piedra", Vector3(-0.72, 0, -0.72), Vector3(0.66, 0.05, 0.66), Piezas.PIEDRA[1] * 0.85)
	E.zocalo(Vector3(-0.62, 0.04, -0.62), Vector3(0.56, 0.04, 0.56), 0.16)
	T.parte("muro")
	E.cuerpo(Vector3(-0.56, 0.04, -0.56), Vector3(0.50, 2.05, 0.50))
	for q: Vector2 in [Vector2(-0.56, 0.50), Vector2(0.50, 0.50), Vector2(0.50, -0.56)]: # contrafuertes de esquina
		T.caja("piedra", Vector3(q.x - 0.07, 0.04, q.y - 0.07), Vector3(q.x + 0.07, 2.0, q.y + 0.07), Piezas.PIEDRA[1])
		T.aparejo("piedra", Vector3(q.x - 0.07, 0.04, q.y + 0.07), X, Z, 0.14, 1.96, 0.10, 0.14, [Piezas.PIEDRA[2], Piezas.PIEDRA[0]], 0.012, 0.1)
		T.aparejo("piedra", Vector3(q.x + 0.07, 0.04, q.y + 0.07), -Z, X, 0.14, 1.96, 0.10, 0.14, [Piezas.PIEDRA[2], Piezas.PIEDRA[0]], 0.012, 0.1)
	T.parte("detalle")
	E.almenas(Vector3(-0.56, 2.05, -0.56), Vector3(0.50, 2.05, 0.50), 0.17, 0.08)
	E.puerta(Vector3(-0.03, 0.05, 0.515), X, Z, 0.24, 0.40)
	for y: float in [0.95, 1.50]:
		E.ventana(Vector3(-0.03, y, 0.515), X, Z, 0.12, 0.24)
		E.ventana(Vector3(0.515, y, -0.03), -Z, X, 0.12, 0.24)
	E.tapiz(Vector3(-0.32, 1.84, 0.515), X, Z, 0.17, 0.52)
	E.tapiz(Vector3(0.515, 1.84, 0.26), -Z, X, 0.17, 0.52)
	# atalaya de madera sobre la azotea
	T.parte("techo")
	for q: Vector2 in [Vector2(-0.30, -0.30), Vector2(0.24, -0.30), Vector2(0.24, 0.24), Vector2(-0.30, 0.24)]:
		T.viga(Vector3(q.x, 2.05, q.y), Vector3(q.x, 2.46, q.y), 0.045, Piezas.TABLA)
	E.piramide(Vector3(-0.32, 2.44, -0.32), Vector3(0.26, 2.44, 0.26), 0.38, 0.08, true)
	T.parte("detalle")
	E.bandera(Vector3(-0.03, 2.80, -0.03), 0.42)
	M.sacos(Vector3(0.74, 0, 0.30), 0.10)
	P.barril(Vector3(0.36, 0, 0.74), 0.07, 0.18)
	E.caja(Vector3(0.18, 0, 0.78))
	_matas([Vector2(-0.80, 0.30), Vector2(0.80, -0.50), Vector2(-0.40, 0.84)])


## Fuerte artillero: dos tambores bajos y anchos con troneras y cañones, y torre de vigía.
func _baluarte() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.2
	var ped := [Color(0.62, 0.56, 0.45), Color(0.55, 0.50, 0.41), Color(0.66, 0.60, 0.48)]
	T.parte("cimiento")
	T.cilindro("piedra", Vector3.ZERO, 0.88, 0.84, 0.08, ped[1], 28, true)
	T.parte("muro")
	E.rollo(Y * 0.08, 0.78, 0.74, 0.78, ped, "piedra", 0.085, 0.17)
	T.parte("detalle")
	_parapeto(Y * 0.86, 0.75, ped)
	for a: float in [0.30, 0.785, 1.27, 1.75, -0.20]:
		var d := Vector3(cos(a), 0, sin(a))
		_tronera(d * 0.765 + Y * 0.52, d)
	T.parte("muro")
	E.rollo(Y * 0.86, 0.46, 0.44, 0.92, ped, "piedra", 0.085, 0.15)
	T.parte("detalle")
	_parapeto(Y * 1.78, 0.45, ped)
	for a: float in [0.35, 1.22]:
		var d := Vector3(cos(a), 0, sin(a))
		_tronera(d * 0.455 + Y * 1.40, d)
	for a: float in [0.10, 0.785, 1.47]:
		var d := Vector3(cos(a), 0, sin(a))
		M.canon(d * 0.60 + Y * 0.88, a, 0.72)
	var f := Vector3(cos(0.785), 0, sin(0.785))
	E.tapiz(f * 0.465 + Y * 1.70, Vector3(f.z, 0, -f.x), f, 0.20, 0.42)
	E.puerta(f * 0.775 + Y * 0.04, Vector3(f.z, 0, -f.x), f, 0.22, 0.36)
	T.cilindro("piedra", Vector3(-0.08, 1.78, -0.08), 0.15, 0.15, 0.40, ped[0], 14, true)
	T.torno("acero", Transform3D(Basis(), Vector3(-0.08, 2.18, -0.08)), [[0.0, 0.19, 0.19], [0.06, 0.18, 0.18], [0.14, 0.11, 0.11], [0.19, 0.03, 0.03], [0.26, 0.004, 0.004]], Color(0.30, 0.38, 0.36), 16)
	E.bandera(Vector3(-0.08, 2.40, -0.08), 0.40)


func _parapeto(c: Vector3, r: float, ped: Array) -> void:
	T.cilindro("piedra", c - Y * 0.04, r + 0.02, r + 0.045, 0.05, ped[2], 28)
	T.cilindro("piedra", c + Y * 0.005, r + 0.02, r + 0.02, 0.008, (ped[1] as Color) * 0.8, 28)
	for i in 12:
		var a := TAU * i / 12 + 0.1
		for k in 3: # merlones curvos y anchos
			var b := a + (k - 1) * 0.10
			var d := Vector3(cos(b), 0, sin(b))
			T.bloque("piedra", Transform3D(Basis(Vector3(-d.z, 0, d.x), Y, -d), c + d * (r - 0.01) + Y * 0.075), Vector3(r * 0.115, 0.13, 0.09), T.tono(ped[i % 3], 0.05), 0.0, 0.02)


func _tronera(p: Vector3, d: Vector3) -> void:
	var u := Vector3(d.z, 0, -d.x)
	T.bloque("piedra", Transform3D(_base(u), p), Vector3(0.19, 0.16, 0.03), Color(0.72, 0.66, 0.54))
	T.bloque("vidrio", Transform3D(_base(u), p + d * 0.004), Vector3(0.12, 0.08, 0.03), Estilo.NEGRO)


## Torre Martello: tronco de cono de ladrillo revocado con un gran cañón giratorio en la azotea.
func _martello() -> void:
	T.alto_muro = 1.5
	T.alto_techo = 2.2
	var c := Vector3(-0.04, 0, -0.04)
	T.parte("cimiento")
	T.cilindro("piedra", c, 0.80, 0.78, 0.08, Piezas.PIEDRA[1], 28, true)
	T.parte("muro")
	E.rollo(c + Y * 0.08, 0.72, 0.58, 1.38, E.S.muro_c, "ladrillo", 0.046, 0.105)
	T.parte("detalle")
	for q: Vector2 in [Vector2(0.52, 0.672), Vector2(1.40, 0.585)]:
		T.cilindro("cal", c + Y * q.x, q.y + 0.03, q.y + 0.028, 0.06, Color(0.74, 0.68, 0.56), 28)
	T.cilindro("cal", c + Y * 1.46, 0.63, 0.63, 0.13, Color(0.74, 0.68, 0.56), 28)
	T.cilindro("piedra", c + Y * 1.591, 0.56, 0.56, 0.004, Color(0.30, 0.28, 0.26), 28)
	var f := Vector3(cos(0.785), 0, sin(0.785))
	var u := Vector3(f.z, 0, -f.x)
	E.puerta(c + f * 0.715 + Y * 0.05, u, f, 0.22, 0.38)
	for a: float in [0.15, 1.42]:
		var d := Vector3(cos(a), 0, sin(a))
		E.ventana(c + d * 0.645 + Y * 0.92, Vector3(d.z, 0, -d.x), d, 0.15, 0.22)
	E.tapiz(c + f * 0.625 + Y * 1.32, u, f, 0.24, 0.42)
	# cañón sobre plataforma giratoria
	T.cilindro("acero", c + Y * 1.595, 0.30, 0.30, 0.05, Color(0.22, 0.22, 0.23), 24)
	T.bloque("madera", Transform3D(Basis(Y, -0.6), c + Y * 1.70), Vector3(0.46, 0.10, 0.20), Piezas.TABLA, 0.0, 0.01)
	var d := Vector3(cos(0.6), 0, sin(0.6))
	T.miembro("acero", c - d * 0.22 + Y * 1.82, c + d * 0.62 + Y * 1.90, 0.095, 0.055, Color(0.16, 0.17, 0.18))
	T.miembro("acero", c + d * 0.58 + Y * 1.897, c + d * 0.63 + Y * 1.90, 0.068, 0.066, Color(0.16, 0.17, 0.18))
	T.bola("vidrio", Transform3D(Basis(), c + d * 0.692 + Y * 1.906), Vector3.ONE * 0.036, Color(0.02, 0.02, 0.02), 8)
	E.bandera(c + Vector3(-0.38, 1.59, -0.10), 0.72)
	for i in 6:
		T.bola("acero", Transform3D(Basis(), Vector3(0.62 + (i % 3) * 0.075 - (i / 3) * -0.035, 0.035 + (i / 3) * 0.055, 0.60)), Vector3.ONE * 0.036, Color(0.13, 0.13, 0.14), 8)
	P.barril(Vector3(-0.50, 0, 0.76), 0.07, 0.18)
	_matas([Vector2(-0.84, 0.30), Vector2(0.84, -0.40), Vector2(0.10, 0.90)])


## Torre de vigilancia moderna: fuste de hormigón, cabina acristalada, radar y ametralladora.
func _control() -> void:
	T.alto_muro = 1.7
	T.alto_techo = 2.5
	E.solar(Vector3(-0.92, 0, -0.92), Vector3(0.92, 0, 0.92))
	T.parte("muro")
	var g := Color(0.70, 0.69, 0.66)
	T.caja("cal", Vector3(-0.34, 0.03, -0.34), Vector3(0.26, 1.62, 0.26), g)
	for q: Vector2 in [Vector2(-0.34, 0.26), Vector2(0.26, 0.26), Vector2(0.26, -0.34)]:
		T.caja("cal", Vector3(q.x - 0.06, 0.03, q.y - 0.06), Vector3(q.x + 0.06, 1.66, q.y + 0.06), g * 1.12)
	T.caja("cal", Vector3(0.26, 0.03, -0.80), Vector3(0.82, 0.50, 0.10), Color(0.80, 0.79, 0.76))
	E.azotea(Vector3(0.26, 0.50, -0.80), Vector3(0.82, 0.50, 0.10))
	T.parte("detalle")
	for i in 5:
		T.caja("vidrio", Vector3(-0.12, 0.62 + i * 0.19, 0.258), Vector3(0.04, 0.75 + i * 0.19, 0.268), Color(0.14, 0.22, 0.28))
		T.caja("vidrio", Vector3(0.258, 0.62 + i * 0.19, -0.12), Vector3(0.268, 0.75 + i * 0.19, 0.04), Color(0.14, 0.22, 0.28))
	E.puerta(Vector3(0.54, 0.03, 0.11), X, Z, 0.22, 0.34)
	E.ventanas(Vector3(0.83, 0.30, 0.08), -Z, X, 0.84, 3, 0.13, 0.17)
	# cabina
	T.parte("techo")
	T.caja("cal", Vector3(-0.56, 1.64, -0.56), Vector3(0.48, 1.74, 0.48), g * 1.15)
	T.caja("equipo", Vector3(-0.565, 1.665, -0.565), Vector3(0.485, 1.715, 0.485), Piezas.EQUIPO)
	T.caja("vidrio", Vector3(-0.44, 1.74, -0.44), Vector3(0.36, 2.02, 0.36), Color(0.13, 0.24, 0.30))
	T.parte("detalle")
	for i in 7:
		var k := i / 6.0
		T.viga(Vector3(lerpf(-0.44, 0.36, k), 1.74, 0.365), Vector3(lerpf(-0.44, 0.36, k), 2.02, 0.365), 0.018, Color(0.80, 0.80, 0.78), "acero")
		T.viga(Vector3(0.365, 1.74, lerpf(-0.44, 0.36, k)), Vector3(0.365, 2.02, lerpf(-0.44, 0.36, k)), 0.018, Color(0.80, 0.80, 0.78), "acero")
	T.parte("techo")
	T.caja("acero", Vector3(-0.50, 2.02, -0.50), Vector3(0.42, 2.08, 0.42), Color(0.34, 0.37, 0.40))
	T.parte("detalle")
	for i in 9: # barandilla
		var k := i / 8.0
		for q: Vector3 in [Vector3(lerpf(-0.54, 0.46, k), 1.74, 0.46), Vector3(0.46, 1.74, lerpf(-0.54, 0.46, k))]:
			T.viga(q, q + Y * 0.13, 0.012, AMARILLO, "acero")
	T.viga(Vector3(-0.54, 1.87, 0.46), Vector3(0.46, 1.87, 0.46), 0.014, AMARILLO, "acero")
	T.viga(Vector3(0.46, 1.87, -0.54), Vector3(0.46, 1.87, 0.46), 0.014, AMARILLO, "acero")
	# radar y antena
	T.viga(Vector3(-0.12, 2.08, -0.12), Vector3(-0.12, 2.26, -0.12), 0.05, Color(0.5, 0.52, 0.54), "acero")
	T.bloque("acero", Transform3D(Basis(Y, 0.5) * Basis(X, -0.25), Vector3(-0.12, 2.34, -0.10)), Vector3(0.52, 0.17, 0.05), Color(0.78, 0.79, 0.80), 0.0, 0.0)
	T.viga(Vector3(0.24, 2.08, -0.34), Vector3(0.24, 2.80, -0.34), 0.016, Color(0.75, 0.75, 0.75), "acero")
	T.bloque("luz", Transform3D(Basis(), Vector3(0.24, 2.82, -0.34)), Vector3.ONE * 0.035, Color(1.0, 0.15, 0.08))
	# ametralladora en la azotea baja, sacos terreros
	for i in 3:
		M.sacos(Vector3(-0.62 + i * 0.22, 0.03, 0.66), 0.11)
	M.bidon(Vector3(-0.70, 0.03, 0.10), Color(0.30, 0.34, 0.20))
	M.bidon(Vector3(-0.66, 0.03, 0.26), Color(0.55, 0.12, 0.08))
	E.farola(Vector3(0.80, 0, 0.72))


## Torre mongola: plataforma de guardia de troncos sobre base de tierra, con yurta arriba, estandarte y fuego de señales.
func _torre_mongolia_3() -> void:
	T.alto_muro = 1.5
	T.alto_techo = 2.5
	var c := Vector3(-0.02, 0, -0.02)
	T.parte("cimiento")
	for i in 4:
		var r := 0.64 - i * 0.045
		T.caja("piedra", c + Vector3(-r, i * 0.13, -r), c + Vector3(r, i * 0.13 + 0.13, r), Color(0.58, 0.48, 0.33))
		T.aparejo("piedra", c + Vector3(-r, i * 0.13, r), X, Z, r * 2, 0.13, 0.13, 0.24, Piezas.PIEDRA, 0.022)
		T.aparejo("piedra", c + Vector3(r, i * 0.13, r), -Z, X, r * 2, 0.13, 0.13, 0.24, Piezas.PIEDRA, 0.022)
	T.parte("muro")
	for x: float in [-0.36, 0.0, 0.36]:
		for z: float in [-0.36, 0.0, 0.36]:
			T.cilindro("madera", c + Vector3(x, 0.50, z), 0.042, 0.038, 0.72, Color(0.44, 0.29, 0.18), 9)
	for g: Array in [[c + Vector3(-0.36, 0.52, 0.38), X], [c + Vector3(0.38, 0.52, 0.36), -Z]]:
		for i in 2:
			var o: Vector3 = g[0] + (g[1] as Vector3) * 0.36 * i
			T.viga(o, o + (g[1] as Vector3) * 0.36 + Y * 0.66, 0.030, Color(0.38, 0.24, 0.15))
			T.viga(o + Y * 0.66, o + (g[1] as Vector3) * 0.36, 0.030, Color(0.38, 0.24, 0.15))
	T.caja("madera", c + Vector3(-0.52, 1.20, -0.52), c + Vector3(0.52, 1.28, 0.52), Color(0.44, 0.28, 0.17))
	T.caja("equipo", c + Vector3(-0.525, 1.215, 0.52), c + Vector3(0.532, 1.265, 0.532), Piezas.EQUIPO)
	T.caja("equipo", c + Vector3(0.52, 1.215, -0.52), c + Vector3(0.532, 1.265, 0.532), Piezas.EQUIPO)
	for i in 8: # parapeto de tablas y escudos
		var t := -0.46 + i * 0.131
		for g: Array in [[c + Vector3(t, 1.28, 0.49), X, Z], [c + Vector3(0.49, 1.28, t), -Z, X]]:
			E.placa("madera", (g[0] as Vector3) + Y * 0.10, g[1], g[2], 0.115, 0.20 + 0.02 * (i % 2), 0.03, T.tono(Color(0.50, 0.34, 0.21), 0.08))
			if i % 3 == 1:
				P.escudo((g[0] as Vector3) + Y * 0.11 + (g[2] as Vector3) * 0.03, g[2], 0.075)
	E.ger(c + Y * 1.28, 0.36, PI / 4)
	T.parte("detalle")
	for s: float in [-0.055, 0.055]: # escala
		T.viga(c + Vector3(-0.20 + s, 0.48, 0.62), c + Vector3(-0.20 + s, 1.34, 0.52), 0.024, Piezas.TABLA * 1.3)
	for i in 8:
		T.viga(c + Vector3(-0.255, 0.54 + i * 0.10, 0.615 - i * 0.012), c + Vector3(-0.145, 0.54 + i * 0.10, 0.615 - i * 0.012), 0.018, Piezas.TABLA * 1.5)
	E.bandera(c + Vector3(-0.44, 1.28, 0.44), 0.86)
	T.viga(Vector3(0.74, 0, 0.44), Vector3(0.74, 1.0, 0.44), 0.024, Color(0.40, 0.20, 0.11)) # estandarte de crines
	T.cilindro("oro", Vector3(0.74, 0.90, 0.44), 0.05, 0.05, 0.018, Estilo.ORO, 10)
	for i in 10:
		var d := Vector3(cos(i * 0.628), 0, sin(i * 0.628))
		T.miembro("tela", Vector3(0.74, 0.905, 0.44) + d * 0.046, Vector3(0.74, 0.72, 0.44) + d * 0.066, 0.017, 0.007, T.tono(Color(0.92, 0.90, 0.84), 0.07))
	P.hoguera(Vector3(0.40, 0, 0.78), 0.09)
	E.armero(Vector3(-0.60, 0, 0.76), X, Z, 0.34)
	_matas([Vector2(-0.84, 0.30), Vector2(0.84, -0.40), Vector2(0.08, 0.86)])


## Torre selyúcida: fuste de sillar con contrafuertes redondos, franjas de azulejo, matacanes y remate cónico.
func _torre_otomanos_3() -> void:
	T.alto_muro = 1.8
	T.alto_techo = 2.7
	var p: Color = E.S.muro_c[0]
	var c := Vector3(-0.02, 0, -0.02)
	T.parte("muro")
	E.rollo(c, 0.60, 0.52, 0.36, Piezas.PIEDRA)
	T.cilindro("piedra", c, 0.57, 0.50, 0.36, Piezas.PIEDRA[1], 24)
	T.cilindro("piedra", c + Y * 0.36, 0.40, 0.37, 1.24, p, 24, true)
	for i in 12: # aristas del fuste
		var a := TAU * i / 12
		var d := Vector3(cos(a), 0, sin(a))
		T.cilindro("piedra", c + d * 0.385 + Y * 0.36, 0.060, 0.056, 1.16, T.tono(p, 0.05), 8, true)
	for y: float in [0.86, 1.36]:
		T.cilindro("cal", c + Y * y, 0.452, 0.448, 0.10, E.S.friso, 24)
		for i in 28:
			var a := TAU * i / 28
			var d := Vector3(cos(a), 0, sin(a))
			E.placa("cal", c + d * 0.45 + Y * (y + 0.05), Vector3(d.z, 0, -d.x), d, 0.040, 0.050, 0.014, Color(0.90, 0.85, 0.72))
	T.cilindro("piedra", c + Y * 1.52, 0.42, 0.54, 0.14, p * 0.92, 24)
	T.cilindro("piedra", c + Y * 1.66, 0.54, 0.54, 0.10, p * 1.05, 24)
	for i in 16:
		var a := TAU * i / 16
		var d := Vector3(cos(a), 0, sin(a))
		T.bloque("piedra", Transform3D(Basis(Vector3(d.z, 0, -d.x), Y, d), c + d * 0.505 + Y * 1.82), Vector3(0.12, 0.13, 0.06), T.tono(p * 1.05, 0.04), 0.006)
	T.cilindro("piedra", c + Y * 1.70, 0.30, 0.29, 0.38, p, 12, true)
	T.parte("techo")
	T.cilindro("teja", c + Y * 2.08, 0.36, 0.012, 0.52, E.S.cupula_c, 12)
	T.parte("detalle")
	T.viga(c + Y * 2.56, c + Y * 2.74, 0.016, Estilo.ORO, "oro")
	T.bola("oro", Transform3D(Basis(), c + Y * 2.64), Vector3.ONE * 0.026, Estilo.ORO, 8)
	E.arco(c + Vector3(-0.0, 0.0, 0.53), X, Z, 0.26, 0.52, Estilo.NEGRO, true, "vidrio", E.S.friso)
	E.puerta(c + Vector3(-0.0, 0.0, 0.56), X, Z, 0.18, 0.36)
	for g: float in [0.05, PI / 4, PI / 2 - 0.05]:
		var d := Vector3(cos(g), 0, sin(g))
		var u := Vector3(d.z, 0, -d.x)
		E.placa("vidrio", c + d * 0.445 + Y * 1.16, u, d, 0.05, 0.17, 0.02, Estilo.NEGRO)
	E.tapiz(c + Vector3(0.0, 1.62, 0.55), X, Z, 0.20, 0.46)
	E.tapiz(c + Vector3(0.55, 1.62, 0.0), -Z, X, 0.20, 0.46)
	E.bandera(Vector3(-0.72, 0, 0.58), 1.0)
	E.bandera(Vector3(0.70, 0, -0.62), 1.0)
	E.armero(Vector3(0.76, 0, 0.30), -Z, X, 0.34)
	E.cipres(Vector3(-0.76, 0, -0.30), 0.70)
	P.barril(Vector3(0.44, 0, 0.74), 0.07, 0.17)
	_matas([Vector2(-0.84, 0.14), Vector2(0.84, -0.20), Vector2(0.10, 0.88)])
