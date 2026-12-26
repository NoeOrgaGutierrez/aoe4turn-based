extends RefCounted
## Ciervo y mamut: vivos, recién cazados, a medio despiezar y en los huesos.

const Taller := preload("res://art/codigo/3d/taller.gd")
const HUESO := Color(0.66, 0.60, 0.47)
const CARNE := Color(0.42, 0.10, 0.08)
## Ejes del animal: mira hacia la izquierda de la pantalla; `L` es su costado, hacia quien mira.
const F := Vector3(-0.7071, 0, 0.7071)
const L := Vector3(0.7071, 0, 0.7071)

var T: Taller


func hojas() -> Dictionary:
	return {
		"resource/deer": {"tamano": Vector2i(104, 88), "ancla": Vector2i(48, 62), "etapas": true, "sombra_libre": true},
		"resource/mammoth": {"tamano": Vector2i(120, 104), "ancla": Vector2i(54, 74), "etapas": true, "sombra_libre": true},
	}


func construir(t: Taller, clave: String, _t: float) -> void:
	T = t
	T.rng.seed = hash(clave)
	if clave.ends_with("deer"):
		_ciervo()
	else:
		_mamut()


## Punto del animal: hacia delante, arriba y hacia quien mira.
func _p(f: float, y: float, l: float) -> Vector3:
	return F * f + Vector3(0, y, 0) + L * l


## Manto de pelo sobre un elipsoide de ejes (F, Y, L): mechones que caen.
func _pelo(c: Vector3, r: Vector3, n: int, largo: float, colores: Array, cae := 1.0) -> void:
	for i in n:
		var d := Vector3(T.rng.randfn(), T.rng.randfn(), T.rng.randfn()).normalized()
		var nor := (F * d.x / r.x + Vector3(0, d.y / r.y, 0) + L * d.z / r.z).normalized()
		var p := c + F * d.x * r.x + Vector3(0, d.y * r.y, 0) + L * d.z * r.z
		var baja := (Vector3(0, -cae, 0) - F * 0.35 + nor * 0.30).normalized() * largo * T.rng.randf_range(0.6, 1.2)
		var u := nor.cross(baja).normalized() * largo * 0.16
		T.lamina([p - u, p + u, p + baja], (nor + Vector3(0, 0.15, 0)).normalized(), T.tono(colores[T.rng.randi() % colores.size()], 0.14))


func _cuerpo(c: Vector3, r: Vector3, col: Color, mat := "cuero") -> void:
	T.bola(mat, Transform3D(Basis(F, Vector3.UP, F.cross(Vector3.UP)), c), r, col, 16)


func _costillas(c: Vector3, largo: float, r: float, n: int, g: float) -> void:
	T.miembro("cal", c + F * largo * 0.5, c - F * largo * 0.6, g * 1.4, g, HUESO)
	for i in n:
		var b := c + F * largo * (0.42 - 0.84 * i / (n - 1.0))
		var hondo := r * (0.55 + 0.45 * sin(PI * (i + 0.8) / (n + 0.6)))
		for l: float in [-1.0, 1.0]:
			var ant := b
			for j in 5:
				var a := PI * 0.80 * (j + 1) / 5.0
				var p := b + L * l * sin(a) * hondo + Vector3(0, (cos(a) - 1.0) * hondo * 0.62, 0) - F * 0.10 * r * j
				T.miembro("cal", ant, p, g, g * 0.85, T.tono(HUESO, 0.08))
				ant = p


func _ciervo() -> void:
	var piel := Color(0.46, 0.27, 0.13)
	match T.etapa:
		0:
			_cuerpo(_p(-0.02, 0.50, 0), Vector3(0.27, 0.125, 0.105), piel)
			_cuerpo(_p(0.16, 0.52, 0), Vector3(0.13, 0.135, 0.105), piel * 0.95)
			_cuerpo(_p(-0.22, 0.52, 0), Vector3(0.11, 0.125, 0.105), piel)
			_cuerpo(_p(-0.02, 0.43, 0), Vector3(0.22, 0.07, 0.08), Color(0.62, 0.50, 0.36))
			_cuerpo(_p(-0.325, 0.55, 0), Vector3(0.030, 0.055, 0.035), Color(0.70, 0.64, 0.52))
			for q: Array in [[0.17, 0.06, 0.02], [0.19, -0.06, -0.03], [-0.22, 0.06, -0.03], [-0.20, -0.06, 0.03]]:
				var rod := _p(q[0] + q[2], 0.24, q[1])
				T.miembro("cuero", _p(q[0], 0.46, q[1]), rod, 0.050, 0.024, piel)
				T.miembro("cuero", rod, _p(q[0], 0.03, q[1]), 0.021, 0.016, piel * 0.8)
				T.miembro("cuero", _p(q[0], 0.03, q[1]), _p(q[0] + 0.02, 0.008, q[1]), 0.020, 0.020, Color(0.10, 0.08, 0.07))
			T.miembro("cuero", _p(0.22, 0.56, 0), _p(0.33, 0.80, 0), 0.080, 0.050, piel * 0.95)
			_cabeza_ciervo(_p(0.36, 0.84, 0), piel, Vector3(0, 0, 0))
			for i in 9:
				T.bola("cal", Transform3D(Basis(), _p(-0.20 + 0.035 * i, 0.58 + 0.018 * (i % 3), 0.085)), Vector3.ONE * 0.009, Color(0.72, 0.62, 0.45), 6)
		1:
			_cuerpo(_p(-0.02, 0.10, 0), Vector3(0.28, 0.10, 0.13), piel)
			_cuerpo(_p(0.02, 0.11, 0.07), Vector3(0.17, 0.07, 0.08), Color(0.60, 0.48, 0.34))
			for q: Array in [[0.18, 0.30], [0.10, 0.27], [-0.18, 0.31], [-0.26, 0.28]]:
				T.miembro("cuero", _p(q[0], 0.08, 0.08), _p(q[0] + 0.05, 0.035, q[1]), 0.036, 0.015, piel * 0.85)
			T.miembro("cuero", _p(0.22, 0.11, 0), _p(0.37, 0.07, 0.07), 0.070, 0.045, piel)
			_cabeza_ciervo(_p(0.42, 0.07, 0.10), piel, Vector3(0, -0.12, 0))
			T.miembro("madera", _p(-0.04, 0.15, 0.06), _p(-0.14, 0.52, 0.18), 0.010, 0.010, Color(0.45, 0.32, 0.18))
			for i in 3:
				T.lamina([_p(-0.13, 0.47, 0.17), _p(-0.17 + 0.03 * i, 0.56, 0.18), _p(-0.14, 0.54, 0.185)], Vector3.UP, Color(0.75, 0.70, 0.60))
		2:
			_cuerpo(_p(-0.16, 0.09, 0), Vector3(0.14, 0.09, 0.12), piel)
			_cuerpo(_p(0.06, 0.06, 0), Vector3(0.18, 0.05, 0.10), CARNE)
			_costillas(_p(0.06, 0.20, 0), 0.26, 0.11, 6, 0.011)
			T.miembro("cuero", _p(-0.20, 0.07, 0.07), _p(-0.16, 0.03, 0.30), 0.036, 0.015, piel * 0.85)
			_cabeza_ciervo(_p(0.40, 0.07, 0.08), piel, Vector3(0, -0.12, 0))
		3:
			_costillas(_p(0.0, 0.16, 0), 0.32, 0.10, 6, 0.011)
			_cabeza_ciervo(_p(0.38, 0.05, 0.06), HUESO, Vector3(0, -0.12, 0))
			for q: Array in [[-0.28, 0.12], [0.16, 0.26], [-0.10, 0.28]]:
				T.miembro("cal", _p(q[0], 0.018, q[1]), _p(q[0] + 0.13, 0.018, q[1] + 0.04), 0.013, 0.011, HUESO)


func _cabeza_ciervo(p: Vector3, piel: Color, tumba: Vector3) -> void:
	_cuerpo(p, Vector3(0.060, 0.045, 0.040), piel)
	T.miembro("cuero", p + F * 0.03, p + F * 0.105 + Vector3(0, -0.030, 0), 0.032, 0.020, piel * 0.9)
	T.bola("cuero", Transform3D(Basis(), p + F * 0.118 + Vector3(0, -0.030, 0)), Vector3.ONE * 0.014, Color(0.07, 0.06, 0.06), 6)
	T.bola("cuero", Transform3D(Basis(), p + F * 0.03 + L * 0.036 + Vector3(0, 0.012, 0)), Vector3.ONE * 0.009, Color(0.04, 0.03, 0.03), 6)
	for l: float in [-1.0, 1.0]:
		var o := p - F * 0.025 + L * l * 0.035 + Vector3(0, 0.03, 0)
		T.lamina([o, o + L * l * 0.055 + Vector3(0, 0.020, 0) - F * 0.01, o - F * 0.030 + Vector3(0, 0.015, 0)], (L * l + Vector3.UP).normalized(), piel * 0.85)
		# Asta: un arco hacia atrás y arriba con tres puntas.
		var a := p + L * l * 0.018 + Vector3(0, 0.040, 0)
		var b := a - F * 0.07 + L * l * 0.07 + Vector3(0, 0.12, 0) + tumba
		var c := b + F * 0.03 + L * l * 0.03 + Vector3(0, 0.13, 0) + tumba * 0.6
		T.miembro("cal", a, b, 0.013, 0.011, HUESO * 0.85)
		T.miembro("cal", b, c, 0.011, 0.006, HUESO * 0.9)
		T.miembro("cal", a.lerp(b, 0.45), a.lerp(b, 0.45) + F * 0.075 + Vector3(0, 0.05, 0), 0.009, 0.004, HUESO * 0.9)
		T.miembro("cal", b, b + F * 0.085 + Vector3(0, 0.055, 0), 0.009, 0.004, HUESO * 0.9)
		T.miembro("cal", b.lerp(c, 0.5), b.lerp(c, 0.5) - F * 0.05 + Vector3(0, 0.06, 0), 0.008, 0.004, HUESO * 0.9)


func _mamut() -> void:
	var pelo: Array = [Color(0.27, 0.14, 0.07), Color(0.34, 0.18, 0.09), Color(0.21, 0.11, 0.06)]
	var base: Color = pelo[2]
	match T.etapa:
		0:
			for q: Array in [[0.26, 0.13], [0.30, -0.13], [-0.30, 0.13], [-0.26, -0.13]]:
				T.miembro("cuero", _p(q[0], 0.50, q[1]), _p(q[0], 0.07, q[1]), 0.125, 0.095, base)
				_pelo(_p(q[0], 0.30, q[1]), Vector3(0.12, 0.22, 0.12), 260, 0.13, pelo)
				T.cilindro("cuero", _p(q[0], 0, q[1]), 0.105, 0.10, 0.05, Color(0.17, 0.13, 0.10), 12)
			for b: Array in [[_p(-0.10, 0.66, 0), Vector3(0.42, 0.27, 0.25)], [_p(0.17, 0.78, 0), Vector3(0.24, 0.25, 0.22)]]:
				_cuerpo(b[0], b[1], base)
				_pelo(b[0], b[1], 1500, 0.17, pelo)
			_cabeza_mamut(_p(0.50, 0.86, 0), pelo, true)
			T.miembro("cuero", _p(-0.50, 0.70, 0), _p(-0.57, 0.40, 0), 0.026, 0.012, base)
		1:
			_cuerpo(_p(-0.08, 0.22, 0), Vector3(0.46, 0.22, 0.29), base)
			_pelo(_p(-0.08, 0.22, 0), Vector3(0.46, 0.22, 0.29), 1900, 0.16, pelo, 0.7)
			for q: Array in [[0.22, 0.42], [0.08, 0.38], [-0.28, 0.44], [-0.42, 0.40]]:
				T.miembro("cuero", _p(q[0], 0.14, 0.18), _p(q[0] + 0.03, 0.085, q[1]), 0.105, 0.085, base)
				_pelo(_p(q[0], 0.13, 0.28), Vector3(0.10, 0.09, 0.12), 170, 0.10, pelo, 0.7)
			_cabeza_mamut(_p(0.48, 0.24, 0.06), pelo, false)
			for i in 2:
				T.miembro("madera", _p(-0.12 + 0.2 * i, 0.34, 0.12), _p(-0.26 + 0.3 * i, 0.86, 0.24), 0.013, 0.012, Color(0.48, 0.34, 0.19))
		2:
			_cuerpo(_p(-0.30, 0.18, 0), Vector3(0.24, 0.18, 0.25), base)
			_pelo(_p(-0.30, 0.18, 0), Vector3(0.24, 0.18, 0.25), 900, 0.15, pelo, 0.7)
			_cuerpo(_p(0.06, 0.10, 0), Vector3(0.30, 0.09, 0.22), CARNE)
			_costillas(_p(0.08, 0.44, 0), 0.44, 0.25, 7, 0.022)
			_cabeza_mamut(_p(0.50, 0.20, 0.06), pelo, false)
		3:
			_costillas(_p(-0.04, 0.38, 0), 0.62, 0.23, 8, 0.022)
			_cabeza_mamut(_p(0.48, 0.14, 0.05), [], false)
			for q: Array in [[-0.46, 0.20], [0.08, 0.42], [-0.22, 0.40]]:
				T.miembro("cal", _p(q[0], 0.035, q[1]), _p(q[0] + 0.24, 0.035, q[1] + 0.05), 0.032, 0.026, HUESO)


## Sin `pelo`, la calavera. De pie, la trompa cuelga; tumbado, descansa en el suelo.
func _cabeza_mamut(p: Vector3, pelo: Array, de_pie: bool) -> void:
	var hueso: bool = pelo.is_empty()
	var base: Color = HUESO if hueso else pelo[2]
	_cuerpo(p, Vector3(0.155, 0.185, 0.145) * (0.85 if hueso else 1.0), base, "cal" if hueso else "cuero")
	if hueso:
		T.bola("brizna", Transform3D(Basis(), p + F * 0.05 + L * 0.115), Vector3.ONE * 0.034, Color(0.06, 0.05, 0.04), 8)
	else:
		_pelo(p, Vector3(0.155, 0.185, 0.145), 480, 0.11, pelo)
		_pelo(p + Vector3(0, 0.17, 0), Vector3(0.09, 0.07, 0.08), 170, 0.10, pelo)
		T.bola("cuero", Transform3D(Basis(), p + F * 0.09 + L * 0.125 + Vector3(0, 0.02, 0)), Vector3.ONE * 0.016, Color(0.03, 0.02, 0.02), 6)
		var o := p - F * 0.07 + L * 0.15 + Vector3(0, 0.02, 0)
		T.lamina([o + Vector3(0, 0.07, 0), o + F * 0.05, o - Vector3(0, 0.12, 0), o - F * 0.09 - Vector3(0, 0.02, 0)], (L + Vector3(0, 0.3, 0)).normalized(), pelo[1] * 0.85)
		var a := p + F * 0.12 - Vector3(0, 0.05, 0)
		for i in 9:
			var k := (i + 1) / 9.0
			var b := p + (F * (0.17 + 0.05 * sin(k * 5.0)) + Vector3(0, -0.05 - 0.68 * k, 0) if de_pie else F * (0.14 + 0.34 * k) + Vector3(0, -0.05 - 0.10 * k, 0) + L * 0.10 * sin(k * 4.0))
			T.miembro("cuero", a, b, 0.070 * (1.0 - 0.62 * (k - 0.11)), 0.070 * (1.0 - 0.62 * k), T.tono(pelo[1], 0.10))
			a = b
	for l: float in [-1.0, 1.0]:
		var a := p + F * 0.10 + L * l * 0.085 - Vector3(0, 0.10, 0)
		for i in 9: # colmillo: baja, se abre y vuelve a subir
			var k := (i + 1) / 9.0
			var b := p + F * (0.10 + 0.36 * sin(k * 2.0)) + L * l * (0.085 + 0.10 * sin(k * PI)) + Vector3(0, (-0.10 - 0.30 * sin(k * 2.5) + 0.16 * k * k) * (1.0 if de_pie else 0.28), 0)
			T.miembro("cal", a, b, 0.032 * (1.05 - 0.75 * (k - 0.11)), 0.032 * (1.05 - 0.75 * k), Color(0.74, 0.68, 0.54))
			a = b
