extends RefCounted
## Piezas de arquitectura compartidas por los edificios 3D: entramado, hastiales, ventanas, puertas, barriles, hogueras…
## `u` es la dirección a lo largo de la pared y `n` la normal hacia fuera. Lo que lleva el color del jugador es de material
## `equipo` y color `EQUIPO` (gris claro: el juego lo tiñe).
const Taller := preload("res://art/codigo/3d/taller.gd")
const PIEDRA := [Color(0.50, 0.47, 0.42), Color(0.42, 0.40, 0.37), Color(0.57, 0.52, 0.44), Color(0.47, 0.42, 0.35)]
const PAJA := [Color(0.60, 0.46, 0.22), Color(0.52, 0.39, 0.19), Color(0.66, 0.52, 0.27), Color(0.47, 0.36, 0.20)]
const CAL := Color(0.84, 0.76, 0.60)
const ROBLE := Color(0.20, 0.125, 0.08)
const TABLA := Color(0.36, 0.22, 0.12)
const EQUIPO := Color(0.62, 0.62, 0.62)
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
var T: Taller


func _init(taller: Taller) -> void:
	T = taller


func entramado(o: Vector3, u: Vector3, n: Vector3, l: float, h: float, pies: Array, cruces: Array) -> void:
	var s := n * 0.008
	for q: float in [0.022, h - 0.02]: T.viga(o + Y * q + s, o + u * l + Y * q + s, 0.046, ROBLE, "madera", 0.04)
	T.viga(o + Y * h * 0.50 + s, o + u * l + Y * h * 0.50 + s, 0.028, ROBLE, "madera", 0.03)
	for f: float in pies:
		var p := o + u * clampf(f * l, 0.018, l - 0.018) + s; T.viga(p, p + Y * h, 0.04 if f in [0.0, 1.0] else 0.032, ROBLE, "madera", 0.036)
	for i: int in cruces:
		var a: float = pies[i] * l; var b: float = pies[i + 1] * l
		T.viga(o + u * a + s, o + u * b + Y * h + s, 0.026, ROBLE, "madera", 0.03); T.viga(o + u * b + s, o + u * a + Y * h + s, 0.026, ROBLE, "madera", 0.03)


func hastial(c: Vector3, u: Vector3, n: Vector3, m: float, h: float) -> void:
	var a := c - u * m; var b := c + u * m; var p := c + Y * h
	T.cara("cal", [a, p, b] if (p - a).cross(b - a).dot(n) < 0 else [a, b, p], CAL, [Vector3.ZERO, X, Y], 0.3)
	T.cara("cal", [a, b, p], CAL, [Vector3.ZERO, X, Y], 0.3)
	var s := n * 0.01
	T.viga(a + s + Y * 0.02, b + s + Y * 0.02, 0.045, ROBLE, "madera", 0.04)
	T.viga(c + s, p + s, 0.034, ROBLE, "madera", 0.034)
	for q: float in [-1.0, 1.0]:
		T.viga(c + u * m * q + s, p + s, 0.036, ROBLE, "madera", 0.036)
		T.viga(c + u * m * 0.5 * q + s, c + u * m * 0.5 * q + Y * h * 0.5 + s, 0.028, ROBLE, "madera", 0.03)
		T.viga(c + s + Y * h * 0.10, c + u * m * 0.5 * q + Y * h * 0.46 + s, 0.026, ROBLE, "madera", 0.03)


func ventana(c: Vector3, u: Vector3, n: Vector3, w: float, h: float, hojas: int) -> void:
	var b := Basis(u, Y, u.cross(Y))
	T.bloque("vidrio", Transform3D(b, c), Vector3(w, h, 0.02), Color(0.07, 0.11, 0.15))
	for i in hojas * 3:
		for j in 4:
			if T.rng.randf() < 0.55:
				T.bloque("vidrio", Transform3D(b, c - u * w / 2 + u * w * (i + 0.5) / (hojas * 3) + Y * (h * (j + 0.5) / 4 - h / 2) + n * 0.011), Vector3(w / (hojas * 3) - 0.007, h / 4 - 0.008, 0.002), T.tono(Color(0.22, 0.32, 0.38), 0.45))
	for q: float in [-0.5, 0.5]:
		T.viga(c + u * w * q - Y * h * 0.5 + n * 0.014, c + u * w * q + Y * h * 0.5 + n * 0.014, 0.024, TABLA); T.viga(c - u * w * 0.55 + Y * h * q + n * 0.018, c + u * w * 0.55 + Y * h * q + n * 0.018, 0.028, TABLA, "madera", 0.045)
	for i in range(1, hojas):
		var p := c + u * (w * i / hojas - w / 2) + n * 0.014; T.viga(p - Y * h / 2, p + Y * h / 2, 0.016, TABLA)
	for q: float in [-1.0, 1.0]: # contraventanas con el color del jugador
		var p := c + u * q * (w / 2 + 0.040) + n * 0.02
		T.bloque("equipo", Transform3D(b, p), Vector3(0.055, h * 0.98, 0.014), T.tono(EQUIPO, 0.08))
		for j: float in [-0.3, 0.3]: T.bloque("equipo", Transform3D(b, p + Y * h * j + n * 0.008), Vector3(0.055, 0.014, 0.01), EQUIPO * 0.55)


func puerta(c: Vector3, u: Vector3, n: Vector3) -> void:
	var w := 0.25; var h := 0.49
	for i in 5: T.caja("equipo", c + u * (w * i / 5 - w / 2 + 0.003) + n * 0.0, c + u * (w * (i + 1) / 5 - w / 2 - 0.003) + Y * h + n * 0.016, T.tono(EQUIPO, 0.12))
	for q: float in [0.10, 0.37]: T.caja("vidrio", c - u * w * 0.46 + Y * q + n * 0.016, c + u * w * 0.36 + Y * (q + 0.02) + n * 0.024, Color(0.09, 0.09, 0.10))
	T.cilindro("vidrio", c + u * 0.075 + Y * 0.19 + n * 0.022, 0.013, 0.013, 0.02, Color(0.55, 0.42, 0.15), 8)
	for q: float in [-1.0, 1.0]: T.viga(c + u * q * (w / 2 + 0.018) + n * 0.02, c + u * q * (w / 2 + 0.018) + Y * (h + 0.02) + n * 0.02, 0.042, ROBLE)
	T.viga(c - u * 0.17 + Y * (h + 0.02) + n * 0.025, c + u * 0.17 + Y * (h + 0.02) + n * 0.025, 0.05, ROBLE)
	T.caja("piedra", c - u * 0.17 + n * 0.0, c + u * 0.17 + Y * 0.035 + n * 0.12, T.tono(PIEDRA[2], 0.1), 0.006)


func barril(p: Vector3, r: float, h: float) -> void:
	T.cilindro("madera", p, r * 0.84, r, h / 2, TABLA * 1.1, 14, true); T.cilindro("madera", p + Y * h / 2, r, r * 0.84, h / 2, TABLA * 1.1, 14, true)
	for q: Array in [[0.12, 0.90], [0.42, 1.01], [0.80, 0.925]]: T.cilindro("vidrio", p + Y * h * q[0], r * q[1] + 0.003, r * q[1] + 0.003, h * 0.07, Color(0.16, 0.15, 0.15), 14)
	T.cilindro("madera", p + Y * h * 0.985, r * 0.72, r * 0.72, 0.006, TABLA * 0.6, 12)


## Leña apilada: `n` troncos en la base, a lo largo de x.
func lena(p: Vector3, n: int, largo: float) -> void:
	for i in n:
		for j in n - i:
			var q := p + Vector3(0, 0.035 + i * 0.056, j * 0.064 + i * 0.032)
			T.viga(q, q + X * largo, 0.054, Color(0.36, 0.25, 0.15))
			T.bloque("cal", Transform3D(Basis(), q + X * (largo + 0.003)), Vector3(0.006, 0.042, 0.042), T.tono(Color(0.62, 0.46, 0.28), 0.12))


## Hoguera con cerco de piedras.
func hoguera(p: Vector3, r: float) -> void:
	for i in 9:
		var a := TAU * i / 9
		T.bola("piedra", Transform3D(Basis(), p + Vector3(cos(a) * r, 0.02, sin(a) * r)), Vector3(0.045, 0.035, 0.045), T.tono(PIEDRA[i % 4], 0.12), 8)
	T.cilindro("tierra", p, r * 0.8, r * 0.8, 0.012, Color(0.08, 0.07, 0.06))
	for i in 4:
		var a := TAU * i / 4 + 0.4
		T.viga(p + Vector3(cos(a) * r * 0.7, 0.02, sin(a) * r * 0.7), p + Vector3(0, 0.10, 0), 0.026, TABLA * 0.7)
	T.torno("luz", Transform3D(Basis(), p + Y * 0.03), [[0.0, 0.05, 0.05], [0.05, 0.055, 0.055], [0.12, 0.025, 0.025], [0.17, 0.002, 0.002]], Color(1.0, 0.45, 0.08), 8)
	T.torno("luz", Transform3D(Basis(), p + Vector3(0.012, 0.035, 0.02)), [[0.0, 0.03, 0.03], [0.05, 0.03, 0.03], [0.11, 0.002, 0.002]], Color(1.0, 0.80, 0.30), 8)


## Tinaja u olla.
func tinaja(p: Vector3, r: float, c: Color) -> void:
	T.torno("cuero", Transform3D(Basis(), p), [[0.0, r * 0.55, r * 0.55], [r * 0.7, r, r], [r * 1.4, r * 0.85, r * 0.85], [r * 1.8, r * 0.5, r * 0.5], [r * 2.0, r * 0.62, r * 0.62]], c, 12)


## Chimenea que humea en `p`: el juego dibuja ahí el humo animado (`effect/humo_claro`). `tam` es su tamaño (0,075 el normal).
func humo(p: Vector3, tam := 0.075) -> void:
	T.humos.append([p, tam / 0.075])


## Cerca de estacas de `a` a `b`.
func cerca(a: Vector3, b: Vector3, alto: float, c := TABLA) -> void:
	var n := int(a.distance_to(b) / 0.11) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		T.viga(p, p + Y * alto * T.rng.randf_range(0.88, 1.1), 0.024, c * 1.15)
	for y: float in [0.35, 0.75]:
		T.viga(a + Y * alto * y, b + Y * alto * y, 0.017, c)


## Huerto: tierra labrada con `n`×`m` matas.
func huerto(a: Vector3, b: Vector3, n: int, m: int, flor := Color(0.75, 0.20, 0.10)) -> void:
	T.caja("tierra", a, b + Y * 0.025, Color(0.20, 0.13, 0.08), 0.008)
	for i in n:
		for j in m:
			var p := Vector3(lerpf(a.x, b.x, (i + 0.5) / n), 0.035, lerpf(a.z, b.z, (j + 0.5) / m))
			T.mata(p, 0.045, Color(0.20, 0.36, 0.08) if (i + j) % 3 else Color(0.32, 0.42, 0.14), 26, flor)


## Aro de varas alrededor de un eje vertical.
func aro(c: Vector3, r: float, g: float, color: Color, mat: String) -> void:
	var n := 18
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		T.viga(c + Vector3(cos(a), 0, sin(a)) * r, c + Vector3(cos(b), 0, sin(b)) * r, g, color, mat)


## Piel (o paño) tendida sobre un cono, a la fracción de altura `k` y en el ángulo `a`.
func piel(c: Vector3, r: float, alto: float, a: float, k: float, tam: Vector2, color: Color, mat := "cuero") -> void:
	var fuera := Vector3(cos(a), 0, sin(a))
	var baja := (fuera * r - Y * alto).normalized()
	var lado := Y.cross(fuera).normalized()
	var nn := baja.cross(lado).normalized()
	if nn.y < 0:
		nn = -nn
	T.bloque(mat, Transform3D(Basis(lado, nn, lado.cross(nn)), c + fuera * r * (1.0 - k) + Y * alto * k + nn * 0.035), Vector3(tam.x * (1.0 - k * 0.7) if mat == "cuero" else tam.x, 0.018, tam.y), color, 0.02 if mat == "cuero" else 0.0)


## Escudo redondo con umbo, del color del jugador.
func escudo(p: Vector3, n: Vector3, r: float) -> void:
	var u := Y.cross(n).normalized()
	var b := Transform3D(Basis(u, n, u.cross(n)), p)
	T.torno("equipo", b, [[0.0, r, r], [0.012, r * 0.95, r * 0.95], [0.022, 0.001, 0.001]], EQUIPO, 16)
	T.torno("acero", b, [[0.012, r * 0.34, r * 0.34], [0.035, r * 0.24, r * 0.24], [0.045, 0.001, 0.001]], Color(0.55, 0.42, 0.20), 10)
	for i in 12:
		var a := TAU * i / 12
		var e := TAU * (i + 1) / 12
		T.viga(p + (u * cos(a) + Y * sin(a)) * r + n * 0.008, p + (u * cos(e) + Y * sin(e)) * r + n * 0.008, 0.016, Color(0.50, 0.38, 0.18), "acero")


## Ventana de guillotina con dintel y alféizar de piedra.
func guillotina(c: Vector3, u: Vector3, n: Vector3, clara: Color) -> void:
	var b := Basis(u, Y, u.cross(Y))
	T.bloque("vidrio", Transform3D(b, c), Vector3(0.14, 0.24, 0.02), Color(0.08, 0.11, 0.15))
	for q: Vector2 in [Vector2(-0.033, 0.055), Vector2(0.033, 0.055), Vector2(-0.033, -0.055), Vector2(0.033, -0.055)]:
		if T.rng.randf() < 0.7:
			T.bloque("vidrio", Transform3D(b, c + u * q.x + Y * q.y + n * 0.011), Vector3(0.05, 0.085, 0.003), T.tono(Color(0.26, 0.35, 0.40), 0.35))
	for q: float in [-0.07, 0.0, 0.07]:
		T.viga(c + u * q - Y * 0.12 + n * 0.012, c + u * q + Y * 0.12 + n * 0.012, 0.014, clara, "cal")
	for q: float in [-0.12, 0.0, 0.12]:
		T.viga(c - u * 0.07 + Y * q + n * 0.012, c + u * 0.07 + Y * q + n * 0.012, 0.014, clara, "cal")
	T.bloque("cal", Transform3D(b, c + Y * 0.145), Vector3(0.20, 0.045, 0.035), clara)
	T.bloque("cal", Transform3D(b, c - Y * 0.14 + n * 0.01), Vector3(0.19, 0.03, 0.05), clara)


## Paño de cristal con marco oscuro y cielo reflejado.
func cristal(c: Vector3, u: Vector3, n: Vector3, w: float, h: float, hojas_: int) -> void:
	var b := Basis(u, Y, u.cross(Y))
	T.bloque("vidrio", Transform3D(b, c), Vector3(w, h, 0.012), Color(0.13, 0.20, 0.25))
	for i in hojas_:
		var x := (i + 0.5) / hojas_ - 0.5
		T.bloque("vidrio", Transform3D(b, c + u * w * x + Y * h * 0.14 + n * 0.007), Vector3(w / hojas_ - 0.03, h * 0.62, 0.003), T.tono(Color(0.36, 0.50, 0.58), 0.10))
		T.bloque("vidrio", Transform3D(b.rotated(n, 0.0), c + u * (w * x - w / hojas_ * 0.18) + Y * h * 0.02 + n * 0.009), Vector3(0.022, h * 0.74, 0.003), Color(0.58, 0.70, 0.76))
	for i in hojas_ + 1:
		var p := c + u * w * (float(i) / hojas_ - 0.5) + n * 0.01
		T.viga(p - Y * h / 2, p + Y * h / 2, 0.016, Color(0.12, 0.12, 0.13), "acero")
	for q: float in [-0.5, 0.5]:
		T.viga(c - u * w / 2 + Y * h * q + n * 0.01, c + u * w / 2 + Y * h * q + n * 0.01, 0.018, Color(0.12, 0.12, 0.13), "acero")


## Coche pequeño, aparcado a lo largo de z y del color del jugador.
func coche(p: Vector3) -> void:
	T.tamano(p, 1.25)
	var w := 0.115
	T.bloque("equipo", Transform3D(Basis(), p + Y * 0.095), Vector3(w * 2, 0.085, 0.54), EQUIPO, 0.0, 0.018)
	T.bloque("vidrio", Transform3D(Basis(), p + Vector3(0, 0.170, -0.03)), Vector3(w * 1.86, 0.075, 0.32), Color(0.12, 0.17, 0.21), 0.0, 0.030)
	T.bloque("equipo", Transform3D(Basis(), p + Vector3(0, 0.213, -0.03)), Vector3(w * 1.62, 0.014, 0.25), EQUIPO, 0.0, 0.006)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.17, 0.17]:
			var rueda := Transform3D(Basis(Z, PI / 2), p + Vector3(s * w + 0.012, 0.052, z))
			T.torno("cuero", rueda, [[0.0, 0.0, 0.0], [0.0, 0.052, 0.052], [0.025, 0.052, 0.052], [0.025, 0.0, 0.0]], Color(0.05, 0.05, 0.055), 12)
			T.torno("acero", rueda, [[-0.004, 0.0, 0.0], [-0.004, 0.028, 0.028], [0.03, 0.028, 0.028], [0.03, 0.0, 0.0]], Color(0.70, 0.70, 0.72), 10)
		T.caja("luz", p + Vector3(s * 0.085 - 0.022, 0.095, 0.268), p + Vector3(s * 0.085 + 0.022, 0.122, 0.276), Color(1.0, 0.95, 0.75))
	T.caja("acero", p + Vector3(-0.06, 0.066, 0.268), p + Vector3(0.06, 0.088, 0.274), Color(0.15, 0.15, 0.16))
	T.tamano()
