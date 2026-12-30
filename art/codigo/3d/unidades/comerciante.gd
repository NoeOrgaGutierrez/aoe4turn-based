extends RefCounted
## Comerciante: va a pie, con la ropa de los aldeanos de su civilización, y lleva del ronzal una mula cargada de fardos. En la
## edad 6 conduce un camión de reparto (el mismo dibujo para todas las civilizaciones).
const Taller := preload("res://art/codigo/3d/taller.gd")
const Tropa := preload("res://art/codigo/3d/tropa.gd")
const Figura := preload("res://art/codigo/3d/figura.gd")
const Montura := preload("res://art/codigo/3d/montura.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const EQ := Color(0.60, 0.60, 0.60)
const CIVS: Array[String] = ["inglaterra", "francia", "alemania", "rus", "china", "japon", "mongolia", "otomanos"]
## Edades con ropa propia: la primera es la de quien acaba de construir su mercado.
const EDADES: Array[int] = [3, 4, 5]
const CAMION := "camion"
const MULA := {"pelo": Color(0.52, 0.40, 0.28), "crin": Color(0.14, 0.10, 0.08), "barda": "manta"}
const FARDO := Color(0.58, 0.46, 0.28)
var T: Taller


func hojas() -> Dictionary:
	var r := {}
	for anim: String in ["idle", "walk"]:
		var h := {"cuadros": Tropa.ANIMS[anim][0], "fps": Tropa.ANIMS[anim][1], "bucle": Tropa.ANIMS[anim][2],
			"tamano": Vector2i(96, 96), "ancla": Vector2i(48, 68)}
		for civ in CIVS:
			for e in EDADES:
				r["unit/trader_%s_%s%s" % [anim, civ, "" if e == EDADES[0] else "_age%d" % e]] = h
		r["unit/trader_%s_%s_age6" % [anim, CAMION]] = h
	return r


func construir(taller: Taller, clave: String, i: int, n: int) -> void:
	T = taller
	var partes := clave.get_slice("/", 1).split("_") # trader, animación, civilización[, ageN]
	var anim := partes[1]
	if partes[2] == CAMION:
		_camion(anim, i, n)
		return
	T.postura = Transform3D(Basis(), Vector3(0.10, 0, -0.16))
	var alza := Montura.new().construir(T, MULA, anim, i, n)
	_carga(alza)
	var edad := int(partes[3].trim_prefix("age")) if partes.size() > 3 else EDADES[0]
	Figura.new().construir(T, _traje(partes[2], edad), anim, i, n, Vector3(-0.30, 0, 0.60))
	T.viga(Vector3(-0.16, 0.42, 0.64), Vector3(-0.02, 0.62 + alza, 0.53), 0.010, Montura.CUERO, "cuero") # ronzal


## La ropa del aldeano de esa edad, con capa corta del jugador y un morral.
func _traje(civ: String, edad: int) -> Dictionary:
	for tr: Array in load("res://art/codigo/3d/unidades/%s.gd" % civ).new().TROPAS:
		if tr[0] == "villager" and tr[1] == edad:
			return (tr[2] as Dictionary).merged({"capa": ["equipo", EQ, 0.24], "correas": Montura.CUERO, "mochila": Color(0.45, 0.30, 0.16)}, true)
	return {}


## Dos fardos atados a los lados de la silla y un rollo de tela encima.
func _carga(alza: float) -> void:
	var o := Vector3(0, 0.50 + alza, -0.06)
	for s: float in [-1.0, 1.0]:
		var c := o + Vector3(0.175 * s, 0.0, 0)
		T.bloque("tela", Transform3D(Basis(), c), Vector3(0.12, 0.19, 0.27), FARDO * (1.0 + 0.10 * s), 0.0, 0.030)
		for z: float in [-0.075, 0.075]:
			T.bloque("cuero", Transform3D(Basis(), c + Z * z), Vector3(0.127, 0.197, 0.018), Montura.CUERO, 0.0, 0.028)
	T.bloque("madera", Transform3D(Basis(), o + Vector3(0, 0.155, -0.02)), Vector3(0.20, 0.10, 0.22), Color(0.36, 0.23, 0.12), 0.0, 0.010)
	for k in 2:
		T.torno("tela", Transform3D(Basis(Z, PI / 2), o + Vector3(0.15, 0.245, -0.075 + 0.11 * k)), [[0.0, 0.001, 0.001], [0.0, 0.050, 0.050], [0.30, 0.050, 0.050], [0.30, 0.001, 0.001]],
			[Color(0.52, 0.12, 0.10), Color(0.72, 0.54, 0.16)][k], 14)


## Camión de reparto con la caja del color del jugador y toldo de lona.
func _camion(anim: String, i: int, n: int) -> void:
	var gira := TAU * i / n if anim == "walk" else 0.0
	var bota := Vector3(0, 0.006 * (sin(gira * 2.0) if anim == "walk" else [0.0, 1.0, 0.2, 0.8][i % 4]), 0)
	T.postura = Transform3D(Basis().scaled(Vector3.ONE * 1.12), Vector3.ZERO)
	var gris := Color(0.16, 0.165, 0.175)
	T.bloque("acero", Transform3D(Basis(), bota + Vector3(0, 0.12, 0)), Vector3(0.24, 0.05, 0.86), gris)
	T.bloque("equipo", Transform3D(Basis(), bota + Vector3(0, 0.25, 0.27)), Vector3(0.30, 0.22, 0.22), EQ, 0.0, 0.025)
	T.bloque("vidrio", Transform3D(Basis(X, -0.12), bota + Vector3(0, 0.40, 0.275)), Vector3(0.28, 0.12, 0.19), Color(0.13, 0.19, 0.23), 0.0, 0.020)
	T.bloque("equipo", Transform3D(Basis(), bota + Vector3(0, 0.47, 0.255)), Vector3(0.29, 0.022, 0.19), EQ, 0.0, 0.008)
	T.bloque("equipo", Transform3D(Basis(), bota + Vector3(0, 0.215, 0.405)), Vector3(0.26, 0.13, 0.10), EQ, 0.0, 0.020)
	T.bloque("acero", Transform3D(Basis(), bota + Vector3(0, 0.215, 0.458)), Vector3(0.15, 0.08, 0.008), gris)
	T.bloque("acero", Transform3D(Basis(), bota + Vector3(0, 0.135, 0.468)), Vector3(0.31, 0.035, 0.02), Color(0.62, 0.63, 0.65))
	T.bloque("madera", Transform3D(Basis(), bota + Vector3(0, 0.20, -0.15)), Vector3(0.33, 0.11, 0.56), Color(0.36, 0.23, 0.12), 0.0, 0.006)
	for z: float in [-0.40, -0.22, -0.04, 0.10]: # lona sobre arcos
		T.bloque("tela", Transform3D(Basis(), bota + Vector3(0, 0.385, z)), Vector3(0.335, 0.27, 0.020), Color(0.50, 0.43, 0.28), 0.0, 0.05)
	T.bloque("tela", Transform3D(Basis(), bota + Vector3(0, 0.38, -0.15)), Vector3(0.32, 0.26, 0.52), Color(0.62, 0.54, 0.37), 0.0, 0.055)
	for s: float in [-1.0, 1.0]:
		T.bloque("luz", Transform3D(Basis(), bota + Vector3(0.105 * s, 0.225, 0.460)), Vector3(0.045, 0.045, 0.010), Color(1.0, 0.94, 0.75))
		T.bloque("equipo", Transform3D(Basis(), bota + Vector3(0.162 * s, 0.38, -0.15)), Vector3(0.006, 0.10, 0.30), EQ)
		for z: float in [0.33, -0.17, -0.34]:
			var eje := Transform3D(Basis(Z, PI / 2) * Basis(Y, gira), Vector3(0.145 * s, 0.082, z))
			T.torno("cuero", eje, [[-0.03, 0.0, 0.0], [-0.03, 0.082, 0.082], [0.03, 0.082, 0.082], [0.03, 0.0, 0.0]], Color(0.06, 0.06, 0.065), 16)
			for k in 5:
				var a := TAU * k / 5.0
				T.bloque("acero", eje * Transform3D(Basis(Y, a), Vector3(cos(a), 0, -sin(a)) * 0.032), Vector3(0.030, 0.066, 0.018), Color(0.62, 0.63, 0.65))
