extends RefCounted
## Lugar sagrado: círculo de piedras de 3×3 casillas. Se pisa: el suelo es llano y las piedras altas van solo en el arco del fondo, para no
## tapar a las tropas que lo ocupan; las de delante son bajas.

const Taller := preload("res://art/codigo/3d/taller.gd")
const LOSA: Array[Color] = [Color(0.56, 0.53, 0.46), Color(0.50, 0.48, 0.42), Color(0.60, 0.56, 0.47)]
const MENHIR := Color(0.47, 0.46, 0.43)
const MUSGO := Color(0.24, 0.33, 0.13)
const ORO := Color(0.86, 0.62, 0.18)

var T: Taller


func hojas() -> Dictionary:
	return {"resource/holy_site": {"tamano": Vector2i(224, 192), "ancla": Vector2i(112, 120), "cuadros": 1, "sombra_libre": true}}


func construir(t: Taller, clave: String, _t: float) -> void:
	T = t
	T.rng.seed = hash(clave)
	_suelo()
	_piedras()


## Losas en anillos alrededor de un sol de oro, con juntas de hierba y el borde gastado.
func _suelo() -> void:
	T.cilindro("tierra", Vector3.ZERO, 1.30, 1.27, 0.012, Color(0.30, 0.27, 0.18), 40)
	for anillo: Array in [[0.42, 0.68, 11], [0.71, 0.97, 17], [1.00, 1.25, 23]]:
		var n: int = anillo[2]
		for i in n:
			if anillo[0] > 0.9 and T.rng.randf() < 0.10:
				continue # falta alguna losa
			var a := TAU * (i + 0.5) / n + T.rng.randf_range(-0.02, 0.02)
			_losa(a, anillo[0], anillo[1] - T.rng.randf() * 0.04, TAU / n * 0.93)
	T.cilindro("piedra", Vector3.ZERO, 0.40, 0.385, 0.045, Color(0.63, 0.59, 0.50), 28)
	T.cilindro("oro", Vector3(0, 0.045, 0), 0.155, 0.15, 0.008, ORO, 20)
	for i in 12:
		var a := TAU * i / 12
		var d := Vector3(cos(a), 0, sin(a))
		var largo := 0.15 if i % 2 == 0 else 0.09
		T.viga(d * 0.19 + Vector3(0, 0.047, 0), d * (0.19 + largo) + Vector3(0, 0.047, 0), 0.028, ORO, "oro", 0.028)


## Una losa de sector, con la cara de arriba y el canto.
func _losa(a: float, r0: float, r1: float, arco: float) -> void:
	var y := 0.034 + T.rng.randf() * 0.014
	var c := T.tono(LOSA[T.rng.randi() % LOSA.size()], 0.10)
	var b: Array = []
	for q: Array in [[a - arco / 2, r0], [a + arco / 2, r0], [a + arco / 2, r1], [a - arco / 2, r1]]:
		b.append(Vector3(cos(q[0]), 0, sin(q[0])) * q[1])
	var up := Vector3.UP * y
	var s := T.rng.randf()
	T.cara("piedra", [b[3] + up, b[2] + up, b[1] + up, b[0] + up], c, [b[3], b[2], b[1], b[0]], s)
	for i in 4:
		var p: Vector3 = b[i]
		var q: Vector3 = b[(i + 1) % 4]
		T.cara("piedra", [p + up, q + up, q, p], c, [p + up, q + up, q, p], s)


func _piedras() -> void:
	# Ángulo (en la foto, el fondo es hacia -X -Z), alto y ancho.
	for m: Array in [[-2.36, 1.15, 0.21], [-2.88, 0.94, 0.19], [-1.83, 0.98, 0.19], [-3.42, 0.72, 0.17], [-1.30, 0.76, 0.17],
			[0.20, 0.17, 0.14], [0.80, 0.14, 0.15], [1.40, 0.18, 0.14], [2.05, 0.26, 0.14], [-0.50, 0.28, 0.14]]:
		_menhir(float(m[0]), float(m[1]), float(m[2]))


## Piedra hincada, algo torcida, más estrecha arriba, con musgo al pie y un aro de oro si es alta.
func _menhir(a: float, alto: float, ancho: float) -> void:
	var fuera := Vector3(cos(a), 0, sin(a))
	var lado := Vector3(-fuera.z, 0, fuera.x)
	var p := fuera * 1.28
	var giro := Basis(lado, Vector3.UP, lado.cross(Vector3.UP)).rotated(lado, T.rng.randf_range(-0.05, 0.05)).rotated(fuera, T.rng.randf_range(-0.07, 0.07))
	var c := T.tono(MENHIR, 0.07)
	var tramos := 11 if alto > 0.5 else 2
	for i in tramos: # a trozos que se estrechan, con las aristas gastadas
		var k := (i + 0.5) / tramos
		var w := ancho * 2.0 * lerpf(1.0, 0.66, k * k)
		T.bloque("piedra", Transform3D(giro, p + giro.y * alto * k), Vector3(w, alto / tramos * 1.04, ancho * 1.05 * lerpf(1.0, 0.72, k)), T.tono(c, 0.02), 0.006,
			0.03 if i == tramos - 1 else 0.0)
	if alto > 0.5:
		var cara := -fuera * (ancho * 0.50)
		var centro := p + giro.y * alto * 0.62 + cara
		for i in 16: # un aro con su punto en medio, como el sol del suelo
			var g := TAU * i / 16
			T.bola("oro", Transform3D(Basis(), centro + (lado * cos(g) + Vector3.UP * sin(g)) * ancho * 0.42), Vector3.ONE * 0.017, ORO, 6)
		T.bola("oro", Transform3D(Basis(), centro), Vector3.ONE * 0.030, ORO, 8)
	for i in 5:
		var d := lado * T.rng.randf_range(-ancho, ancho) + fuera * T.rng.randf_range(-0.12, 0.10)
		T.penasco(p + d, Vector3(0.05, 0.035, 0.05) * T.rng.randf_range(0.7, 1.4), T.tono(MUSGO if i % 2 == 0 else MENHIR, 0.12), "piedra", 0.1, 0.25)
