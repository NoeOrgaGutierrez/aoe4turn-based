extends RefCounted
## Recursos raros del mapa (`Rares`): un sitio de 2×2 por clase, con el mismo mojón de piedras y una bandera que toma el color de quien lo tiene.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const HOJA := {"tamano": Vector2i(128, 136), "ancla": Vector2i(64, 104)}
const TIERRA := Color(0.50, 0.42, 0.28)
const CLASES: Array[String] = ["horses", "copper", "yew", "sulfur", "spices", "marble", "salt", "silk"]
var T: Taller
var P: Piezas
var E: Estilo
## Momento del ciclo (0 a 1): ondea la bandera.
var _momento := 0.0


func hojas() -> Dictionary:
	var r := {}
	for c in CLASES:
		r["building/rare_%s" % c] = HOJA.merged({"danos": false})
		r["building/rare_%s_anim" % c] = HOJA.merged({"cuadros": 4})
	return r


func construir(taller: Taller, clave: String, momento: float) -> void:
	T = taller
	_momento = momento
	clave = clave.trim_suffix("_anim")
	T.rng.seed = hash(clave)
	E = Estilo.new(T, "building/market_inglaterra_age3")
	P = E.P
	T.parte("detalle")
	call("_" + clave.get_file().trim_prefix("rare_"))
	T.parte("detalle")


## Suelo pisado, irregular, con piedras alrededor, y la bandera del dueño a la derecha, donde no tapa nada.
func _sitio(c: Color, bandera := Vector3(0.76, 0, -0.26)) -> void:
	T.cilindro("cal", Vector3.ZERO, 0.88, 0.85, 0.012, c, 26)
	for i in 17:
		var a := TAU * (i + T.rng.randf() * 0.5) / 17.0
		var g := T.rng.randf_range(0.035, 0.065)
		T.penasco(Vector3(cos(a), 0, sin(a)) * T.rng.randf_range(0.80, 0.88), Vector3(g * 1.2, g, g), T.tono(Color(0.50, 0.48, 0.43), 0.12))
	for i in 5: # mojón al pie del mástil
		var a := TAU * i / 5.0
		T.penasco(bandera + Vector3(cos(a), 0, sin(a)) * 0.055, Vector3(0.05, 0.06, 0.05), T.tono(Color(0.56, 0.53, 0.47), 0.10))
	var alto := 0.92
	T.viga(bandera, bandera + Y * alto, 0.024, Piezas.TABLA)
	T.bola("oro", Transform3D(Basis(), bandera + Y * alto), Vector3.ONE * 0.026, Color(0.80, 0.60, 0.20), 8)
	for i in 6:
		var o := bandera + Vector3(0.28 * (i + 0.5) / 6.0, alto - 0.11 - 0.012 * i, 0.028 * sin(i * 1.3 - _momento * TAU))
		T.bloque("equipo", Transform3D(Basis(), o), Vector3(0.050, 0.17 - 0.012 * i, 0.010), Piezas.EQUIPO * (1.0 if i % 2 else 0.88))


func _hierba(c: Vector3, r: float, n: int, alto := 0.10, col := Color(0.25, 0.38, 0.12)) -> void:
	for i in n:
		var a := T.rng.randf() * TAU
		var p := c + Vector3(cos(a), 0, sin(a)) * r * sqrt(T.rng.randf())
		var d := Vector3(T.rng.randfn() * 0.03, alto * T.rng.randf_range(0.6, 1.2), T.rng.randfn() * 0.03)
		T.lamina([p - X * 0.009, p + X * 0.009, p + d], (Y + X * 0.4 + Z * 0.4).normalized(), T.tono(col, 0.25))


## Caballo suelto, sin arreos: mira hacia `giro` (0 = hacia +z). `pace`: con la cabeza en la hierba.
func _caballo(p: Vector3, giro: float, pelo: Color, crin: Color, pace := false, k := 0.86) -> void:
	var b := Basis(Y, giro).scaled(Vector3.ONE * k)
	var t := Transform3D(b, p)
	T.torno("cuero", t * Transform3D(Basis(X, PI / 2), Y * 0.47), [[-0.31, 0.02, 0.03], [-0.29, 0.085, 0.095], [-0.20, 0.115, 0.125], [-0.05, 0.108, 0.112], [0.10, 0.108, 0.118], [0.20, 0.100, 0.122], [0.27, 0.062, 0.085], [0.30, 0.01, 0.02]], pelo, 16)
	var pecho := Vector3(0, 0.53, 0.22)
	var nuca := Vector3(0, 0.24, 0.50) if pace else Vector3(0, 0.78, 0.40)
	var morro := nuca + (Vector3(0, -0.17, 0.06) if pace else Vector3(0, -0.12, 0.155))
	T.miembro("cuero", t * pecho, t * pecho.lerp(nuca, 0.55), 0.098 * k, 0.064 * k, pelo)
	T.miembro("cuero", t * pecho.lerp(nuca, 0.5), t * nuca, 0.068 * k, 0.048 * k, pelo)
	T.miembro("cuero", t * nuca, t * morro, 0.050 * k, 0.030 * k, pelo)
	T.bola("cuero", Transform3D(b, t * morro), Vector3.ONE * 0.031, pelo * 0.55, 9)
	var arriba := Vector3(0, 0.6, -0.8).normalized() if not pace else Vector3(0, 0.75, 0.65).normalized()
	for s: float in [-1.0, 1.0]:
		T.miembro("cuero", t * (nuca + Vector3(0.024 * s, 0.03, 0)), t * (nuca + Vector3(0.034 * s, 0.09, -0.01)), 0.016 * k, 0.004, pelo)
		for z: float in [0.19, -0.21]: # patas: muslo, caña y casco
			var paso := 0.045 * s * signf(z)
			var cadera := Vector3(0.062 * s, 0.42, z)
			var rodilla := Vector3(0.064 * s, 0.23, z + paso * 0.6 + (0.02 if z > 0 else 0.0))
			var pie := Vector3(0.064 * s, 0.03, z + paso)
			T.miembro("cuero", t * cadera, t * rodilla, 0.056 * k, 0.030 * k, pelo)
			T.miembro("cuero", t * rodilla, t * pie, 0.026 * k, 0.020 * k, pelo * 0.6)
			T.miembro("cuero", t * pie, t * (pie + Vector3(0, -0.018, 0.012)), 0.026 * k, 0.028 * k, Color(0.07, 0.05, 0.04))
	for i in 8: # crines
		var q := i / 7.0
		T.bola("cuero", Transform3D(b, t * (pecho.lerp(nuca, 0.25 + q * 0.80) + arriba * lerpf(0.085, 0.055, q))), Vector3(0.018, 0.044, 0.036) * 1.05, crin, 7)
	var cola := Vector3(0, 0.54, -0.30)
	T.miembro("cuero", t * cola, t * (cola + Vector3(0, -0.07, -0.06)), 0.026 * k, 0.038 * k, crin)
	T.miembro("cuero", t * (cola + Vector3(0, -0.07, -0.06)), t * (cola + Vector3(0.01, -0.30, -0.08)), 0.038 * k, 0.012 * k, crin)


## Tres caballos sueltos pastando, un cercado a medias y un abrevadero.
func _horses() -> void:
	_sitio(Color(0.40, 0.42, 0.20))
	_hierba(Vector3.ZERO, 0.84, 900)
	_caballo(Vector3(-0.24, 0, -0.34), -0.75, Color(0.34, 0.16, 0.08), Color(0.07, 0.04, 0.03))
	_caballo(Vector3(0.30, 0, -0.40), 1.15, Color(0.62, 0.58, 0.52), Color(0.30, 0.27, 0.25), true)
	_caballo(Vector3(0.12, 0, 0.34), 1.75, Color(0.52, 0.32, 0.13), Color(0.72, 0.62, 0.42))
	P.cerca(Vector3(-0.80, 0, -0.30), Vector3(-0.42, 0, -0.76), 0.26)
	P.cerca(Vector3(-0.42, 0, -0.76), Vector3(0.16, 0, -0.84), 0.26)
	var a := Vector3(-0.52, 0, 0.56)
	T.caja("madera", a - Vector3(0.20, 0, 0.08), a + Vector3(0.20, 0.12, 0.08), Piezas.TABLA)
	T.caja("vidrio", a + Vector3(-0.17, 0.10, -0.055), a + Vector3(0.17, 0.124, 0.055), Color(0.16, 0.30, 0.38))


func _roca(p: Vector3, r: Vector3, roca: Color, veta: Color, mat: String, vetas: int) -> void:
	T.penasco(p - Y * 0.02, r, T.tono(roca, 0.06), "piedra", 0.45, 0.24)
	for i in vetas:
		var a := T.rng.randf_range(-0.7, 2.2)
		var k := T.rng.randf_range(0.10, 0.80)
		var q := T.rng.randf_range(0.035, 0.075)
		T.penasco(p + Vector3(cos(a) * r.x * (1.0 - k * 0.55), k * r.y - q * 0.7, sin(a) * r.z * (1.0 - k * 0.55)), Vector3(q * 1.2, q * 1.5, q), T.tono(veta, 0.14), mat, 0.6, 0.32)


## Peñas con vetas de cobre, unas brillantes y otras verdes de cardenillo, y lingotes apilados.
func _copper() -> void:
	_sitio(Color(0.42, 0.34, 0.25))
	var roca := Color(0.33, 0.29, 0.27)
	var cobre := Color(0.62, 0.29, 0.13)
	var verde := Color(0.15, 0.36, 0.29)
	for q: Array in [[Vector3(-0.28, 0, -0.34), Vector3(0.36, 0.78, 0.33)], [Vector3(0.24, 0, -0.42), Vector3(0.29, 0.54, 0.27)], [Vector3(-0.52, 0, 0.10), Vector3(0.24, 0.42, 0.24)]]:
		_roca(q[0], q[1], roca, cobre, "oro", 11)
		_roca(q[0] + Vector3(0.02, 0, 0.02), q[1] * 0.98, roca, verde, "piedra", 8)
	for f in 3: # lingotes
		for i in 3 - f:
			var p := Vector3(0.10 + 0.13 * i + 0.065 * f, 0.03 + 0.055 * f, 0.30)
			T.bloque("oro", Transform3D(Basis(), p), Vector3(0.105, 0.05, 0.28), T.tono(cobre, 0.10), 0.0, 0.014)
	for i in 16:
		var a := T.rng.randf() * TAU
		var g := T.rng.randf_range(0.02, 0.05)
		T.penasco(Vector3(cos(a), 0, sin(a)) * T.rng.randf_range(0.2, 0.72), Vector3.ONE * g, T.tono([roca, cobre, verde][i % 3], 0.12), "piedra", 0.1, 0.25)
	E.saco(Vector3(-0.22, 0.01, 0.52), 0.085, Color(0.46, 0.35, 0.22))


## Tejos viejos de tronco rojizo y bayas, con duelas y arcos a medio hacer apoyados en un caballete.
func _yew() -> void:
	_sitio(Color(0.34, 0.33, 0.18))
	_hierba(Vector3.ZERO, 0.82, 420, 0.08)
	for q: Array in [[Vector3(-0.34, 0, -0.38), 1.0], [Vector3(0.36, 0, -0.42), 0.78], [Vector3(-0.56, 0, 0.26), 0.66]]:
		_tejo(q[0], q[1])
	var a := Vector3(0.02, 0, 0.44)
	for s: float in [-0.20, 0.20]: # caballete
		T.viga(a + Vector3(s, 0, -0.09), a + Vector3(s, 0.30, 0), 0.026, Piezas.TABLA)
		T.viga(a + Vector3(s, 0, 0.09), a + Vector3(s, 0.30, 0), 0.026, Piezas.TABLA)
	T.viga(a + Vector3(-0.25, 0.30, 0), a + Vector3(0.25, 0.30, 0), 0.030, Piezas.TABLA)
	for i in 5: # arcos
		var o := a + Vector3(-0.20 + 0.10 * i, 0.02, 0.13)
		var antes := o
		for k in 7:
			var t := (k + 1) / 7.0
			var n := o + Vector3(0.03 * t, 0.62 * t, -0.20 * t + 0.10 * sin(PI * t))
			T.miembro("madera", antes, n, 0.014, 0.012, Color(0.66, 0.34, 0.16))
			antes = n
	P.lena(Vector3(0.52, 0, 0.10), 5, 0.34)


func _tejo(p: Vector3, k: float) -> void:
	var tronco := Color(0.36, 0.17, 0.11)
	for i in 5:
		var a := TAU * i / 5.0
		T.miembro("madera", p + Vector3(cos(a), 0, sin(a)) * 0.075 * k, p + Vector3(cos(a + 0.8) * 0.03, 0.50, sin(a + 0.8) * 0.03) * k, 0.052 * k, 0.034 * k, T.tono(tronco, 0.12))
	for q: Array in [[0.0, 0.46, 0.0, 0.33], [0.13, 0.58, 0.10, 0.25], [-0.14, 0.60, 0.06, 0.25], [0.02, 0.78, -0.02, 0.27], [0.0, 1.0, 0.0, 0.19], [0.0, 1.16, 0.0, 0.11]]:
		var c := p + Vector3(q[0], q[1], q[2]) * k
		var g: float = q[3]
		T.bola("hoja", Transform3D(Basis(), c + Y * g * k * 0.3), Vector3(g, g * 0.75, g) * k * 0.78, Color(0.05, 0.10, 0.05), 10)
		for i in int(330 * k):
			var d := Vector3(T.rng.randfn(), T.rng.randfn() * 0.8 + 0.25, T.rng.randfn()).normalized()
			var o := c + Y * g * k * 0.3 + d * g * k * T.rng.randf_range(0.80, 1.06)
			var u := d.cross(Vector3(T.rng.randfn(), T.rng.randfn(), T.rng.randfn())).normalized()
			var v := (d + Y * 0.3).cross(u).normalized()
			T.lamina([o - u * 0.036, o + v * 0.014, o + u * 0.036, o - v * 0.014], (d + Y * 0.3).normalized(), T.tono([Color(0.08, 0.19, 0.08), Color(0.11, 0.24, 0.10), Color(0.16, 0.30, 0.13)][i % 3], 0.18))
		for i in 4:
			var d := Vector3(absf(T.rng.randfn()), T.rng.randfn() * 0.6, absf(T.rng.randfn())).normalized()
			T.bola("fruta", Transform3D(Basis(), c + Y * g * k * 0.3 + d * g * k * 1.04), Vector3.ONE * 0.014, Color(0.66, 0.07, 0.07), 6)


## Fumarola: un cráter bajo de costras amarillas, cristales y sacos llenos.
func _sulfur() -> void:
	_sitio(Color(0.52, 0.46, 0.26))
	var amarillo := Color(0.72, 0.60, 0.12)
	var gris := Color(0.42, 0.39, 0.32)
	var c := Vector3(-0.18, 0, -0.20)
	T.torno("piedra", Transform3D(Basis(), c), [[0.0, 0.58, 0.56], [0.16, 0.44, 0.42], [0.31, 0.25, 0.24], [0.34, 0.19, 0.18], [0.27, 0.13, 0.12], [0.20, 0.0, 0.0]], gris, 22, 0.05)
	T.cilindro("vidrio", c + Y * 0.25, 0.13, 0.13, 0.01, Color(0.40, 0.50, 0.10), 14)
	for i in 150: # costras y cristales, más cuanto más cerca de la boca
		var a := T.rng.randf() * TAU
		var k := pow(T.rng.randf(), 0.7)
		var g := T.rng.randf_range(0.022, 0.060)
		T.penasco(c + Vector3(cos(a), 0, sin(a)) * lerpf(0.60, 0.20, k) + Y * (0.34 * k - g * 0.5), Vector3(g, g * T.rng.randf_range(0.8, 1.8), g), T.tono(amarillo if i % 5 else Color(0.80, 0.74, 0.40), 0.14), "cal", 0.5, 0.30)
	for q: Array in [[Vector3(0.52, 0, -0.34), 0.20], [Vector3(-0.56, 0, 0.36), 0.17]]:
		_roca(q[0], Vector3(q[1], q[1] * 1.5, q[1]), gris, amarillo, "cal", 14)
	P.humo(c + Y * 0.36, 0.10)
	for q: Array in [[0.22, 0.42], [0.42, 0.34], [0.34, 0.56]]: # sacos abiertos
		_saco(Vector3(q[0], 0.01, q[1]), 0.095, amarillo)


func _saco(p: Vector3, r: float, dentro: Color) -> void:
	T.torno("tela", Transform3D(Basis(), p), [[0.0, r * 0.85, r * 0.85], [r * 0.7, r * 1.05, r * 1.05], [r * 1.5, r * 0.92, r * 0.92], [r * 1.65, r * 1.05, r * 1.05], [r * 1.72, r * 0.95, r * 0.95]], T.tono(Color(0.55, 0.43, 0.26), 0.08), 14)
	T.torno("cal", Transform3D(Basis(), p + Y * r * 1.55), [[0.0, r * 0.92, r * 0.92], [r * 0.45, r * 0.55, r * 0.55], [r * 0.85, 0.0, 0.0]], dentro, 14)


## Un toldo de caravana con sacos de especias de colores y matas de pimienta.
func _spices() -> void:
	_sitio(Color(0.56, 0.44, 0.27))
	for q: Array in [[Vector3(-0.60, 0, -0.44), 0.21], [Vector3(-0.68, 0, -0.04), 0.17], [Vector3(-0.30, 0, -0.68), 0.19], [Vector3(0.12, 0, -0.72), 0.16]]:
		T.mata(q[0] + Y * q[1] * 0.6, q[1], Color(0.18, 0.36, 0.10), 170, Color(0.80, 0.12, 0.06))
	var a := Vector3(-0.36, 0, -0.36) # esquina de atrás del toldo
	for q: Vector2 in [Vector2(0, 0), Vector2(0.86, 0), Vector2(0, 0.52), Vector2(0.86, 0.52)]:
		T.viga(a + Vector3(q.x, 0, q.y), a + Vector3(q.x, 0.80 if q.y == 0.0 else 0.64, q.y), 0.032, Piezas.TABLA)
	for i in 9:
		var x := a + X * (0.86 * (i + 0.5) / 9.0)
		var c: Color = [Color(0.58, 0.22, 0.09), Color(0.80, 0.71, 0.52)][i % 2]
		T.viga(x + Vector3(0, 0.82, -0.05), x + Vector3(0, 0.64, 0.60), 0.014, c, "tela", 0.86 / 9.0)
		T.bloque("tela", Transform3D(Basis(), x + Vector3(0, 0.605, 0.605)), Vector3(0.86 / 9.0, 0.075, 0.012), c)
	var colores: Array = [Color(0.76, 0.13, 0.05), Color(0.90, 0.56, 0.06), Color(0.86, 0.74, 0.20), Color(0.42, 0.20, 0.08), Color(0.36, 0.46, 0.12), Color(0.60, 0.10, 0.20)]
	for i in 6:
		_saco(Vector3(-0.30 + 0.21 * i if i < 4 else -0.20 + 0.23 * (i - 4), 0.01, 0.30 if i < 4 else 0.54), 0.092, colores[i])
	P.tinaja(Vector3(0.30, 0, 0.56), 0.085, Color(0.62, 0.32, 0.17))
	E.caja(Vector3(-0.18, 0.01, -0.12), 0.22)
	E.caja(Vector3(0.10, 0.01, -0.14), 0.18, Color(0.50, 0.35, 0.19))


## Cantera de mármol: frente blanco cortado en bancos, bloques sueltos y un tambor de columna.
func _marble() -> void:
	_sitio(Color(0.60, 0.57, 0.50))
	var blanco := Color(0.76, 0.75, 0.72)
	for q: Array in [[-0.70, -0.72, -0.18, 0.72], [-0.18, -0.72, 0.36, 0.48], [-0.70, -0.32, -0.34, 0.24]]: # x, z, x final, altura
		var hondo := 0.40 if q[1] < -0.5 else 0.42
		var alto := 0.0
		while alto < q[3] - 0.02:
			var h := minf(0.24, q[3] - alto)
			var x: float = q[0]
			while x < q[2] - 0.04:
				var l := minf(T.rng.randf_range(0.26, 0.40), q[2] - x)
				T.bloque("piedra", Transform3D(Basis(), Vector3(x + l / 2, alto + h / 2, q[1] + hondo / 2)), Vector3(l * 0.985, h * 0.97, hondo), T.tono(blanco, 0.05), 0.012, 0.010)
				for v in 1: # veta gris
					var y := alto + h * T.rng.randf_range(0.2, 0.8)
					var x0 := x + l * T.rng.randf_range(0.05, 0.5)
					T.viga(Vector3(x0, y, q[1] + hondo + 0.002), Vector3(minf(x0 + 0.13, x + l), y + T.rng.randf_range(-0.05, 0.05), q[1] + hondo + 0.002), 0.006, Color(0.62, 0.64, 0.68), "piedra")
				x += l
			alto += h
	for q: Array in [[Vector3(0.52, 0, -0.42), 0.2, 0.30], [Vector3(-0.42, 0, 0.42), -0.15, 0.32], [Vector3(0.50, 0.24, -0.42), 0.55, 0.20]]:
		T.bloque("piedra", Transform3D(Basis(Y, q[1]), q[0] + Y * q[2] * 0.4), Vector3(q[2] * 1.2, q[2] * 0.8, q[2]), T.tono(blanco, 0.05), 0.006, 0.014)
	for i in 2: # tambores de columna, uno encima de otro
		T.torno("piedra", Transform3D(Basis(), Vector3(0.20, 0.17 * i, 0.30)), [[0.0, 0.135, 0.135], [0.165, 0.130, 0.130], [0.166, 0.0, 0.0]], T.tono(blanco, 0.04), 42, -0.05)
	T.viga(Vector3(-0.10, 0.02, 0.62), Vector3(0.24, 0.02, 0.66), 0.045, Piezas.TABLA)
	T.viga(Vector3(-0.14, 0.02, 0.72), Vector3(0.20, 0.02, 0.76), 0.045, Piezas.TABLA)
	for i in 34:
		var g := T.rng.randf_range(0.015, 0.045)
		T.penasco(Vector3(T.rng.randf_range(-0.6, 0.6), 0, T.rng.randf_range(0.0, 0.7)), Vector3.ONE * g, T.tono(blanco, 0.08), "piedra", 0.1, 0.25)


## Salinas: balsas de agua entre bordes de barro y montones blancos de sal.
func _salt() -> void:
	_sitio(Color(0.56, 0.50, 0.40))
	var barro := Color(0.44, 0.34, 0.23)
	var sal := Color(0.93, 0.93, 0.91)
	for i in 2:
		for j in 2:
			var p := Vector3(-0.64 + 0.60 * i, 0, -0.64 + 0.60 * j)
			T.caja("vidrio", p + Vector3(0.03, 0, 0.03), p + Vector3(0.55, 0.030, 0.55), [Color(0.44, 0.62, 0.66), Color(0.70, 0.58, 0.56), Color(0.62, 0.74, 0.76), Color(0.40, 0.58, 0.64)][i * 2 + j])
			for k in 26: # costra en los bordes
				var a := T.rng.randf() * TAU
				var o := Vector3(clampf(cos(a) * 0.40, -0.25, 0.25), 0, clampf(sin(a) * 0.40, -0.25, 0.25))
				T.penasco(p + Vector3(0.29, 0.025, 0.29) + o, Vector3(0.036, 0.016, 0.030), T.tono(sal, 0.05), "cal", 0.0, 0.2)
	for k in 3:
		var q := -0.64 + 0.60 * k - 0.01
		T.caja("cal", Vector3(q - 0.03, 0, -0.66), Vector3(q + 0.03, 0.060, 0.58), barro, 0.008)
		T.caja("cal", Vector3(-0.66, 0, q - 0.03), Vector3(0.58, 0.060, q + 0.03), barro, 0.008)
	for q: Array in [[Vector3(-0.35, 0.02, -0.35), 0.23, 0.38], [Vector3(0.26, 0.02, -0.36), 0.18, 0.29], [Vector3(-0.34, 0.02, 0.27), 0.16, 0.25]]:
		T.torno("cal", Transform3D(Basis(), q[0]), [[0.0, q[1], q[1]], [q[2] * 0.35, q[1] * 0.70, q[1] * 0.70], [q[2] * 0.75, q[1] * 0.30, q[1] * 0.30], [q[2], 0.0, 0.0]], sal, 18, 0.06)
	_saco(Vector3(0.36, 0.01, 0.70), 0.090, sal)
	_saco(Vector3(0.16, 0.01, 0.74), 0.085, sal)


## Moreras con capullos y un tendedero con piezas de seda de colores.
func _silk() -> void:
	_sitio(Color(0.44, 0.40, 0.24))
	_hierba(Vector3(0, 0, -0.2), 0.60, 260, 0.07)
	for q: Array in [[Vector3(-0.44, 0, -0.46), 0.34], [Vector3(0.16, 0, -0.56), 0.30], [Vector3(-0.66, 0, 0.10), 0.24]]:
		var p: Vector3 = q[0]
		var r: float = q[1]
		var c := p + Y * (r * 1.9)
		for i in 5:
			var a := TAU * i / 5.0
			T.miembro("madera", p + Y * r * 0.5, c + Vector3(cos(a), 0.0, sin(a)) * r * 0.6, 0.030, 0.014, Color(0.32, 0.24, 0.16))
		T.miembro("madera", p, p + Y * r * 0.9, 0.055, 0.040, Color(0.34, 0.25, 0.17))
		T.bola("hoja", Transform3D(Basis(), c), Vector3(r, r * 0.8, r) * 0.80, Color(0.08, 0.15, 0.04), 10)
		for i in int(1500 * r):
			var d := Vector3(T.rng.randfn(), T.rng.randfn(), T.rng.randfn()).normalized()
			var o := c + d * Vector3(r, r * 0.8, r) * T.rng.randf_range(0.80, 1.08)
			var u := d.cross(Vector3(T.rng.randfn(), T.rng.randfn(), T.rng.randfn())).normalized()
			var v := (d + Y * 0.4).cross(u).normalized()
			T.lamina([o - u * 0.034, o + v * 0.024, o + u * 0.034, o - v * 0.024], (d + Y * 0.4).normalized(), T.tono([Color(0.20, 0.38, 0.09), Color(0.28, 0.46, 0.13), Color(0.36, 0.52, 0.18)][i % 3], 0.16))
		for i in 9:
			var d := Vector3(absf(T.rng.randfn()), T.rng.randfn() * 0.8, absf(T.rng.randfn())).normalized()
			T.bola("cal", Transform3D(Basis(), c + d * Vector3(r, r * 0.8, r) * 1.05), Vector3(0.020, 0.030, 0.020), Color(0.94, 0.92, 0.80), 8)
	var a0 := Vector3(-0.44, 0, 0.36)
	for s: float in [0.0, 0.94]: # tendedero
		T.viga(a0 + X * s, a0 + Vector3(s, 0.66, 0), 0.034, Piezas.TABLA)
	T.viga(a0 + Vector3(-0.06, 0.66, 0), a0 + Vector3(1.0, 0.66, 0), 0.030, Piezas.TABLA)
	var colores: Array = [Color(0.56, 0.08, 0.12), Color(0.74, 0.55, 0.18), Color(0.13, 0.32, 0.42), Color(0.44, 0.17, 0.36)]
	for i in 4:
		var x0 := 0.05 + 0.225 * i
		for j in 9: # paño ondulado
			var u0 := x0 + 0.20 * j / 9.0
			var f := 0.022 * sin(j * 1.7 + i)
			var baja := 0.50 + 0.03 * sin(i * 2.1)
			T.bloque("tela", Transform3D(Basis(), a0 + Vector3(u0 + 0.011, 0.68 - baja / 2, 0.018 + f)), Vector3(0.024, baja, 0.016), Color(colores[i]) * (1.0 + 0.16 * sin(j * 1.7 + i)))
	for i in 3: # rollos
		T.miembro("tela", Vector3(-0.22 + 0.13 * i, 0.05, 0.62), Vector3(-0.16 + 0.13 * i, 0.05, 0.80), 0.050, 0.050, colores[(i + 1) % 4])
