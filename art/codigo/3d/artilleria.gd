extends RefCounted
## Cañones, tanque, caza y todoterreno de las hojas de unidades. Miran hacia +z.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const Reposo := preload("res://art/codigo/3d/reposo.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const EQUIPO := Color(0.60, 0.60, 0.60)
const HIERRO := Color(0.15, 0.155, 0.165)
## Uniforme de los sirvientes: color de la ropa y tocado hasta la edad 4 y en la edad 5.
const CIVS := {
	"inglaterra": ["ala", "salacot"], "francia": ["ala", "quepis"], "alemania": ["ala", "pico"], "rus": ["piel", "quepis"],
	"china": ["cono", "cono"], "japon": ["cono", "quepis"], "mongolia": ["piel", "piel"], "otomanos": ["turbante", "fez"],
}
## Pintura de los vehículos de la edad 6 y ropa de campaña de la edad 5.
const PINTURA := {"francia": Color(0.33, 0.33, 0.22), "alemania": Color(0.30, 0.31, 0.27), "rus": Color(0.20, 0.29, 0.17), "china": Color(0.32, 0.36, 0.17), "japon": Color(0.30, 0.31, 0.19), "mongolia": Color(0.46, 0.39, 0.24), "otomanos": Color(0.44, 0.40, 0.27)}
const CAMPANA := {"francia": Color(0.26, 0.32, 0.46), "alemania": Color(0.36, 0.40, 0.36), "rus": Color(0.40, 0.42, 0.26), "china": Color(0.34, 0.38, 0.44), "japon": Color(0.56, 0.48, 0.28), "mongolia": Color(0.50, 0.36, 0.20), "otomanos": Color(0.50, 0.47, 0.32)}
var VERDE := Color(0.28, 0.32, 0.19)
var _civ := "inglaterra"
const GOMA := Color(0.07, 0.07, 0.07)
var T: Taller
var _i := 0
var _n := 1
var _anim := ""


func construir(taller: Taller, tipo: String, edad: int, anim: String, i: int, n: int, civ := "inglaterra") -> void:
	T = taller
	_civ = civ
	VERDE = PINTURA.get(civ, VERDE)
	_i = i
	_n = n
	_anim = anim
	match tipo:
		"catapult":
			_catapulta()
		"cannon":
			_canon(edad)
		"artillery":
			_pieza(edad)
		"tank":
			_tanque()
		"nest_of_bees":
			_cohetes()
		"great_bombard":
			_bombarda()
		"fighter":
			_caza()
		"rocket_launcher":
			_lanzacohetes()
		_:
			_todoterreno()
	if anim == "die":
		_arder(tipo)


func _rueda(p: Vector3, r: float, gira: float, madera := true) -> void:
	if not madera:
		var t := Transform3D(Basis(Z, PI / 2), p)
		T.torno("cuero", t, [[-0.035, r * 0.6, r * 0.6], [-0.032, r, r], [0.032, r, r], [0.035, r * 0.6, r * 0.6]], GOMA, 18)
		for s: float in [-1.0, 1.0]:
			T.torno("acero", t, [[0.034 * s, r * 0.6, r * 0.6], [0.037 * s, 0.001, 0.001]], VERDE * 1.2, 14)
			for k in 4:
				var a := gira + TAU * k / 4
				T.bola("vidrio", Transform3D(Basis(), p + Vector3(-0.038 * s, sin(a) * r * 0.36, cos(a) * r * 0.36)), Vector3(0.004, 0.012, 0.012), GOMA, 6)
		return
	for k in 14:
		var a := gira + TAU * k / 14
		var b := gira + TAU * (k + 1) / 14
		T.viga(p + Vector3(0, sin(a), cos(a)) * r, p + Vector3(0, sin(b), cos(b)) * r, r * 0.13, Piezas.TABLA, "madera", 0.032)
		T.viga(p + Vector3(0, sin(a), cos(a)) * r * 1.07, p + Vector3(0, sin(b), cos(b)) * r * 1.07, r * 0.04, HIERRO, "acero", 0.034)
	for k in 8:
		var a := gira + TAU * k / 8
		T.viga(p, p + Vector3(0, sin(a), cos(a)) * r, r * 0.09, Piezas.TABLA * 1.25)
	T.viga(p - X * 0.03, p + X * 0.03, r * 0.30, HIERRO, "acero")


func _giro() -> float:
	return -TAU * _i / _n / 2.0 if _anim == "walk" else 0.0


func _fogonazo(p: Vector3, d: Vector3, k: float) -> void:
	T.bola("luz", Transform3D(Basis(), p + d * 0.07 * k), Vector3(0.05, 0.05, 0.10) * k, Color(1.0, 0.70, 0.20), 9)
	T.bola("luz", Transform3D(Basis(), p + d * 0.03 * k), Vector3(0.065, 0.065, 0.05) * k, Color(1.0, 0.90, 0.55), 9)
	for i in 7:
		var a := i * 2.4
		T.bola("cal", Transform3D(Basis(), p + d * (0.10 + 0.035 * i) * k + Vector3(cos(a), sin(a) * 0.7 + 0.3, 0) * 0.05 * k), Vector3.ONE * (0.045 + 0.007 * (i % 3)) * k, Color(0.80, 0.80, 0.78), 8)


## Tiembla con el motor al ralentí (reposo) o con el camino.
func _bota(k: float) -> float:
	return k * sin(TAU * _i / _n) if _anim == "walk" else (k * [0.0, 1.0, 0.2, 0.8, 0.0, 0.8, 0.0, 0.8][_i % Reposo.POSES] if _anim == "idle" else 0.0)


## Lo que se vence la punta de una antena.
func _cimbreo() -> Vector3:
	return X * (Reposo.gesto(_i) * 0.05 + Reposo.respira(_i) * 0.03 - 0.015) if _anim == "idle" else Vector3.ZERO


## Sirviente de la pieza. En reposo respira, se inclina a mirar y uno de los dos, por turnos, otea con la mano en la frente.
func _artillero(p: Vector3, edad: int) -> void:
	var u: Color = CAMPANA.get(_civ, Color(0.55, 0.45, 0.28)) if edad == 5 else (VERDE * 0.92 if edad == 6 else Color(0.80, 0.74, 0.60))
	var aire := (Reposo.respira(_i) if p.x < 0 else 1.0 - Reposo.respira(_i)) if _anim == "idle" else 0.0
	var gesto := Reposo.gesto(_i) * signf(p.x) if _anim == "idle" else 0.0
	var otea := maxf(gesto, 0.0)
	var v := p + Vector3(gesto * 0.030, aire * 0.016 - absf(gesto) * 0.008, minf(gesto, 0.0) * -0.045) # de cintura para arriba
	for s: float in [-1.0, 1.0]:
		T.miembro("tela", p + Vector3(0.03 * s, 0.38, 0), p + Vector3(0.045 * s, 0.05, 0.05 * s), 0.040, 0.026, u)
		T.bola("cuero", Transform3D(Basis(), p + Vector3(0.045 * s, 0.03, 0.05 * s + 0.02)), Vector3(0.026, 0.024, 0.050), Color(0.10, 0.08, 0.07), 8)
		var codo := v + Vector3(0.11 * s, 0.48, 0.13)
		var mano := v + Vector3(0.105 * s, 0.47, 0.145)
		if s > 0 and otea > 0.0:
			codo = codo.lerp(v + Vector3(0.175, 0.63, 0.09), otea)
			mano = mano.lerp(v + Vector3(0.050, 0.755, 0.085), otea)
			T.miembro("equipo", codo, mano, 0.028, 0.024, EQUIPO)
		T.miembro("equipo", v + Vector3(0.10 * s, 0.64, 0), codo, 0.036, 0.026, EQUIPO)
		T.bola("piel", Transform3D(Basis(), mano), Vector3.ONE * 0.026, Color(0.70, 0.44, 0.29), 8)
	T.torno("equipo", Transform3D(Basis(), v + Y * 0.36), [[-0.05, 0.095, 0.080], [0.08, 0.085, 0.064], [0.20, 0.108, 0.072], [0.29, 0.07, 0.055], [0.31, 0.03, 0.03]], EQUIPO, 14)
	T.bola("piel", Transform3D(Basis(), v + Vector3(gesto * 0.012, 0.74, 0.008)), Vector3(0.048, 0.056, 0.055), Color(0.74, 0.48, 0.32), 10)
	var c := Transform3D(Basis(), v + Vector3(gesto * 0.012, 0.765, 0))
	var negro := Color(0.10, 0.09, 0.09)
	match "salacot" if edad == 6 else ("capelina" if edad == 3 and CIVS[_civ][0] == "ala" else String(CIVS[_civ][0 if edad < 5 else 1])):
		"capelina": # casco de ala de la Edad del Hierro, con cofia
			T.torno("tela", c, [[-0.050, 0.052, 0.056], [0.010, 0.060, 0.064]], Color(0.72, 0.66, 0.52), 14)
			T.torno("acero", c, [[-0.002, 0.092, 0.096], [0.006, 0.092, 0.096], [0.018, 0.060, 0.064], [0.052, 0.050, 0.054], [0.076, 0.022, 0.024], [0.080, 0.001, 0.001]], Color(0.56, 0.58, 0.62), 16)
		"ala":
			T.torno("tela", c, [[0.005, 0.10, 0.10], [0.015, 0.10, 0.10], [0.020, 0.055, 0.055], [0.065, 0.045, 0.045], [0.071, 0.001, 0.001]], Color(0.13, 0.11, 0.10), 14)
		"cono":
			T.torno("paja", c, [[-0.005, 0.115, 0.115], [0.005, 0.112, 0.112], [0.085, 0.010, 0.010], [0.090, 0.001, 0.001]], Color(0.74, 0.62, 0.38), 16)
		"piel":
			T.torno("cuero", c, [[-0.005, 0.066, 0.070], [0.015, 0.074, 0.078], [0.038, 0.066, 0.070]], Color(0.28, 0.19, 0.12), 14, 0.05)
			T.torno("equipo", c, [[0.034, 0.058, 0.062], [0.075, 0.036, 0.040], [0.100, 0.002, 0.002]], EQUIPO, 12)
		"turbante":
			for j in 3:
				T.torno("tela", c, [[j * 0.020 - 0.012, 0.056, 0.060], [j * 0.020, 0.078 - j * 0.005, 0.082 - j * 0.005], [j * 0.020 + 0.014, 0.056, 0.060]], Color(0.88, 0.85, 0.76) * (1.0 if j % 2 else 0.9), 14)
			T.torno("equipo", c, [[0.045, 0.050, 0.052], [0.080, 0.030, 0.032], [0.095, 0.001, 0.001]], EQUIPO, 12)
		"fez":
			T.torno("tela", c, [[-0.005, 0.058, 0.062], [0.068, 0.046, 0.049], [0.070, 0.001, 0.001]], Color(0.58, 0.10, 0.08), 14)
		"quepis":
			T.torno("tela", c, [[-0.005, 0.060, 0.065], [0.030, 0.060, 0.064], [0.066, 0.050, 0.052], [0.068, 0.001, 0.001]], u, 14)
			T.bloque("cuero", c * Transform3D(Basis(X, 0.35), Vector3(0, 0.0, 0.078)), Vector3(0.070, 0.008, 0.040), negro)
		"pico":
			T.torno("cuero", c, [[-0.012, 0.064, 0.074], [0.030, 0.056, 0.060], [0.068, 0.022, 0.024], [0.072, 0.001, 0.001]], negro, 14)
			T.torno("oro", c, [[0.066, 0.016, 0.016], [0.118, 0.001, 0.001]], Color(0.86, 0.66, 0.24), 8)
		_:
			T.torno("tela", c, [[0.0, 0.080, 0.092], [0.02, 0.068, 0.074], [0.055, 0.050, 0.054], [0.075, 0.001, 0.001]], u * 1.1, 14)


## Carro chino de cohetes: caja de tubos hexagonales inclinada sobre dos ruedas.
func _cohetes() -> void:
	var g := _giro()
	for s: float in [-1.0, 1.0]:
		_rueda(Vector3(0.21 * s, 0.17, 0), 0.165, g)
		T.viga(Vector3(0.13 * s, 0.24, 0.16), Vector3(0.10 * s, 0.17, -0.50), 0.036, Piezas.TABLA * 1.2)
		T.viga(Vector3(0.13 * s, 0.05, 0.20), Vector3(0.13 * s, 0.26, 0.10), 0.030, Piezas.TABLA)
	T.viga(Vector3(-0.23, 0.17, 0), Vector3(0.23, 0.17, 0), 0.034, HIERRO, "acero")
	T.viga(Vector3(-0.13, 0.17, -0.50), Vector3(0.13, 0.17, -0.50), 0.030, Piezas.TABLA)
	var b := Transform3D(Basis(X, -0.42), Vector3(0, 0.40, 0.02))
	T.bloque("madera", b, Vector3(0.32, 0.25, 0.42), Color(0.46, 0.20, 0.11), 0.0, 0.012)
	for z: float in [-0.17, 0.17]:
		T.bloque("equipo", b * Transform3D(Basis(), Vector3(0, 0, z)), Vector3(0.335, 0.265, 0.045), EQUIPO)
	T.bloque("madera", b * Transform3D(Basis(), Vector3(0, 0, 0.206)), Vector3(0.29, 0.22, 0.012), Color(0.62, 0.44, 0.24))
	for j in 5:
		for i in 6:
			var q := Vector3(-0.115 + i * 0.046, -0.085 + j * 0.042, 0.21)
			T.torno("vidrio", b * Transform3D(Basis(X, PI / 2), q), [[0.0, 0.015, 0.015], [0.003, 0.015, 0.015], [0.004, 0.001, 0.001]], Color(0.05, 0.03, 0.02), 6)
			var sale: bool = _anim == "attack" and _i >= 2 and (i + j) % 3 != 0
			if not sale: # puntas de los cohetes
				T.miembro("tela", b * (q + Vector3(0, 0, 0.0)), b * (q + Vector3(0, 0, 0.028)), 0.010, 0.009, Color(0.72, 0.16, 0.10))
				T.miembro("acero", b * (q + Vector3(0, 0, 0.028)), b * (q + Vector3(0, 0, 0.055)), 0.009, 0.001, Color(0.62, 0.64, 0.68))
			elif _i == 2: # en vuelo, con su llama
				var o := q + Vector3((i - 2.5) * 0.012, (j - 2) * 0.010, 0.12 + 0.05 * ((i * 3 + j) % 4))
				T.miembro("tela", b * o, b * (o + Vector3(0, 0, 0.07)), 0.010, 0.004, Color(0.72, 0.16, 0.10))
				T.miembro("luz", b * o, b * (o - Vector3(0, 0, 0.06)), 0.013, 0.002, Color(1.0, 0.74, 0.24))
	if _anim == "attack" and _i >= 2:
		for i in 9:
			T.bola("cal", b * Transform3D(Basis(), Vector3(sin(i * 2.4) * 0.12, cos(i * 1.7) * 0.10, 0.25 + 0.012 * i if _i == 2 else -0.25 - 0.01 * i)), Vector3.ONE * (0.034 + 0.006 * (i % 3)), Color(0.82, 0.82, 0.80), 8)
	T.viga(Vector3(-0.17, 0.52, -0.10), Vector3(-0.17, 0.92, -0.14), 0.012, Piezas.TABLA)
	for q in 3:
		T.bloque("equipo", Transform3D(Basis(Y, 0.3), Vector3(-0.115, 0.86 - q * 0.055, -0.14)), Vector3(0.11 - 0.022 * q, 0.056, 0.008), EQUIPO * (0.85 if q % 2 else 1.0))
	if _anim != "die":
		_artillero(Vector3(-0.33, 0, -0.32), 4)
		_artillero(Vector3(0.33, 0, -0.36), 4)


## Gran bombarda otomana: tubo enorme de bronce con aros, sobre un trineo de vigas y rodillos.
func _bombarda() -> void:
	var atras: float = [0.0, 0.0, -0.07, -0.03][_i % 4] if _anim == "attack" else 0.0
	var g := _giro()
	for s: float in [-1.0, 1.0]:
		T.viga(Vector3(0.13 * s, 0.13, -0.48), Vector3(0.13 * s, 0.13, 0.46), 0.070, Piezas.TABLA)
		T.viga(Vector3(0.13 * s, 0.14, -0.40), Vector3(0.13 * s, 0.36, -0.30), 0.050, Piezas.TABLA * 1.15)
	for z: float in [-0.36, -0.12, 0.12, 0.36]: # rodillos
		T.miembro("madera", Vector3(-0.24, 0.05, z), Vector3(0.24, 0.05, z), 0.048, 0.048, Piezas.TABLA * 1.3)
		for s: float in [-1.0, 1.0]:
			for k in 3:
				var a := g + TAU * k / 3
				T.viga(Vector3(0.246 * s, 0.05, z), Vector3(0.246 * s, 0.05 + sin(a) * 0.042, z + cos(a) * 0.042), 0.010, Color(0.70, 0.52, 0.30))
	var c := Color(0.56, 0.38, 0.15)
	var o := Vector3(0, 0.30, atras)
	var d := Vector3(0, 0.10, 1).normalized()
	T.miembro("oro", o - d * 0.44, o - d * 0.06, 0.095, 0.095, c)
	T.miembro("oro", o - d * 0.06, o + d * 0.50, 0.140, 0.146, c)
	for k: float in [-0.44, -0.25, -0.07, 0.08, 0.22, 0.36, 0.49]:
		var r := 0.108 if k < -0.1 else 0.160
		T.miembro("oro", o + d * (k - 0.018), o + d * (k + 0.018), r, r, c * 1.18)
	T.miembro("equipo", o + d * 0.125, o + d * 0.180, 0.150, 0.150, EQUIPO)
	T.miembro("equipo", o + d * 0.265, o + d * 0.320, 0.150, 0.150, EQUIPO)
	T.bola("vidrio", Transform3D(Basis(), o + d * 0.505), Vector3(0.112, 0.112, 0.030), Color(0.02, 0.02, 0.02), 14)
	for q: Vector3 in [Vector3(0.36, 0.075, 0.22), Vector3(0.42, 0.075, 0.08), Vector3(0.38, 0.19, 0.15)]: # bolaños
		T.bola("piedra", Transform3D(Basis(), q), Vector3.ONE * 0.078, Color(0.62, 0.60, 0.56), 12)
	if _anim != "die":
		_artillero(Vector3(-0.36, 0, -0.30), 4)
		_artillero(Vector3(0.34, 0, -0.40), 4)
	if _anim == "attack" and _i == 2:
		_fogonazo(o + d * 0.54, d, 1.7)


## Catapulta (edad 3). En Europa y el mundo otomano, de torsión: brazo con cuchara que golpea un travesaño acolchado. En el este de Asia,
## de tracción: viga larga sobre un caballete alto, con honda delante y las cuerdas de las que tiran los sirvientes detrás.
func _catapulta() -> void:
	var g := _giro()
	var tabla := Piezas.TABLA * (0.95 if _civ in ["rus", "alemania"] else 1.1)
	if _civ in ["china", "japon", "mongolia"]:
		_traccion(g, tabla)
	else:
		_torsion(g, tabla)
	for q: Vector3 in [Vector3(0.36, 0.05, 0.20), Vector3(0.43, 0.05, 0.10), Vector3(0.39, 0.125, 0.15)]: # piedras
		T.bola("piedra", Transform3D(Basis(Y, q.x * 9.0), q), Vector3(0.055, 0.050, 0.052), Color(0.60, 0.58, 0.54), 9)
	if _anim != "die":
		_artillero(Vector3(-0.38, 0, -0.10), 3)
		_artillero(Vector3(0.41, 0, -0.16), 3)


func _torsion(g: float, tabla: Color) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.30, 0.30]:
			_rueda(Vector3(0.215 * s, 0.105, z), 0.10, g)
		T.viga(Vector3(0.155 * s, 0.16, -0.46), Vector3(0.155 * s, 0.16, 0.44), 0.062, tabla)
		T.viga(Vector3(0.155 * s, 0.17, 0.10), Vector3(0.155 * s, 0.62, 0.12), 0.055, tabla * 1.08) # montantes del travesaño
		T.viga(Vector3(0.155 * s, 0.18, 0.40), Vector3(0.155 * s, 0.56, 0.13), 0.040, tabla * 0.95)
		T.viga(Vector3(0.155 * s, 0.18, -0.22), Vector3(0.155 * s, 0.44, 0.08), 0.036, tabla * 0.95)
		T.miembro("acero", Vector3(0.18 * s, 0.24, -0.02), Vector3(0.215 * s, 0.24, -0.02), 0.052, 0.052, HIERRO * 1.5) # tensores
		T.bloque("equipo", Transform3D(Basis(), Vector3(0.192 * s, 0.165, 0.06)), Vector3(0.012, 0.075, 0.34), EQUIPO)
	for z: float in [-0.45, -0.18, 0.42]:
		T.viga(Vector3(-0.17, 0.16, z), Vector3(0.17, 0.16, z), 0.050, tabla)
	T.viga(Vector3(-0.21, 0.62, 0.12), Vector3(0.21, 0.62, 0.12), 0.066, tabla * 1.1)
	T.miembro("cuero", Vector3(-0.10, 0.61, 0.075), Vector3(0.10, 0.61, 0.075), 0.056, 0.056, Color(0.42, 0.27, 0.16)) # almohadilla
	T.miembro("paja", Vector3(-0.15, 0.24, -0.02), Vector3(0.15, 0.24, -0.02), 0.040, 0.040, Color(0.72, 0.60, 0.40)) # madeja
	T.miembro("madera", Vector3(-0.22, 0.20, -0.40), Vector3(0.22, 0.20, -0.40), 0.030, 0.030, tabla * 1.2) # torno
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var a := 0.6 + PI / 2 * k
			var d := Vector3(0, sin(a), cos(a)) * 0.095
			T.viga(Vector3(0.225 * s, 0.20, -0.40) - d, Vector3(0.225 * s, 0.20, -0.40) + d, 0.014, tabla * 1.3)
	# brazo: tumbado hacia atrás mientras está armado, de pie contra la almohadilla al soltar
	var a: float = [0.34, 0.24, 1.50, 1.00][_i % 4] if _anim == "attack" else 0.34
	var o := Vector3(0, 0.24, -0.02)
	var d := Vector3(0, sin(a), -cos(a))
	T.viga(o, o + d * 0.62, 0.052, tabla * 1.45)
	T.miembro("cuero", o + d * 0.30, o + d * 0.35, 0.040, 0.040, Color(0.60, 0.48, 0.30))
	var n := Vector3(0, cos(a), sin(a))
	var punta := o + d * 0.68
	T.torno("madera", Transform3D(Basis(X, a), punta), [[-0.040, 0.045, 0.045], [0.0, 0.092, 0.092], [0.034, 0.100, 0.100], [0.030, 0.082, 0.082], [0.0, 0.066, 0.066], [-0.012, 0.001, 0.001]], tabla * 1.3, 14)
	if _anim != "attack" or _i < 2:
		T.bola("piedra", Transform3D(Basis(), punta + n * 0.045), Vector3.ONE * 0.066, Color(0.62, 0.60, 0.56), 10)
		T.miembro("paja", o + d * 0.52, Vector3(0, 0.20, -0.40), 0.010, 0.010, Color(0.74, 0.62, 0.42))
	elif _i == 2:
		T.bola("piedra", Transform3D(Basis(), Vector3(0, 1.10, 0.38)), Vector3.ONE * 0.066, Color(0.62, 0.60, 0.56), 10)


func _traccion(g: float, tabla: Color) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.27, 0.27]:
			_rueda(Vector3(0.215 * s, 0.10, z), 0.095, g)
		T.viga(Vector3(0.16 * s, 0.15, -0.38), Vector3(0.16 * s, 0.15, 0.38), 0.055, tabla)
		for z: float in [-0.26, 0.26]:
			T.viga(Vector3(0.16 * s, 0.16, z), Vector3(0.115 * s, 0.72, 0.0), 0.044, tabla * 1.06)
		T.viga(Vector3(0.148 * s, 0.40, -0.13), Vector3(0.148 * s, 0.40, 0.13), 0.030, tabla)
		T.bloque("equipo", Transform3D(Basis(), Vector3(0.190 * s, 0.155, 0.0)), Vector3(0.012, 0.070, 0.42), EQUIPO)
	for z: float in [-0.36, 0.36]:
		T.viga(Vector3(-0.17, 0.15, z), Vector3(0.17, 0.15, z), 0.046, tabla)
	T.miembro("madera", Vector3(-0.17, 0.73, 0), Vector3(0.17, 0.73, 0), 0.032, 0.032, tabla * 1.2)
	# `a`: inclinación de la viga. Cargada, el brazo largo cuelga atrás; al tirar, sube y suelta la piedra hacia delante
	var a: float = [-0.62, -0.75, 1.15, 0.55][_i % 4] if _anim == "attack" else -0.62
	var o := Vector3(0, 0.75, 0)
	var d := Vector3(0, sin(a), -cos(a))
	var largo := o + d * 0.56
	var corto := o - d * 0.24
	T.miembro("madera", corto, largo, 0.032, 0.018, tabla * 1.3)
	for k: float in [0.10, 0.28, 0.44]: # ataduras del haz de varas
		T.miembro("paja", o + d * (k - 0.012), o + d * (k + 0.012), 0.034, 0.033, Color(0.80, 0.68, 0.46))
	T.viga(corto - X * 0.10, corto + X * 0.10, 0.030, tabla * 1.1)
	var cuerda := Color(0.80, 0.70, 0.50)
	for k in 5:
		var x := -0.09 + 0.045 * k
		T.miembro("paja", corto + X * x, Vector3(x * 1.5, 0.30 if _i != 2 or _anim != "attack" else 0.12, corto.z + 0.05), 0.007, 0.007, cuerda)
	var bolsa := largo + (Vector3(0, -0.13, 0.05) if _anim != "attack" or _i < 2 else Vector3(0, 0.10, 0.12))
	for s: float in [-1.0, 1.0]:
		T.miembro("paja", largo, bolsa + X * 0.035 * s, 0.006, 0.006, cuerda)
	T.bola("cuero", Transform3D(Basis(), bolsa), Vector3(0.055, 0.022, 0.045), Color(0.40, 0.26, 0.15), 8)
	if _anim != "attack" or _i < 2:
		T.bola("piedra", Transform3D(Basis(), bolsa + Y * 0.025), Vector3.ONE * 0.048, Color(0.62, 0.60, 0.56), 10)
	elif _i == 2:
		T.bola("piedra", Transform3D(Basis(), Vector3(0, 1.30, 0.42)), Vector3.ONE * 0.050, Color(0.62, 0.60, 0.56), 10)
	T.viga(Vector3(0.17, 0.72, 0), Vector3(0.17, 1.02, 0), 0.012, tabla)
	T.bloque("equipo", Transform3D(Basis(Y, 0.3), Vector3(0.17, 0.96, -0.055)), Vector3(0.008, 0.10, 0.11), EQUIPO) # banderola


## Cañón de bronce (edad 4) o de hierro (edad 5) con sus dos sirvientes.
func _canon(edad: int) -> void:
	var atras: float = [0.0, 0.0, -0.09, -0.04][_i % 4] if _anim == "attack" else 0.0
	var o := Vector3(0, 0, atras)
	var g := _giro()
	for s: float in [-1.0, 1.0]:
		_rueda(o + Vector3(0.17 * s, 0.19, 0), 0.18, g)
		T.viga(o + Vector3(0.075 * s, 0.24, 0.14), o + Vector3(0.05 * s, 0.05, -0.46), 0.052, Piezas.TABLA)
	T.viga(o + Vector3(-0.19, 0.19, 0), o + Vector3(0.19, 0.19, 0), 0.036, HIERRO, "acero")
	T.viga(o + Vector3(-0.06, 0.05, -0.45), o + Vector3(0.06, 0.05, -0.45), 0.05, Piezas.TABLA)
	var c := Color(0.62, 0.43, 0.16) if edad == 4 else Color(0.20, 0.21, 0.23)
	var a := o + Vector3(0, 0.27, -0.20)
	var b := o + Vector3(0, 0.33, 0.44)
	T.miembro("oro" if edad == 4 else "acero", a, b, 0.082, 0.054, c)
	for k: float in [0.15, 0.45, 0.97]:
		var q := a.lerp(b, k)
		T.miembro("oro" if edad == 4 else "acero", q - (b - a) * 0.02, q + (b - a) * 0.02, lerpf(0.092, 0.066, k), lerpf(0.092, 0.066, k), c * 1.1)
	T.bola("vidrio", Transform3D(Basis(), b + Vector3(0, 0.004, 0.044)), Vector3.ONE * 0.034, Color(0.02, 0.02, 0.02), 8)
	T.bola("oro" if edad == 4 else "acero", Transform3D(Basis(), a - Vector3(0, 0.0, 0.09)), Vector3.ONE * 0.030, c, 8)
	T.bloque("equipo", Transform3D(Basis(), o + Vector3(0, 0.155, 0.10)), Vector3(0.17, 0.09, 0.03), EQUIPO)
	if _anim != "die":
		_artillero(Vector3(-0.32, 0, -0.26), edad)
		_artillero(Vector3(0.32, 0, -0.30), edad)
	if _anim == "attack" and _i == 2:
		_fogonazo(b + Vector3(0, 0, 0.06), Vector3(0, 0.05, 1).normalized(), 1.1)


## Obús con escudo: ruedas de radios (edad 5) o neumáticos (edad 6).
func _pieza(edad: int) -> void:
	var atras: float = [0.0, 0.0, -0.13, -0.06][_i % 4] if _anim == "attack" else 0.0
	var g := _giro()
	var c := Color(0.36, 0.38, 0.28) if edad == 5 else VERDE * 1.15
	for s: float in [-1.0, 1.0]:
		_rueda(Vector3(0.20 * s, 0.18, 0), 0.18 if edad == 5 else 0.15, g, edad == 5)
		T.viga(Vector3(0.07 * s, 0.20, 0.0), Vector3((0.05 if edad == 5 else 0.20) * s, 0.04, -0.56), 0.045, c, "acero")
		T.bloque("acero", Transform3D(Basis(X, -0.4), Vector3((0.05 if edad == 5 else 0.20) * s, 0.04, -0.57)), Vector3(0.08, 0.09, 0.02), c * 0.8)
	T.viga(Vector3(-0.2, 0.18, 0), Vector3(0.2, 0.18, 0), 0.04, HIERRO, "acero")
	T.bloque("acero", Transform3D(Basis(), Vector3(0, 0.24, -0.02)), Vector3(0.12, 0.12, 0.26), c * 0.9, 0.0, 0.01)
	var d := Vector3(0, 0.30 if edad == 6 else 0.16, 1).normalized()
	var a := Vector3(0, 0.33, -0.18) + d * atras
	var l := 0.95 if edad == 6 else 0.78
	T.miembro("acero", a, a + d * l * 0.45, 0.062, 0.052, c)
	T.miembro("acero", a + d * l * 0.4, a + d * l, 0.042, 0.034, c * 1.05)
	T.miembro("acero", a + d * (l - 0.06), a + d * l, 0.050, 0.050, c * 0.8)
	T.miembro("acero", Vector3(0, 0.28, -0.10), Vector3(0, 0.28, -0.10) + d * 0.42, 0.034, 0.034, c * 0.85)
	for s: float in [-1.0, 1.0]: # escudo partido, con la banda del jugador
		T.bloque("acero", Transform3D(Basis(X, -0.18), Vector3(0.14 * s, 0.34, 0.08)), Vector3(0.16, 0.30, 0.018), c)
		T.bloque("equipo", Transform3D(Basis(X, -0.18), Vector3(0.14 * s, 0.40, 0.080)), Vector3(0.165, 0.075, 0.024), EQUIPO)
	if _anim != "die":
		_artillero(Vector3(-0.34, 0, -0.30), edad)
		_artillero(Vector3(0.36, 0, -0.34), edad)
	if _anim == "attack" and _i == 2:
		_fogonazo(a + d * l, d, 1.25)


func _tanque() -> void:
	var v := VERDE
	var bota: float = _bota(0.006)
	var o := Vector3(0, bota, 0)
	for s: float in [-1.0, 1.0]:
		T.bloque("cuero", Transform3D(Basis(), Vector3(0.235 * s, 0.10, 0)), Vector3(0.12, 0.17, 0.92), GOMA, 0.0, 0.03)
		for k in 16: # eslabones que avanzan
			var z := -0.45 + fposmod(k / 16.0 - (_i / float(_n) if _anim == "walk" else 0.0) * 0.125, 1.0) * 0.90
			T.bloque("acero", Transform3D(Basis(), Vector3(0.235 * s, 0.190, z)), Vector3(0.122, 0.012, 0.030), Color(0.20, 0.19, 0.18))
			T.bloque("acero", Transform3D(Basis(), Vector3(0.235 * s, 0.012, z)), Vector3(0.122, 0.012, 0.030), Color(0.20, 0.19, 0.18))
		for k in 6:
			T.torno("acero", Transform3D(Basis(Z, -PI / 2 * s), Vector3(0.292 * s, 0.085, -0.34 + k * 0.136)), [[0.0, 0.060, 0.060], [0.008, 0.060, 0.060], [0.010, 0.022, 0.022], [0.016, 0.001, 0.001]], v * 1.15, 12)
		T.bloque("acero", Transform3D(Basis(), o + Vector3(0.235 * s, 0.215, 0)), Vector3(0.135, 0.024, 0.94), v)
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.185, -0.03)), Vector3(0.36, 0.15, 0.80), v, 0.0, 0.02)
	T.bloque("acero", Transform3D(Basis(X, 0.75), o + Vector3(0, 0.185, 0.40)), Vector3(0.36, 0.04, 0.22), v * 1.08)
	for s: float in [-1.0, 1.0]:
		T.bloque("luz", Transform3D(Basis(), o + Vector3(0.13 * s, 0.20, 0.475)), Vector3(0.040, 0.025, 0.012), Color(1.0, 0.92, 0.70))
	# torreta
	var t := Transform3D(Basis(Y, Reposo.gesto(_i) * 0.42 if _anim == "idle" else 0.0), o + Vector3(0, 0.27, -0.04)) # en reposo, vigila a los lados
	T.bloque("acero", t * Transform3D(Basis(), Vector3(0, 0.065, 0)), Vector3(0.36, 0.14, 0.40), v * 1.1, 0.0, 0.05)
	T.bloque("acero", t * Transform3D(Basis(), Vector3(0, 0.065, 0.20)), Vector3(0.20, 0.10, 0.12), v * 1.05, 0.0, 0.02)
	T.bloque("equipo", t * Transform3D(Basis(), Vector3(0, 0.139, -0.03)), Vector3(0.235, 0.010, 0.275), EQUIPO)
	for s: float in [-1.0, 1.0]:
		T.bloque("equipo", t * Transform3D(Basis(Z, 0.35 * s), Vector3(0.166 * s, 0.075, -0.02)), Vector3(0.012, 0.085, 0.22), EQUIPO)
	T.cilindro("acero", t * Vector3(0.07, 0.14, -0.06), 0.052, 0.052, 0.035, v * 1.25, 14)
	T.viga(t * Vector3(0.07, 0.19, -0.06), t * Vector3(0.07, 0.20, 0.10), 0.014, HIERRO, "acero")
	T.viga(t * Vector3(-0.12, 0.13, -0.14), t * Vector3(-0.13, 0.42, -0.17) + _cimbreo(), 0.007, HIERRO, "acero")
	var atras: float = [0.0, 0.0, -0.10, -0.04][_i % 4] if _anim == "attack" else 0.0
	T.miembro("acero", t * Vector3(0, 0.07, 0.22), t * Vector3(0, 0.08, 0.72 + atras), 0.028, 0.022, v * 0.95)
	T.miembro("acero", t * Vector3(0, 0.078, 0.44 + atras), t * Vector3(0, 0.079, 0.52 + atras), 0.034, 0.034, v * 0.85)
	T.miembro("acero", t * Vector3(0, 0.08, 0.70 + atras), t * Vector3(0, 0.08, 0.75 + atras), 0.032, 0.032, v * 0.7)
	if _anim == "attack" and _i == 2:
		_fogonazo(t * Vector3(0, 0.08, 0.76), Z, 1.15)


func _placa(q: Array, c: Color, mat: String) -> void:
	T.cara(mat, q, c, q, 0.4)
	T.cara(mat, [q[3], q[2], q[1], q[0]], c, q, 0.4)


## Caza en vuelo: va a 1,1 casillas de altura y su sombra cae al suelo. Nunca se para: en reposo la hoja es una vuelta entera en 64 rumbos.
func _caza() -> void:
	var alto := 1.05 + (0.02 * sin(TAU * _i / _n) if _anim != "die" else 0.0)
	var giro := Basis()
	if _anim == "die":
		alto = [1.0, 0.75, 0.42, 0.10, 0.08][_i]
		giro = Basis(X, [0.1, 0.35, 0.45, 0.10, 0.06][_i]) * Basis(Z, [0.2, 0.6, 0.8, 0.35, 0.30][_i])
	elif _anim == "idle": # da vueltas sobre su casilla: cada pose vira un octavo más hacia la dirección siguiente, inclinado hacia dentro
		giro = Basis(Y, -PI / 4 * _i / _n) * Basis(Z, 0.36) * Basis(X, -0.04)
		alto = 1.05
	elif _anim == "attack":
		giro = Basis(X, [0.05, 0.16, 0.16, 0.05][_i])
	T.postura = Transform3D(giro, Vector3(0, alto, 0))
	var g := Color(0.52, 0.56, 0.60)
	T.miembro("acero", Vector3(0, 0, -0.44), Vector3(0, 0.01, 0.30), 0.062, 0.058, g)
	T.miembro("acero", Vector3(0, 0.01, 0.30), Vector3(0, -0.01, 0.62), 0.056, 0.008, g * 0.9)
	T.bola("vidrio", Transform3D(Basis(), Vector3(0, 0.055, 0.20)), Vector3(0.036, 0.036, 0.125), Color(0.10, 0.18, 0.24), 12)
	for s: float in [-1.0, 1.0]:
		_placa([Vector3(0.04 * s, 0, 0.24), Vector3(0.44 * s, 0, -0.16), Vector3(0.44 * s, 0, -0.27), Vector3(0.04 * s, 0, -0.27)], g * 1.05, "acero")
		_placa([Vector3(0.33 * s, 0.010, -0.05), Vector3(0.44 * s, 0.010, -0.16), Vector3(0.44 * s, 0.010, -0.27), Vector3(0.33 * s, 0.010, -0.27)], EQUIPO, "equipo")
		_placa([Vector3(0.33 * s, -0.008, -0.05), Vector3(0.44 * s, -0.008, -0.16), Vector3(0.44 * s, -0.008, -0.27), Vector3(0.33 * s, -0.008, -0.27)], EQUIPO, "equipo")
		_placa([Vector3(0.03 * s, 0, -0.32), Vector3(0.20 * s, 0, -0.47), Vector3(0.20 * s, 0, -0.53), Vector3(0.03 * s, 0, -0.49)], g, "acero")
		_placa([Vector3(0.05 * s, 0.03, -0.28), Vector3(0.10 * s, 0.22, -0.46), Vector3(0.10 * s, 0.22, -0.53), Vector3(0.05 * s, 0.03, -0.49)], EQUIPO, "equipo")
		T.miembro("acero", Vector3(0.062 * s, -0.012, 0.14), Vector3(0.062 * s, -0.012, -0.42), 0.036, 0.040, g * 0.85)
		T.bola("luz", Transform3D(Basis(), Vector3(0.062 * s, -0.012, -0.475)), Vector3(0.026, 0.026, 0.050 if _i % 2 == 0 else 0.070), Color(1.0, 0.62, 0.22), 8)
		if not (_anim == "attack" and _i >= 2):
			T.miembro("cal", Vector3(0.26 * s, -0.035, -0.18), Vector3(0.26 * s, -0.035, 0.10), 0.013, 0.010, Color(0.86, 0.86, 0.84))
		else:
			var z := 0.25 if _i == 2 else 0.55
			T.miembro("cal", Vector3(0.20 * s, -0.10, z - 0.14), Vector3(0.18 * s, -0.12, z + 0.10), 0.013, 0.010, Color(0.86, 0.86, 0.84))
			T.bola("luz", Transform3D(Basis(), Vector3(0.205 * s, -0.095, z - 0.19)), Vector3(0.020, 0.020, 0.055), Color(1.0, 0.75, 0.30), 8)


## Camión de tres ejes con el lanzador sobre la caja: dos contenedores grandes o un haz de tubos, según el país.
func _lanzacohetes() -> void:
	var v := VERDE
	var bota := _bota(0.006)
	var o := Vector3(0, bota, 0)
	for z: float in [0.33, -0.14, -0.36]:
		for s: float in [-1.0, 1.0]:
			_rueda(Vector3(0.165 * s, 0.10, z), 0.10, _giro() * 2.0, false)
			T.torno("acero", Transform3D(Basis(Z, -PI / 2 * s), Vector3(0.200 * s, 0.10, z)), [[0.0, 0.050, 0.050], [0.006, 0.046, 0.046], [0.010, 0.001, 0.001]], v * 1.2, 10)
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.165, -0.03)), Vector3(0.22, 0.06, 0.96), HIERRO * 1.4)
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.205, -0.22)), Vector3(0.37, 0.035, 0.56), v)
	for s: float in [-1.0, 1.0]:
		T.bloque("acero", Transform3D(Basis(), o + Vector3(0.165 * s, 0.215, -0.25)), Vector3(0.09, 0.02, 0.44), v * 0.9)
	# cabina
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.275, 0.33)), Vector3(0.36, 0.17, 0.28), v, 0.0, 0.015)
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.415, 0.30)), Vector3(0.33, 0.13, 0.21), v * 1.1, 0.0, 0.02)
	T.bloque("equipo", Transform3D(Basis(), o + Vector3(0, 0.484, 0.30)), Vector3(0.25, 0.010, 0.15), EQUIPO)
	T.bloque("vidrio", Transform3D(Basis(X, -0.12), o + Vector3(0, 0.420, 0.409)), Vector3(0.28, 0.085, 0.010), Color(0.16, 0.26, 0.30))
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.190, 0.478)), Vector3(0.38, 0.050, 0.030), v * 0.75)
	for s: float in [-1.0, 1.0]:
		T.bloque("vidrio", Transform3D(Basis(), o + Vector3(0.167 * s, 0.425, 0.31)), Vector3(0.008, 0.075, 0.12), Color(0.16, 0.26, 0.30))
		T.bloque("equipo", Transform3D(Basis(), o + Vector3(0.182 * s, 0.285, 0.32)), Vector3(0.008, 0.075, 0.18), EQUIPO)
		T.bloque("luz", Transform3D(Basis(), o + Vector3(0.13 * s, 0.245, 0.474)), Vector3(0.045, 0.035, 0.010), Color(1.0, 0.94, 0.75))
	T.viga(o + Vector3(-0.14, 0.47, 0.22), o + Vector3(-0.15, 0.78, 0.18) + _cimbreo(), 0.007, HIERRO, "acero")
	# lanzador, que se levanta para disparar
	var sube: float = [0.42, 0.62, 0.62, 0.62][_i % 4] if _anim == "attack" else 0.20
	var gira := Reposo.gesto(_i) * 0.16 if _anim == "idle" else 0.0
	T.cilindro("acero", o + Vector3(0, 0.22, -0.26), 0.12, 0.10, 0.06, v * 0.85, 14)
	var b := Transform3D(Basis(Y, gira) * Basis(X, -sube), o + Vector3(0, 0.40 + 0.10 * (sube - 0.20), -0.22))
	for s: float in [-1.0, 1.0]:
		T.viga(o + Vector3(0.10 * s, 0.25, -0.28), b * Vector3(0.10 * s, -0.09, -0.05), 0.030, v * 0.8, "acero")
	var cajas: bool = _civ in ["inglaterra", "francia", "alemania", "japon"]
	var fila := 3 if cajas else 7
	var pisos := 2 if cajas else 4
	var paso := 0.098 if cajas else 0.047
	var r := 0.034 if cajas else 0.019
	if cajas:
		T.bloque("acero", b, Vector3(0.33, 0.215, 0.54), v * 1.12, 0.0, 0.010)
		T.bloque("acero", b * Transform3D(Basis(), Vector3(0, 0, 0.272)), Vector3(0.30, 0.19, 0.008), v * 0.7)
	else:
		T.bloque("acero", b * Transform3D(Basis(), Vector3(0, -0.105, 0)), Vector3(0.33, 0.020, 0.50), v * 0.8)
	for z: float in [-0.19, 0.17]: # bandas del jugador
		T.bloque("equipo", b * Transform3D(Basis(), Vector3(0, 0.0, z)), Vector3(0.345, 0.225, 0.050), EQUIPO)
	for j in pisos:
		for i in fila:
			var q := Vector3((i - (fila - 1) / 2.0) * paso, (j - (pisos - 1) / 2.0) * paso, 0.278)
			if not cajas:
				T.miembro("acero", b * (q - Vector3(0, 0, 0.55)), b * q, r * 1.15, r * 1.15, v * (1.15 if (i + j) % 2 else 1.0))
			T.torno("vidrio", b * Transform3D(Basis(X, PI / 2), q), [[0.0, r, r], [0.004, r, r], [0.005, 0.001, 0.001]], Color(0.04, 0.04, 0.04), 9)
			var sale: bool = _anim == "attack" and _i >= 2 and (i * 2 + j) % 3 == 0
			if not sale:
				T.miembro("acero", b * q, b * (q + Vector3(0, 0, r * 1.3)), r * 0.75, 0.002, Color(0.70, 0.68, 0.60))
			else:
				var lejos := (0.10 if _i == 2 else 0.34) + 0.05 * ((i + j) % 2)
				T.miembro("cal", b * (q + Vector3(0, 0, lejos)), b * (q + Vector3(0, 0, lejos + r * 4.0)), r * 0.7, 0.003, Color(0.82, 0.80, 0.74))
				T.miembro("luz", b * (q + Vector3(0, 0, lejos)), b * (q + Vector3(0, 0, lejos - r * 3.4)), r * 0.9, 0.003, Color(1.0, 0.74, 0.24))
	if _anim == "attack" and _i >= 2:
		for i in 14:
			var a := i * 2.4
			T.bola("cal", b * Transform3D(Basis(), Vector3(sin(a) * 0.13, cos(i * 1.7) * 0.09, -0.31 - 0.016 * i * (1.0 if _i == 2 else 1.5))), Vector3.ONE * (0.042 + 0.007 * (i % 4)), Color(0.82, 0.82, 0.80), 8)


func _todoterreno() -> void:
	var v := VERDE
	var bota := _bota(0.008)
	var o := Vector3(0, bota, 0)
	for q: Vector2 in [Vector2(-1, 0.27), Vector2(1, 0.27), Vector2(-1, -0.27), Vector2(1, -0.27)]:
		_rueda(Vector3(0.17 * q.x, 0.095, q.y), 0.095, _giro() * 2.0, false)
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.165, 0)), Vector3(0.32, 0.10, 0.82), v, 0.0, 0.01)
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.235, 0.27)), Vector3(0.28, 0.07, 0.27), v * 1.1, 0.0, 0.015)
	T.bloque("equipo", Transform3D(Basis(), o + Vector3(0, 0.274, 0.27)), Vector3(0.13, 0.008, 0.22), EQUIPO)
	T.bloque("vidrio", Transform3D(Basis(X, -0.35), o + Vector3(0, 0.33, 0.115)), Vector3(0.28, 0.14, 0.012), Color(0.18, 0.28, 0.32))
	for s: float in [-1.0, 1.0]:
		T.bloque("luz", Transform3D(Basis(), o + Vector3(0.10 * s, 0.215, 0.412)), Vector3(0.045, 0.040, 0.010), Color(1.0, 0.94, 0.75))
		T.viga(o + Vector3(0.14 * s, 0.22, -0.36), o + Vector3(0.14 * s, 0.46, -0.30), 0.020, HIERRO, "acero")
		T.viga(o + Vector3(0.14 * s, 0.46, -0.30), o + Vector3(0.14 * s, 0.40, 0.09), 0.020, HIERRO, "acero")
		T.bloque("equipo", Transform3D(Basis(), o + Vector3(0.163 * s, 0.18, -0.02)), Vector3(0.008, 0.07, 0.30), EQUIPO)
		T.bloque("cuero", Transform3D(Basis(), o + Vector3(0.075 * s, 0.27, -0.10)), Vector3(0.10, 0.14, 0.05), Color(0.20, 0.17, 0.12))
	T.torno("cuero", Transform3D(Basis(X, PI / 2), o + Vector3(0, 0.24, -0.44)), [[-0.03, 0.09, 0.09], [0.03, 0.09, 0.09], [0.031, 0.04, 0.04]], GOMA, 14)
	var u := VERDE * 0.92
	var mira := Reposo.gesto(_i) if _anim == "idle" else 0.0
	var p := o + Vector3(0.075, 0.20, -0.05) # conductor, que en reposo se asoma a los lados
	T.torno("tela", Transform3D(Basis(), p), [[0.0, 0.075, 0.060], [0.16, 0.085, 0.060], [0.23, 0.05, 0.045], [0.25, 0.02, 0.02]], u, 12)
	T.bola("piel", Transform3D(Basis(), p + Y * 0.30 + X * mira * 0.030), Vector3(0.042, 0.050, 0.048), Color(0.74, 0.48, 0.32), 10)
	T.torno("tela", Transform3D(Basis(), p + Y * 0.315 + X * mira * 0.034), [[0.0, 0.058, 0.062], [0.03, 0.052, 0.056], [0.055, 0.001, 0.001]], u * 1.1, 12)
	for s: float in [-1.0, 1.0]:
		T.miembro("tela", p + Vector3(0.075 * s, 0.19, 0), p + Vector3(0.05 * s, 0.12, 0.14), 0.026, 0.020, u)
	T.viga(o + Vector3(-0.13, 0.22, -0.34), o + Vector3(-0.14, 0.72, -0.38) + _cimbreo(), 0.007, HIERRO, "acero")


## Restos ardiendo: humo negro y llamas cada vez mayores.
func _arder(tipo: String) -> void:
	var k := float(_i) / (_n - 1)
	var alto: float = {"fighter": 0.05, "rocket_launcher": 0.50}.get(tipo, 0.30)
	for i in int(10 * k) + 2:
		var a := i * 2.399
		var r := 0.035 * sqrt(i)
		T.bola("tela", Transform3D(Basis(), Vector3(cos(a) * r, alto + 0.045 * i * (0.4 + k), sin(a) * r - 0.05)), Vector3.ONE * (0.045 + 0.05 * k), Color(0.08, 0.075, 0.07), 8)
	for i in 6:
		var a := i * 1.7 + _i
		T.torno("luz", Transform3D(Basis(), Vector3(cos(a) * 0.13, alto - 0.05, sin(a) * 0.15)), [[0.0, 0.04, 0.04], [0.06, 0.045, 0.045], [0.14 + 0.09 * k, 0.002, 0.002]], Color(1.0, 0.42 + 0.06 * (i % 3), 0.08), 8)
	if tipo == "rocket_launcher": # vencido sobre las ruedas de un lado
		T.postura = Transform3D(Basis(Z, 0.10 * k), Vector3.ZERO)
	elif tipo in ["cannon", "artillery", "nest_of_bees", "great_bombard", "catapult"]:
		T.postura = Transform3D(Basis(Z, 0.28 * k), Vector3(0, -0.02 * k, 0))
