extends RefCounted
## Bayas, minas, alijo y ruinas, con sus cuatro etapas (entero, a medias, casi agotado y agotado).

const Taller := preload("res://art/codigo/3d/taller.gd")
const ORO := Color(0.86, 0.60, 0.14)
const HIERRO := Color(0.42, 0.19, 0.11)
const TABLA := Color(0.40, 0.26, 0.14)
const SILLAR := Color(0.52, 0.49, 0.42)

var T: Taller


func hojas() -> Dictionary:
	var r := {}
	for k: String in ["berry_bush", "gold_mine", "stone_mine", "iron_vein", "cache", "ruins"]:
		r["resource/" + k] = {"tamano": Vector2i(104, 88), "ancla": Vector2i(44, 62), "etapas": true, "sombra_libre": true}
	return r


func construir(t: Taller, clave: String, _t: float) -> void:
	T = t
	T.rng.seed = hash(clave)
	match clave.get_file():
		"berry_bush": _bayas()
		"gold_mine": _mina(Color(0.40, 0.37, 0.34), ORO, "oro")
		"iron_vein": _mina(Color(0.27, 0.25, 0.26), HIERRO, "piedra")
		"stone_mine": _mina(Color(0.55, 0.55, 0.55), Color(0.68, 0.68, 0.67), "piedra")
		"cache": _alijo()
		"ruins": _ruinas()


func _azar(r: float) -> Vector3:
	var a := T.rng.randf() * TAU
	return Vector3(cos(a), 0, sin(a)) * r * sqrt(T.rng.randf())


func _hoja(p: Vector3, nor: Vector3, tam: float, c: Color) -> void:
	var u := nor.cross(Vector3(T.rng.randfn(), T.rng.randfn(), T.rng.randfn())).normalized()
	var v := (nor + Vector3(T.rng.randfn(), T.rng.randfn(), T.rng.randfn()) * 0.35).cross(u).normalized()
	T.lamina([p - u * tam, p + v * tam * 0.6, p + u * tam, p - v * tam * 0.6], nor, c)


func _bayas() -> void:
	var matas: Array = [[Vector3(-0.17, 0, 0.13), 0.25], [Vector3(0.16, 0, -0.12), 0.27], [Vector3(0.13, 0, 0.17), 0.21], [Vector3(-0.16, 0, -0.17), 0.22]]
	for m: Array in matas:
		var p: Vector3 = m[0]
		var r: float = m[1]
		for i in 7:
			T.miembro("madera", p, p + Vector3(T.rng.randfn() * 0.09, r * 1.1, T.rng.randfn() * 0.09), 0.014, 0.006, Color(0.28, 0.19, 0.11))
		var c := p + Vector3(0, r * 0.85, 0)
		var n: int = [620, 520, 330, 40][T.etapa]
		if T.etapa < 3:
			T.bola("brizna", Transform3D(Basis(), c), Vector3(r, r * 0.85, r) * 0.72, Color(0.05, 0.10, 0.03), 10)
		for i in n:
			var d := Vector3(T.rng.randfn(), T.rng.randfn(), T.rng.randfn()).normalized()
			_hoja(c + d * Vector3(r, r * 0.85, r) * T.rng.randf_range(0.75, 1.10), (d + Vector3(0, 0.25, 0)).normalized(), 0.032,
				T.tono([Color(0.13, 0.27, 0.07), Color(0.18, 0.33, 0.09), Color(0.24, 0.38, 0.12)][i % 3], 0.18))
		for i in int([26, 14, 5, 0][T.etapa]):
			var d := Vector3(T.rng.randfn(), absf(T.rng.randfn()) * 0.8, T.rng.randfn()).normalized()
			if d.x + d.z < -0.4:
				d = -Vector3(d.x, -d.y, d.z)
			T.bola("fruta", Transform3D(Basis(), c + d * Vector3(r, r * 0.85, r) * 1.08), Vector3.ONE * 0.026, T.tono(Color(0.72, 0.06, 0.09), 0.18), 8)


func _mina(roca: Color, veta: Color, mat: String) -> void:
	var grandes: Array = [
		[Vector3(-0.08, 0, -0.10), Vector3(0.27, 0.62, 0.25)], [Vector3(0.20, 0, -0.16), Vector3(0.20, 0.44, 0.20)],
		[Vector3(-0.18, 0, 0.17), Vector3(0.22, 0.38, 0.20)], [Vector3(0.14, 0, 0.16), Vector3(0.21, 0.30, 0.20)]]
	var escala: float = [1.0, 0.74, 0.46, 0.0][T.etapa]
	for g: Array in grandes:
		var r: Vector3 = g[1]
		if escala > 0.0:
			var s := Vector3(lerpf(0.75, 1.0, escala), escala, lerpf(0.75, 1.0, escala))
			T.penasco(g[0] - Vector3(0, 0.02, 0), r * s, T.tono(roca, 0.06), "piedra", 0.55, 0.24)
			for i in int([8, 6, 5][T.etapa]):
				var a := T.rng.randf_range(-0.9, 2.4)
				var k := T.rng.randf_range(0.12, 0.85)
				var p: Vector3 = g[0] + Vector3(cos(a) * r.x * s.x * (1.0 - k * 0.62), k * r.y * s.y, sin(a) * r.z * s.z * (1.0 - k * 0.62))
				var q := T.rng.randf_range(0.030, 0.062)
				T.penasco(p - Vector3(0, q * 0.8, 0), Vector3(q * 1.3, q * 1.6, q * 0.9), T.tono(veta, 0.14), mat, 0.7, 0.35)
	for i in 22:
		var p := _azar(0.46)
		var q := T.rng.randf_range(0.018, 0.055)
		var es_veta := i % 3 == 0
		T.penasco(p, Vector3(q, q, q), T.tono(veta if es_veta else roca, 0.12), mat if es_veta else "piedra", 0.1, 0.25)
	if T.etapa == 3: # hoyo de la mina agotada
		for i in 16:
			var a := TAU * i / 16
			T.penasco(Vector3(cos(a), 0, sin(a)) * 0.27, Vector3.ONE * T.rng.randf_range(0.05, 0.09), T.tono(roca, 0.1), "piedra", 0.1, 0.25)
		T.cilindro("brizna", Vector3.ZERO, 0.25, 0.25, 0.012, Color(0.07, 0.055, 0.045), 16)


## Provisiones de alguien: cajas, un barril, un saco y una lona.
func _alijo() -> void:
	var cajas: Array = [[Vector3(-0.14, 0, -0.12), 0.24, 0.3], [Vector3(0.17, 0, -0.10), 0.20, -0.2], [Vector3(-0.12, 0.24, -0.10), 0.18, 0.7]]
	for i in cajas.size():
		if i < [3, 2, 1, 1][T.etapa]:
			_caja(cajas[i][0], cajas[i][1], cajas[i][2], T.etapa == 3)
	if T.etapa < 2:
		var p := Vector3(0.10, 0, 0.20)
		T.torno("madera", Transform3D(Basis(), p), [[0.0, 0.085, 0.085], [0.14, 0.108, 0.108], [0.28, 0.085, 0.085], [0.281, 0.0, 0.0]], TABLA * 1.15, 14)
		for y: float in [0.06, 0.21]:
			T.cilindro("acero", p + Vector3(0, y, 0), 0.105, 0.107, 0.020, Color(0.34, 0.33, 0.32), 14)
	if T.etapa < 3:
		for i in 2 if T.etapa < 2 else 1:
			var p := Vector3(-0.20 + 0.17 * i, 0.0, 0.18 + 0.05 * i)
			T.torno("tela", Transform3D(Basis(Vector3.UP, i), p), [[0.0, 0.07, 0.06], [0.05, 0.095, 0.08], [0.13, 0.075, 0.065], [0.17, 0.025, 0.025], [0.21, 0.045, 0.045]], Color(0.58, 0.48, 0.32), 12, -0.06)
	else:
		for i in 7:
			var p := _azar(0.34) + Vector3(0, 0.012, 0)
			T.bloque("madera", Transform3D(Basis(Vector3.UP, T.rng.randf() * TAU), p), Vector3(0.20, 0.018, 0.05), T.tono(TABLA, 0.15))


func _caja(p: Vector3, l: float, giro: float, abierta: bool) -> void:
	var b := Basis(Vector3.UP, giro)
	var h := l * 0.5
	T.bloque("madera", Transform3D(b, p + Vector3(0, h * (0.5 if abierta else 1.0), 0)), Vector3(l * 0.94, l * (0.5 if abierta else 1.0), l * 0.94), TABLA * 0.75)
	if abierta:
		T.bloque("brizna", Transform3D(b, p + Vector3(0, l * 0.502, 0)), Vector3(l * 0.8, 0.004, l * 0.8), Color(0.05, 0.035, 0.02))
		return
	for i in 4:
		var y := l * (i + 0.5) / 4.0
		T.bloque("madera", Transform3D(b, p + Vector3(0, y, 0)), Vector3(l, l * 0.225, l), T.tono(TABLA * 1.2, 0.10))
		T.bloque("madera", Transform3D(b, p + b * Vector3(-h + l * (i + 0.5) / 4.0, l + 0.008, 0)), Vector3(l * 0.225, 0.018, l * 1.02), T.tono(TABLA * 1.35, 0.10))
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		T.bloque("madera", Transform3D(b, p + b * Vector3(q.x * h, h, q.y * h)), Vector3(0.035, l * 1.02, 0.035), TABLA)


## Arco y columnas de un templo antiguo, comidos por la hiedra.
func _ruinas() -> void:
	T.caja("piedra", Vector3(-0.38, 0, -0.38), Vector3(0.38, 0.05, 0.38), SILLAR * 0.85, 0.012)
	var alturas: Array = [[0.62, 0.62, 0.50, 0.24], [0.62, 0.34, 0.22, 0.20], [0.30, 0.20, 0.16, 0.10], [0.10, 0.06, 0.08, 0.05]][T.etapa]
	var sitios: Array = [Vector3(-0.27, 0.05, -0.27), Vector3(0.27, 0.05, -0.27), Vector3(-0.27, 0.05, 0.27), Vector3(0.27, 0.05, 0.27)]
	for i in 4:
		_columna(sitios[i], alturas[i], alturas[i] > 0.6)
	if T.etapa < 2:
		var n := 9 if T.etapa == 0 else 4
		for i in n: # dovelas del arco entre las dos columnas del fondo
			var a := PI * (i + 0.5) / 9.0
			var p := Vector3(-cos(a) * 0.27, 0.74 + sin(a) * 0.25, -0.27)
			T.bloque("piedra", Transform3D(Basis(Vector3(0, 0, 1), PI / 2 - a), p), Vector3(0.090, 0.12, 0.13), T.tono(SILLAR, 0.10), 0.006)
	for i in [4, 9, 13, 15][T.etapa]:
		var p := _azar(0.42)
		T.bloque("piedra", Transform3D(Basis.from_euler(Vector3(T.rng.randf_range(-0.4, 0.4), T.rng.randf() * TAU, T.rng.randf_range(-0.4, 0.4))), p + Vector3(0, 0.07, 0)),
			Vector3(0.12, 0.07, 0.09) * T.rng.randf_range(0.6, 1.1), T.tono(SILLAR, 0.12), 0.008)
	for i in 420:
		var s: int = T.rng.randi() % 4
		var a := T.rng.randf() * TAU
		var y := T.rng.randf() * T.rng.randf() * float(alturas[s])
		_hoja(sitios[s] + Vector3(cos(a) * 0.085, y, sin(a) * 0.085) + _azar(0.04), Vector3(cos(a), 0.4, sin(a)).normalized(), 0.022, T.tono(Color(0.16, 0.29, 0.09), 0.25))


func _columna(p: Vector3, alto: float, entera: bool) -> void:
	T.bloque("piedra", Transform3D(Basis(), p + Vector3(0, 0.025, 0)), Vector3(0.19, 0.05, 0.19), T.tono(SILLAR, 0.06), 0.004)
	var y := 0.05
	while y < alto - 0.02:
		var h := minf(0.13, alto - y)
		T.cilindro("piedra", p + Vector3(0, y, 0), 0.066, 0.064, h - 0.008, T.tono(SILLAR * 1.08, 0.08), 12)
		y += h
	if entera:
		T.bloque("piedra", Transform3D(Basis(), p + Vector3(0, alto + 0.03, 0)), Vector3(0.18, 0.06, 0.18), T.tono(SILLAR, 0.06), 0.004)
