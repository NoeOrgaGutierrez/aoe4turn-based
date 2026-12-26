extends RefCounted
## Lobo gris: fiera neutral que defiende su guarida. Mira hacia +z.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Montura := preload("res://art/codigo/3d/montura.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const TALLA := 1.14
const LOMO := Color(0.25, 0.23, 0.22)
const GRIS := Color(0.44, 0.41, 0.37)
const CLARO := Color(0.68, 0.63, 0.55)
var T: Taller


func construir(taller: Taller, anim: String, i: int, n: int) -> void:
	T = taller
	var f := float(i) / n
	var w := TAU * f
	var anda := anim == "walk"
	var salto: float = [0.0, 0.10, 0.16, 0.04][i % 4] if anim == "attack" else 0.0
	var agacha: float = [0.05, 0.0, 0.0, 0.02][i % 4] if anim == "attack" else 0.0
	T.postura = Transform3D(Basis().scaled(Vector3.ONE * TALLA), Vector3.ZERO)
	if anim == "die":
		var k := float(i) / (n - 1)
		T.postura *= Transform3D(Basis(Z, [0.05, 0.40, 1.00, 1.45, 1.50][mini(i, 4)]), Vector3(0.08 * k, 0.07 * smoothstep(0.3, 1.0, k), 0))
	var bota := absf(sin(w)) * 0.015 if anda else 0.0
	var b := Transform3D(Basis(X, -salto * 1.6), Vector3(0, 0.300 + bota + salto * 0.7 - agacha, salto * 0.9))
	var eje := b * Transform3D(Basis(X, PI / 2), Vector3.ZERO)
	T.torno("cuero", eje, [[-0.24, 0.02, 0.02], [-0.22, 0.060, 0.068], [-0.13, 0.072, 0.078], [0.00, 0.070, 0.080], [0.12, 0.084, 0.100], [0.20, 0.066, 0.082], [0.24, 0.01, 0.02]], GRIS, 16, 0.12)
	T.bola("cuero", b * Transform3D(Basis(), Vector3(0, 0.040, -0.04)), Vector3(0.050, 0.050, 0.195), LOMO, 14)
	T.bola("cuero", b * Transform3D(Basis(), Vector3(0, -0.040, 0.04)), Vector3(0.052, 0.050, 0.170), CLARO, 14)
	# cuello con melena, y cabeza baja de acecho
	var mira := sin(w) * 0.012 if anda else (0.014 if anim == "idle" and i % 2 else 0.0)
	var cruz := b * Vector3(0, 0.030, 0.17)
	var nuca := b * Vector3(0, 0.115 + mira, 0.300)
	T.miembro("cuero", cruz, nuca, 0.092, 0.062, LOMO.lerp(GRIS, 0.4))
	for q in 9: # pelo erizado de la cruz
		var a := (q - 4) * 0.34
		T.miembro("cuero", cruz.lerp(nuca, 0.35) + b.basis * Vector3(sin(a) * 0.06, cos(a) * 0.05, 0), cruz + b.basis * Vector3(sin(a) * 0.105, cos(a) * 0.095, -0.05), 0.024, 0.002, LOMO)
	T.bola("cuero", b * Transform3D(Basis(), Vector3(0, 0.05, 0.27)), Vector3(0.052, 0.055, 0.050), CLARO, 10)
	T.bola("cuero", Transform3D(b.basis, nuca + b.basis * Vector3(0, 0.005, 0.020)), Vector3(0.056, 0.052, 0.062), GRIS, 14)
	var morro := nuca + b.basis * Vector3(0, -0.032, 0.135)
	T.miembro("cuero", nuca + b.basis * Vector3(0, -0.008, 0.050), morro, 0.036, 0.020, GRIS * 1.05)
	var abre := 0.045 if anim == "attack" and i % 4 in [1, 2] else 0.012
	T.miembro("cuero", nuca + b.basis * Vector3(0, -0.030, 0.040), morro + b.basis * Vector3(0, -abre, -0.018), 0.026, 0.012, CLARO)
	if abre > 0.03:
		T.bola("cuero", Transform3D(b.basis, nuca + b.basis * Vector3(0, -0.040, 0.092)), Vector3(0.018, 0.012, 0.032), Color(0.55, 0.10, 0.08), 8)
		for s: float in [-1.0, 1.0]:
			T.miembro("cal", morro + b.basis * Vector3(0.012 * s, -0.010, -0.010), morro + b.basis * Vector3(0.012 * s, -0.034, -0.010), 0.006, 0.001, Color(0.92, 0.90, 0.82))
	T.bola("cuero", Transform3D(b.basis, morro + b.basis * Vector3(0, 0.006, 0.014)), Vector3(0.013, 0.011, 0.011), Color(0.04, 0.04, 0.04), 8)
	for s: float in [-1.0, 1.0]:
		T.miembro("cuero", nuca + b.basis * Vector3(0.032 * s, 0.040, 0.0), nuca + b.basis * Vector3(0.044 * s, 0.108, -0.012), 0.024, 0.003, LOMO)
		T.bola("luz", Transform3D(b.basis, nuca + b.basis * Vector3(0.030 * s, 0.012, 0.068)), Vector3.ONE * 0.0085, Color(0.95, 0.70, 0.18), 6)
	# cola
	var cola := b * Vector3(0, 0.030, -0.225)
	var mece := 0.03 * sin(w)
	T.miembro("cuero", cola, cola + b.basis * Vector3(mece * 0.5, -0.075, -0.085), 0.026, 0.044, LOMO)
	T.miembro("cuero", cola + b.basis * Vector3(mece * 0.5, -0.075, -0.085), cola + b.basis * Vector3(mece, -0.180, -0.125), 0.044, 0.008, GRIS)
	# patas
	for q: Array in [[-1.0, 1.0, 0.0], [1.0, 1.0, 0.5], [1.0, -1.0, 0.08], [-1.0, -1.0, 0.58]]:
		var s: float = q[0]
		var delante: bool = q[1] > 0
		var cad := b * Vector3(0.050 * s, -0.030, 0.150 if delante else -0.170)
		var pie := Vector3(cad.x, 0.022, 0.160 if delante else -0.185)
		var p := fposmod(f + float(q[2]), 1.0)
		if anda:
			pie.z += lerpf(0.11, -0.11, p * 2.0) if p < 0.5 else lerpf(-0.11, 0.11, (p - 0.5) * 2.0)
			pie.y += 0.0 if p < 0.5 else sin((p - 0.5) * TAU) * 0.07
		elif salto > 0.05 and delante:
			pie = cad + Vector3(0, -0.10, 0.17)
		var r := Montura.dobla(cad, pie, 0.145, 0.145, Vector3(0, 0, -1.0 if delante else 1.0) if delante else Vector3(0, 0, 1.0))
		T.miembro("cuero", cad, r, 0.050 if not delante else 0.040, 0.024, GRIS)
		T.miembro("cuero", r, pie, 0.022, 0.016, CLARO * 0.9)
		T.bola("cuero", Transform3D(Basis(), pie + Vector3(0, -0.004, 0.014)), Vector3(0.022, 0.017, 0.032), CLARO * 0.8, 9)
