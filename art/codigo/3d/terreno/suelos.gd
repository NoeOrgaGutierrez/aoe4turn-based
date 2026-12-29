extends RefCounted
## Suelos del mapa: cada uno es un cuadrado de LADO×LADO casillas que se repite sin costuras. Todo lo que se coloca se repite
## también al otro lado del borde, y las ondulaciones son sumas de ondas que encajan en LADO. En el juego los mezcla
## `src/ui/art/ground.gdshader`, así que aquí no hay bordes ni orillas.

const Taller := preload("res://art/codigo/3d/taller.gd")
const LADO := 8.0

var T: Taller
var _ondas: Dictionary = {}


func hojas() -> Dictionary:
	var r := {}
	for s: String in ["hierba", "tierra", "arena", "nieve", "bosque", "roca", "lecho", "agua"]:
		r["ground/" + s] = {"suelo": true, "tamano": Vector2i(512, 256), "ancla": Vector2i(256, 128)}
	return r


func construir(t: Taller, clave: String, _t: float) -> void:
	T = t
	T.rng.seed = hash(clave)
	call("_" + clave.get_file())


## Ondulación suave de -1 a 1 que se repite cada LADO; `n` es cuántas olas caben a lo ancho.
func _onda(x: float, z: float, n: int, sem := 0) -> float:
	var id := "%d_%d" % [n, sem]
	if not _ondas.has(id):
		var r := RandomNumberGenerator.new()
		r.seed = hash(id)
		var l: Array = []
		while l.size() < 12: # repartidas en todas las direcciones: si no, el suelo sale rayado
			var k := Vector2i(Vector2.from_angle(PI * (l.size() + r.randf()) / 12.0) * r.randf_range(0.5, 1.1) * n)
			if k != Vector2i.ZERO:
				l.append([k.x * TAU / LADO, k.y * TAU / LADO, r.randf() * TAU])
		_ondas[id] = l
	var s := 0.0
	for o: Array in _ondas[id]:
		s += sin(x * o[0] + z * o[1] + o[2])
	return s / 4.4


## Las copias de un punto que caen dentro de la foto (un rombo de LADO casillas de radio, con margen).
func _copias(p: Vector2, margen := 0.6) -> Array[Vector3]:
	var r: Array[Vector3] = []
	for i in range(-2, 3):
		for j in range(-2, 3):
			var q := p + Vector2(i, j) * LADO
			if absf(q.x - q.y) < LADO + margen and absf(q.x + q.y) < LADO + margen:
				r.append(Vector3(q.x, 0, q.y))
	return r


func _azar() -> Vector2:
	return Vector2(T.rng.randf(), T.rng.randf()) * LADO


## Terreno base: `alto(x, z)` y `color(x, z)` tienen que repetirse cada LADO.
func _manto(alto: Callable, color: Callable, paso := 0.0625) -> void:
	var n := int(LADO * 1.1 / paso)
	var s: SurfaceTool = T.st["brizna"]
	var v := func(i: int, j: int) -> void:
		var x := i * paso
		var z := j * paso
		var e := 0.03
		var h: float = alto.call(x, z)
		s.set_color(color.call(x, z))
		s.set_normal(Vector3(h - float(alto.call(x + e, z)), e, h - float(alto.call(x, z + e))).normalized())
		s.set_uv(Vector2.ZERO)
		s.set_uv2(Vector2.ZERO)
		s.add_vertex(Vector3(x, h, z))
	for i in range(-n, n):
		for j in range(-n, n):
			if absi(i - j) * paso > LADO + 0.3 or absi(i + j) * paso > LADO + 0.3:
				continue
			for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				v.call(i + q[0], j + q[1])


## Mechón de hierba: unas briznas que salen del mismo punto.
func _mechon(p: Vector2, alto: float, colores: Array, cuantas: int, abre := 0.05) -> void:
	var l: Array = []
	for i in cuantas:
		var a := T.rng.randf() * TAU
		l.append([Vector3(cos(a), 0, sin(a)) * T.rng.randf() * 0.03, Vector3(cos(a) * abre * T.rng.randf(), alto * T.rng.randf_range(0.6, 1.1), sin(a) * abre * T.rng.randf()),
			T.tono(colores[T.rng.randi() % colores.size()], 0.14)])
	for q in _copias(p):
		for b: Array in l:
			var base: Vector3 = q + b[0]
			var punta: Vector3 = base + b[1]
			var lado := Vector3(0.011, 0, -0.011)
			T.lamina([base - lado, base + lado, punta], (Vector3.UP * 1.2 + b[1] * 4.0).normalized(), b[2])


func _piedra(p: Vector2, r: float, c: Color, chata := 0.55, mat := "piedra") -> void:
	var col := T.tono(c, 0.12)
	var giro := Basis.from_euler(Vector3(T.rng.randf_range(-0.2, 0.2), T.rng.randf() * TAU, T.rng.randf_range(-0.2, 0.2)))
	var tam := Vector3(r, r * chata, r * T.rng.randf_range(0.65, 0.95))
	for q in _copias(p):
		var pts: Array = []
		for j in 5:
			var a := -0.3 + (PI / 2 + 0.3) * j / 4
			pts.append([sin(a) * tam.y, cos(a) * tam.x, cos(a) * tam.z])
		var s: SurfaceTool = T.st["brizna"]
		var P: Array = []
		for f: Array in pts:
			var fila: Array = []
			for i in 9:
				var a := TAU * i / 8
				fila.append(giro * Vector3(cos(a) * f[1], f[0], sin(a) * f[2]))
			P.append(fila)
		for j in 4:
			for i in 8:
				for k: Array in [[j, i], [j + 1, i + 1], [j + 1, i], [j, i], [j, i + 1], [j + 1, i + 1]]:
					var v: Vector3 = P[k[0]][k[1]]
					s.set_color(col)
					s.set_normal((v / tam).normalized())
					s.set_uv(Vector2.ZERO)
					s.set_uv2(Vector2.ZERO)
					s.add_vertex(q + v)


func _hierba() -> void:
	_manto(func(x: float, z: float) -> float: return 0.02 * _onda(x, z, 9),
		func(x: float, z: float) -> Color: return Color(0.17, 0.24, 0.07).lerp(Color(0.25, 0.27, 0.10), 0.5 + 0.5 * _onda(x, z, 11, 1)))
	for i in 9500:
		var p := _azar()
		var k := clampf(0.5 + 0.42 * _onda(p.x, p.y, 5, 2) + T.rng.randf_range(-0.2, 0.2), 0, 1)
		var c := Color(0.22, 0.37, 0.09).lerp(Color(0.36, 0.45, 0.13), k)
		_mechon(p, 0.075 + 0.03 * k, [c, c * 0.9, c * 1.1], 4)
	for i in 70:
		_piedra(_azar(), T.rng.randf_range(0.02, 0.05), Color(0.48, 0.46, 0.40))
	for i in 34:
		var p := _azar()
		var c: Color = [Color(0.93, 0.90, 0.78), Color(0.90, 0.76, 0.25), Color(0.80, 0.78, 0.92)][i % 3]
		for j in 5:
			var d := Vector2(T.rng.randfn(), T.rng.randfn()) * 0.10
			for q in _copias(p + d):
				var o := q + Vector3(0, 0.10, 0)
				T.lamina([o + Vector3(-0.022, 0, 0), o + Vector3(0, 0, 0.022), o + Vector3(0.022, 0, 0), o + Vector3(0, 0, -0.022)], Vector3.UP, c)


func _tierra() -> void:
	_manto(func(x: float, z: float) -> float: return 0.035 * _onda(x, z, 13) + 0.02 * _onda(x, z, 27, 1),
		func(x: float, z: float) -> Color: return Color(0.36, 0.26, 0.16).lerp(Color(0.47, 0.36, 0.23), 0.5 + 0.35 * _onda(x, z, 6, 2) + 0.25 * _onda(x, z, 30, 3)))
	for i in 900:
		_piedra(_azar(), T.rng.randf_range(0.012, 0.045), [Color(0.46, 0.40, 0.32), Color(0.36, 0.29, 0.20), Color(0.52, 0.48, 0.42)][i % 3])
	for i in 260:
		_mechon(_azar(), 0.07, [Color(0.34, 0.38, 0.13), Color(0.42, 0.40, 0.18)], 3)


func _arena() -> void:
	var alto := func(x: float, z: float) -> float:
		var d := 0.55 * _onda(x, z, 2, 5)
		return 0.013 * sin((x * 11 + z * 7) * TAU / LADO * 2.0 + d * 5.0) * (0.6 + 0.4 * _onda(x, z, 4, 1)) + 0.05 * _onda(x, z, 3, 2)
	_manto(alto, func(x: float, z: float) -> Color:
		return Color(0.52, 0.42, 0.27).lerp(Color(0.61, 0.51, 0.34), 0.5 + 0.4 * _onda(x, z, 4, 3) + 0.12 * _onda(x, z, 40, 4)), 0.05)
	for i in 260:
		_piedra(_azar(), T.rng.randf_range(0.012, 0.04), [Color(0.60, 0.48, 0.33), Color(0.50, 0.40, 0.29)][i % 2])
	for i in 60:
		_mechon(_azar(), 0.12, [Color(0.56, 0.50, 0.24), Color(0.48, 0.44, 0.20)], 6, 0.09)


func _nieve() -> void:
	_manto(func(x: float, z: float) -> float: return 0.07 * _onda(x, z, 4) + 0.025 * _onda(x, z, 11, 1) + 0.004 * _onda(x, z, 40, 2),
		func(x: float, z: float) -> Color: return Color(0.54, 0.57, 0.62).lerp(Color(0.60, 0.62, 0.65), 0.5 + 0.5 * _onda(x, z, 7, 3)))
	for i in 40:
		_piedra(_azar(), T.rng.randf_range(0.03, 0.07), Color(0.45, 0.46, 0.50))
	for i in 130:
		_mechon(_azar(), 0.10, [Color(0.45, 0.42, 0.28), Color(0.36, 0.36, 0.24)], 4, 0.07)


func _bosque() -> void:
	_manto(func(x: float, z: float) -> float: return 0.05 * _onda(x, z, 10) + 0.02 * _onda(x, z, 25, 1),
		func(x: float, z: float) -> Color: return Color(0.16, 0.15, 0.07).lerp(Color(0.22, 0.25, 0.09), 0.5 + 0.5 * _onda(x, z, 5, 2)))
	for i in 4200:
		var p := _azar()
		var k := 0.5 + 0.5 * _onda(p.x, p.y, 5, 2)
		if T.rng.randf() < k + 0.25:
			_mechon(p, 0.07 + 0.04 * k, [Color(0.17, 0.29, 0.09), Color(0.22, 0.33, 0.10), Color(0.27, 0.34, 0.12)], 4)
	for i in 3600:
		var p := _azar()
		var c := T.tono([Color(0.46, 0.27, 0.10), Color(0.38, 0.22, 0.09), Color(0.55, 0.38, 0.13), Color(0.48, 0.18, 0.08), Color(0.30, 0.20, 0.10)][i % 5], 0.15)
		var a := T.rng.randf() * TAU
		var u := Vector3(cos(a), T.rng.randf_range(-0.3, 0.3), sin(a)) * 0.030
		var w := Vector3(-sin(a), T.rng.randf_range(-0.3, 0.3), cos(a)) * 0.017
		var y := T.rng.randf_range(0.03, 0.08)
		for q in _copias(p):
			T.lamina([q - u + Vector3.UP * y, q + w + Vector3.UP * y, q + u + Vector3.UP * y, q - w + Vector3.UP * y], (Vector3.UP + u * 9.0).normalized(), c)
	for i in 60:
		_piedra(_azar(), T.rng.randf_range(0.03, 0.07), Color(0.33, 0.36, 0.26))


func _roca() -> void:
	_manto(func(x: float, z: float) -> float: return 0.06 * _onda(x, z, 9) + 0.04 * _onda(x, z, 20, 1) + 0.015 * _onda(x, z, 45, 4),
		func(x: float, z: float) -> Color: return Color(0.27, 0.26, 0.25).lerp(Color(0.38, 0.36, 0.33), 0.5 + 0.5 * _onda(x, z, 8, 2)), 0.05)
	for i in 1500:
		_piedra(_azar(), T.rng.randf_range(0.03, 0.13) * T.rng.randf_range(0.5, 1.2), [Color(0.40, 0.38, 0.36), Color(0.33, 0.32, 0.32), Color(0.45, 0.42, 0.37)][i % 3], 0.6)
	for i in 380:
		_mechon(_azar(), 0.07, [Color(0.30, 0.34, 0.15), Color(0.36, 0.36, 0.19)], 4)


func _lecho() -> void:
	_manto(func(x: float, z: float) -> float: return 0.03 * _onda(x, z, 9),
		func(x: float, z: float) -> Color: return Color(0.42, 0.36, 0.25).lerp(Color(0.52, 0.45, 0.32), 0.5 + 0.5 * _onda(x, z, 9, 2)))
	for i in 4200:
		_piedra(_azar(), T.rng.randf_range(0.025, 0.075), [Color(0.52, 0.48, 0.40), Color(0.42, 0.40, 0.36), Color(0.60, 0.53, 0.42), Color(0.36, 0.33, 0.28)][i % 4], 0.5)


## El agua solo guarda la luz de las olas, en gris: el color según la profundidad lo pone el juego.
func _agua() -> void:
	_manto(func(x: float, z: float) -> float:
		return 0.030 * _onda(x, z, 7) + 0.022 * _onda(x, z, 14, 1) + 0.012 * _onda(x, z, 28, 2) + 0.006 * _onda(x, z, 50, 3),
		func(_x: float, _z: float) -> Color: return Color(0.5, 0.5, 0.5), 0.045)
