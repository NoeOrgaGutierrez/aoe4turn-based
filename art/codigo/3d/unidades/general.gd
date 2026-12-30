extends RefCounted
## General: a caballo, con el traje del jinete noble de su civilización y su edad, capa larga, penacho, caballo blanco engualdrapado y el
## estandarte del jugador a la espalda. En la edad 6, un oficial de pie en su todoterreno. Los mongoles tienen al kan (`mongolia.gd`).
const Taller := preload("res://art/codigo/3d/taller.gd")
const Tropa := preload("res://art/codigo/3d/tropa.gd")
const Figura := preload("res://art/codigo/3d/figura.gd")
const Montura := preload("res://art/codigo/3d/montura.gd")
const Artilleria := preload("res://art/codigo/3d/artilleria.gd")
const Reposo := preload("res://art/codigo/3d/reposo.gd")
const R := preload("res://art/codigo/3d/ropa.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const EQ := Color(0.60, 0.60, 0.60)
const CIVS: Array[String] = ["inglaterra", "francia", "alemania", "rus", "china", "japon", "otomanos"]
const EDADES: Array[int] = [2, 3, 4, 5, 6]
## De qué jinete toma el traje en cada edad (en Francia el caballero es el caballero real).
const MODELO := {2: ["horseman"], 3: ["knight", "royal_knight"], 4: ["knight", "royal_knight"], 5: ["knight", "royal_knight"]}
const CABALLO := {"pelo": Color(0.80, 0.77, 0.72), "crin": Color(0.58, 0.54, 0.48)}
var T: Taller


func hojas() -> Dictionary:
	var r := {}
	for civ in CIVS:
		for e in EDADES:
			for anim: String in Tropa.ANIMS:
				r["unit/general_%s_%s%s" % [anim, civ, "" if e == EDADES[0] else "_age%d" % e]] = {"cuadros": Tropa.ANIMS[anim][0],
					"fps": Tropa.ANIMS[anim][1], "bucle": Tropa.ANIMS[anim][2],
					"tamano": Vector2i(168, 120) if anim == "die" else Vector2i(128, 120), "ancla": Vector2i(72, 88) if anim == "die" else Vector2i(48, 94)} # la sombra del estandarte cae a la derecha
	return r


func construir(taller: Taller, clave: String, i: int, n: int) -> void:
	T = taller
	var partes := clave.get_slice("/", 1).split("_") # general, animación, civilización[, ageN]
	var edad := int(partes[3].trim_prefix("age")) if partes.size() > 3 else EDADES[0]
	if edad == 6:
		_en_coche(partes[2], partes[1], i, n)
		return
	var alza := Montura.new().construir(T, CABALLO.merged({"barda": "manta" if edad == 2 else "gualdrapa"}), partes[1], i, n)
	var silla := Montura.SILLA + Vector3(0, alza + 0.035 - 0.435, 0)
	Figura.new().construir(T, _traje(partes[2], edad), partes[1] if partes[1] != "walk" else "idle", i if partes[1] != "walk" else 0, n, silla, true)
	_estandarte(Vector3(0.085, 0.60 + alza, -0.17), 0.92, partes[1], i, n)


func _traje(civ: String, edad: int) -> Dictionary:
	for tr: Array in load("res://art/codigo/3d/unidades/%s.gd" % civ).new().TROPAS:
		if tr[0] in MODELO[edad] and tr[1] == edad:
			var t: Dictionary = (tr[2] as Dictionary).merged({"capa": ["equipo", EQ, 0.38], "orla": R.ORO, "arma": "sable" if civ in ["otomanos", "china", "rus"] else "espada",
				"ataque": "tajo", "escudo": "", "pendon": false, "borla": false, "espalda": ""}, true)
			if edad == 5:
				t["hombros"] = ["oro", R.ORO]
			if t.has("pluma") or edad >= 3:
				t["pluma"] = R.BLANCO
			return t
	return {}


## Asta con remate dorado y paño del color del jugador, ribeteado en oro, que ondea hacia atrás.
func _estandarte(pie: Vector3, alto: float, anim: String, i: int, n: int) -> void:
	var u := Vector3(0.03, 1.0, -0.12).normalized()
	var tope := pie + u * alto
	T.viga(pie - u * 0.16, tope, 0.016, Color(0.34, 0.20, 0.10))
	T.torno("oro", Transform3D(Basis(), tope), [[0.0, 0.012, 0.012], [0.03, 0.026, 0.026], [0.09, 0.001, 0.001]], R.ORO, 10)
	var fase := TAU * i / n if anim == "walk" else (Reposo.respira(i) * 1.5 + Reposo.gesto(i) * 0.9 if anim == "idle" else 0.6 * i)
	var antes := Vector3.ZERO
	for q in 6:
		var p := Vector3(0.020 * sin(q * 1.3 + fase) * q * 0.45, 0, -0.022 - 0.070 * q)
		if q > 0:
			var medio := (antes + p) / 2.0
			var giro := Basis(Y, atan2(p.x - antes.x, p.z - antes.z))
			var c := tope - u * 0.180 + medio
			T.bloque("equipo", Transform3D(giro, c), Vector3(0.012, 0.290, 0.078), EQ * (1.0 if q % 2 else 0.86))
			for s: float in [-1.0, 1.0]:
				T.bloque("oro", Transform3D(giro, c + Y * 0.150 * s), Vector3(0.016, 0.022, 0.078), R.ORO)
			if q == 5:
				T.bloque("oro", Transform3D(giro, c - Z * 0.040), Vector3(0.016, 0.318, 0.018), R.ORO)
		antes = p


## Todoterreno de mando: el oficial va de pie detrás, con gorra, y la bandera en la trasera.
func _en_coche(civ: String, anim: String, i: int, n: int) -> void:
	Artilleria.new().construir(T, "scout", 6, anim, i, n, civ)
	var tela: Color = Artilleria.PINTURA.get(civ, Color(0.28, 0.32, 0.19)) * 1.35
	if anim != "die":
		var sube := 0.008 * sin(TAU * i / n) if anim == "walk" else 0.0
		_oficial(Vector3(-0.02, 0.24 + sube, -0.23), tela, [0.35, 1.0, 0.75, 0.5][i % 4] if anim == "attack" else 0.0, Reposo.gesto(i) if anim == "idle" else 0.0)
	_estandarte(Vector3(-0.12, 0.34, -0.36), 0.62, anim, i, n)


## Oficial de pie, del tamaño del conductor: gorra de plato con la banda del color del jugador y hombreras doradas. `alza`: cuánto levanta
## el brazo para dar la orden (0 = apoyado en la barra). `mira`: hacia qué lado vuelve la cabeza en reposo.
func _oficial(p: Vector3, tela: Color, alza: float, mira: float) -> void:
	for s: float in [-1.0, 1.0]:
		T.miembro("tela", p + Vector3(0.035 * s, 0.0, 0), p + Vector3(0.032 * s, 0.20, 0), 0.030, 0.036, tela * 0.75)
	T.torno("tela", Transform3D(Basis(), p + Y * 0.13), [[0.0, 0.082, 0.062], [0.10, 0.066, 0.050], [0.22, 0.084, 0.058], [0.28, 0.05, 0.045], [0.30, 0.02, 0.02]], tela, 14)
	T.torno("cuero", Transform3D(Basis(), p + Y * 0.225), [[0.0, 0.070, 0.054], [0.025, 0.071, 0.055]], Figura.CUERO, 14)
	T.viga(p + Vector3(-0.06, 0.37, 0.052), p + Vector3(0.05, 0.25, 0.058), 0.014, Figura.CUERO, "cuero")
	var cabeza := p + Vector3(mira * 0.012, 0.475, 0)
	var cara := Basis(Y, mira * 0.7)
	T.bola("piel", Transform3D(Basis(), cabeza), Vector3(0.042, 0.050, 0.048), Color(0.74, 0.48, 0.32), 10)
	T.torno("equipo", Transform3D(Basis(), cabeza + Y * 0.018), [[0.0, 0.050, 0.055], [0.024, 0.052, 0.057]], EQ, 14)
	T.torno("tela", Transform3D(Basis(), cabeza + Y * 0.042), [[0.0, 0.052, 0.057], [0.020, 0.074, 0.080], [0.032, 0.060, 0.066], [0.036, 0.001, 0.001]], tela * 1.1, 14)
	T.bloque("cuero", Transform3D(cara * Basis(X, 0.35), cabeza + cara * Vector3(0, 0.014, 0.060)), Vector3(0.070, 0.008, 0.040), R.NEGRO)
	T.bola("oro", Transform3D(Basis(), cabeza + cara * Vector3(0, 0.050, 0.068)), Vector3(0.012, 0.012, 0.008), R.ORO, 8)
	for s: float in [-1.0, 1.0]:
		var h := p + Vector3(0.082 * s, 0.375, 0)
		T.bloque("oro", Transform3D(Basis(Z, -0.25 * s), h + Y * 0.024), Vector3(0.050, 0.012, 0.044), R.ORO)
		var codo := h + Vector3(0.030 * s, -0.095, 0.035)
		var mano := p + Vector3(0.060 * s, 0.245, 0.155)
		if s < 0:
			codo = codo.lerp(h + Vector3(-0.045, 0.03, 0.09), alza)
			mano = mano.lerp(h + Vector3(-0.030, 0.13, 0.20), alza)
		T.miembro("tela", h, codo, 0.028, 0.023, tela)
		T.miembro("tela", codo, mano, 0.023, 0.018, tela)
		T.bola("piel", Transform3D(Basis(), mano), Vector3.ONE * 0.020, Color(0.74, 0.48, 0.32), 8)
