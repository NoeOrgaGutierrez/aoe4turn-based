extends RefCounted
## Granja (desde la edad 2): campo de 3×3 casillas, llano para que se vea a los aldeanos que lo trabajan.
## La hoja `_cultivo` tiene cuatro etapas: sembrada, creciendo, lista y agotada.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const Maquinas := preload("res://art/codigo/3d/maquinas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const TIERRA := Color(0.25, 0.165, 0.10)
var T: Taller
var P: Piezas
var E: Estilo
var M: Maquinas
var etapa := 2


func hojas() -> Dictionary:
	var o := {"tamano": Vector2i(192, 112), "ancla": Vector2i(96, 64)}
	var r := Estilo.hojas("farm", o, 2)
	for k: String in r.keys():
		r[k + "_cultivo"] = o.merged({"etapas": true, "mascara": true, "danos": false})
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	M = Maquinas.new(T, P, E.edad)
	T.alto_muro = 0.3
	T.alto_techo = 0.6
	etapa = T.etapa if clave.ends_with("_cultivo") else 2
	call(["_celta", "_franjas", "_cercado", "_surcos", "_moderna"][E.edad - 2])
	T.parte("detalle")


## Bancal labrado con surcos a lo largo de `eje` y su cultivo: "trigo", "verde", "col" o "barbecho".
func _bancal(a: Vector3, b: Vector3, eje: Vector3, cultivo: String, paso := 0.105) -> void:
	T.parte("cimiento")
	T.caja("tierra", a, Vector3(b.x, 0.022, b.z), TIERRA * 0.8, 0.006)
	var v := Z if eje == X else X
	var ancho := (b - a).dot(v)
	var largo := (b - a).dot(eje)
	var n := int(ancho / paso)
	for i in n:
		var o := a + v * ancho * (i + 0.5) / n + Y * 0.022
		var trozos := int(largo / 0.16)
		for k in trozos:
			T.bloque("tierra", Transform3D(Basis(eje, Y, eje.cross(Y)), o + eje * largo * (k + 0.5) / trozos + Y * 0.008), Vector3(largo / trozos * 1.04, 0.030, ancho / n * 0.62), T.tono(TIERRA * (1.25 if cultivo != "barbecho" else 1.0), 0.10), 0.006, 0.010)
		if cultivo == "barbecho":
			continue
		T.parte("detalle")
		var cada := 0.115 if cultivo == "col" else 0.034
		var q := 0.04
		while q < largo - 0.03:
			_planta(o + eje * (q + T.rng.randf_range(-0.008, 0.008)) + v * T.rng.randf_range(-0.014, 0.014) + Y * 0.02, cultivo)
			q += cada
		T.parte("cimiento")


func _planta(p: Vector3, cultivo: String) -> void:
	var r := T.rng
	if etapa == 3: # rastrojo
		if r.randf() < 0.45:
			var h := r.randf_range(0.02, 0.045)
			T.lamina([p - X * 0.008, p + X * 0.008, p + Vector3(0.004, h, 0.004)], Y, T.tono(Color(0.52, 0.40, 0.20), 0.16))
		return
	if etapa == 0: # brotes sueltos
		if r.randf() < 0.28:
			T.lamina([p - X * 0.010, p + X * 0.010, p + Y * 0.030], Y, T.tono(Color(0.34, 0.50, 0.14), 0.15))
		return
	if cultivo == "col":
		var c := Color(0.36, 0.50, 0.22) if etapa == 2 else Color(0.28, 0.44, 0.15)
		var g := 0.048 if etapa == 2 else 0.030
		for i in 7:
			var a := TAU * i / 7 + r.randf()
			var d := Vector3(cos(a), 0, sin(a))
			var u := Vector3(-d.z, 0, d.x)
			T.lamina([p, p + d * g * 0.7 + u * g * 0.5 + Y * g * 0.5, p + d * g * 1.15 + Y * g * 0.8, p + d * g * 0.7 - u * g * 0.5 + Y * g * 0.5], (Y + d * 0.4).normalized(), T.tono(c, 0.12))
		T.bola("fruta", Transform3D(Basis(), p + Y * g * 0.45), Vector3.ONE * g * 0.55, c * 1.15, 7)
		return
	var alto := 0.115 if etapa == 1 else 0.150
	if cultivo == "verde":
		alto *= 0.7
	for i in 4:
		var a := r.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var u := Vector3(-d.z, 0, d.x) * 0.009
		var h := alto * r.randf_range(0.75, 1.1)
		var maduro := etapa == 2 and cultivo == "trigo"
		var c := Color(0.62, 0.46, 0.18) if maduro else Color(0.30, 0.47, 0.13)
		var pie := p + d * 0.012
		var alta := pie + d * 0.022 + Y * h
		T.lamina([pie - u * 0.7, pie + u * 0.7, alta + u * 0.4, alta - u * 0.4], (Y + d * 0.35).normalized(), T.tono(c * 0.86, 0.14))
		if maduro: # espiga
			T.lamina([alta - u * 1.2 - Y * 0.03, alta + u * 1.2 - Y * 0.03, alta + u * 0.8 + d * 0.016 + Y * 0.018, alta - u * 0.8 + d * 0.016 + Y * 0.018], (Y + d * 0.35).normalized(), T.tono(Color(0.76, 0.59, 0.26), 0.10))


func _espantapajaros(p: Vector3) -> void:
	T.viga(p, p + Y * 0.34, 0.024, Piezas.TABLA)
	T.viga(p + Vector3(-0.13, 0.24, 0.02), p + Vector3(0.13, 0.24, -0.02), 0.020, Piezas.TABLA)
	T.torno("equipo", Transform3D(Basis(), p + Y * 0.12), [[0.0, 0.065, 0.05], [0.10, 0.045, 0.035], [0.14, 0.02, 0.02]], Piezas.EQUIPO, 9)
	for s: float in [-1.0, 1.0]:
		T.viga(p + Vector3(0.02 * s, 0.24, 0), p + Vector3(0.12 * s, 0.235, 0), 0.042, Piezas.EQUIPO, "equipo")
	T.bola("tela", Transform3D(Basis(), p + Y * 0.32), Vector3.ONE * 0.038, Color(0.72, 0.58, 0.36), 9)
	T.cilindro("paja", p + Y * 0.345, 0.07, 0.06, 0.01, Color(0.60, 0.46, 0.20), 10)
	T.cilindro("paja", p + Y * 0.355, 0.035, 0.02, 0.045, Color(0.60, 0.46, 0.20), 9)


func _seto(a: Vector3, b: Vector3, r := 0.075) -> void:
	var n := int(a.distance_to(b) / 0.085)
	for i in n + 1:
		T.mata(a.lerp(b, float(i) / n) + Y * r * 0.5, r * T.rng.randf_range(0.9, 1.15), T.tono(Color(0.20, 0.34, 0.10), 0.12), 40)


func _portillo(p: Vector3, u: Vector3, c: Color, mat := "madera") -> void:
	for q: float in [0.0, 0.34]:
		T.viga(p + u * q, p + u * q + Y * 0.24, 0.035, c, mat)
	for y: float in [0.06, 0.12, 0.19]:
		T.viga(p + Y * y, p + u * 0.34 + Y * y, 0.018, c, mat)
	T.viga(p + Y * 0.06, p + u * 0.34 + Y * 0.19, 0.015, c, mat)


func _gavilla(p: Vector3) -> void:
	T.torno("paja", Transform3D(Basis(), p), [[0.0, 0.055, 0.055], [0.07, 0.026, 0.026], [0.09, 0.028, 0.028], [0.16, 0.062, 0.062], [0.17, 0.002, 0.002]], T.tono(Color(0.74, 0.57, 0.24), 0.08), 11, 0.12)
	T.torno("equipo", Transform3D(Basis(), p + Y * 0.072), [[0.0, 0.030, 0.030], [0.016, 0.030, 0.030]], Piezas.EQUIPO, 9)


## Arado con su timón.
func _arado(p: Vector3) -> void:
	var c: Color = Piezas.TABLA if E.edad < 5 else Color(0.14, 0.30, 0.22)
	var m := "madera" if E.edad < 5 else "acero"
	T.viga(p + Vector3(-0.26, 0.10, 0), p + Vector3(0.18, 0.08, 0), 0.026, c, m)
	T.viga(p + Vector3(0.10, 0.02, 0), p + Vector3(0.32, 0.22, 0.04), 0.020, c, m)
	T.viga(p + Vector3(0.10, 0.02, 0), p + Vector3(0.32, 0.22, -0.04), 0.020, c, m)
	T.bloque("acero", Transform3D(Basis(Y, 0.4), p + Vector3(0.04, 0.045, 0.02)), Vector3(0.14, 0.09, 0.015), Color(0.50, 0.51, 0.53))
	if E.edad > 2:
		M.rueda(p + Vector3(-0.24, 0.07, 0.05), Z, 0.07)


## Cuatro parcelas pequeñas con ribazos de tierra y cerca de varas.
func _celta() -> void:
	for q: Array in [[-1.32, -1.32, -0.06, -0.10, X, "trigo"], [0.06, -1.32, 1.32, 0.10, Z, "trigo"], [-1.32, 0.04, 0.12, 1.32, Z, "verde"], [0.24, 0.24, 1.32, 1.32, X, "trigo"]]:
		_bancal(Vector3(q[0], 0, q[1]), Vector3(q[2], 0, q[3]), q[4], q[5])
	T.parte("detalle")
	P.cerca(Vector3(-1.40, 0, -1.40), Vector3(1.40, 0, -1.40), 0.20)
	P.cerca(Vector3(-1.40, 0, -1.40), Vector3(-1.40, 0, 1.40), 0.20)
	P.cerca(Vector3(1.40, 0, -1.40), Vector3(1.40, 0, -0.3), 0.16)
	P.cerca(Vector3(-1.40, 0, 1.40), Vector3(-0.3, 0, 1.40), 0.16)
	_espantapajaros(Vector3(0.0, 0, -0.02))
	E.heno(Vector3(-1.18, 0, -1.20), 0.15)


## Franjas de campo abierto medieval, con barbecho, tapia de piedra y arado.
func _franjas() -> void:
	var tipos := ["trigo", "col", "trigo", "barbecho", "trigo"]
	for i in 5:
		var z := -1.34 + i * 0.54
		_bancal(Vector3(-1.34, 0, z), Vector3(1.34, 0, z + 0.48), X, tipos[i], 0.115)
	T.parte("detalle")
	for l: Array in [[Vector3(-1.42, 0, -1.40), X], [Vector3(-1.42, 0, -1.40), Z]]: # tapia seca
		for f in 3:
			for i in 24:
				T.bloque("piedra", Transform3D(Basis(Y, T.rng.randf_range(-0.2, 0.2)), l[0] + l[1] * (0.06 + (i + 0.5 * (f % 2)) * 0.116) + Y * (0.03 + f * 0.050)), Vector3(0.11, 0.055, 0.08 if l[1] == X else 0.11), T.tono(Piezas.PIEDRA[(i + f) % 4], 0.12), 0.010, 0.008)
	_espantapajaros(Vector3(0.62, 0, 0.02))
	_arado(Vector3(-0.35, 0.03, 0.50))
	for q: Vector2 in [Vector2(0.95, 0.42), Vector2(1.10, 0.56), Vector2(0.80, 0.55)]:
		_gavilla(Vector3(q.x, 0.03, q.y))


## Campo cercado con setos: trigo, huerta y colmenas.
func _cercado() -> void:
	_bancal(Vector3(-1.26, 0, -1.26), Vector3(0.34, 0, 1.28), Z, "trigo", 0.11)
	_bancal(Vector3(0.48, 0, -1.26), Vector3(1.28, 0, -0.10), X, "col", 0.13)
	_bancal(Vector3(0.48, 0, 0.04), Vector3(1.28, 0, 1.28), X, "verde", 0.12)
	T.parte("detalle")
	_seto(Vector3(-1.38, 0, -1.38), Vector3(1.38, 0, -1.38), 0.085)
	_seto(Vector3(-1.38, 0, -1.28), Vector3(-1.38, 0, 1.38), 0.085)
	_seto(Vector3(1.40, 0, -1.28), Vector3(1.40, 0, 0.30), 0.06)
	_seto(Vector3(-1.28, 0, 1.40), Vector3(-0.10, 0, 1.40), 0.06)
	_portillo(Vector3(0.02, 0, 1.38), X, Piezas.TABLA * 1.3)
	for i in 3: # colmenas de paja
		var p := Vector3(-1.02 + i * 0.24, 0, -1.24)
		T.caja("madera", p + Vector3(-0.08, 0.05, -0.07), p + Vector3(0.08, 0.07, 0.07), Piezas.TABLA)
		T.torno("paja", Transform3D(Basis(), p + Y * 0.07), [[0.0, 0.065, 0.065], [0.07, 0.066, 0.066], [0.12, 0.045, 0.045], [0.15, 0.002, 0.002]], Color(0.70, 0.54, 0.26), 11)
	_espantapajaros(Vector3(0.41, 0, -0.03))


## Campo industrial sembrado a máquina, con pajares y arado de hierro tirado por un caballo.
func _surcos() -> void:
	_bancal(Vector3(-1.28, 0, -1.28), Vector3(1.28, 0, 0.44), X, "trigo", 0.095)
	_bancal(Vector3(-1.28, 0, 0.56), Vector3(1.28, 0, 1.30), X, "col", 0.13)
	T.parte("detalle")
	_seto(Vector3(-1.40, 0, -1.40), Vector3(1.38, 0, -1.40), 0.075)
	var blanco := Color(0.86, 0.83, 0.76)
	for l: Array in [[Vector3(-1.40, 0, -1.28), Z, 2.66], [Vector3(1.40, 0, -1.30), Z, 1.30]]:
		var n := int(float(l[2]) / 0.26)
		for i in n + 1:
			var p: Vector3 = l[0] + l[1] * float(l[2]) * i / n
			T.viga(p, p + Y * 0.20, 0.030, blanco, "cal")
		for y: float in [0.09, 0.17]:
			T.viga(l[0] + Y * y, l[0] + l[1] * float(l[2]) + Y * y, 0.018, blanco, "cal")
	for q: Vector2 in [Vector2(-1.10, -1.20), Vector2(-0.78, -1.22)]:
		E.heno(Vector3(q.x, 0, q.y), 0.17)
	_portillo(Vector3(1.40, 0, 0.10), Z, blanco, "cal")
	_arado(Vector3(0.62, 0.03, 0.50))
	M.caballo(Vector3(0.10, 0.02, 0.50), PI, Color(0.34, 0.20, 0.12))


## Explotación moderna: hileras regulares, riego por aspersión, tractor e invernadero.
func _moderna() -> void:
	_bancal(Vector3(-1.38, 0, -0.62), Vector3(1.38, 0, 0.30), X, "trigo", 0.085)
	_bancal(Vector3(-1.38, 0, 0.56), Vector3(1.38, 0, 1.38), X, "col", 0.135)
	T.parte("cimiento")
	T.caja("tierra", Vector3(-1.40, 0, 0.30), Vector3(1.40, 0.014, 0.56), Color(0.44, 0.36, 0.26))
	T.caja("cal", Vector3(-1.40, 0, -1.40), Vector3(1.40, 0.02, -0.70), Color(0.54, 0.53, 0.50))
	# invernadero de túnel
	T.parte("detalle")
	var n := 9
	for i in 12:
		var x0 := -1.32 + i * 0.145
		for k in n:
			var a := PI * k / n
			var b := PI * (k + 1) / n
			var q := [Vector3(x0, 0.02 + sin(a) * 0.36, -1.05 + cos(a) * 0.29), Vector3(x0 + 0.145, 0.02 + sin(a) * 0.36, -1.05 + cos(a) * 0.29), Vector3(x0 + 0.145, 0.02 + sin(b) * 0.36, -1.05 + cos(b) * 0.29), Vector3(x0, 0.02 + sin(b) * 0.36, -1.05 + cos(b) * 0.29)]
			var c := T.tono(Color(0.66, 0.78, 0.76), 0.03)
			T.cara("cal", q, c, q, 0.4)
			T.cara("cal", [q[3], q[2], q[1], q[0]], c, q, 0.4)
			T.viga(q[0], q[3], 0.014, Color(0.86, 0.87, 0.88), "acero")
	for k in 8:
		var a := PI * (k + 0.5) / 8
		var x := 0.42
		T.viga(Vector3(x, 0.02, -1.05 + cos(a) * 0.28), Vector3(x, 0.02 + sin(a) * 0.35, -1.05 + cos(a) * 0.28), 0.10, Color(0.60, 0.74, 0.74), "cal", 0.02)
	T.caja("equipo", Vector3(0.425, 0.02, -1.13), Vector3(0.445, 0.27, -0.97), Piezas.EQUIPO)
	_tractor(Vector3(0.36, 0.015, 0.43))
	for x: float in [-0.95, 0.0, 0.95]: # aspersores
		var p := Vector3(x, 0, 0.97)
		T.viga(p, p + Y * 0.24, 0.014, Color(0.70, 0.71, 0.72), "acero")
		T.viga(p + Vector3(-0.05, 0.24, 0), p + Vector3(0.05, 0.25, 0), 0.016, Estilo.HIERRO, "acero")
	T.cilindro("acero", Vector3(0.98, 0.02, -1.08), 0.20, 0.20, 0.44, Color(0.60, 0.62, 0.64), 20)
	T.cilindro("acero", Vector3(0.98, 0.46, -1.08), 0.21, 0.03, 0.10, Color(0.66, 0.68, 0.70), 20)
	T.cilindro("equipo", Vector3(0.98, 0.32, -1.08), 0.204, 0.204, 0.06, Piezas.EQUIPO, 20)


func _tractor(p: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		for q: Array in [[-0.10, 0.105, 0.05], [0.17, 0.060, 0.035]]:
			var r: float = q[1]
			var t := Transform3D(Basis(X, PI / 2 * s), p + Vector3(q[0], r, 0.085 * s))
			T.torno("cuero", t, [[-0.02, r, r], [q[2] * 0.7, r, r], [q[2] * 0.7 + 0.001, r * 0.55, r * 0.55]], Color(0.07, 0.07, 0.07), 16)
			T.torno("acero", t, [[q[2] * 0.7 + 0.001, r * 0.55, r * 0.55], [q[2] * 0.7 + 0.002, 0.001, 0.001]], Color(0.85, 0.68, 0.12), 14)
	T.bloque("equipo", Transform3D(Basis(), p + Vector3(0.12, 0.16, 0)), Vector3(0.22, 0.10, 0.11), Piezas.EQUIPO, 0.0, 0.012)
	T.bloque("acero", Transform3D(Basis(), p + Vector3(-0.05, 0.13, 0)), Vector3(0.18, 0.07, 0.12), Estilo.HIERRO)
	T.bloque("vidrio", Transform3D(Basis(), p + Vector3(-0.07, 0.265, 0)), Vector3(0.14, 0.13, 0.135), Color(0.14, 0.24, 0.28))
	T.bloque("equipo", Transform3D(Basis(), p + Vector3(-0.07, 0.342, 0)), Vector3(0.17, 0.02, 0.16), Piezas.EQUIPO)
	T.viga(p + Vector3(0.10, 0.20, 0.03), p + Vector3(0.10, 0.31, 0.03), 0.014, Estilo.HIERRO, "acero")
