extends RefCounted
## Caballo de guerra o de viaje para las unidades montadas. Mira hacia +z.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Reposo := preload("res://art/codigo/3d/reposo.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const EQUIPO := Color(0.60, 0.60, 0.60)
const CUERO := Color(0.20, 0.115, 0.065)
## Altura de la silla.
const SILLA := Vector3(0, 0.555, -0.03)
var T: Taller


## `m`: pelo (color), crin (color), barda ("", "manta", "gualdrapa", "placas"), bota (color de las patas, o transparente), base (dónde va; por defecto, en el centro).
func construir(taller: Taller, m: Dictionary, anim: String, i: int, n: int) -> float:
	T = taller
	var f := float(i) / n
	var w := TAU * f
	var anda := anim == "walk"
	var c: Color = m.pelo
	var crin: Color = m.get("crin", c * 0.35)
	var alza := absf(sin(w)) * 0.022 if anda else 0.0
	var enc := 0.0
	var aire := Reposo.respira(i) if anim == "idle" else 0.0
	var cabezada := maxf(-Reposo.gesto(i), 0.0) if anim == "idle" else 0.0 # baja la cabeza
	var escarba := maxf(Reposo.gesto(i), 0.0) if anim == "idle" else 0.0 # rasca el suelo y sacude la cola
	if anim == "attack":
		enc = [0.05, 0.14, 0.02, 0.0][i % 4]
	if anim == "die":
		var k := float(i) / (n - 1)
		T.postura = Transform3D(Basis(Z, [0.05, 0.35, 0.95, 1.42, 1.48][mini(i, 4)]), Vector3(0.10 * k, 0.13 * smoothstep(0.3, 1.0, k), 0))
	var b := Transform3D(Basis(X, -enc), m.get("base", Vector3.ZERO) + Vector3(0, 0.47 + alza + enc * 0.18 + aire * 0.008, 0))
	# cuerpo
	T.torno("cuero", b * Transform3D(Basis(X, PI / 2), Vector3.ZERO), [[-0.31, 0.02, 0.03], [-0.29, 0.085, 0.095], [-0.20, 0.115, 0.125], [-0.05, 0.108, 0.112], [0.10, 0.108, 0.118], [0.20, 0.100, 0.122], [0.27, 0.062, 0.085], [0.30, 0.01, 0.02]], c, 16)
	# cuello y cabeza
	var cabeceo := sin(w * 2.0) * 0.012 if anda else aire * 0.014 - cabezada * 0.15 + escarba * 0.02
	var nuca := b * Vector3(escarba * 0.035, 0.31 + cabeceo, 0.40 + cabezada * 0.05)
	var cab := b.basis * Basis(Y, escarba * 0.45) * Basis(X, cabezada * 0.35)
	var pecho := b * Vector3(0, 0.05, 0.22)
	T.miembro("cuero", pecho, pecho.lerp(nuca, 0.55) + Z * 0.012, 0.098, 0.064, c)
	T.miembro("cuero", pecho.lerp(nuca, 0.50) + Z * 0.008, nuca, 0.068, 0.048, c)
	var morro := nuca + cab * Vector3(0, -0.135, 0.145)
	T.miembro("cuero", nuca + cab * Vector3(0, 0.0, 0.012), morro, 0.050, 0.030, c)
	T.bola("cuero", Transform3D(Basis(), morro), Vector3(0.028, 0.028, 0.032), c * 0.6, 9)
	for s: float in [-1.0, 1.0]:
		T.miembro("cuero", nuca + cab * Vector3(0.024 * s, 0.035, 0.0), nuca + cab * Vector3(0.032 * s, 0.092, 0.0), 0.016, 0.004, c)
		T.bola("vidrio", Transform3D(Basis(), nuca + cab * Vector3(0.042 * s, -0.030, 0.050)), Vector3.ONE * 0.009, Color(0.03, 0.02, 0.02), 6)
	for k in 7: # crines
		var q := k / 6.0
		T.bola("cuero", Transform3D(Basis(X, 0.6), pecho.lerp(nuca, 0.28 + q * 0.74) + b.basis * Vector3(0.0, 0.060, -0.055 + 0.02 * q)), Vector3(0.016, 0.044, 0.034), crin, 7)
	T.bola("cuero", Transform3D(Basis(), nuca + cab * Vector3(0, 0.030, 0.045)), Vector3(0.016, 0.030, 0.022), crin, 7)
	var cola := b * Vector3(0, 0.07, -0.30)
	var vuela := 0.07 if anda else 0.02
	var azota := (-0.05 + aire * 0.10 if escarba + cabezada == 0.0 else escarba * 0.13 - cabezada * 0.09) if anim == "idle" else 0.0
	T.miembro("cuero", cola, cola + Vector3(azota * 0.35, -0.07, -0.055 - vuela * 0.5), 0.026, 0.036, crin)
	T.miembro("cuero", cola + Vector3(azota * 0.35, -0.07, -0.055 - vuela * 0.5), cola + Vector3(azota + (0.01 * sin(w) if anda else 0.0), -0.28 + absf(azota) * 0.35, -0.075 - vuela), 0.036, 0.012, crin)
	# patas
	var pata: Color = m.get("bota", c * 0.45)
	for q: Array in [[-1.0, 1.0, 0.0], [1.0, 1.0, 0.5], [1.0, -1.0, 0.08], [-1.0, -1.0, 0.58]]:
		var s: float = q[0]
		var del: float = q[1]
		var cad := b * Vector3(0.062 * s, -0.05, 0.19 if del > 0 else -0.21)
		var p := fposmod(f + float(q[2]), 1.0)
		var pie := Vector3(cad.x, 0.03, (0.20 if del > 0 else -0.235) + (m.get("base", Vector3.ZERO) as Vector3).z)
		if anda:
			if p < 0.5:
				pie.z += lerpf(0.15, -0.15, p * 2.0)
			else:
				var k := (p - 0.5) * 2.0
				pie.z += lerpf(-0.15, 0.15, k)
				pie.y += sin(k * PI) * 0.11
		elif anim == "attack" and del > 0 and i % 4 < 2:
			pie += Vector3(0, 0.12 + 0.10 * float(i % 4), 0.08)
		elif anim == "idle" and s > 0 and del > 0:
			pie += Vector3(0, sin(escarba * PI * 0.75) * 0.075, 0.02 + escarba * 0.075)
		var r := dobla(cad, pie + Y * 0.02, 0.21, 0.22, Vector3(0, 0, 1.0 if del > 0 else -1.0))
		T.miembro("cuero", cad, r, 0.062 if del < 0 else 0.052, 0.030, c)
		T.miembro("cuero", r, pie + Y * 0.02, 0.028, 0.021, c * 0.8)
		T.miembro("cuero", r.lerp(pie, 0.55), pie + Y * 0.02, 0.024, 0.024, pata)
		T.cilindro("cuero", pie - Y * 0.028, 0.034, 0.024, 0.045, Color(0.08, 0.06, 0.05), 9)
	_arreos(m, b, cab, pecho, nuca, morro, w if anda else 0.0)
	return alza + enc * 0.10 + aire * 0.008


static func dobla(a: Vector3, b: Vector3, l0: float, l1: float, hacia: Vector3) -> Vector3:
	var d := minf(a.distance_to(b), (l0 + l1) * 0.999)
	var u := (b - a).normalized()
	var k := (l0 * l0 - l1 * l1 + d * d) / (2 * d)
	var h := (hacia - u * hacia.dot(u)).normalized()
	return a + u * k + h * sqrt(maxf(l0 * l0 - k * k, 0.0))


func _arreos(m: Dictionary, b: Transform3D, cab: Basis, pecho: Vector3, nuca: Vector3, morro: Vector3, w: float) -> void:
	var barda: String = m.get("barda", "manta")
	var eje := b * Transform3D(Basis(X, PI / 2), Vector3.ZERO)
	# riendas y cabezada
	for s: float in [-1.0, 1.0]:
		T.viga(morro + Vector3(0.028 * s, 0.02, -0.01), b * Vector3(0.05 * s, 0.17, 0.10), 0.009, CUERO, "cuero")
		T.viga(morro + Vector3(0.030 * s, 0.02, -0.01), nuca + cab * Vector3(0.045 * s, 0.02, 0.0), 0.010, CUERO, "cuero")
	if barda == "":
		T.torno("cuero", eje, [[-0.10, 0.116, 0.122], [0.05, 0.115, 0.122]], Color(0.50, 0.36, 0.22), 16) # piel por montura
		return
	# silla
	T.bola("cuero", b * Transform3D(Basis(), Vector3(0, 0.112, -0.03)), Vector3(0.075, 0.030, 0.120), CUERO * 1.4, 12)
	for q: float in [-0.145, 0.085]:
		T.bola("cuero", b * Transform3D(Basis(), Vector3(0, 0.135, q)), Vector3(0.060, 0.045, 0.020), CUERO, 10)
	T.torno("cuero", eje, [[0.02, 0.113, 0.121], [0.045, 0.113, 0.121]], CUERO, 16)
	if barda == "manta":
		T.torno("equipo", eje, [[-0.155, 0.117, 0.129], [-0.02, 0.114, 0.124], [0.095, 0.113, 0.124]], EQUIPO, 18)
		return
	# gualdrapa: telas que cuelgan de la grupa y del pecho, abiertas en el centro
	for l: Array in [[-0.32, -0.06, -1.0], [0.06, 0.30, 1.0]]:
		for s: float in [-1.0, 1.0]:
			var antes := []
			for j in 5:
				var k := j / 4.0
				var fila := []
				for q in 6:
					var z: float = lerpf(l[0], l[1], q / 5.0)
					var ancho := 0.122 - 0.055 * smoothstep(0.22, 0.32, absf(z))
					var onda := 0.012 * sin(q * 2.4 + w) * k
					fila.append(b * Vector3(s * (ancho * sin(minf(k * 2.4, 1.0) * PI / 2) + onda + 0.012 * k), 0.128 - 0.36 * k + 0.03 * (1.0 - cos(minf(k * 2.4, 1.0) * PI / 2)), z + onda))
				if j > 0:
					for q in 5:
						var cara := [antes[q], antes[q + 1], fila[q + 1], fila[q]]
						var fin := j == 4
						T.cara("oro" if fin else "equipo", cara, Color(0.72, 0.56, 0.22) if fin and barda == "gualdrapa" else EQUIPO * (0.9 + 0.1 * (q % 2)), cara, 0.3)
						T.cara("oro" if fin else "equipo", [cara[3], cara[2], cara[1], cara[0]], Color(0.72, 0.56, 0.22) if fin and barda == "gualdrapa" else EQUIPO, cara, 0.3)
				antes = fila
	T.miembro("equipo", pecho, pecho.lerp(nuca, 0.85), 0.104, 0.058, EQUIPO)
	T.torno("equipo", eje, [[-0.315, 0.05, 0.06], [-0.29, 0.092, 0.103], [-0.20, 0.120, 0.131]], EQUIPO, 16)
	if barda == "placas":
		T.miembro("acero", nuca + cab * Vector3(0, 0.012, 0.020), nuca + cab * Vector3(0, -0.095, 0.125), 0.052, 0.036, Color(0.52, 0.55, 0.60))
		T.bola("acero", Transform3D(Basis(), pecho + b.basis * Vector3(0, 0.0, 0.035)), Vector3(0.105, 0.085, 0.080), Color(0.52, 0.55, 0.60), 14)
