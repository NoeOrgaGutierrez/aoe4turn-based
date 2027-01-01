extends RefCounted
## Persona articulada para las hojas de unidades. Mira hacia +z y su derecha es -x. `construir` recibe el traje (un diccionario: ver
## `TRAJE`), la animación y el fotograma; las piernas y los brazos se resuelven con cinemática inversa.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const Reposo := preload("res://art/codigo/3d/reposo.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const EQUIPO := Color(0.60, 0.60, 0.60)
const ACERO := Color(0.52, 0.55, 0.60)
const MALLA := Color(0.30, 0.32, 0.35)
const BRONCE := Color(0.55, 0.36, 0.14)
const HIERRO := Color(0.16, 0.17, 0.18)
const MADERA := Color(0.33, 0.20, 0.11)
const CUERO := Color(0.23, 0.135, 0.075)
const LANA := Color(0.62, 0.52, 0.38)
## Lo que lleva puesto. Los colores `EQUIPO` se tiñen con el del jugador (material "equipo").
const TRAJE := {
	"piel": Color(0.70, 0.44, 0.29), "pelo": Color(0.22, 0.12, 0.06), "barba": true,
	"pierna": ["tela", CUERO], "bota": CUERO, "cana": 0.5, # altura de la bota (0-1 de la espinilla)
	"brazo": ["tela", LANA], "guante": Color(0, 0, 0, 0),
	"torso": ["tela", LANA], "sobre": [], # segunda capa del tronco: chaleco, sobreveste, peto
	"falda": [], # [material, color, largo]
	"orla": Color(0, 0, 0, 0), "cinto": CUERO, "correas": Color(0, 0, 0, 0), "hombros": [], "capa": [], "mochila": Color(0, 0, 0, 0),
	"cabeza": "pelo", "casco": ACERO, "pluma": Color(0, 0, 0, 0), "banda": true,
	"espalda": "", # "estandarte" (banderola japonesa), "paves" o "cohetes" (los de repuesto del lanzagranadas)
	"bolsa": Color(0, 0, 0, 0), # zurrón de remedios en la cadera izquierda, con la cruz del jugador
	"cruz": false, # paño blanco con la cruz del jugador en el pecho y la espalda (sanitarios)
	"remate": "cruz", # lo que corona la "vara": "cruz", "anillos" (budista), "luna" o "crin" (mongola)
	"arma": "", "escudo": "", "metal": ACERO, "ataque": "tajo",
}
const FUEGO: Array[String] = ["mosquete", "fusil", "fusil_moderno", "ballesta", "repetidora", "canon_mano", "ametralladora", "carabina", "lanzagranadas"]
const ASTAS: Array[String] = ["lanza", "pica", "alabarda", "lanza_caballeria", "guja", "berdiche", "baculo", "vara"]
var T: Taller
var t: Dictionary
var pecho: Transform3D
var _anim: String
var _i: int
var _f: float
var _montado := false
var _base := Vector3.ZERO


func construir(taller: Taller, traje: Dictionary, anim: String, i: int, n: int, base := Vector3.ZERO, montado := false) -> void:
	T = taller
	t = TRAJE.merged(traje, true)
	_anim = anim
	_i = i
	_f = float(i) / n
	_montado = montado
	_base = base
	var anda := anim.begins_with("walk") and not montado
	var w := TAU * _f
	var aire := Reposo.respira(i) if anim == "idle" else 0.0
	var gesto := Reposo.gesto(i) if anim == "idle" else 0.0
	var ata: bool = anim == "attack"
	var obra: bool = anim in ["chop", "mine", "farm", "build", "berries"]
	var alza := absf(sin(w)) * 0.016 - 0.016 if anda else 0.0
	var giro := 0.20 * cos(w) if anda else 0.0
	var inclina: float = 0.10 if anda else 0.02
	var tuerce: float = -giro * 1.3 if anda else 0.05
	if anim == "idle": # al llenar el pecho se yergue; en los gestos se gira a mirar
		inclina -= aire * 0.035
		tuerce += gesto * 0.16
	if ata:
		match String(t.ataque):
			"tajo", "dos_manos":
				tuerce = [-0.45, -0.30, 0.55, 0.25][i % 4]
				inclina = [0.0, 0.08, 0.28, 0.14][i % 4]
			"estocada":
				tuerce = [-0.35, -0.60, 0.40, 0.0][i % 4]
				inclina = [0.05, 0.02, 0.26, 0.10][i % 4]
			"arco", "ballesta", "fusil", "cohete":
				tuerce = -0.75 if t.ataque == "arco" else -0.35
				inclina = [0.03, 0.02, -0.06 if t.ataque == "fusil" else 0.02, 0.0][i % 4]
			"honda":
				tuerce = [-0.5, -0.2, 0.5, 0.3][i % 4]
			"cura": # se inclina sobre el herido y se yergue
				tuerce = [-0.10, 0.10, 0.20, 0.10][i % 4]
				inclina = [0.10, 0.26, 0.40, 0.24][i % 4]
	elif obra:
		tuerce = {"chop": [-0.55, -0.35, 0.40, 0.25], "mine": [-0.2, -0.1, 0.15, 0.1], "farm": [-0.1, -0.2, 0.0, 0.1], "build": [-0.35, -0.1, 0.3, 0.1], "berries": [0.1, -0.1, -0.2, 0.1]}[anim][i % 4]
		inclina = {"chop": [0.05, 0.08, 0.28, 0.25], "mine": [-0.08, 0.02, 0.45, 0.42], "farm": [0.30, 0.25, 0.42, 0.45], "build": [0.12, 0.18, 0.32, 0.22], "berries": [0.55, 0.62, 0.66, 0.60]}[anim][i % 4]
	var baja := 0.0
	if anim == "berries":
		baja = 0.085
	elif anim == "build" or (obra and i % 4 >= 2):
		baja = 0.035
	elif ata and t.ataque in ["tajo", "estocada", "dos_manos"] and i % 4 == 2:
		baja = 0.03
	elif ata and t.ataque == "cura":
		baja = [0.0, 0.02, 0.035, 0.02][i % 4]
	var cad := Transform3D(Basis(Y, giro * 0.6 if anda else -0.12), base + Vector3(0.0 if montado else gesto * 0.022, 0.435 + alza - baja - (0.0 if montado else absf(gesto) * 0.006), 0))
	pecho = cad * Transform3D(Basis(Y, tuerce) * Basis(X, inclina), Vector3(0, 0.06 + aire * 0.016, 0.0))
	if anim == "die":
		_caer(i, n)
	var pies := _piernas(cad, anda, ata or obra)
	if not (t.falda as Array).is_empty():
		_faldas(cad, pies)
	_tronco()
	var mira := Basis(Y, giro * 0.7 - tuerce * 0.8 + 0.05 + gesto * 0.80) * Basis(X, -0.06 - inclina * 0.4)
	_cabeza(pecho * Transform3D(mira, Vector3(0, 0.345, 0.012)))
	_manos(anda, w)


## Caída: el cuerpo entero gira hacia atrás hasta quedar tendido.
func _caer(i: int, n: int) -> void:
	if _montado:
		return
	var k := float(i) / (n - 1)
	var a: float = [0.12, 0.55, 1.10, 1.50, 1.54][mini(i, 4)]
	T.postura = Transform3D(Basis(Y, -0.5 * k) * Basis(X, -a), Vector3(0, 0.075 * smoothstep(0.3, 1.0, k), 0.22 * k))


func _cubre(a: Array) -> bool:
	return not a.is_empty()


func _hay(c: Color) -> bool:
	return c.a > 0.0


# --- Piernas ---


func _dobla(a: Vector3, b: Vector3, l0: float, l1: float, hacia: Vector3) -> Vector3:
	var d := minf(a.distance_to(b), (l0 + l1) * 0.999)
	var u := (b - a).normalized()
	var k := (l0 * l0 - l1 * l1 + d * d) / (2 * d)
	var h := (hacia - u * hacia.dot(u)).normalized()
	return a + u * k + h * sqrt(maxf(l0 * l0 - k * k, 0.0))


func _piernas(cad: Transform3D, anda: bool, planta: bool) -> Array:
	var pies: Array = []
	for s: float in [-1.0, 1.0]:
		var p := fposmod(_f + (0.0 if s < 0 else 0.5), 1.0)
		var pie := Vector3(s * 0.058, 0.045, 0)
		var pun := 0.0
		if _montado:
			pie = cad.origin + Vector3(s * 0.155, -0.29, 0.085)
			pun = -0.15
		elif anda:
			if p < 0.5:
				pie.z = lerpf(0.155, -0.155, p * 2.0)
				pun = -0.25 * maxf(0.0, 1.0 - p * 10.0) + 0.45 * smoothstep(0.38, 0.5, p)
			else:
				var q := (p - 0.5) * 2.0
				pie.z = lerpf(-0.155, 0.155, smoothstep(0.0, 1.0, q))
				pie.y += sin(q * PI) * 0.075
				pun = lerpf(0.55, -0.25, q)
		elif planta:
			pie += Vector3(s * 0.030, 0, 0.11 if s > 0 else -0.09) * (0.55 if _anim == "attack" and t.ataque == "cura" else 1.0)
			if _anim == "attack" and t.ataque in ["tajo", "estocada", "dos_manos"] and _i % 4 >= 2 and s > 0:
				pie.z += 0.05
		elif _anim == "die":
			pie += Vector3(s * 0.03, 0, 0.05 * s)
		else:
			pie += Vector3(s * 0.022, 0, 0.05 if s > 0 else -0.045)
		pies.append(pie)
		_pierna(cad * Vector3(s * 0.052, 0.01, 0), pie if _montado else pie + _base, pun, s)
	return pies


func _pierna(c: Vector3, pie: Vector3, pun: float, s: float) -> void:
	var tob := pie + Vector3(0, 0.025, -0.012)
	var r := _dobla(c, tob, 0.195, 0.195, Vector3(s * (0.8 if _montado else 0.12), 0.0, 1))
	var m: String = t.pierna[0]
	var k: Color = t.pierna[1]
	T.miembro(m, c, r, 0.050, 0.038, k * 0.92)
	T.miembro(m, r, tob, 0.037, 0.027, k)
	if m in ["acero", "malla"]:
		T.bola("acero", Transform3D(Basis(), r + Vector3(0, 0, 0.012)), Vector3(0.036, 0.040, 0.034), ACERO)
	if float(t.cana) > 0.0:
		T.miembro("cuero", tob.lerp(r, float(t.cana) * 0.92), tob, 0.041, 0.032, t.bota)
	var b := Basis(Y, s * 0.15) * Basis(X, pun)
	T.bola("cuero" if m != "acero" else "acero", Transform3D(b, pie + b * Vector3(0, -0.018, 0.022)), Vector3(0.031, 0.027, 0.062), (t.bota as Color) * 0.85)


func _faldas(cad: Transform3D, pies: Array) -> void:
	var largo: float = t.falda[2]
	var forma := func(v: Vector3) -> Vector3:
		var k := clampf((0.03 - v.y) / 0.20, 0, 1)
		if _montado:
			return Vector3(v.x * (1.0 + k * 0.55), v.y, v.z)
		var z: float = lerpf(pies[0].z, pies[1].z, clampf(v.x / 0.10, -1, 1) * 0.5 + 0.5)
		return v + Vector3(0, absf(z) * 0.12 * k, z * 0.42 * k * k)
	var y := -largo
	if t.falda[0] == "laminas":
		_laminas(cad, y, 0.04, Vector2(0.116 + largo * 0.10, 0.098 + largo * 0.10), Vector2(0.094, 0.074), t.falda[1], maxi(3, int((largo + 0.04) / 0.042)), forma)
		return
	T.torno(t.falda[0], cad, [[y, 0.112 + largo * 0.08, 0.096 + largo * 0.08], [y * 0.5, 0.108, 0.090], [0.04, 0.094, 0.074]], t.falda[1], 24, 0.045, forma)
	if _hay(t.orla):
		T.torno("tela", cad, [[y - 0.004, 0.115 + largo * 0.08, 0.099 + largo * 0.08], [y + 0.014, 0.114 + largo * 0.08, 0.098 + largo * 0.08]], t.orla, 24, 0.04, forma)


# --- Tronco y cabeza ---


## Armadura de láminas cosidas: hiladas solapadas entre las alturas `de` y `a`, con radios `ra` (abajo) y `rb` (arriba).
func _laminas(b: Transform3D, de: float, a: float, ra: Vector2, rb: Vector2, c: Color, filas: int, forma := Callable()) -> void:
	var mat := "equipo" if c == EQUIPO else ("oro" if c.r > c.b * 2.2 and c.r > 0.45 else "acero")
	for j in filas:
		var k0 := float(j) / filas
		var k1 := float(j + 1) / filas
		var r0 := ra.lerp(rb, k0) + Vector2.ONE * 0.007
		var r1 := ra.lerp(rb, k1)
		var y0 := lerpf(de, a, k0)
		T.torno(mat, b, [[y0 - 0.006, r0.x, r0.y], [lerpf(de, a, k1), r1.x, r1.y]], c * (1.0 if j % 2 else 0.80), 22, 0.02, forma)


func _tronco() -> void:
	var c: Array = t.torso
	T.torno(c[0], pecho, [[-0.05, 0.090, 0.069], [0.06, 0.092, 0.069], [0.15, 0.116, 0.079], [0.215, 0.118, 0.073], [0.262, 0.083, 0.06], [0.285, 0.045, 0.045]], c[1], 18)
	if _cubre(t.sobre):
		var s: Array = t.sobre
		if s[0] == "acero": # peto con quilla
			T.torno("acero", pecho, [[-0.02, 0.096, 0.078], [0.03, 0.100, 0.084], [0.12, 0.120, 0.100], [0.20, 0.116, 0.090], [0.245, 0.080, 0.068]], s[1], 18)
		elif s[0] == "laminas":
			_laminas(pecho, -0.04, 0.10, Vector2(0.100, 0.081), Vector2(0.112, 0.088), s[1], 4)
			_laminas(pecho, 0.10, 0.225, Vector2(0.116, 0.092), Vector2(0.098, 0.082), s[1], 3)
		else:
			T.torno(s[0], pecho, [[-0.045, 0.099, 0.079], [0.02, 0.096, 0.077], [0.08, 0.102, 0.081], [0.16, 0.116, 0.089], [0.225, 0.096, 0.081], [0.258, 0.070, 0.066]], s[1], 18)
	if s_botones():
		for i in 4:
			T.bola("oro", pecho * Transform3D(Basis(), Vector3(0, 0.03 + i * 0.050, 0.083 + i * 0.004)), Vector3.ONE * 0.009, Color(0.80, 0.60, 0.22), 6)
	if _hay(t.cinto):
		T.torno("cuero", pecho, [[-0.034, 0.102, 0.083], [-0.006, 0.101, 0.082]], t.cinto, 16)
		T.bloque("oro", pecho * Transform3D(Basis(), Vector3(0, -0.02, 0.085)), Vector3(0.03, 0.026, 0.01), Color(0.62, 0.48, 0.18))
	if _hay(t.correas):
		for q: Array in [[-0.085, 0.088], [0.085, -0.088]]:
			for z: float in [1.0, -1.0]:
				T.viga(pecho * Vector3(q[0], 0.235, 0.058 * z), pecho * Vector3(q[0] * 0.1, 0.11, 0.094 * z), 0.022, t.correas, "tela", 0.010)
				T.viga(pecho * Vector3(q[0] * 0.1, 0.11, 0.094 * z), pecho * Vector3(q[1], -0.01, 0.066 * z), 0.022, t.correas, "tela", 0.010)
	if _cubre(t.capa):
		var capa: Array = t.capa
		var vuela := 0.05 if _anim.begins_with("walk") else 0.0
		var largo: float = capa[2]
		var antes := []
		for j in 7:
			var k := j / 6.0
			var fila := []
			for q in 7:
				var a := lerpf(-1.25, 1.25, q / 6.0)
				var r := 0.100 + 0.055 * k
				fila.append(pecho * Vector3(sin(a) * (r + 0.02 + 0.012 * sin(q * 2.2) * k), 0.255 - largo * k, -cos(a) * r - 0.012 - vuela * k * k * 1.6))
			if j > 0:
				for q in 6:
					var cara := [antes[q], antes[q + 1], fila[q + 1], fila[q]]
					T.cara(capa[0], cara, (capa[1] as Color) * (0.88 + 0.12 * (q % 2)), cara, 0.3)
					T.cara(capa[0], [cara[3], cara[2], cara[1], cara[0]], capa[1], cara, 0.3)
			antes = fila
		T.torno(capa[0], pecho, [[0.19, 0.130, 0.090], [0.235, 0.112, 0.082], [0.27, 0.066, 0.062]], capa[1], 16)
	if t.espalda == "estandarte":
		var o := pecho * Vector3(0, 0.10, -0.105)
		var u := (pecho.basis * Vector3(0, 1.0, -0.10)).normalized()
		T.viga(o, o + u * 0.62, 0.010, CUERO)
		T.viga(o + u * 0.62, o + u * 0.62 + pecho.basis.x * 0.12, 0.009, CUERO)
		for q in 4:
			T.bloque("equipo", Transform3D(pecho.basis, o + u * (0.575 - q * 0.085) + pecho.basis * Vector3(0.062, 0, 0.006 * sin(q * 1.8 + _f * TAU))), Vector3(0.115, 0.088, 0.008), EQUIPO * (1.0 if q != 1 else 0.72))
	elif t.espalda == "paves":
		var b := pecho * Transform3D(Basis(X, 0.06), Vector3(0, 0.03, -0.135))
		T.bloque("madera", b, Vector3(0.27, 0.46, 0.022), MADERA, 0.0, 0.01)
		T.bloque("equipo", b * Transform3D(Basis(), Vector3(0, 0, -0.012)), Vector3(0.245, 0.43, 0.016), EQUIPO, 0.0, 0.008)
		T.bloque("tela", b * Transform3D(Basis(), Vector3(0, 0, -0.022)), Vector3(0.045, 0.43, 0.012), Color(0.84, 0.78, 0.62))
		T.bloque("tela", b * Transform3D(Basis(), Vector3(0, 0.06, -0.022)), Vector3(0.245, 0.045, 0.012), Color(0.84, 0.78, 0.62))
	elif t.espalda == "cohetes":
		T.bloque("cuero", pecho * Transform3D(Basis(), Vector3(0, 0.12, -0.105)), Vector3(0.15, 0.16, 0.060), t.sobre[1] * 0.9, 0.0, 0.012)
		for s: float in [-1.0, 0.0, 1.0]:
			var pie := pecho * Vector3(0.045 * s, 0.04, -0.150)
			var u := (pecho.basis * Vector3(0.10 * s, 1.0, -0.06)).normalized()
			T.miembro("tela", pie, pie + u * 0.20, 0.018, 0.018, Color(0.30, 0.30, 0.24))
			T.miembro("equipo", pie + u * 0.20, pie + u * 0.26, 0.018, 0.032, EQUIPO)
			T.miembro("acero", pie + u * 0.26, pie + u * 0.35, 0.032, 0.004, Color(0.36, 0.40, 0.28))
	if t.cruz:
		for z: float in [1.0, -1.0]:
			_cruz(pecho * Transform3D(Basis() if z > 0 else Basis(Y, PI), Vector3(0, 0.115, 0.084 * z)), 0.125)
	if _hay(t.bolsa):
		for z: float in [1.0, -1.0]:
			T.viga(pecho * Vector3(-0.080, 0.245, 0.060 * z), pecho * Vector3(0.0, 0.115, 0.096 * z), 0.020, (t.bolsa as Color) * 0.7, "cuero", 0.010)
			T.viga(pecho * Vector3(0.0, 0.115, 0.096 * z), pecho * Vector3(0.105, -0.005, 0.060 * z), 0.020, (t.bolsa as Color) * 0.7, "cuero", 0.010)
		var b := pecho * Transform3D(Basis(Y, 0.9), Vector3(0.128, -0.060, 0.045))
		T.bloque("cuero", b, Vector3(0.135, 0.120, 0.055), t.bolsa, 0.0, 0.012)
		_cruz(b * Transform3D(Basis(), Vector3(0, 0.008, 0.030)), 0.108)
	if t.get("cananas", false): # cintas de cartuchos cruzadas sobre el pecho
		for s: float in [-1.0, 1.0]:
			for z: float in [1.0, -1.0]:
				for j in 9:
					var k := j / 8.0
					var q := pecho * Vector3(s * lerpf(0.088, -0.085, k), lerpf(0.235, 0.0, k), (0.066 + 0.034 * sin(PI * k)) * z)
					T.bloque("oro", Transform3D(pecho.basis * Basis(Z, -0.64 * s), q), Vector3(0.034, 0.013, 0.016), Color(0.80, 0.60, 0.22))
	if _hay(t.mochila):
		T.bloque("cuero", pecho * Transform3D(Basis(), Vector3(0, 0.13, -0.115)), Vector3(0.14, 0.17, 0.075), t.mochila, 0.0, 0.012)
		T.torno("tela", pecho * Transform3D(Basis(Z, PI / 2), Vector3(0.075, 0.235, -0.110)), [[0.0, 0.032, 0.032], [0.15, 0.032, 0.032], [0.151, 0.001, 0.001]], (t.mochila as Color) * 1.3, 10)


## Paño blanco de lado `l` con la cruz del jugador, mirando hacia +z de `b`.
func _cruz(b: Transform3D, l: float) -> void:
	T.bloque("tela", b, Vector3(l, l, 0.010), Color(0.92, 0.90, 0.84), 0.0, 0.004)
	T.bloque("equipo", b * Transform3D(Basis(), Vector3(0, 0, 0.006)), Vector3(l * 0.30, l * 0.84, 0.008), EQUIPO)
	T.bloque("equipo", b * Transform3D(Basis(), Vector3(0, 0, 0.006)), Vector3(l * 0.84, l * 0.30, 0.008), EQUIPO)


func s_botones() -> bool:
	return t.get("botones", false)


func _pelo(c: Transform3D) -> void:
	T.bola("cuero", c * Transform3D(Basis(), Vector3(0, 0.020, -0.012)), Vector3(0.062, 0.062, 0.066), t.pelo)


func _cabeza(c: Transform3D) -> void:
	var piel: Color = t.piel
	T.miembro("piel", c * Vector3(0, -0.085, -0.008), c * Vector3(0, -0.03, 0.0), 0.034, 0.034, piel * 0.9)
	T.bola("piel", c * Transform3D(Basis(), Vector3(0, 0.002, 0.012)), Vector3(0.050, 0.058, 0.060), piel * 1.12)
	T.bola("piel", c * Transform3D(Basis(), Vector3(0, -0.004, 0.074)), Vector3(0.010, 0.014, 0.012), piel)
	for s: float in [-1.0, 1.0]:
		T.bola("cuero", c * Transform3D(Basis(), Vector3(s * 0.020, 0.010, 0.066)), Vector3(0.008, 0.007, 0.006), Color(0.03, 0.02, 0.02))
	if t.barba:
		T.bola("cuero", c * Transform3D(Basis(), Vector3(0, -0.036, 0.040)), Vector3(0.036, 0.026, 0.032), t.pelo)
	var k: Color = t.casco
	match String(t.cabeza):
		"calvo":
			pass
		"melena":
			_pelo(c)
			T.torno("cuero", c, [[-0.10, 0.060, 0.034, -0.040], [-0.03, 0.066, 0.046, -0.026], [0.04, 0.060, 0.054, -0.014]], t.pelo, 12)
		"capucha":
			T.torno("tela", c, [[-0.115, 0.098, 0.088], [-0.07, 0.070, 0.070], [0.0, 0.066, 0.064, -0.012], [0.045, 0.060, 0.062, -0.016], [0.082, 0.034, 0.044, -0.030], [0.090, 0.006, 0.010, -0.060]], k, 14)
			T.bola("piel", c * Transform3D(Basis(), Vector3(0, 0.0, 0.036)), Vector3(0.043, 0.047, 0.040), piel * 1.12)
		"piel_lobo":
			_pelo(c)
			T.bola("cuero", c * Transform3D(Basis(), Vector3(0, 0.050, -0.012)), Vector3(0.070, 0.050, 0.080), k)
			T.miembro("cuero", c * Vector3(0, 0.070, 0.03), c * Vector3(0, 0.052, 0.10), 0.034, 0.016, k * 1.1)
			for s: float in [-1.0, 1.0]:
				T.miembro("cuero", c * Vector3(0.036 * s, 0.085, -0.01), c * Vector3(0.050 * s, 0.128, -0.015), 0.018, 0.004, k * 0.8)
			T.torno("cuero", c, [[-0.12, 0.092, 0.070, -0.030], [-0.05, 0.078, 0.060, -0.024], [0.03, 0.070, 0.060, -0.016]], k * 0.9, 12, 0.08)
		"gorro", "boina", "gorra":
			_pelo(c)
			if t.cabeza == "gorro":
				T.torno("tela", c, [[0.028, 0.066, 0.070], [0.052, 0.070, 0.074], [0.085, 0.050, 0.054], [0.105, 0.002, 0.002]], k, 14)
			elif t.cabeza == "boina": # gorra plana Tudor
				T.torno("tela", c, [[0.036, 0.092, 0.096], [0.048, 0.094, 0.098], [0.056, 0.064, 0.068], [0.086, 0.062, 0.066], [0.094, 0.002, 0.002]], k, 16)
			else:
				T.torno("tela", c, [[0.030, 0.066, 0.070], [0.058, 0.076, 0.082], [0.080, 0.058, 0.064], [0.088, 0.002, 0.002]], k, 14)
				T.bloque("tela", c * Transform3D(Basis(X, 0.25), Vector3(0, 0.036, 0.082)), Vector3(0.076, 0.010, 0.050), k * 0.8, 0.0, 0.004)
		"sombrero", "morrion", "capacete", "salacot":
			var m := "acero" if t.cabeza in ["morrion", "capacete"] else ("paja" if t.get("paja", false) else "tela")
			_pelo(c)
			if t.cabeza == "capacete":
				T.torno("acero", c, [[0.030, 0.092, 0.098], [0.038, 0.090, 0.096], [0.050, 0.066, 0.070], [0.075, 0.062, 0.066], [0.105, 0.043, 0.047], [0.125, 0.0, 0.0]], k, 18)
			elif t.cabeza == "morrion":
				var ala := func(v: Vector3) -> Vector3: return v + Y * (absf(v.z) / 0.11) * 0.038 * float(v.y < 0.05)
				T.torno("acero", c, [[0.024, 0.084, 0.112], [0.034, 0.080, 0.106], [0.052, 0.064, 0.070], [0.090, 0.054, 0.062], [0.122, 0.020, 0.036], [0.130, 0.0, 0.0]], k, 18, 0.0, ala)
				T.bloque("acero", c * Transform3D(Basis(), Vector3(0, 0.120, 0)), Vector3(0.010, 0.060, 0.115), k * 1.15, 0.0, 0.004)
			elif t.cabeza == "salacot":
				T.torno("tela", c, [[0.018, 0.090, 0.112], [0.030, 0.086, 0.106], [0.050, 0.070, 0.078], [0.085, 0.058, 0.066], [0.112, 0.028, 0.032], [0.120, 0.0, 0.0]], k, 18)
				T.torno("equipo", c, [[0.046, 0.073, 0.081], [0.060, 0.070, 0.078]], EQUIPO, 16)
			else:
				T.torno(m, c, [[0.034, 0.118, 0.122], [0.042, 0.116, 0.120], [0.050, 0.064, 0.068], [0.100, 0.052, 0.056], [0.108, 0.002, 0.002]], k, 18)
				if t.banda:
					T.torno("equipo", c, [[0.050, 0.068, 0.072], [0.068, 0.064, 0.068]], EQUIPO, 16)
		"tricornio", "bicornio":
			_pelo(c)
			var picos := 3.0 if t.cabeza == "tricornio" else 2.0
			var ala := func(v: Vector3) -> Vector3:
				var a := atan2(v.x, v.z)
				var q := 0.5 + 0.5 * cos(a * picos + (0.0 if picos == 3.0 else PI))
				return Vector3(v.x * (0.72 + 0.42 * q), v.y + (1.0 - q) * 0.052, v.z * (0.72 + 0.42 * q)) if v.y < 0.046 else v
			T.torno("tela", c, [[0.040, 0.112, 0.116], [0.045, 0.112, 0.116], [0.046, 0.066, 0.070]], k, 24, 0.0, ala)
			T.torno("tela", c, [[0.030, 0.064, 0.068], [0.080, 0.060, 0.064], [0.104, 0.034, 0.038], [0.110, 0.002, 0.002]], k, 16)
			T.bola("equipo", c * Transform3D(Basis(), Vector3(0.064, 0.080, 0.050)), Vector3(0.020, 0.022, 0.012), EQUIPO, 8)
		"chaco":
			_pelo(c)
			T.torno("tela", c, [[0.026, 0.064, 0.068], [0.150, 0.070, 0.074], [0.156, 0.070, 0.074], [0.157, 0.002, 0.002]], k, 16)
			T.bloque("cuero", c * Transform3D(Basis(X, 0.35), Vector3(0, 0.030, 0.084)), Vector3(0.080, 0.008, 0.048), HIERRO * 0.6)
			T.bola("oro", c * Transform3D(Basis(), Vector3(0, 0.090, 0.070)), Vector3(0.026, 0.030, 0.008), Color(0.80, 0.60, 0.22), 8)
			T.torno("equipo", c * Transform3D(Basis(), Vector3(0.05, 0.10, 0.03)), [[0.0, 0.012, 0.012], [0.09, 0.018, 0.018], [0.12, 0.002, 0.002]], EQUIPO, 8)
			T.torno("tela", c, [[0.030, 0.067, 0.071], [0.042, 0.068, 0.072]], Color(0.80, 0.76, 0.66), 16)
		"normando", "celta":
			T.torno("malla" if t.cabeza == "normando" else "cuero", c, [[-0.105, 0.090, 0.080], [-0.060, 0.062, 0.062], [0.0, 0.064, 0.056, -0.012], [0.05, 0.058, 0.058]], MALLA if t.cabeza == "normando" else t.pelo, 16)
			T.torno("acero", c, [[0.026, 0.068, 0.074], [0.044, 0.066, 0.072], [0.090, 0.046, 0.050], [0.140 if t.cabeza == "normando" else 0.115, 0.0, 0.0]], k, 18)
			if t.cabeza == "normando":
				T.bloque("acero", c * Transform3D(Basis(), Vector3(0, 0.008, 0.078)), Vector3(0.014, 0.060, 0.010), k * 1.1)
			else:
				T.torno("acero", c, [[0.112, 0.012, 0.012], [0.150, 0.006, 0.006], [0.160, 0.016, 0.016], [0.176, 0.002, 0.002]], k, 8)
				for s: float in [-1.0, 1.0]:
					T.bola("acero", c * Transform3D(Basis(), Vector3(0.056 * s, -0.012, 0.022)), Vector3(0.008, 0.034, 0.024), k, 8)
			T.torno("oro", c, [[0.026, 0.070, 0.076], [0.036, 0.070, 0.076]], BRONCE, 16)
		"conico": # casco puntiagudo con cofia de malla o de láminas, banda del jugador y espiga
			var cofia: Color = t.get("cofia", MALLA)
			T.torno("malla" if cofia == MALLA else "cuero", c, [[-0.110, 0.096, 0.084], [-0.060, 0.070, 0.068], [0.0, 0.066, 0.058, -0.012], [0.04, 0.062, 0.062]], cofia, 16)
			T.torno("acero", c, [[0.026, 0.070, 0.076], [0.050, 0.067, 0.073], [0.095, 0.042, 0.046], [0.135, 0.016, 0.018], [0.185, 0.004, 0.004], [0.190, 0.0, 0.0]], k, 18)
			T.torno("equipo", c, [[0.026, 0.074, 0.080], [0.046, 0.072, 0.078]], EQUIPO, 16)
			T.bloque("acero", c * Transform3D(Basis(), Vector3(0, 0.010, 0.080)), Vector3(0.012, 0.050, 0.009), k * 1.1)
		"piel", "papaja": # gorro de copa de tela con vuelta de piel (`pelo_gorro`); papaja: todo de piel
			var vuelta: Color = t.get("pelo_gorro", Color(0.30, 0.20, 0.12))
			_pelo(c)
			T.torno("cuero", c, [[0.018, 0.074, 0.080], [0.036, 0.082, 0.088], [0.060, 0.074, 0.080]], vuelta, 16, 0.05)
			if t.cabeza == "papaja":
				T.torno("cuero", c, [[0.030, 0.076, 0.080], [0.115, 0.070, 0.074], [0.125, 0.050, 0.054], [0.128, 0.002, 0.002]], vuelta, 16, 0.05)
				T.bola("oro", c * Transform3D(Basis(), Vector3(0, 0.080, 0.074)), Vector3(0.014, 0.016, 0.006), Color(0.80, 0.60, 0.22), 7)
			else:
				T.torno("equipo" if k == EQUIPO else "tela", c, [[0.056, 0.066, 0.072], [0.090, 0.050, 0.054], [0.130, 0.022, 0.026], [0.150, 0.003, 0.003]], k, 14)
				T.bola("oro", c * Transform3D(Basis(), Vector3(0, 0.150, 0)), Vector3.ONE * 0.011, Color(0.80, 0.60, 0.22), 7)
		"turbante":
			var tela: Color = t.get("vuelta", Color(0.88, 0.85, 0.76))
			for j in 4:
				var g := Basis(Z, 0.10 * (1 if j % 2 else -1)) * Basis(X, -0.06)
				T.torno("tela", c * Transform3D(g, Vector3(0, 0.026 + j * 0.020, 0)), [[-0.014, 0.066, 0.070], [0.0, 0.088 - absf(j - 1.3) * 0.006, 0.092 - absf(j - 1.3) * 0.006], [0.016, 0.066, 0.070]], tela * (1.0 if j % 2 else 0.90), 16)
			T.torno("equipo" if k == EQUIPO else ("acero" if k.b > k.r else "tela"), c, [[0.080, 0.062, 0.066], [0.105, 0.046, 0.050], [0.130, 0.014, 0.016], [0.145, 0.002, 0.002]], k, 14)
		"jenizaro": # gorro alto de fieltro blanco que cae por detrás
			_pelo(c)
			T.torno("oro", c, [[0.020, 0.070, 0.076], [0.052, 0.068, 0.074]], Color(0.76, 0.58, 0.20), 16)
			T.miembro("tela", c * Vector3(0, 0.055, 0.004), c * Vector3(0, 0.165, -0.014), 0.066, 0.060, k)
			T.miembro("tela", c * Vector3(0, 0.165, -0.014), c * Vector3(0, 0.150, -0.080), 0.060, 0.050, k)
			T.miembro("tela", c * Vector3(0, 0.150, -0.080), c * Vector3(0, -0.02, -0.105), 0.050, 0.034, k * 0.95)
			T.bloque("equipo", c * Transform3D(Basis(), Vector3(0, 0.070, 0.074)), Vector3(0.026, 0.065, 0.012), EQUIPO)
		"fez":
			_pelo(c)
			T.torno("tela", c, [[0.026, 0.064, 0.068], [0.100, 0.052, 0.055], [0.102, 0.002, 0.002]], k, 16)
			T.viga(c * Vector3(0, 0.104, 0), c * Vector3(0.050, 0.096, -0.030), 0.008, HIERRO, "tela")
			T.miembro("tela", c * Vector3(0.050, 0.096, -0.030), c * Vector3(0.058, 0.045, -0.036), 0.006, 0.012, HIERRO)
		"kabuto": # casco samurái: cuenco, cubrenuca de láminas, cuernos dorados y media máscara
			T.torno("acero", c, [[0.028, 0.072, 0.078], [0.060, 0.070, 0.076], [0.095, 0.048, 0.052], [0.112, 0.012, 0.012], [0.120, 0.002, 0.002]], k, 16)
			var abre := func(v: Vector3) -> Vector3: return v + Vector3(0, 0.034 * smoothstep(0.0, 0.09, v.z), -0.012 * smoothstep(0.0, 0.09, v.z))
			_laminas(c, -0.062, 0.040, Vector2(0.112, 0.112), Vector2(0.074, 0.078), EQUIPO, 4, abre)
			T.bloque("acero", c * Transform3D(Basis(X, 0.35), Vector3(0, 0.038, 0.086)), Vector3(0.090, 0.007, 0.036), k)
			for q: float in [-1.0, 1.0]:
				T.miembro("oro", c * Vector3(0.012 * q, 0.056, 0.082), c * Vector3(0.056 * q, 0.095, 0.090), 0.011, 0.010, Color(0.86, 0.64, 0.20))
				T.miembro("oro", c * Vector3(0.056 * q, 0.095, 0.090), c * Vector3(0.062 * q, 0.165, 0.078), 0.010, 0.002, Color(0.86, 0.64, 0.20))
			T.bola("oro", c * Transform3D(Basis(), Vector3(0, 0.058, 0.082)), Vector3(0.018, 0.018, 0.010), Color(0.86, 0.64, 0.20), 9)
			T.bola("cuero", c * Transform3D(Basis(), Vector3(0, -0.030, 0.042)), Vector3(0.042, 0.028, 0.036), k * 0.7, 10)
		"cono": # sombrero cónico: de paja o, sin ella, de hierro lacado
			_pelo(c)
			var paja: bool = t.get("paja", false)
			T.torno("paja" if paja else "acero", c, [[0.024, 0.130, 0.134], [0.030, 0.128, 0.132], [0.105, 0.014, 0.014], [0.110, 0.002, 0.002]], k, 20)
			if t.banda:
				T.torno("equipo", c, [[0.050, 0.100, 0.103], [0.062, 0.080, 0.083]], EQUIPO, 20)
		"mono": # moño alto y cinta
			_pelo(c)
			T.bola("cuero", c * Transform3D(Basis(), Vector3(0, 0.092, -0.016)), Vector3(0.022, 0.028, 0.022), t.pelo, 9)
			if t.banda:
				T.torno("equipo", c, [[0.026, 0.066, 0.072], [0.042, 0.065, 0.071]], EQUIPO, 16)
		"mandarin": # gorro negro de funcionario, de aletas
			_pelo(c)
			T.torno("tela", c, [[0.024, 0.066, 0.072], [0.068, 0.064, 0.070], [0.070, 0.050, 0.044, -0.022], [0.122, 0.044, 0.034, -0.026], [0.124, 0.002, 0.002, -0.026]], k, 16)
			for q: float in [-1.0, 1.0]:
				T.bloque("tela", c * Transform3D(Basis(Z, -0.06 * q), Vector3(0.115 * q, 0.052, -0.050)), Vector3(0.115, 0.026, 0.008), k)
			T.bola("oro", c * Transform3D(Basis(), Vector3(0, 0.056, 0.070)), Vector3(0.013, 0.013, 0.007), Color(0.86, 0.64, 0.20), 7)
		"cogulla": # capuz de monje guerrero, con cruz
			T.torno("tela", c, [[-0.115, 0.104, 0.092], [-0.06, 0.072, 0.072], [0.0, 0.068, 0.062, -0.012], [0.050, 0.064, 0.066, -0.006], [0.105, 0.044, 0.048, -0.004], [0.140, 0.006, 0.006]], k, 16)
			T.bola("piel", c * Transform3D(Basis(), Vector3(0, 0.0, 0.036)), Vector3(0.043, 0.046, 0.040), piel * 1.12)
			T.bola("cuero", c * Transform3D(Basis(), Vector3(0, -0.045, 0.050)), Vector3(0.036, 0.050, 0.030), t.pelo)
			T.bloque("oro", c * Transform3D(Basis(X, -0.25), Vector3(0, 0.078, 0.060)), Vector3(0.010, 0.044, 0.008), Color(0.86, 0.66, 0.22))
			T.bloque("oro", c * Transform3D(Basis(X, -0.25), Vector3(0, 0.084, 0.060)), Vector3(0.030, 0.009, 0.008), Color(0.86, 0.66, 0.22))
		"mitra":
			_pelo(c)
			T.torno("tela", c, [[0.026, 0.066, 0.070], [0.060, 0.074, 0.064], [0.105, 0.052, 0.040], [0.165, 0.004, 0.012]], k, 16)
			T.torno("oro", c, [[0.026, 0.069, 0.073], [0.044, 0.072, 0.070]], Color(0.86, 0.66, 0.22), 16)
			T.bloque("oro", c * Transform3D(Basis(X, -0.35), Vector3(0, 0.090, 0.052)), Vector3(0.013, 0.105, 0.010), Color(0.86, 0.66, 0.22))
		"tonsura":
			T.torno("cuero", c, [[-0.030, 0.056, 0.058, -0.010], [0.020, 0.064, 0.068, -0.004], [0.042, 0.056, 0.060]], t.pelo, 14)
		"quepis":
			_pelo(c)
			T.torno("tela", c, [[0.026, 0.066, 0.071], [0.050, 0.066, 0.070], [0.095, 0.052, 0.054, -0.006], [0.097, 0.002, 0.002, -0.006]], k, 16)
			T.torno("equipo", c, [[0.026, 0.069, 0.074], [0.046, 0.068, 0.073]], EQUIPO, 16)
			T.bloque("cuero", c * Transform3D(Basis(X, 0.35), Vector3(0, 0.028, 0.086)), Vector3(0.078, 0.008, 0.044), HIERRO * 0.6)
		"casco_pico":
			_pelo(c)
			T.torno("cuero", c, [[0.012, 0.072, 0.086, -0.010], [0.030, 0.070, 0.080], [0.070, 0.060, 0.068], [0.102, 0.026, 0.030], [0.106, 0.002, 0.002]], k, 18)
			T.bloque("cuero", c * Transform3D(Basis(X, 0.35), Vector3(0, 0.024, 0.090)), Vector3(0.082, 0.008, 0.040), k)
			T.torno("oro", c, [[0.102, 0.022, 0.022], [0.112, 0.010, 0.010], [0.165, 0.001, 0.001]], Color(0.86, 0.66, 0.24), 9)
			T.bola("oro", c * Transform3D(Basis(), Vector3(0, 0.062, 0.070)), Vector3(0.028, 0.022, 0.008), Color(0.86, 0.66, 0.24), 8)
		"chistera":
			_pelo(c)
			T.torno("tela", c, [[0.034, 0.096, 0.104], [0.042, 0.094, 0.102], [0.046, 0.062, 0.066], [0.150, 0.064, 0.068], [0.152, 0.002, 0.002]], k, 18)
			T.torno("equipo", c, [[0.046, 0.065, 0.069], [0.066, 0.065, 0.069]], EQUIPO, 16)
		"boina_ancha": # sombrero acuchillado de lansquenete, con plumas
			_pelo(c)
			var ala := func(v: Vector3) -> Vector3: return v + Vector3(0, v.x * 0.45, 0)
			T.torno("equipo", c, [[0.034, 0.128, 0.132], [0.044, 0.126, 0.130], [0.052, 0.062, 0.066], [0.080, 0.058, 0.062], [0.088, 0.002, 0.002]], EQUIPO, 20, 0.06, ala)
			for i in 7:
				var q := i / 6.0
				T.bola("tela", c * Transform3D(Basis(), Vector3(0.095 - q * 0.05, 0.088 + sin(q * 2.8) * 0.055, 0.060 - q * 0.19)), Vector3(0.024, 0.024, 0.026), [Color(0.92, 0.90, 0.84), Color(0.86, 0.62, 0.16)][i % 2], 8)
		"yelmo": # gran yelmo cerrado, con corona de tela del jugador
			T.torno("acero", c, [[-0.085, 0.066, 0.076], [-0.02, 0.072, 0.082], [0.065, 0.068, 0.076], [0.092, 0.050, 0.056], [0.098, 0.002, 0.002]], k, 16)
			T.bloque("vidrio", c * Transform3D(Basis(), Vector3(0, 0.014, 0.079)), Vector3(0.090, 0.012, 0.010), Color(0.02, 0.02, 0.02))
			T.bloque("oro", c * Transform3D(Basis(), Vector3(0, -0.010, 0.082)), Vector3(0.012, 0.100, 0.010), Color(0.66, 0.50, 0.20))
			T.torno("equipo", c, [[0.050, 0.074, 0.082], [0.070, 0.072, 0.079]], EQUIPO, 16)
		"celada": # yelmo de placas con visera y penacho
			T.torno("acero", c, [[-0.095, 0.074, 0.080], [-0.055, 0.056, 0.060], [-0.01, 0.066, 0.078], [0.03, 0.070, 0.084], [0.080, 0.056, 0.062], [0.112, 0.022, 0.026], [0.118, 0.0, 0.0]], k, 18)
			T.miembro("acero", c * Vector3(0, -0.006, 0.05), c * Vector3(0, -0.012, 0.098), 0.044, 0.018, k * 1.08)
			T.bloque("vidrio", c * Transform3D(Basis(), Vector3(0, 0.022, 0.083)), Vector3(0.080, 0.010, 0.014), Color(0.02, 0.02, 0.02))
		"coracero":
			T.torno("acero", c, [[0.022, 0.070, 0.078], [0.050, 0.068, 0.076], [0.090, 0.050, 0.058], [0.112, 0.002, 0.002]], k, 18)
			T.bloque("acero", c * Transform3D(Basis(X, 0.3), Vector3(0, 0.022, 0.088)), Vector3(0.070, 0.008, 0.042), k)
			T.torno("oro", c * Transform3D(Basis(), Vector3(0, 0.108, 0)), [[0.0, 0.012, 0.012], [0.05, 0.004, 0.004]], Color(0.80, 0.60, 0.22), 8)
		"dragon": # casco de dragón: cuenco de metal, cresta y crin que cae por la espalda
			_pelo(c)
			T.torno("oro" if k.r > k.b * 1.5 else "acero", c, [[0.024, 0.070, 0.077], [0.050, 0.069, 0.076], [0.092, 0.052, 0.060], [0.120, 0.012, 0.030], [0.124, 0.002, 0.002]], k, 18)
			T.bloque("cuero", c * Transform3D(Basis(X, 0.32), Vector3(0, 0.026, 0.092)), Vector3(0.074, 0.008, 0.044), HIERRO * 0.6)
			T.torno("equipo", c, [[0.026, 0.074, 0.081], [0.050, 0.073, 0.080]], EQUIPO, 16)
			for i in 7:
				var q := i / 6.0
				T.bola("oro", c * Transform3D(Basis(), Vector3(0, 0.118 + 0.020 * sin(q * PI), 0.055 - q * 0.115)), Vector3(0.010, 0.020, 0.016), Color(0.80, 0.60, 0.22), 7)
				T.bola("cuero", c * Transform3D(Basis(), Vector3(0, 0.120 - 0.225 * q * q, -0.055 - 0.060 * sin(q * 2.2))), Vector3(0.022, 0.034, 0.024), t.get("crin", Color(0.07, 0.06, 0.06)), 8)
		"kevlar":
			T.torno("tela", c, [[0.000, 0.076, 0.078, -0.010], [0.030, 0.078, 0.084, -0.004], [0.062, 0.070, 0.076], [0.094, 0.044, 0.050], [0.106, 0.002, 0.002]], k, 16)
			T.bloque("tela", c * Transform3D(Basis(X, 0.2), Vector3(0, 0.038, 0.082)), Vector3(0.090, 0.012, 0.022), k * 0.85)
			T.torno("equipo", c, [[0.044, 0.079, 0.085], [0.058, 0.075, 0.081]], EQUIPO, 16)
			T.bola("vidrio", c * Transform3D(Basis(), Vector3(0, 0.012, 0.064)), Vector3(0.044, 0.014, 0.014), Color(0.06, 0.09, 0.10), 10)
		"obrero":
			T.torno("fruta", c, [[0.028, 0.076, 0.094], [0.036, 0.072, 0.080], [0.066, 0.066, 0.072], [0.096, 0.040, 0.044], [0.104, 0.002, 0.002]], k, 16)
			T.bloque("fruta", c * Transform3D(Basis(), Vector3(0, 0.092, 0)), Vector3(0.018, 0.022, 0.110), k * 1.05, 0.0, 0.006)
		_:
			_pelo(c)
	if _hay(t.pluma) and t.cabeza in ["conico", "piel", "turbante"]: # borla o garzota en lo alto
		for i in 4:
			T.bola("equipo" if t.pluma == EQUIPO else "tela", c * Transform3D(Basis(), Vector3(0.006 * (i % 2), 0.180 - i * 0.012, -0.018 * i)), Vector3(0.022, 0.026, 0.022), t.pluma, 8)
	elif _hay(t.pluma):
		for i in 5:
			var q := i / 4.0
			T.bola("tela" if t.pluma != EQUIPO else "equipo", c * Transform3D(Basis(), Vector3(0.0, 0.125 + sin(q * 2.6) * 0.055, 0.010 - q * 0.115)), Vector3(0.016, 0.026, 0.026), t.pluma, 8)


# --- Brazos y armas ---


## Dirección en el plano del cuerpo: 0 = arriba, PI/2 = al frente, PI = abajo; `lado` la abre hacia +x.
func _dir(a: float, lado := 0.0) -> Vector3:
	return (pecho.basis * Vector3(lado, cos(a), sin(a))).normalized()


func _brazo(h: Vector3, m: Vector3, codo: Vector3) -> void:
	var c := _dobla(h, m, 0.135, 0.125, codo)
	var b: Array = t.brazo
	T.miembro(b[0], h, c, 0.045, 0.034, b[1])
	if t.get("remangado", false):
		T.miembro("piel", c, m, 0.031, 0.024, t.piel)
	else:
		T.miembro(b[0], c, m, 0.034, 0.027, (b[1] as Color) * 1.05)
	if _cubre(t.hombros) and t.hombros[0] == "laminas": # hombreras cuadradas que cuelgan
		var s := signf((h - pecho.origin).dot(pecho.basis.x))
		for j in 4:
			T.bloque("equipo" if t.hombros[1] == EQUIPO else "acero", Transform3D(pecho.basis * Basis(Z, 0.32 * s), h + pecho.basis * Vector3(s * (0.020 + j * 0.010), 0.018 - j * 0.032, 0.0)), Vector3(0.030, 0.034, 0.108 + j * 0.004), (t.hombros[1] as Color) * (1.0 if j % 2 else 0.78), 0.0, 0.004)
	elif _cubre(t.hombros):
		T.bola(t.hombros[0], Transform3D(Basis(), h + Vector3(0, 0.010, 0)), Vector3(0.056, 0.046, 0.056), t.hombros[1])
	if b[0] == "acero":
		T.bola("acero", Transform3D(Basis(), c), Vector3(0.040, 0.040, 0.040), b[1])
	var g: Color = t.guante if _hay(t.guante) else (t.piel as Color) * 1.05
	T.bola("cuero" if _hay(t.guante) else "piel", Transform3D(Basis(), m), Vector3(0.031, 0.031, 0.031), g)


func _derecha(m: Vector3, codo := Vector3(-0.6, -0.5, -0.8)) -> void:
	_brazo(pecho * Vector3(-0.128, 0.215, 0.0), m, pecho.basis * codo)


func _izquierda(m: Vector3, codo := Vector3(0.8, -0.5, -0.6)) -> void:
	_brazo(pecho * Vector3(0.128, 0.215, 0.0), m, pecho.basis * codo)


func _manos(anda: bool, w: float) -> void:
	var b := sin(w) if anda else 0.0
	if _anim == "idle": # los brazos acompañan al pecho y recolocan lo que llevan
		b = Reposo.respira(_i) * 0.12 + Reposo.gesto(_i) * 0.45
	var arma: String = t.arma
	if _anim in ["chop", "mine", "farm", "build", "berries"]:
		_trabajar()
		return
	if _anim.begins_with("walk_"):
		_cargar(b)
		return
	if arma == "" or _anim == "die":
		var ab: float = 0.10 if _anim == "die" else 0.0
		_derecha(pecho * Vector3(-0.150 - ab, -0.030 + ab, 0.045 + 0.085 * b))
		_izquierda(pecho * Vector3(0.150 + ab, -0.030 + ab * 1.6, 0.045 - 0.085 * b))
		if _anim == "die":
			_soltar()
		return
	var i := _i % 4
	var ata := _anim == "attack"
	if arma in ["arco", "arco_largo"]:
		_arco(ata, i, b)
	elif arma in FUEGO:
		_fuego(ata, i, b)
	elif arma == "honda":
		_honda(ata, i, b)
	elif t.ataque == "cura":
		_curar(ata, i, b)
	else:
		_blanca(ata, i, b)


## Arma de mano: espada, hacha, garrote, lanza...
func _blanca(ata: bool, i: int, b: float) -> void:
	var arma: String = t.arma
	var lanza: bool = arma in ASTAS
	var m: Vector3
	var d: Vector3
	if lanza:
		m = pecho * Vector3(-0.175, 0.05, 0.115 + 0.03 * b)
		d = (pecho.basis * Vector3(-0.05, 1.0, 0.10)).normalized()
		if arma == "lanza_caballeria" and not ata:
			d = (pecho.basis * Vector3(-0.10, 0.92, 0.45)).normalized()
		if ata:
			m = pecho * [Vector3(-0.17, 0.12, 0.02), Vector3(-0.17, 0.15, -0.08), Vector3(-0.09, 0.15, 0.24), Vector3(-0.14, 0.10, 0.12)][i]
			d = (pecho.basis.orthonormalized() * Basis(Y, -[-0.35, -0.60, 0.40, 0.0][i]) * Vector3(0.0, [0.10, 0.02, -0.12, 0.10][i] - (0.12 if _montado else 0.0), 1.0)).normalized()
	else:
		m = pecho * Vector3(-0.185, 0.045 + 0.012 * b, 0.135 + 0.035 * b)
		d = (pecho.basis * Vector3(-0.22, 0.86, 0.42 - 0.12 * b)).normalized()
		if arma == "mandoble" and not ata: # a dos manos, delante del cuerpo
			m = pecho * Vector3(-0.055, 0.035 + 0.012 * b, 0.165)
			d = (pecho.basis * Vector3(-0.42, 0.86, 0.16)).normalized()
		if arma == "garrote" and not ata:
			d = (pecho.basis * Vector3(-0.35, 0.80, 0.10)).normalized()
		if ata:
			m = pecho * [Vector3(-0.18, 0.33, -0.02), Vector3(-0.17, 0.36, 0.10), Vector3(-0.02, 0.10, 0.24), Vector3(-0.06, 0.02, 0.18)][i]
			d = _dir([-0.75, -0.1, 1.75, 2.1][i], [-0.25, -0.1, 0.45, 0.7][i])
	_derecha(m)
	_dibujar_arma(arma, m, d, pecho.basis * X)
	var esc: String = t.escudo
	if esc != "":
		m = pecho * (Vector3(0.155, 0.075 - 0.010 * b, 0.115 - 0.025 * b) if not ata else Vector3(0.14, 0.12, 0.15))
		_izquierda(m)
		_escudo(esc, Transform3D(pecho.basis * Basis(Y, 0.55) * Basis(X, -0.06), m + pecho.basis * Vector3(0.035, 0.012, 0.035)))
	elif lanza and (ata or arma in ["pica", "alabarda", "guja", "berdiche"]) and not _montado:
		_izquierda(pecho * Vector3(0.03, 0.12, 0.20) if not ata else m + d * (0.20 if float(t.get("hoja", 1.0)) == 1.0 else 0.11))
	elif _montado:
		_izquierda(pecho * Vector3(0.05, 0.03, 0.17))
	elif arma == "mandoble":
		_izquierda(m - d * 0.075, Vector3(0.6, -0.6, 0.2))
	else:
		_izquierda(pecho * Vector3(0.165, 0.0, 0.06 - 0.08 * b) if not ata else pecho * Vector3(0.18, 0.12, 0.08))


## Curandero, monje y médico: con la derecha llevan el remedio, la vara o el maletín; al curar tienden la mano sobre el herido.
func _curar(ata: bool, i: int, b: float) -> void:
	var arma: String = t.arma
	var sobre: Vector3 = [Vector3(0.05, 0.14, 0.15), Vector3(0.04, 0.16, 0.22), Vector3(0.02, 0.10, 0.25), Vector3(0.04, 0.15, 0.22)][i] # mano tendida
	if arma == "vara":
		var m := pecho * (Vector3(-0.175, 0.05, 0.115 + 0.03 * b) if not ata else Vector3(-0.18, 0.13, 0.10))
		_derecha(m)
		_dibujar_arma(arma, m, (pecho.basis * Vector3(-0.05, 1.0, 0.10)).normalized() if not ata else (Y + pecho.basis.x * -0.06).normalized(), pecho.basis * X)
		_izquierda(pecho * (sobre if ata else Vector3(0.165, 0.0, 0.06 - 0.08 * b)))
	elif arma == "maletin":
		var m := pecho * Vector3(-0.165, -0.035, 0.05 + 0.07 * b)
		if ata: # lo ha dejado en el suelo y venda con las dos manos
			m = pecho * (sobre + Vector3(-0.10, -0.02, 0.0))
			_dibujar_arma(arma, _base + Vector3(-0.19, 0.155, 0.10), -Y, X)
			T.torno("cal", Transform3D(pecho.basis.orthonormalized() * Basis(Z, PI / 2), m + pecho.basis * Vector3(0.05, 0.005, 0.02)), [[-0.022, 0.024, 0.024], [0.022, 0.024, 0.024], [0.023, 0.001, 0.001]], Color(0.93, 0.91, 0.85), 10)
		else:
			_dibujar_arma(arma, m, -Y, pecho.basis.orthonormalized() * X)
		_derecha(m)
		_izquierda(pecho * (sobre if ata else Vector3(0.155, -0.025, 0.045 - 0.085 * b)))
	else:
		var m := pecho * (Vector3(-0.10, 0.085 + 0.01 * b, 0.165) if not ata else sobre + Vector3(-0.09, 0.05, 0.02))
		_derecha(m)
		_dibujar_arma(arma, m, _dir(0.45 if not ata else [0.5, 0.8, 1.5, 1.0][i], -0.15), pecho.basis * X)
		_izquierda(pecho * (sobre + Vector3(0.04, -0.03, -0.02) if ata else Vector3(0.155, 0.0, 0.06 - 0.08 * b)))


func _dibujar_arma(arma: String, m: Vector3, d: Vector3, lado: Vector3) -> void:
	var x := (lado - d * lado.dot(d)).normalized()
	var b := Basis(x, d, x.cross(d))
	var k: Color = t.metal
	match arma:
		"espada", "sable":
			T.miembro("cuero", m - d * 0.045, m + d * 0.04, 0.011, 0.011, CUERO * 0.7)
			T.bola("oro", Transform3D(b, m - d * 0.058), Vector3.ONE * 0.017, Color(0.55, 0.42, 0.16))
			T.bloque("oro", Transform3D(b, m + d * 0.046), Vector3(0.115 if arma == "espada" else 0.06, 0.017, 0.020), Color(0.55, 0.42, 0.16))
			var curva := func(v: Vector3) -> Vector3: return v + Vector3(0, 0, -pow(v.y / 0.40, 2) * 0.05) if arma == "sable" else v
			T.torno("acero", Transform3D(b, m + d * 0.05), [[0.0, 0.014 if arma == "sable" else 0.026, 0.024 if arma == "sable" else 0.014], [0.15, 0.013 if arma == "sable" else 0.023, 0.023 if arma == "sable" else 0.013], [0.29, 0.012 if arma == "sable" else 0.021, 0.020 if arma == "sable" else 0.012], [0.38, 0.0, 0.0]], Color(0.80, 0.83, 0.88), 8, 0.0, curva)
		"katana", "mandoble":
			var grande: bool = arma == "mandoble"
			var l := 0.62 if grande else 0.46
			T.miembro("cuero", m - d * (0.14 if grande else 0.09), m + d * 0.035, 0.011, 0.011, Color(0.10, 0.08, 0.10) if not grande else CUERO)
			if grande:
				T.bola("oro", Transform3D(b, m - d * 0.15), Vector3.ONE * 0.019, Color(0.55, 0.42, 0.16))
				T.bloque("acero", Transform3D(b, m + d * 0.045), Vector3(0.20, 0.018, 0.020), ACERO)
				T.bloque("acero", Transform3D(b, m + d * 0.13), Vector3(0.066, 0.016, 0.014), ACERO)
			else:
				T.torno("oro", Transform3D(b, m + d * 0.04), [[0.0, 0.026, 0.026], [0.008, 0.026, 0.026], [0.009, 0.001, 0.001]], Color(0.70, 0.52, 0.20), 12)
			var curva := func(v: Vector3) -> Vector3: return v + Vector3(0, 0, 0.0 if grande else -pow(v.y / 0.46, 2) * 0.050)
			T.torno("acero", Transform3D(b, m + d * 0.05), [[0.0, 0.026 if grande else 0.009, 0.013 if grande else 0.019], [l * 0.45, 0.024 if grande else 0.009, 0.013 if grande else 0.018], [l * 0.9, 0.021 if grande else 0.008, 0.012 if grande else 0.016], [l, 0.0, 0.0]], Color(0.84, 0.87, 0.92), 8, 0.0, curva)
		"maza":
			T.viga(m - d * 0.08, m + d * 0.22, 0.018, MADERA * 1.3)
			T.bola("acero", Transform3D(b, m + d * 0.25), Vector3.ONE * 0.040, k, 10)
			for i in 6:
				var a := TAU * i / 6
				T.bloque("acero", Transform3D(b * Basis(Y, a), m + d * 0.25 + b * Vector3(sin(a), 0, cos(a)) * 0.040), Vector3(0.009, 0.066, 0.030), k * 1.2)
		"garrote":
			T.torno("madera", Transform3D(b, m - d * 0.06), [[0.0, 0.014, 0.014], [0.12, 0.020, 0.020], [0.26, 0.038, 0.036], [0.36, 0.044, 0.042], [0.40, 0.002, 0.002]], MADERA * 1.2, 9)
			for i in 5:
				var a := TAU * i / 5
				T.miembro("piedra", m + d * (0.24 + 0.02 * (i % 2)) + b * Vector3(cos(a) * 0.036, 0, sin(a) * 0.036), m + d * 0.26 + b * Vector3(cos(a) * 0.066, 0, sin(a) * 0.066), 0.012, 0.004, Color(0.80, 0.74, 0.62))
		"hacha", "hacha_guerra":
			var l := 0.34
			T.viga(m - d * 0.09, m + d * (l - 0.09), 0.020, MADERA * 1.3)
			var h := m + d * (l - 0.12)
			var filo := b * Vector3(0, 0, 1)
			for c: Array in [[[h - d * 0.022, h + d * 0.028, h + d * 0.050 + filo * 0.085, h - d * 0.052 + filo * 0.085]]]:
				var q: Array = c[0]
				for s: float in [-1.0, 1.0]:
					var qq := q.map(func(v: Vector3) -> Vector3: return v + x * 0.008 * s)
					T.cara("acero" if k != Piezas.PIEDRA[0] else "piedra", qq, k * 1.2, qq, 0.2)
					T.cara("acero" if k != Piezas.PIEDRA[0] else "piedra", [qq[3], qq[2], qq[1], qq[0]], k * 1.2, qq, 0.2)
			T.bloque("acero" if k != Piezas.PIEDRA[0] else "piedra", Transform3D(b, h + filo * 0.012), Vector3(0.026, 0.050, 0.050), k)
		"martillo":
			T.viga(m - d * 0.05, m + d * 0.17, 0.018, MADERA * 1.3)
			T.bloque("acero" if k != Piezas.PIEDRA[0] else "piedra", Transform3D(b, m + d * 0.17), Vector3(0.034, 0.040, 0.095), k)
		"pico":
			T.viga(m - d * 0.10, m + d * 0.27, 0.020, MADERA * 1.3)
			for s: float in [-1.0, 1.0]:
				T.miembro("acero" if k != Piezas.PIEDRA[0] else "cuero", m + d * 0.27, m + d * 0.24 + b * Vector3(0, 0, 0.135 * s), 0.018, 0.005, k if k != Piezas.PIEDRA[0] else Color(0.74, 0.64, 0.48))
		"azada":
			T.viga(m - d * 0.20, m + d * 0.32, 0.018, MADERA * 1.3)
			T.bloque("acero" if k != Piezas.PIEDRA[0] else "piedra", Transform3D(b * Basis(X, 0.35), m + d * 0.32 + b * Vector3(0, -0.02, 0.035)), Vector3(0.080, 0.018, 0.085), k)
		"ramo": # manojo de hierbas con flores, atado con cinta del jugador
			for j in 9:
				var a := j * 2.4
				var q := m + d * (0.115 + 0.018 * (j % 3)) + b * Vector3(cos(a), 0, sin(a)) * 0.042
				T.viga(m - d * 0.035, q, 0.007, Color(0.28, 0.42, 0.14))
				T.bola("tela", Transform3D(b, q), Vector3(0.021, 0.030, 0.021), [Color(0.26, 0.52, 0.14), Color(0.38, 0.62, 0.20), Color(0.92, 0.84, 0.50)][j % 3], 7)
			T.torno("equipo", Transform3D(b, m), [[0.020, 0.018, 0.018], [0.040, 0.019, 0.019]], EQUIPO, 8)
		"maletin": # cuelga de la mano: `d` mira hacia abajo
			var c := Transform3D(Basis(Y, atan2(-lado.z, lado.x)) * Basis(Y, PI / 2), m - Y * 0.085)
			T.bloque("cuero", c, Vector3(0.165, 0.115, 0.065), Color(0.90, 0.88, 0.82), 0.0, 0.012)
			T.bloque("cuero", c * Transform3D(Basis(), Vector3(0, 0.030, 0)), Vector3(0.170, 0.010, 0.070), Color(0.45, 0.33, 0.20))
			T.viga(c * Vector3(-0.030, 0.058, 0), c * Vector3(0, 0.080, 0), 0.010, Color(0.30, 0.20, 0.12), "cuero")
			T.viga(c * Vector3(0.030, 0.058, 0), c * Vector3(0, 0.080, 0), 0.010, Color(0.30, 0.20, 0.12), "cuero")
			for z: float in [1.0, -1.0]:
				_cruz(c * Transform3D(Basis() if z > 0 else Basis(Y, PI), Vector3(0, -0.010, 0.032 * z)), 0.082)
		"lanza", "lanza_caballeria", "pica", "alabarda", "guja", "berdiche", "baculo", "vara":
			var l0: float = {"lanza_caballeria": 0.42, "pica": 0.46, "alabarda": 0.42}.get(arma, 0.40)
			var l1: float = {"lanza_caballeria": 0.80, "pica": 0.95, "guja": 0.52, "berdiche": 0.50, "baculo": 0.48, "vara": 0.36}.get(arma, 0.62)
			if (_anim != "attack" or arma == "vara") and arma != "lanza_caballeria" and _anim != "die":
				l0 = minf(l0, (m.y - 0.02) / maxf(d.y, 0.2))
			T.viga(m - d * l0, m + d * l1, 0.018 if arma != "lanza_caballeria" else 0.022, MADERA * 1.4)
			var punta := m + d * l1
			var z := b * Vector3(0, 0, 1)
			if arma == "baculo": # voluta dorada
				var antes := punta
				for j in 9:
					var a := -PI / 2 + j * 0.68
					var rr := 0.048 - j * 0.0036
					var q := punta + d * (0.048 + sin(a) * rr) + z * (cos(a) * rr)
					T.miembro("oro", antes, q, 0.012, 0.011, Color(0.86, 0.66, 0.22))
					antes = q
				return
			if arma == "vara":
				_remate(Transform3D(b, punta))
				return
			if arma == "guja": # hoja curva de un filo
				var antes := punta - d * 0.03
				for j in 6:
					var q := punta + d * (0.045 * (j + 1) - 0.03) + z * (0.040 * pow(j / 5.0, 2.0))
					var ancho := 0.034 - 0.030 * pow(j / 5.0, 2.5)
					T.bloque("acero", Transform3D(b, (antes + q) / 2.0 + z * 0.006), Vector3(0.010, 0.050, ancho + 0.010), k * 1.35)
					antes = q
				if t.get("borla", false):
					T.torno("equipo", Transform3D(b, punta - d * 0.09), [[0.0, 0.030, 0.030], [0.05, 0.012, 0.012]], EQUIPO, 10)
				return
			if arma == "berdiche": # hacha larga en media luna
				for s: float in [-1.0, 1.0]:
					for j in 5:
						var a0 := -0.16 + j * 0.056
						var a1 := a0 + 0.056
						var f := func(h: float) -> float: return 0.072 * sqrt(maxf(1.0 - pow((h + 0.02) / 0.15, 2.0), 0.05))
						var q := [punta + d * a0, punta + d * a1, punta + d * a1 + z * f.call(a1), punta + d * a0 + z * f.call(a0)].map(func(v: Vector3) -> Vector3: return v + x * 0.006 * s)
						T.cara("acero", q, k * 1.25, q, 0.2)
						T.cara("acero", [q[3], q[2], q[1], q[0]], k * 1.25, q, 0.2)
				return
			if t.get("borla", false):
				T.torno("equipo", Transform3D(b, punta - d * 0.075), [[0.0, 0.032, 0.032], [0.055, 0.012, 0.012]], EQUIPO, 10)
			T.torno("acero" if k != Piezas.PIEDRA[0] else "piedra", Transform3D(b, punta - d * 0.02), [[0.0, 0.010, 0.010], [0.03, 0.026, 0.010], [0.13, 0.0, 0.0]], k * 1.3, 8)
			if arma == "alabarda":
				var g: float = t.get("hoja", 1.0) # hoja más ancha: la del alabardero
				z *= g
				for s: float in [-1.0, 1.0]:
					var o := punta - d * 0.075 * g
					var q := [o - d * 0.030, o + d * 0.030, o + d * 0.062 * g + z * 0.095, o - d * 0.055 * g + z * 0.095].map(func(v: Vector3) -> Vector3: return v + x * 0.006 * s)
					T.cara("acero", q, k * (1.2 if g == 1.0 else 1.55), q, 0.2)
					T.cara("acero", [q[3], q[2], q[1], q[0]], k * (1.2 if g == 1.0 else 1.55), q, 0.2)
				T.miembro("acero", punta - d * 0.075 * g, punta - d * 0.085 * g - z * 0.07, 0.016, 0.004, k)
			if t.get("pendon", false):
				var o := m + d * (l1 - 0.06)
				for q in 4:
					var a := o - d * 0.045 * 0 + b * Vector3(0, 0, -0.02 - q * 0.045)
					T.bloque("equipo", Transform3D(b, a - d * (0.050 - 0.004 * q) + x * 0.010 * sin(q * 1.6)), Vector3(0.006, 0.10 - 0.020 * q, 0.046), EQUIPO * (1.0 if q % 2 else 0.85))


## El arma cae al lado del muerto (en su propio sistema: el cuerpo ya gira entero).
## Lo que corona la vara del monje; `b` nace en la punta y su +y sigue el palo.
func _remate(b: Transform3D) -> void:
	var oro := Color(0.86, 0.66, 0.22)
	match String(t.remate):
		"anillos": # aro grande con anillas que tintinean
			for j in 12:
				var a := j * TAU / 12
				var c := (j + 1) * TAU / 12
				T.miembro("oro", b * Vector3(0, 0.050 - cos(a) * 0.050, sin(a) * 0.040), b * Vector3(0, 0.050 - cos(c) * 0.050, sin(c) * 0.040), 0.009, 0.009, oro)
			for s: float in [-1.0, 1.0]:
				T.bola("oro", b * Transform3D(Basis(), Vector3(0.008, 0.022, 0.046 * s)), Vector3(0.008, 0.022, 0.016), oro * 0.85, 7)
			T.bola("oro", b * Transform3D(Basis(), Vector3(0, 0.112, 0)), Vector3(0.010, 0.016, 0.010), oro, 7)
		"luna":
			T.bola("oro", b * Transform3D(Basis(), Vector3(0, 0.010, 0)), Vector3.ONE * 0.018, oro, 8)
			for j in 9:
				var a := -2.25 + j * 0.5
				var c := a + 0.5
				T.miembro("oro", b * Vector3(0, 0.066 - cos(a) * 0.040, sin(a) * 0.040), b * Vector3(0, 0.066 - cos(c) * 0.040, sin(c) * 0.040), 0.012 - absf(j - 4) * 0.002, 0.012 - absf(j - 3) * 0.002, oro)
		"crin": # penacho de crines del color del jugador bajo una bola dorada
			T.bola("oro", b * Transform3D(Basis(), Vector3(0, 0.030, 0)), Vector3.ONE * 0.022, oro, 8)
			T.torno("oro", b, [[-0.006, 0.030, 0.030], [0.012, 0.024, 0.024]], oro, 10)
			T.torno("equipo", b, [[-0.110, 0.030, 0.030], [-0.060, 0.038, 0.038], [-0.004, 0.022, 0.022]], EQUIPO, 12, 0.12)
		_:
			T.bloque("oro", b * Transform3D(Basis(), Vector3(0, 0.060, 0)), Vector3(0.026, 0.150, 0.026), oro)
			T.bloque("oro", b * Transform3D(Basis(), Vector3(0, 0.080, 0)), Vector3(0.026, 0.026, 0.115), oro)


func _soltar() -> void:
	var a: String = t.arma
	if a == "" or a == "honda" or (_montado and _i > 0 and a.begins_with("lanza")): # la del jinete atravesaría el caballo
		return
	var p := pecho * Vector3(-0.27, -0.12, 0.02)
	if a.begins_with("arco"):
		_curva_arco(p, _dir(0.1), pecho.basis * Z, 0.3, 0.0)
	elif a in FUEGO:
		_arma_fuego(a, p, _dir(0.05), pecho.basis * Z, false)
	else:
		_dibujar_arma(a, p, _dir(0.05, -0.1), pecho.basis * X)
	if t.escudo != "":
		_escudo(t.escudo, Transform3D(pecho.basis, pecho * Vector3(0.20, 0.03, 0.09)))


func _curva_arco(m: Vector3, arriba: Vector3, fuera: Vector3, l: float, tira: float) -> Array:
	var puntas := []
	for s: float in [-1.0, 1.0]:
		var antes := m
		for i in 6:
			var k := (i + 1) / 6.0
			var p := m + arriba * l * k * s * (1.0 - 0.10 * tira) - fuera * (0.115 + 0.06 * tira) * k * k
			T.miembro("madera", antes, p, 0.013 - 0.006 * k, 0.012 - 0.007 * k, MADERA * 1.5)
			antes = p
		puntas.append(antes)
	return puntas


func _arco(ata: bool, i: int, b: float) -> void:
	var l := 0.40 if t.arma == "arco_largo" else 0.30
	if not ata:
		var m := pecho * Vector3(0.175, 0.02, 0.10 - 0.03 * b)
		_izquierda(m)
		var pp := _curva_arco(m, _dir(0.25), pecho.basis * Vector3(0.1, -0.25, 1).normalized(), l, 0.0)
		T.viga(pp[0], pp[1], 0.005, Color(0.80, 0.76, 0.66), "tela")
		_derecha(pecho * Vector3(-0.150, -0.02, 0.05 + 0.085 * b))
	else:
		# el cuerpo va de lado: la flecha apunta hacia +z del modelo
		var tira: float = [0.35, 1.0, 0.0, 0.0][i]
		var o := pecho.origin + Y * 0.225
		var m := o + Vector3(0.075, 0.0 if i < 3 else -0.05, 0.255)
		_izquierda(m, Vector3(0.6, -0.4, 0.2))
		var pp := _curva_arco(m, (Y + X * 0.12).normalized(), Z, l, tira)
		var cuerda := Vector3(0.0, 0.015, 0.0)
		cuerda = m - Z * lerpf(0.115, 0.30, tira) + Vector3(-0.012, 0.0, 0)
		if tira == 0.0:
			T.viga(pp[0], pp[1], 0.005, Color(0.80, 0.76, 0.66), "tela")
			_derecha(o + ([Vector3.ZERO, Vector3.ZERO, Vector3(-0.17, 0.02, -0.12), Vector3(-0.16, -0.18, 0.02)][i] as Vector3))
		else:
			for p: Vector3 in pp:
				T.viga(p, cuerda, 0.005, Color(0.80, 0.76, 0.66), "tela")
			_derecha(cuerda - Z * 0.012, Vector3(-0.9, 0.35, -0.5))
			T.viga(cuerda, cuerda + Z * 0.36, 0.008, Color(0.70, 0.55, 0.32))
			T.miembro("acero", cuerda + Z * 0.36, cuerda + Z * 0.40, 0.012, 0.001, t.metal)
	# carcaj a la espalda con las plumas del jugador
	var e := pecho * Vector3(-0.045, 0.02, -0.095)
	var u := (pecho.basis * Vector3(-0.32, 0.95, 0.0)).normalized()
	T.miembro("cuero", e, e + u * 0.20, 0.030, 0.034, CUERO * 1.4)
	for k in 4:
		var q := e + u * 0.22 + pecho.basis * Vector3(0.016 * (k % 2) - 0.008, 0, 0.016 * (k / 2) - 0.008)
		T.viga(q, q + u * 0.065, 0.006, Color(0.70, 0.55, 0.32))
		T.bloque("equipo", Transform3D(pecho.basis, q + u * 0.062), Vector3(0.018, 0.034, 0.012), EQUIPO)


func _honda(ata: bool, i: int, b: float) -> void:
	var m := pecho * Vector3(-0.165, -0.02, 0.07 + 0.07 * b)
	var cae := -Y
	if ata:
		m = pecho * [Vector3(-0.14, 0.40, -0.06), Vector3(-0.13, 0.44, 0.02), Vector3(-0.06, 0.24, 0.25), Vector3(-0.02, 0.05, 0.22)][i]
		cae = [Vector3(-0.8, 0.45, -0.6), Vector3(0.2, 0.55, -0.9), Vector3(0.1, 0.1, 1.0), Vector3(0.4, -0.8, 0.5)][i].normalized()
	_derecha(m)
	var s := cae.cross(X if absf(cae.x) < 0.8 else Z).normalized() * 0.012
	var fin := m + cae * (0.23 if ata else 0.17)
	T.viga(m + s, fin + s, 0.007, LANA * 0.8, "tela")
	T.viga(m - s, fin - s, 0.007, LANA * 0.8, "tela")
	T.bola("cuero", Transform3D(Basis(), fin), Vector3(0.024, 0.018, 0.024), CUERO, 8)
	if not ata or i < 2:
		T.bola("piedra", Transform3D(Basis(), fin + Y * 0.010), Vector3.ONE * 0.019, Color(0.62, 0.60, 0.56), 8)
	_izquierda(pecho * (Vector3(0.150, -0.030, 0.045 - 0.085 * b) if not ata else Vector3(0.16, 0.16, 0.16)))
	T.bola("cuero", pecho * Transform3D(Basis(), Vector3(0.095, -0.055, 0.03)), Vector3(0.036, 0.046, 0.034), CUERO * 1.5, 10) # zurrón de piedras


func _fuego(ata: bool, i: int, b: float) -> void:
	var arma: String = t.arma
	var corto := arma in ["ballesta", "fusil_moderno", "repetidora", "canon_mano", "ametralladora", "carabina"]
	if arma == "lanzagranadas":
		_al_hombro(ata, i, b)
		return
	if ata:
		var o: Vector3 = pecho.origin + Y * ([0.16, 0.225, 0.235, 0.20][i] if not arma in ["ballesta", "repetidora", "canon_mano"] else (0.215 if arma != "canon_mano" else 0.10))
		var m: Vector3 = o + Vector3(-0.055, 0.0, 0.10 - (0.03 if i == 2 else 0.0))
		var d := Vector3(0.0, [-0.12, 0.0, 0.05, -0.05][i], 1.0).normalized()
		_derecha(m, Vector3(-0.9, -0.3, -0.3))
		_izquierda(m + d * 0.17 - Y * 0.02, Vector3(0.6, -0.8, 0.0))
		_arma_fuego(arma, m, d, Y, i < 2)
		if i == 2 and not arma in ["ballesta", "repetidora"]:
			var boca: Vector3 = m + d * (0.60 if arma == "ametralladora" else (0.44 if arma == "carabina" else (0.40 if corto else 0.60)))
			T.bola("luz", Transform3D(Basis(), boca + d * 0.035), Vector3(0.030, 0.030, 0.065), Color(1.0, 0.72, 0.22), 8)
			T.bola("luz", Transform3D(Basis(), boca + d * 0.02), Vector3(0.040, 0.040, 0.030), Color(1.0, 0.90, 0.55), 8)
			if arma in ["mosquete", "fusil", "canon_mano", "carabina"]:
				for k in 4:
					T.bola("cal", Transform3D(Basis(), boca + d * (0.09 + k * 0.045) + Y * 0.02 * k), Vector3.ONE * (0.034 + 0.006 * k), Color(0.80, 0.80, 0.78), 8)
		return
	if corto: # cruzada delante del cuerpo
		var m := pecho * Vector3(-0.105, 0.055 + 0.008 * b, 0.135)
		var d := (pecho.basis * Vector3(0.80, 0.35 if arma in ["ballesta", "repetidora"] else (0.55 if arma == "canon_mano" else -0.25), 0.42)).normalized()
		_derecha(m)
		_izquierda(m + d * 0.17)
		_arma_fuego(arma, m, d, pecho.basis * Y, false)
	else: # al hombro
		var m := pecho * Vector3(-0.125, 0.015 + 0.010 * b, 0.110)
		var d := (pecho.basis * Vector3(-0.05, 0.93, -0.36)).normalized()
		_derecha(m)
		_arma_fuego(arma, m + d * 0.10, d, pecho.basis * Vector3(0, 0.3, -1), false)
		_izquierda(pecho * Vector3(0.150, -0.030, 0.045 - 0.085 * b))


## Tubo del anticarro, siempre sobre el hombro derecho: alto al andar y apuntando al frente al disparar.
func _al_hombro(ata: bool, i: int, b: float) -> void:
	var m := pecho * Vector3(-0.115, 0.215 + 0.006 * b, 0.135)
	var d := (pecho.basis * Vector3(0.05, 0.42, 0.90)).normalized()
	if ata:
		m = pecho.origin + Vector3(-0.115, [0.215, 0.235, 0.245, 0.225][i], 0.120 - (0.03 if i == 2 else 0.0))
		d = Vector3(0.0, [0.15, 0.0, 0.05, 0.10][i], 1.0).normalized()
	_derecha(m, Vector3(-0.9, -0.7, -0.1))
	_izquierda(m + d * 0.11 + Vector3(0.03, 0.0, 0.0) if ata else pecho * Vector3(-0.02, 0.105, 0.170), Vector3(0.7, -0.8, 0.1)) # en reposo, en la empuñadura: no tapa la cara
	_arma_fuego("lanzagranadas", m, d, Y, not ata or i < 2)
	if ata and i >= 2:
		var o := m + Y * 0.055
		if i == 2: # el cohete sale y el tubo escupe por detrás
			T.miembro("acero", o + d * 0.52, o + d * 0.66, 0.034, 0.004, Color(0.36, 0.40, 0.28))
			T.bola("luz", Transform3D(Basis(), o + d * 0.44), Vector3(0.028, 0.028, 0.080), Color(1.0, 0.74, 0.24), 8)
			T.bola("luz", Transform3D(Basis(), o - d * 0.42), Vector3(0.045, 0.045, 0.075), Color(1.0, 0.80, 0.36), 8)
		for k in 5:
			T.bola("cal", Transform3D(Basis(), o - d * (0.46 + k * 0.050) + Y * 0.012 * k), Vector3.ONE * (0.036 + 0.008 * k) * (1.0 if i == 2 else 0.8), Color(0.80, 0.80, 0.78), 8)


## Arma larga: `m` es la empuñadura, `d` hacia la boca y `arriba` la parte de arriba.
func _arma_fuego(arma: String, m: Vector3, d: Vector3, arriba: Vector3, cargada: bool) -> void:
	var x := d.cross(arriba).normalized()
	var y := x.cross(d).normalized()
	var b := Basis(x, y, -d)
	var p := func(l: float, h: float) -> Vector3: return m + d * l + y * h
	match arma:
		"canon_mano": # tubo corto y grueso de bronce sobre una caja de madera
			T.viga(p.call(-0.16, -0.02), p.call(0.16, 0.0), 0.048, MADERA * 1.3, "madera", 0.040)
			T.miembro("oro", p.call(-0.04, 0.030), p.call(0.36, 0.030), 0.050, 0.046, Color(0.46, 0.33, 0.14))
			for q: float in [0.0, 0.18, 0.35]:
				T.miembro("oro", p.call(q - 0.012, 0.030), p.call(q + 0.012, 0.030), 0.057, 0.057, Color(0.62, 0.45, 0.18))
			T.bola("vidrio", Transform3D(Basis(), p.call(0.362, 0.030)), Vector3.ONE * 0.034, Color(0.02, 0.02, 0.02), 9)
			T.torno("equipo", Transform3D(Basis(b.x, -b.z, b.y), p.call(0.08, 0.030)), [[-0.02, 0.054, 0.054], [0.02, 0.053, 0.053]], EQUIPO, 14)
		"ballesta", "repetidora":
			if arma == "repetidora": # cargador y palanca
				T.bloque("madera", Transform3D(b, p.call(0.06, 0.050)), Vector3(0.036, 0.078, 0.17), MADERA * 1.7, 0.0, 0.004)
				T.bloque("equipo", Transform3D(b, p.call(0.06, 0.075)), Vector3(0.040, 0.020, 0.12), EQUIPO)
				T.viga(p.call(0.02, 0.05), p.call(-0.09 if cargada else -0.03, 0.12), 0.018, MADERA * 1.5)
			T.viga(p.call(-0.12, 0.0), p.call(0.24, 0.0), 0.026, MADERA * 1.3)
			var tensa := 0.09 if cargada else 0.0
			var puntas := []
			for s: float in [-1.0, 1.0]:
				var antes: Vector3 = p.call(0.23, 0.01)
				for i in 4:
					var k := (i + 1) / 4.0
					var q: Vector3 = p.call(0.23, 0.01) + x * s * 0.165 * k - d * 0.055 * k * k
					T.miembro("acero", antes, q, 0.012, 0.009, HIERRO * 1.6)
					antes = q
				puntas.append(antes)
			for q: Vector3 in puntas:
				T.viga(q, p.call(0.165 - tensa, 0.018), 0.005, Color(0.80, 0.76, 0.66), "tela")
			if cargada:
				T.viga(p.call(0.08, 0.022), p.call(0.27, 0.022), 0.008, Color(0.70, 0.55, 0.32))
			T.viga(p.call(0.26, 0.0), p.call(0.32, 0.0), 0.030, HIERRO, "acero", 0.008)
		"ametralladora": # camisa gruesa de refrigeración, tambor encima y patas plegadas
			T.viga(p.call(-0.20, -0.028), p.call(-0.02, 0.0), 0.034, MADERA * 1.4, "madera", 0.026)
			T.bloque("acero", Transform3D(b, p.call(0.07, 0.010)), Vector3(0.036, 0.060, 0.20), HIERRO * 1.2)
			T.miembro("acero", p.call(0.17, 0.014), p.call(0.50, 0.014), 0.032, 0.030, Color(0.26, 0.28, 0.30))
			for q: float in [0.20, 0.29, 0.38, 0.49]:
				T.miembro("acero", p.call(q - 0.008, 0.014), p.call(q + 0.008, 0.014), 0.036, 0.036, Color(0.40, 0.42, 0.45))
			T.miembro("acero", p.call(0.50, 0.014), p.call(0.57, 0.014), 0.014, 0.018, HIERRO)
			T.torno("acero", Transform3D(Basis(b.x, b.y, b.z), p.call(0.10, 0.042)), [[0.0, 0.074, 0.074], [0.034, 0.074, 0.074], [0.036, 0.030, 0.030], [0.046, 0.001, 0.001]], Color(0.22, 0.23, 0.25), 16)
			T.torno("equipo", Transform3D(Basis(b.x, b.y, b.z), p.call(0.10, 0.076)), [[0.0, 0.050, 0.050], [0.003, 0.050, 0.050], [0.004, 0.001, 0.001]], EQUIPO, 14)
			for s: float in [-1.0, 1.0]:
				T.viga(p.call(0.42, 0.0) + x * 0.012 * s, p.call(0.30, -0.075) + x * 0.030 * s, 0.009, HIERRO * 1.6, "acero")
		"lanzagranadas":
			T.miembro("cuero", p.call(-0.40, 0.055), p.call(0.26, 0.055), 0.026, 0.026, Color(0.24, 0.26, 0.18))
			T.miembro("acero", p.call(-0.46, 0.055), p.call(-0.38, 0.055), 0.044, 0.026, Color(0.20, 0.21, 0.19))
			T.miembro("madera", p.call(-0.14, 0.055), p.call(0.02, 0.055), 0.033, 0.033, MADERA * 1.5)
			T.miembro("equipo", p.call(0.14, 0.055), p.call(0.19, 0.055), 0.030, 0.030, EQUIPO)
			T.viga(p.call(0.0, 0.03), p.call(-0.01, -0.03), 0.018, HIERRO, "acero")
			T.viga(p.call(0.09, 0.04), p.call(0.05, -0.09), 0.016, HIERRO * 1.4, "acero")
			T.bloque("acero", Transform3D(b, p.call(0.06, 0.100)), Vector3(0.016, 0.030, 0.050), HIERRO)
			if cargada:
				T.miembro("acero", p.call(0.26, 0.055), p.call(0.33, 0.055), 0.018, 0.044, Color(0.36, 0.40, 0.28))
				T.miembro("acero", p.call(0.33, 0.055), p.call(0.47, 0.055), 0.044, 0.005, Color(0.42, 0.46, 0.32))
		"fusil_moderno":
			T.bloque("acero", Transform3D(b, p.call(0.06, 0.012)), Vector3(0.024, 0.048, 0.20), HIERRO)
			T.bloque("cuero", Transform3D(b, p.call(-0.11, 0.0)), Vector3(0.022, 0.056, 0.12), HIERRO * 0.8)
			T.bloque("cuero", Transform3D(b, p.call(0.19, 0.012)), Vector3(0.030, 0.036, 0.12), Color(0.24, 0.25, 0.18))
			T.viga(p.call(0.22, 0.014), p.call(0.40, 0.014), 0.012, HIERRO, "acero")
			T.bloque("cuero", Transform3D(b * Basis(X, -0.25), p.call(0.07, -0.050)), Vector3(0.018, 0.085, 0.038), HIERRO * 0.9)
			T.bloque("acero", Transform3D(b, p.call(0.06, 0.052)), Vector3(0.016, 0.022, 0.070), HIERRO * 1.3)
		_:
			var l: float = {"mosquete": 0.60, "carabina": 0.42}.get(arma, 0.54)
			T.viga(p.call(-0.20, -0.030), p.call(-0.02, -0.002), 0.030, MADERA * 1.4, "madera", 0.022) # culata
			T.viga(p.call(-0.04, 0.0), p.call(l * 0.80, 0.004), 0.022, MADERA * 1.4)
			T.viga(p.call(-0.02, 0.016), p.call(l, 0.016), 0.014, Color(0.40, 0.42, 0.45), "acero")
			T.bloque("oro", Transform3D(b, p.call(0.02, 0.018)), Vector3(0.022, 0.022, 0.045), Color(0.60, 0.46, 0.18))
			if t.get("bayoneta", false):
				T.miembro("acero", p.call(l - 0.02, 0.030), p.call(l + 0.14, 0.030), 0.009, 0.002, Color(0.80, 0.83, 0.88))


func _escudo(tipo: String, tr: Transform3D) -> void:
	if tipo == "redondo" or tipo == "rodela":
		var r := 0.135 if tipo == "redondo" else 0.095
		var c := tr * Transform3D(Basis(X, PI / 2), Vector3(0, 0.0, 0.035))
		T.torno("madera", c, [[-0.012, r, r], [0.0, r, r], [0.001, 0.001, 0.001]], MADERA, 20)
		T.torno("madera", c, [[-0.011, 0.001, 0.001], [-0.012, r, r]], MADERA, 20)
		T.torno("equipo", c, [[0.0, r * 0.98, r * 0.98], [0.016, r * 0.70, r * 0.70], [0.022, 0.001, 0.001]], EQUIPO, 20)
		T.torno("acero", c, [[0.0, r * 1.02, r * 1.02], [0.008, r * 0.99, r * 0.99], [0.010, r * 0.90, r * 0.90]], t.metal, 20)
		T.torno("acero", c, [[0.018, r * 0.32, r * 0.32], [0.036, r * 0.24, r * 0.24], [0.046, 0.001, 0.001]], t.metal, 12)
		return
	# cometa (normando) o heráldico
	var alto := 1.22 if tipo == "cometa" else 1.0
	var filas := [[0.125, 0.092], [0.06, 0.096], [-0.02, 0.086], [-0.09 * alto, 0.056], [-0.155 * alto, 0.004]]
	for capa: Array in [["acero", 1.0, 0.0, ACERO * 0.9], ["equipo", 0.87, 0.006, EQUIPO]]:
		for j in 4:
			for i in 6:
				var q: Array = []
				for e: Vector2i in [Vector2i(j, i), Vector2i(j, i + 1), Vector2i(j + 1, i + 1), Vector2i(j + 1, i)]:
					var u := e.y / 3.0 - 1.0
					var fw: float = filas[e.x][1] * capa[1]
					q.append(tr * Vector3(u * fw, filas[e.x][0] * capa[1], 0.045 - u * u * 0.030 * fw / 0.09 + capa[2]))
				T.cara(capa[0], [q[0], q[3], q[2], q[1]], capa[3], q, 0.2)
				T.cara(capa[0], q, capa[3], q, 0.2)
				if capa[1] == 1.0:
					var r: Array = q.map(func(v: Vector3) -> Vector3: return v - tr.basis.z * 0.012)
					T.cara("madera", r, MADERA, r, 0.3)
					T.cara("madera", [r[0], r[3], r[2], r[1]], MADERA, r, 0.3)
	var crema := Color(0.80, 0.74, 0.60)
	T.viga(tr * Vector3(0, 0.108, 0.054), tr * Vector3(0, -0.125 * alto, 0.050), 0.030, crema, "tela", 0.008)
	T.viga(tr * Vector3(-0.078, 0.045, 0.034), tr * Vector3(0, 0.045, 0.054), 0.030, crema, "tela", 0.008)
	T.viga(tr * Vector3(0, 0.045, 0.054), tr * Vector3(0.078, 0.045, 0.034), 0.030, crema, "tela", 0.008)


# --- Aldeano ---


func _trabajar() -> void:
	var i := _i % 4
	match _anim:
		"berries":
			var b: float = [0.0, 1.0, 0.4, 0.0][i]
			_derecha(pecho * Vector3(-0.07, 0.03 + 0.03 * b, 0.215))
			_izquierda(pecho * Vector3(0.10, 0.02 - 0.03 * b, 0.20 - 0.05 * b))
			_cesta(Vector3(0.20, 0.0, 0.16), "food")
		"build":
			var m: Vector3 = pecho * [Vector3(-0.15, 0.32, 0.06), Vector3(-0.13, 0.30, 0.15), Vector3(-0.06, 0.08, 0.23), Vector3(-0.09, 0.14, 0.20)][i]
			_derecha(m)
			_dibujar_arma("martillo", m, _dir([-0.4, 0.3, 1.7, 1.2][i], 0.1), pecho.basis * X)
			var q := pecho * Vector3(0.09, 0.03, 0.20)
			_izquierda(q)
			T.viga(q - pecho.basis * Vector3(0.14, 0, 0), q + pecho.basis * Vector3(0.14, 0, 0.02), 0.030, Color(0.60, 0.43, 0.25)) # tabla
		_:
			var arma: String = {"chop": "hacha", "mine": "pico", "farm": "azada"}[_anim]
			var a: float = {"chop": [-0.75, -0.25, 1.70, 1.60], "mine": [-0.70, 0.0, 1.85, 1.95], "farm": [1.55, 1.25, 2.05, 2.25]}[_anim][i]
			var lado: float = {"chop": [-0.55, -0.35, 0.35, 0.25], "mine": [0.0, 0.0, 0.0, 0.0], "farm": [0.1, 0.1, 0.1, 0.1]}[_anim][i]
			var c: Vector3 = {"chop": [Vector3(-0.10, 0.27, 0.06), Vector3(-0.07, 0.29, 0.13), Vector3(0.0, 0.12, 0.23), Vector3(0.0, 0.11, 0.22)],
				"mine": [Vector3(-0.02, 0.36, 0.05), Vector3(-0.02, 0.36, 0.13), Vector3(-0.01, 0.10, 0.22), Vector3(-0.01, 0.08, 0.21)],
				"farm": [Vector3(-0.03, 0.12, 0.19), Vector3(-0.03, 0.17, 0.17), Vector3(-0.03, 0.09, 0.20), Vector3(-0.03, 0.09, 0.13)]}[_anim][i]
			var d := _dir(a, lado)
			var m := pecho * c
			_derecha(m)
			_izquierda(m + d * 0.085, Vector3(0.8, -0.5, -0.3))
			_dibujar_arma(arma, m + d * 0.05, d, pecho.basis * X)
			if i == 2 and _anim != "farm": # esquirlas
				for k in 5:
					T.bloque("madera" if _anim == "chop" else "piedra", Transform3D(Basis(Y, k), m + d * 0.30 + Vector3(T.rng.randfn() * 0.05, T.rng.randf() * 0.09, T.rng.randfn() * 0.05)), Vector3.ONE * 0.016, Color(0.72, 0.54, 0.32) if _anim == "chop" else Color(0.66, 0.62, 0.56))


func _cesta(p: Vector3, que: String, b := Basis()) -> void:
	T.torno("paja", Transform3D(b, p), [[0.0, 0.060, 0.050], [0.05, 0.080, 0.066], [0.09, 0.086, 0.072], [0.091, 0.070, 0.058], [0.05, 0.060, 0.050]], Color(0.52, 0.38, 0.20), 14)
	var c: Array = {"food": [Color(0.62, 0.10, 0.08), Color(0.80, 0.62, 0.24), Color(0.40, 0.52, 0.16)], "gold": [Color(0.86, 0.62, 0.16), Color(0.78, 0.54, 0.14), Color(0.50, 0.46, 0.38)], "stone": [Color(0.56, 0.55, 0.52), Color(0.48, 0.47, 0.45), Color(0.64, 0.62, 0.58)]}[que]
	for i in 16:
		var a := T.rng.randf() * TAU
		var r := sqrt(T.rng.randf()) * 0.058
		var q := p + b * Vector3(cos(a) * r, 0.085 + 0.030 * (1.0 - r / 0.06), sin(a) * r * 0.85)
		if que == "food":
			T.bola("fruta", Transform3D(b, q), Vector3.ONE * 0.022, c[i % 3], 7)
		else:
			T.bloque("oro" if que == "gold" and i % 3 != 2 else "piedra", Transform3D(Basis.from_euler(Vector3(i, i * 1.7, 0)), q), Vector3(0.036, 0.028, 0.030), c[i % 3], 0.004)


func _cargar(b: float) -> void:
	var que := _anim.get_slice("walk_", 1)
	if que == "wood": # troncos al hombro derecho
		var o := pecho * Vector3(-0.12, 0.275, 0.02)
		var d := (pecho.basis * Vector3(0.10, 0.06, 1.0)).normalized()
		for q: Vector2 in [Vector2(-0.030, 0.0), Vector2(0.030, 0.0), Vector2(0.0, 0.050)]:
			var a := o + pecho.basis * Vector3(q.x, q.y, 0)
			T.miembro("madera", a - d * 0.24, a + d * 0.24, 0.029, 0.027, T.tono(Color(0.34, 0.23, 0.14), 0.15))
			for s: float in [-1.0, 1.0]:
				T.bola("cal", Transform3D(Basis(), a + d * 0.258 * s), Vector3(0.020, 0.020, 0.012), Color(0.68, 0.51, 0.31), 8)
		_derecha(pecho * Vector3(-0.13, 0.225, 0.16), Vector3(-0.9, -0.6, 0.1))
		_izquierda(pecho * Vector3(0.150, -0.030, 0.045 - 0.085 * b))
		return
	var m := pecho * Vector3(0.0, 0.015, 0.165)
	_cesta(m - Y * 0.02, que, pecho.basis.orthonormalized())
	_derecha(m + pecho.basis * Vector3(-0.088, 0.025, 0.0), Vector3(-0.9, -0.6, -0.2))
	_izquierda(m + pecho.basis * Vector3(0.088, 0.025, 0.0), Vector3(0.9, -0.6, -0.2))
