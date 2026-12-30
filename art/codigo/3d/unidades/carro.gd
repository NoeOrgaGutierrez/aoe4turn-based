extends RefCounted
## Carro de suministros: un caballo de tiro, el carretero con la ropa de su civilización y la carga bajo un toldo: de arcos en Europa, de
## estera a dos aguas en China y Japón y de fieltro redondo en Mongolia y el Imperio otomano. En la edad 6, un camión militar con la carga
## a la vista (el mismo dibujo para todas las civilizaciones).
const Taller := preload("res://art/codigo/3d/taller.gd")
const Tropa := preload("res://art/codigo/3d/tropa.gd")
const Figura := preload("res://art/codigo/3d/figura.gd")
const Montura := preload("res://art/codigo/3d/montura.gd")
const Artilleria := preload("res://art/codigo/3d/artilleria.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const EQ := Color(0.60, 0.60, 0.60)
const CIVS: Array[String] = ["inglaterra", "francia", "alemania", "rus", "china", "japon", "mongolia", "otomanos"]
const EDADES: Array[int] = [2, 3, 4, 5]
const CAMION := "camion"
const TOLDO := {"china": "estera", "japon": "estera", "mongolia": "fieltro", "otomanos": "fieltro"}
const TIRO := {"pelo": Color(0.40, 0.25, 0.14), "crin": Color(0.12, 0.08, 0.06), "barda": ""}
const TABLA := Color(0.42, 0.28, 0.15)
const SACO := Color(0.66, 0.55, 0.36)
const OLIVA := Color(0.29, 0.32, 0.19)
var T: Taller


func hojas() -> Dictionary:
	var r := {}
	for anim: String in ["idle", "walk"]:
		var h := {"cuadros": Tropa.ANIMS[anim][0], "fps": Tropa.ANIMS[anim][1], "bucle": Tropa.ANIMS[anim][2],
			"tamano": Vector2i(136, 104), "ancla": Vector2i(64, 66)}
		for civ in CIVS:
			for e in EDADES:
				r["unit/supply_wagon_%s_%s%s" % [anim, civ, "" if e == EDADES[0] else "_age%d" % e]] = h
		r["unit/supply_wagon_%s_%s_age6" % [anim, CAMION]] = h
	return r


func construir(taller: Taller, clave: String, i: int, n: int) -> void:
	T = taller
	var partes := clave.get_slice("/", 1).trim_prefix("supply_wagon_").split("_") # animación, civilización[, ageN]
	var gira := -TAU * i / n / 2.0 if partes[0] == "walk" else 0.0
	if partes[1] == CAMION:
		_camion(gira, partes[0] == "walk", i, n)
		return
	var edad := int(partes[2].trim_prefix("age")) if partes.size() > 2 else EDADES[0]
	T.postura = Transform3D(Basis(), Vector3(0, 0, -0.02))
	Montura.new().construir(T, TIRO.merged({"base": Vector3(0, 0, 0.42)}), partes[0], i, n)
	_carro(TOLDO.get(partes[1], "arcos"), edad, gira)
	var o := Vector3(0, 0.0, -0.10)
	Figura.new().construir(T, _traje(partes[1], edad), "idle", i if partes[0] == "idle" else 0, n, o, true)
	for s: float in [-1.0, 1.0]: # riendas
		T.viga(Vector3(0.05 * s, 0.62, 0.05), Vector3(0.05 * s, 0.66, 0.62), 0.008, Montura.CUERO, "cuero")


func _traje(civ: String, edad: int) -> Dictionary:
	for tr: Array in load("res://art/codigo/3d/unidades/%s.gd" % civ).new().TROPAS:
		if tr[0] == "villager" and tr[1] == edad:
			return (tr[2] as Dictionary).merged({"capa": [], "arma": ""}, true)
	return {}


## Caja de tablas sobre dos ruedas grandes, varas hasta el caballo, carga y toldo. Mira hacia +z; las ruedas, en z = -0.40.
func _carro(toldo: String, edad: int, gira: float) -> void:
	var rueda := Artilleria.new()
	rueda.T = T
	for s: float in [-1.0, 1.0]:
		rueda._rueda(Vector3(0.235 * s, 0.185, -0.40), 0.185, gira)
		T.viga(Vector3(0.135 * s, 0.30, -0.20), Vector3(0.135 * s, 0.47, 0.50), 0.026, TABLA * 0.8) # varas
		T.viga(Vector3(0.135 * s, 0.475, 0.49), Vector3(0.055 * s, 0.50, 0.685), 0.016, Montura.CUERO, "cuero") # tiros
	T.viga(Vector3(-0.060, 0.50, 0.685), Vector3(0.060, 0.50, 0.685), 0.022, Montura.CUERO, "cuero")
	T.viga(Vector3(-0.23, 0.185, -0.40), Vector3(0.23, 0.185, -0.40), 0.035, TABLA * 0.6)
	T.bloque("madera", Transform3D(Basis(), Vector3(0, 0.29, -0.40)), Vector3(0.36, 0.035, 0.66), TABLA * 0.8)
	for s: float in [-1.0, 1.0]:
		for k in 2:
			T.bloque("madera", Transform3D(Basis(Z, -0.10 * s), Vector3((0.185 + 0.008 * k) * s, 0.345 + 0.072 * k, -0.40)), Vector3(0.020, 0.066, 0.66), TABLA * (1.0 + 0.12 * k), 0.0, 0.004)
		for z: float in [-0.71, -0.40, -0.09]:
			T.viga(Vector3(0.198 * s, 0.28, z), Vector3(0.212 * s, 0.47, z), 0.022, TABLA * 0.7)
	T.bloque("madera", Transform3D(Basis(), Vector3(0, 0.36, -0.725)), Vector3(0.36, 0.12, 0.020), TABLA * 1.05)
	T.bloque("madera", Transform3D(Basis(), Vector3(0, 0.40, -0.115)), Vector3(0.38, 0.030, 0.11), TABLA * 1.15) # pescante
	# carga: asoma por detrás
	for q: Array in [[-0.085, 0.42, -0.68, 0.0], [0.090, 0.415, -0.66, 0.4], [0.0, 0.50, -0.64, 0.9]]:
		T.bola("tela", Transform3D(Basis(Y, q[3]), Vector3(q[0], q[1], q[2])), Vector3(0.085, 0.070, 0.095), SACO * (1.0 + 0.12 * q[3]), 12)
		T.bola("tela", Transform3D(Basis(), Vector3(q[0], q[1] + 0.066, q[2] - 0.02)), Vector3(0.024, 0.026, 0.024), SACO * 0.8, 8)
	T.cilindro("madera", Vector3(0.262, 0.33, -0.13), 0.044, 0.044, 0.11, TABLA * 1.2, 12) # barril de agua colgado
	T.torno("acero", Transform3D(Basis(), Vector3(0.262, 0.36, -0.13)), [[0.0, 0.047, 0.047], [0.014, 0.047, 0.047]], Artilleria.HIERRO, 12)
	match toldo:
		"arcos":
			_boveda(0.46, 0.20, 0.27, Color(0.70, 0.63, 0.48) * (1.0 if edad > 2 else 0.86), 5)
		"estera":
			_dos_aguas(edad)
		_:
			_fieltro()


## Lona sobre arcos: media caña de `ancho` por `alto`, abierta por delante y por detrás, con una banda del color del jugador en el centro.
func _boveda(base: float, ancho: float, alto: float, c: Color, arcos: int) -> void:
	var tramos := arcos * 2
	for k in tramos:
		var z0 := -0.67 + 0.50 * k / tramos
		var z1 := -0.67 + 0.50 * (k + 1) / tramos
		var franja: bool = k in [tramos / 2 - 1, tramos / 2]
		for q in 10:
			var a0 := PI * q / 10.0
			var a1 := PI * (q + 1) / 10.0
			var baja := [1.0 - 0.05 * absf(sin(PI * k * 0.5)), 1.0 - 0.05 * absf(sin(PI * (k + 1) * 0.5))]
			var p := [Vector3(cos(a0) * ancho * baja[0], base + sin(a0) * alto * baja[0], z0), Vector3(cos(a1) * ancho * baja[0], base + sin(a1) * alto * baja[0], z0),
				Vector3(cos(a1) * ancho * baja[1], base + sin(a1) * alto * baja[1], z1), Vector3(cos(a0) * ancho * baja[1], base + sin(a0) * alto * baja[1], z1)]
			var medio := (p[0] + p[2]) / 2.0 as Vector3
			var fuera := Vector3(medio.x / (ancho * ancho), (medio.y - base) / (alto * alto), 0).normalized()
			var dz := Z * (z1 - z0) / 2.0
			var largo := (p[1] as Vector3).distance_to(p[0])
			T.bloque("equipo" if franja else "tela", Transform3D(Basis(Z, atan2(fuera.y, fuera.x) - PI / 2), medio), Vector3(largo * 1.12, 0.014, dz.length() * 2.04), EQ if franja else c)
	for z: float in [-0.675, -0.165]:
		var antes := Vector3.ZERO
		for q in 11:
			var a := PI * q / 10.0
			var p := Vector3(cos(a) * (ancho + 0.004), base + sin(a) * (alto + 0.004), z)
			if q > 0:
				T.viga(antes, p, 0.018, TABLA * 0.75)
			antes = p


## Estera de caña a dos aguas sobre cuatro postes, con cortina del color del jugador a los lados.
func _dos_aguas(edad: int) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.66, -0.18]:
			T.viga(Vector3(0.185 * s, 0.44, z), Vector3(0.185 * s, 0.66, z), 0.020, TABLA * 0.7)
		T.bloque("equipo", Transform3D(Basis(), Vector3(0.188 * s, 0.575, -0.42)), Vector3(0.014, 0.15, 0.44), EQ)
		for k in 5:
			var f := (k + 0.5) / 5.0
			T.bloque("paja", Transform3D(Basis(Z, -0.62 * s), Vector3(0.245 * s * f, 0.80 - 0.175 * f + 0.004 * (k % 2), -0.42)), Vector3(0.066, 0.022, 0.62), Color(0.70, 0.58, 0.32) * (1.0 if k % 2 else 0.86))
	T.viga(Vector3(0, 0.815, -0.75), Vector3(0, 0.815, -0.09), 0.030, Color(0.52, 0.13, 0.09) if edad >= 3 else TABLA)


## Cubierta redonda de fieltro atada con cuerdas y una faja del color del jugador, como una yurta pequeña.
func _fieltro() -> void:
	var c := Color(0.70, 0.64, 0.52)
	var t := Transform3D(Basis().scaled(Vector3(0.86, 1.0, 1.12)), Vector3(0, 0.44, -0.42))
	T.torno("tela", t, [[0.0, 0.235, 0.235], [0.15, 0.240, 0.240], [0.20, 0.225, 0.225], [0.29, 0.10, 0.10], [0.315, 0.001, 0.001]], c, 20)
	T.torno("equipo", t, [[0.045, 0.243, 0.243], [0.115, 0.246, 0.246]], EQ, 20)
	T.torno("tela", t, [[0.195, 0.232, 0.232], [0.215, 0.216, 0.216]], Color(0.50, 0.20, 0.12), 20)
	T.cilindro("madera", Vector3(0, 0.735, -0.42), 0.035, 0.028, 0.04, TABLA * 0.7, 10)


## Camión militar de tres ejes: cabina, caja abierta con cajas y bidones, y lona recogida delante.
func _camion(gira: float, anda: bool, i: int, n: int) -> void:
	var o := Vector3(0, 0.006 * sin(TAU * i / n * 2.0) if anda else [0.0, 1.0, 0.2, 0.8][i % 4] * 0.006, 0)
	T.postura = Transform3D(Basis().scaled(Vector3.ONE * 1.12), Vector3.ZERO)
	var gris := Color(0.14, 0.145, 0.15)
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.14, 0)), Vector3(0.24, 0.05, 0.92), gris)
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.235, 0.42)), Vector3(0.27, 0.13, 0.17), OLIVA, 0.0, 0.020) # morro
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.265, 0.235)), Vector3(0.32, 0.20, 0.22), OLIVA, 0.0, 0.020)
	T.bloque("vidrio", Transform3D(Basis(X, -0.10), o + Vector3(0, 0.415, 0.240)), Vector3(0.295, 0.11, 0.19), Color(0.13, 0.19, 0.23), 0.0, 0.016)
	T.bloque("equipo", Transform3D(Basis(), o + Vector3(0, 0.480, 0.225)), Vector3(0.31, 0.026, 0.21), EQ, 0.0, 0.008)
	T.bloque("equipo", Transform3D(Basis(), o + Vector3(0, 0.304, 0.42)), Vector3(0.12, 0.008, 0.15), EQ)
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.15, 0.515)), Vector3(0.32, 0.045, 0.025), gris)
	T.bloque("madera", Transform3D(Basis(), o + Vector3(0, 0.205, -0.17)), Vector3(0.34, 0.03, 0.56), Color(0.34, 0.25, 0.15))
	for s: float in [-1.0, 1.0]:
		T.bloque("luz", Transform3D(Basis(), o + Vector3(0.095 * s, 0.235, 0.508)), Vector3(0.042, 0.042, 0.010), Color(1.0, 0.94, 0.75))
		T.bloque("acero", Transform3D(Basis(), o + Vector3(0.170 * s, 0.265, -0.17)), Vector3(0.014, 0.10, 0.56), OLIVA * 1.1, 0.0, 0.004)
		T.bloque("equipo", Transform3D(Basis(), o + Vector3(0.179 * s, 0.265, -0.17)), Vector3(0.006, 0.055, 0.30), EQ)
		for z: float in [0.36, -0.16, -0.35]:
			var eje := Transform3D(Basis(Z, PI / 2) * Basis(Y, -gira * 2.0), Vector3(0.150 * s, 0.090, z))
			T.torno("cuero", eje, [[-0.034, 0.0, 0.0], [-0.034, 0.090, 0.090], [0.034, 0.090, 0.090], [0.034, 0.0, 0.0]], Color(0.06, 0.06, 0.065), 16)
			for k in 5:
				var a := TAU * k / 5.0
				T.bloque("acero", eje * Transform3D(Basis(Y, a), Vector3(cos(a), 0, -sin(a)) * 0.034), Vector3(0.032, 0.074, 0.020), OLIVA * 1.25)
	T.bloque("acero", Transform3D(Basis(), o + Vector3(0, 0.265, -0.455)), Vector3(0.34, 0.10, 0.014), OLIVA * 1.1)
	# lona sobre los arcos de delante; detrás, la carga
	T.bloque("tela", Transform3D(Basis(), o + Vector3(0, 0.40, 0.005)), Vector3(0.345, 0.26, 0.23), OLIVA * 1.45, 0.0, 0.028)
	T.bloque("madera", Transform3D(Basis(Y, 0.06), o + Vector3(-0.080, 0.290, -0.19)), Vector3(0.15, 0.14, 0.17), Color(0.52, 0.38, 0.20), 0.0, 0.006)
	T.bloque("madera", Transform3D(Basis(Y, -0.10), o + Vector3(-0.075, 0.415, -0.19)), Vector3(0.13, 0.10, 0.15), Color(0.44, 0.42, 0.24), 0.0, 0.006)
	T.bloque("madera", Transform3D(Basis(Y, -0.05), o + Vector3(-0.080, 0.285, -0.365)), Vector3(0.15, 0.13, 0.15), Color(0.46, 0.33, 0.18), 0.0, 0.006)
	for z: float in [-0.17, -0.30, -0.41]:
		T.cilindro("acero", o + Vector3(0.085, 0.22, z), 0.056, 0.056, 0.17, [Color(0.52, 0.12, 0.10), OLIVA * 1.3, Color(0.20, 0.30, 0.40)][absi(roundi(z * 10)) % 3], 14, true)
	for k in 2:
		T.bloque("tela", Transform3D(Basis(Y, 0.5 * k), o + Vector3(-0.08, 0.375 + 0.05 * k, -0.365)), Vector3(0.15, 0.05, 0.10), SACO, 0.0, 0.022)
