extends RefCounted
## Los seis árboles de cada bioma, con sus cuatro etapas: entero, a medias, casi talado y tocón.

const Taller := preload("res://art/codigo/3d/taller.gd")
const CORTEZA := Color(0.24, 0.16, 0.10)
const NIEVE := Color(0.66, 0.70, 0.76)

## Frondosos: [alto del tronco, radio de la copa, alto de la copa, corteza, colores de hoja].
const FRONDOSOS := {
	"tree_0": [0.62, 0.50, 0.50, CORTEZA, [Color(0.17, 0.29, 0.07), Color(0.23, 0.36, 0.09), Color(0.29, 0.40, 0.12)]],
	"tree_1": [0.70, 0.40, 0.60, Color(0.33, 0.29, 0.24), [Color(0.25, 0.38, 0.09), Color(0.33, 0.45, 0.13), Color(0.38, 0.48, 0.17)]],
	"tree_2": [0.85, 0.34, 0.74, CORTEZA, [Color(0.13, 0.27, 0.10), Color(0.18, 0.33, 0.12), Color(0.22, 0.37, 0.14)]],
	"tree_3": [0.80, 0.28, 0.66, Color(0.72, 0.70, 0.64), [Color(0.32, 0.44, 0.12), Color(0.41, 0.50, 0.15), Color(0.47, 0.53, 0.20)]],
	"tree_4": [0.42, 0.33, 0.34, CORTEZA, [Color(0.20, 0.34, 0.09), Color(0.27, 0.41, 0.12), Color(0.52, 0.12, 0.07)]],
	"tree_5": [0.60, 0.46, 0.56, Color(0.28, 0.21, 0.14), [Color(0.48, 0.42, 0.08), Color(0.56, 0.47, 0.11), Color(0.40, 0.42, 0.10)]],
	"tree_desert_4": [0.26, 0.38, 0.26, Color(0.30, 0.23, 0.16), [Color(0.36, 0.37, 0.18), Color(0.43, 0.43, 0.22), Color(0.31, 0.33, 0.17)]],
	"tree_forest_0": [0.72, 0.52, 0.58, CORTEZA, [Color(0.09, 0.20, 0.06), Color(0.13, 0.25, 0.07), Color(0.17, 0.30, 0.09)]],
	"tree_forest_1": [0.66, 0.44, 0.56, CORTEZA, [Color(0.58, 0.27, 0.05), Color(0.66, 0.36, 0.07), Color(0.50, 0.21, 0.05)]],
	"tree_forest_2": [0.60, 0.40, 0.54, Color(0.27, 0.20, 0.16), [Color(0.40, 0.11, 0.06), Color(0.48, 0.17, 0.07), Color(0.33, 0.09, 0.05)]],
	"tree_forest_3": [0.95, 0.36, 0.72, CORTEZA, [Color(0.11, 0.24, 0.08), Color(0.15, 0.29, 0.09), Color(0.20, 0.33, 0.11)]],
}
## Coníferas: [alto, radio de abajo, colores, cuánta nieve].
const CONIFERAS := {
	"tree_forest_4": [2.05, 0.46, [Color(0.07, 0.19, 0.10), Color(0.10, 0.24, 0.12), Color(0.13, 0.28, 0.14)], 0.0],
	"tree_forest_5": [1.75, 0.33, [Color(0.09, 0.22, 0.13), Color(0.12, 0.27, 0.16), Color(0.15, 0.30, 0.17)], 0.0],
	"tree_snow_0": [2.05, 0.45, [Color(0.07, 0.18, 0.12), Color(0.10, 0.23, 0.14)], 0.55],
	"tree_snow_1": [1.30, 0.36, [Color(0.08, 0.20, 0.13), Color(0.11, 0.25, 0.15)], 0.50],
	"tree_snow_2": [1.75, 0.52, [Color(0.06, 0.17, 0.11), Color(0.09, 0.21, 0.13)], 0.75],
	"tree_snow_3": [1.80, 0.29, [Color(0.08, 0.20, 0.13), Color(0.11, 0.24, 0.15)], 0.40],
}

var T: Taller


func hojas() -> Dictionary:
	var r := {}
	for b: String in ["", "desert_", "forest_", "snow_"]:
		for i in 6:
			r["resource/tree_%s%d" % [b, i]] = {"tamano": Vector2i(136, 120), "ancla": Vector2i(48, 100), "etapas": true, "sombra_libre": true}
	return r


func construir(t: Taller, clave: String, _t: float) -> void:
	T = t
	T.rng.seed = hash(clave)
	var id := clave.get_file()
	if FRONDOSOS.has(id):
		_frondoso.callv(FRONDOSOS[id])
	elif CONIFERAS.has(id):
		_conifera.callv(CONIFERAS[id])
	else:
		match id:
			"tree_desert_0": _acacia()
			"tree_desert_1": _seco(Color(0.33, 0.27, 0.21), 1.45, 0.0)
			"tree_desert_2": _palmera()
			"tree_desert_3": _cactus()
			"tree_desert_5": _baobab()
			"tree_snow_4": _seco(Color(0.25, 0.20, 0.17), 1.65, 1.0)
			"tree_snow_5": _seco(Color(0.62, 0.61, 0.58), 1.35, 0.8)


## Tocón con su corte claro y unas astillas.
func _tocon(r: float, c: Color) -> void:
	_raices(r, c)
	T.cilindro("madera", Vector3.ZERO, r * 1.15, r, 0.17, c * 1.15, 12)
	T.cilindro("cal", Vector3(0, 0.165, 0), r * 0.88, r * 0.86, 0.012, Color(0.62, 0.46, 0.27), 12)
	T.cilindro("cal", Vector3(0, 0.172, 0), r * 0.45, r * 0.43, 0.010, Color(0.52, 0.36, 0.20), 10)
	for i in 14:
		var p := Vector3(T.rng.randfn(), 0, T.rng.randfn()) * 0.13 + Vector3(0, 0.012, 0)
		T.bloque("madera", Transform3D(Basis(Vector3.UP, T.rng.randf() * TAU), p), Vector3(0.05, 0.012, 0.02), T.tono(Color(0.58, 0.42, 0.24), 0.2))


func _raices(r: float, c: Color) -> void:
	for i in 5:
		var a := TAU * i / 5 + T.rng.randf()
		var d := Vector3(cos(a), 0, sin(a))
		T.miembro("madera", d * r * 0.4 + Vector3(0, 0.07, 0), d * r * 1.9, r * 0.42, r * 0.10, c)


## Tronco algo torcido; devuelve la punta.
func _tronco(alto: float, r: float, c: Color) -> Vector3:
	_raices(r, c)
	var a := Vector3.ZERO
	for i in 4:
		var b := Vector3(T.rng.randf_range(-0.03, 0.03) * i, alto * (i + 1) / 4.0, T.rng.randf_range(-0.03, 0.03) * i)
		T.miembro("madera", a, b, r * (1.0 - 0.13 * i), r * (0.87 - 0.13 * i), T.tono(c, 0.06))
		a = b
	return a


## Masa de hojas: `bolas` son [centro, radio]. La luz de cada hoja sale de su sitio en la bola y en la copa.
func _hojas(bolas: Array, medio: Vector3, n: int, colores: Array, tam := 0.036) -> void:
	var total := 0.0
	for b: Array in bolas:
		total += b[1] * b[1]
	for b: Array in bolas:
		var r: float = b[1]
		var c: Vector3 = b[0]
		T.bola("brizna", Transform3D(Basis(), c), Vector3(r, r * 0.85, r) * 0.72, (colores[0] as Color) * 0.42, 10)
		for i in int(n * r * r / total):
			var d := Vector3(T.rng.randfn(), T.rng.randfn(), T.rng.randfn()).normalized()
			var p := c + d * Vector3(r, r * 0.85, r) * T.rng.randf_range(0.72, 1.20)
			var nor := (d * 0.50 + (p - medio).normalized() * 0.80 + Vector3(0, 0.15, 0)).normalized()
			_hoja(p, nor, tam * T.rng.randf_range(0.7, 1.25), T.tono(colores[T.rng.randi() % colores.size()], 0.20))


func _hoja(p: Vector3, nor: Vector3, tam: float, c: Color) -> void:
	var u := nor.cross(Vector3(T.rng.randfn(), T.rng.randfn(), T.rng.randfn())).normalized()
	var v := (nor + Vector3(T.rng.randfn(), T.rng.randfn(), T.rng.randfn()) * 0.35).cross(u).normalized()
	T.lamina([p - u * tam, p + v * tam * 0.6, p + u * tam, p - v * tam * 0.6], nor, c)


func _frondoso(tronco: float, radio: float, alto: float, corteza: Color, colores: Array) -> void:
	var g := 0.055 + radio * 0.07
	if T.etapa == 3:
		_tocon(g * 1.35, corteza)
		return
	var punta := _tronco(tronco, g, corteza)
	if corteza.r > 0.6: # abedul: marcas negras en la corteza
		for i in 16:
			var a := T.rng.randf() * TAU
			var y := T.rng.randf_range(0.08, tronco)
			T.bloque("cal", Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * g * (1.02 - 0.4 * y / tronco) + Vector3(0, y, 0)), Vector3(0.012, 0.018, 0.055), Color(0.10, 0.09, 0.08))
	var medio := punta + Vector3(0, alto * 0.42, 0)
	radio *= 1.12
	var bolas: Array = [[medio, radio * 0.70], [medio + Vector3(0, alto * 0.50, 0), radio * 0.50]]
	for i in 16:
		var a := i * 2.4 + T.rng.randf_range(-0.25, 0.25)
		var y := lerpf(-0.42, 0.46, i / 15.0)
		var fuera := radio * 0.74 * sqrt(1.0 - pow(y * 1.35, 2.0))
		bolas.append([medio + Vector3(cos(a) * fuera, y * alto, sin(a) * fuera), radio * T.rng.randf_range(0.26, 0.42)])
	var quedan: Array = bolas
	var n := 5200
	if T.etapa == 1:
		quedan = bolas.slice(0, 2) + bolas.slice(9)
		n = 3000
	elif T.etapa == 2:
		quedan = [[bolas[1][0], bolas[1][1] * 0.72], [bolas[8][0], bolas[8][1] * 0.8], [bolas[13][0], bolas[13][1] * 0.8]]
		n = 1100
	for b: Array in bolas.slice(6, 14):
		T.miembro("madera", punta - Vector3(0, tronco * 0.12, 0), punta.lerp(b[0], 0.9), g * 0.40, g * 0.14, corteza)
	_hojas(quedan, medio, n, colores)


## Ramas en pisos que caen hacia fuera, con la nieve posada encima.
func _conifera(alto: float, radio: float, colores: Array, nieve: float) -> void:
	var g := 0.05 + radio * 0.05
	if T.etapa == 3:
		_tocon(g * 1.5, CORTEZA)
		return
	var h: float = alto * [1.0, 0.84, 0.62][T.etapa]
	var r0: float = radio * [1.0, 0.84, 0.60][T.etapa]
	_raices(g, CORTEZA)
	T.miembro("madera", Vector3.ZERO, Vector3(0, h * 0.95, 0), g, 0.012, CORTEZA)
	var pie: float = alto * [0.13, 0.20, 0.24][T.etapa]
	var pisos := int(h * 8.5)
	for f in pisos:
		var k := float(f) / pisos
		var y := lerpf(pie, h * 0.97, k)
		var r := r0 * pow(1.0 - k, 0.85) + 0.03
		var ramas := int(6 + 13 * (1.0 - k))
		for i in ramas:
			var a := TAU * (i + 0.5 * (f % 2)) / ramas + T.rng.randf_range(-0.12, 0.12)
			var d := Vector3(cos(a), 0, sin(a))
			var l := r * T.rng.randf_range(0.82, 1.08)
			var c: Color = T.tono(colores[T.rng.randi() % colores.size()], 0.16)
			var pasos := maxi(2, int(l / 0.055))
			for j in pasos:
				var q := (j + 1.0) / pasos
				var p := Vector3(0, y - 0.30 * l * q * q, 0) + d * l * q
				var ancho := 0.055 * (1.15 - 0.5 * q)
				var u := Vector3(-d.z, 0, d.x) * ancho
				var baja := d * 0.075 + Vector3(0, -0.055, 0)
				var nor := (d * 0.75 + Vector3(0, 0.75, 0) + u * 2.0 * T.rng.randf_range(-1, 1)).normalized()
				T.lamina([p - u, p + baja, p + u, p - baja * 0.5], nor, c * (0.62 + 0.45 * q))
				if q > 0.35 and T.rng.randf() < nieve:
					var s := p + Vector3(0, 0.020, 0)
					T.lamina([s - u * 0.85, s + baja * 0.75, s + u * 0.85, s - baja * 0.4], nor, T.tono(NIEVE, 0.05))
	if nieve > 0.0:
		_hojas([[Vector3(0, h * 0.97, 0), 0.035]], Vector3(0, h * 0.9, 0), 24, [NIEVE], 0.025)


## Árbol sin hojas: ramas que se parten en dos. Con nieve posada si toca.
func _seco(c: Color, alto: float, nieve: float) -> void:
	if T.etapa == 3:
		_tocon(0.09, c)
		return
	var g := 0.075
	_raices(g, c)
	_rama(Vector3.ZERO, Vector3(0.03, 1, 0.02).normalized(), alto * 0.36, g, c, 4 if T.etapa < 2 else 2, nieve, [1.0, 0.72, 0.9][T.etapa])


func _rama(a: Vector3, d: Vector3, largo: float, g: float, c: Color, quedan: int, nieve: float, llena: float) -> void:
	var b := a + d * largo
	T.miembro("madera", a, b, g, g * 0.68, T.tono(c, 0.08))
	if nieve > 0.0 and quedan < 4 and d.y < 0.93:
		for i in int(largo / 0.022):
			var p := a.lerp(b, (i + 0.5) * 0.022 / largo) + Vector3(0, g * 0.85, 0)
			if T.rng.randf() < nieve:
				_hoja(p, Vector3(0, 1, 0.1).normalized(), 0.026, NIEVE)
	if quedan == 0:
		return
	var n := 3 if quedan > 2 else 2
	var giro := T.rng.randf() * TAU
	for i in n:
		var az := giro + TAU * i / n + T.rng.randf_range(-0.4, 0.4)
		var e := (d * 0.95 + Vector3(cos(az), T.rng.randf_range(0.0, 0.35), sin(az)) * 0.68).normalized()
		var sigue := T.rng.randf()
		_rama(b, e, largo * T.rng.randf_range(0.58, 0.80), g * 0.62, c, quedan - 1 if sigue < llena else 0, nieve, llena)


func _acacia() -> void:
	var c := Color(0.27, 0.20, 0.14)
	if T.etapa == 3:
		_tocon(0.10, c)
		return
	var punta := _tronco(0.62, 0.075, c)
	var bolas: Array = []
	for i in 9:
		var a := TAU * i / 8.0 + T.rng.randf_range(-0.2, 0.2)
		var r := 0.42 if i < 8 else 0.0
		bolas.append([punta + Vector3(cos(a) * r, 0.44 + T.rng.randf_range(-0.05, 0.06), sin(a) * r), T.rng.randf_range(0.19, 0.25)])
		T.miembro("madera", punta - Vector3(0, 0.05, 0), bolas[-1][0], 0.036, 0.014, c)
	var quedan := bolas
	if T.etapa == 1:
		quedan = [bolas[0], bolas[2], bolas[3], bolas[5], bolas[8]]
	elif T.etapa == 2:
		quedan = [bolas[1], bolas[6]]
	# Copa plana: se aplasta cada bola.
	for b: Array in quedan:
		for i in 330:
			var d := Vector3(T.rng.randfn(), T.rng.randfn(), T.rng.randfn()).normalized()
			var p: Vector3 = b[0] + d * Vector3(b[1], b[1] * 0.36, b[1]) * T.rng.randf_range(0.7, 1.05)
			_hoja(p, (d * 0.6 + Vector3(0, 0.6, 0)).normalized(), 0.032, T.tono([Color(0.36, 0.37, 0.12), Color(0.44, 0.42, 0.15), Color(0.30, 0.33, 0.11)][i % 3], 0.18))


func _palmera() -> void:
	var c := Color(0.40, 0.29, 0.18)
	if T.etapa == 3:
		_tocon(0.09, c)
		return
	var a := Vector3.ZERO
	for i in 15:
		var k := (i + 1) / 15.0
		var b := Vector3(0.16 * k * k, 1.45 * k, -0.12 * k * k)
		T.cilindro("madera", a, 0.072 - 0.026 * k, 0.060 - 0.026 * k, b.y - a.y + 0.01, T.tono(c, 0.16), 10)
		a = b
	var hojas_n: int = [13, 8, 3][T.etapa]
	for i in hojas_n:
		var az := TAU * i / hojas_n + T.rng.randf_range(-0.15, 0.15)
		var d := Vector3(cos(az), 0, sin(az))
		var u := Vector3(-d.z, 0, d.x)
		var sube := T.rng.randf_range(0.10, 0.34)
		var largo := T.rng.randf_range(0.55, 0.68)
		var ant := a
		for j in 15:
			var q := (j + 1) / 15.0
			var p := a + d * largo * q + Vector3(0, sube * sin(q * 2.2) - 0.52 * q * q, 0)
			T.miembro("brizna", ant, p, 0.009, 0.008, Color(0.36, 0.38, 0.14))
			for lado: float in [-1.0, 1.0]:
				var l := 0.17 * sin(PI * minf(1.0, q * 0.85 + 0.12))
				var punta := p + u * lado * l + d * 0.05 + Vector3(0, -l * 0.45, 0)
				T.lamina([p - d * 0.018, p + d * 0.022, punta], (Vector3.UP + u * lado * 0.4 + d * 0.25).normalized(), T.tono([Color(0.21, 0.36, 0.09), Color(0.28, 0.42, 0.12)][j % 2], 0.15))
			ant = p
	for i in 7:
		T.bola("cuero", Transform3D(Basis(), a + Vector3(T.rng.randfn() * 0.04, -0.06, T.rng.randfn() * 0.04)), Vector3.ONE * 0.032, Color(0.48, 0.28, 0.09), 8)


func _cactus() -> void:
	var c := Color(0.30, 0.44, 0.20)
	if T.etapa == 3:
		_tocon(0.085, Color(0.36, 0.38, 0.22))
		return
	_costillas(Vector3.ZERO, Vector3(0, [1.35, 1.10, 0.80][T.etapa], 0), 0.105, c)
	var brazos: Array = [[Vector3(1, 0, -1), 0.45, 0.50], [Vector3(-1, 0, 1), 0.62, 0.42], [Vector3(0.6, 0, 1), 0.36, 0.30]]
	for i in [3, 2, 1][T.etapa]:
		var d: Vector3 = (brazos[i][0] as Vector3).normalized()
		var p := Vector3(0, brazos[i][1], 0)
		_costillas(p, p + d * 0.25 + Vector3(0, 0.05, 0), 0.062, c)
		_costillas(p + d * 0.25 + Vector3(0, 0.04, 0), p + d * 0.26 + Vector3(0, brazos[i][2], 0), 0.066, c)


func _costillas(a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	var z := x.cross(y)
	T.miembro("brizna", a, b, r * 0.86, r * 0.86, c * 0.62)
	for i in 12:
		var d := x * cos(TAU * i / 12) + z * sin(TAU * i / 12)
		T.miembro("brizna", a + d * r * 0.72, b + d * r * 0.66 + y * r * 0.2, r * 0.17, r * 0.15, T.tono(c, 0.08))
	for i in 8:
		var d := (x * T.rng.randfn() + z * T.rng.randfn()).normalized()
		_hoja(a.lerp(b, T.rng.randf()) + d * r * 0.98, d, 0.014, Color(0.75, 0.72, 0.52))


func _baobab() -> void:
	var c := Color(0.42, 0.32, 0.24)
	if T.etapa == 3:
		_tocon(0.20, c)
		return
	_raices(0.20, c)
	T.torno("madera", Transform3D(), [[0.0, 0.25, 0.25], [0.15, 0.21, 0.21], [0.45, 0.225, 0.225], [0.75, 0.18, 0.18], [0.90, 0.10, 0.10], [0.94, 0.0, 0.0]], c, 18, -0.05)
	var bolas: Array = []
	for i in 7:
		var a := TAU * i / 7 + T.rng.randf_range(-0.2, 0.2)
		var p := Vector3(cos(a) * 0.40, 1.16 + T.rng.randf_range(-0.05, 0.12), sin(a) * 0.40)
		T.miembro("madera", Vector3(cos(a) * 0.09, 0.80, sin(a) * 0.09), p, 0.062, 0.020, c)
		bolas.append([p, T.rng.randf_range(0.13, 0.19)])
	var quedan := bolas if T.etapa == 0 else ([bolas[0], bolas[2], bolas[4], bolas[5]] if T.etapa == 1 else [bolas[3]])
	_hojas(quedan, Vector3(0, 0.9, 0), [1500, 850, 220][T.etapa], [Color(0.30, 0.36, 0.12), Color(0.38, 0.42, 0.15), Color(0.44, 0.44, 0.18)], 0.032)
