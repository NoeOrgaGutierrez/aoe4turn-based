extends RefCounted
## Picos de montaña. Los cuatro fotogramas no son etapas: son cuatro picos distintos, dos altos con nieve y dos riscos bajos.

const Taller := preload("res://art/codigo/3d/taller.gd")
const ROCA := Color(0.36, 0.34, 0.32)

var T: Taller


func hojas() -> Dictionary:
	return {"resource/mountain_peak": {"tamano": Vector2i(152, 152), "ancla": Vector2i(66, 122), "etapas": true, "sombra_libre": true}}


func construir(t: Taller, _clave: String, _t: float) -> void:
	T = t
	T.rng.seed = 40 + T.etapa
	match T.etapa:
		0:
			_pico(Vector3(-0.05, 0, -0.10), 0.95, 1.85, 0.50)
			_pico(Vector3(0.42, 0, 0.10), 0.58, 1.15, 0.72)
			_pico(Vector3(-0.32, 0, 0.40), 0.50, 0.80, 2.0)
		1:
			_pico(Vector3(0.22, 0, -0.22), 0.80, 1.45, 0.58)
			_pico(Vector3(-0.34, 0, 0.16), 0.74, 1.62, 0.55)
			_pico(Vector3(0.24, 0, 0.36), 0.52, 0.72, 2.0)
		2:
			_pico(Vector3(-0.16, 0, 0.04), 0.74, 0.90, 2.0)
			_pico(Vector3(0.32, 0, -0.14), 0.56, 0.62, 2.0)
			_pico(Vector3(0.10, 0, 0.38), 0.40, 0.38, 2.0)
		3:
			_pico(Vector3(0.20, 0, 0.10), 0.66, 0.66, 2.0)
			_pico(Vector3(-0.28, 0, -0.16), 0.62, 0.80, 2.0)
	for i in 26:
		var a := T.rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * T.rng.randf_range(0.62, 0.88)
		T.penasco(p, Vector3.ONE * T.rng.randf_range(0.035, 0.12), T.tono(ROCA, 0.10), "piedra", 0.25, 0.22)


## Monte con aristas que bajan desde la cumbre. `nieve` es la altura (0-1) desde la que está nevado.
func _pico(c: Vector3, r: float, alto: float, nieve: float) -> void:
	var filas := 30
	var lados := 64
	var fase := T.rng.randf() * TAU
	var aristas: Array = []
	for i in lados:
		var a := TAU * i / lados
		aristas.append(0.26 * sin(a * 3.0 + fase) + 0.17 * sin(a * 5.0 + fase * 2.0) + 0.12 * sin(a * 11.0 + fase * 3.0) + 0.05 * sin(a * 23.0 + fase))
	var P: Array = []
	for j in filas + 1:
		var k := float(j) / filas
		var fila: Array = []
		for i in lados:
			var a := TAU * i / lados + 0.16 * sin(k * 8.0 + fase)
			var ancho: float = r * (pow(1.0 - k, 1.25) * 0.55 + (1.0 - k) * 0.45) * (1.0 + aristas[i] * (0.4 + 0.9 * k)) * T.rng.randf_range(0.965, 1.035)
			var y: float = alto * k * (1.0 + aristas[i] * 0.10) + T.rng.randf_range(-0.012, 0.012) * (1.0 if j > 0 else 0.0)
			fila.append(c + Vector3(cos(a) * ancho, y, sin(a) * ancho))
		fila.append(fila[0])
		P.append(fila)
	var sem := T.rng.randf()
	for j in filas:
		for i in lados:
			var q: Array = [P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i]]
			for t: Array in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
				var k := (j + 0.5) / filas
				var col := T.tono(ROCA.lerp(Color(0.42, 0.37, 0.31), 0.5 + 0.5 * sin(k * 34.0 + i * 0.18)), 0.09)
				if k > nieve + 0.07 * sin(i * 0.8) + 0.05 * sin(i * 2.1) and n.y > lerpf(0.30, 0.02, k):
					col = T.tono(Color(0.72, 0.75, 0.80), 0.04)
				elif k < 0.16 and n.y > 0.25:
					col = T.tono(Color(0.30, 0.32, 0.18), 0.12)
				T._cara("piedra", t, col, t.map(func(v: Vector3) -> Vector3: return v - c), sem)
