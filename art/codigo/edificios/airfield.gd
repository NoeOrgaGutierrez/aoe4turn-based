extends RefCounted
## Aeródromo de 3×3 casillas: hangar metálico, torre de control y caza aparcado.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)
const HOJAS := {
	"building/airfield_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/airfield": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/airfield": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_airfield": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const X0 := -1.04
const X1 := 1.04
const Y0 := -1.04
const Y1 := 1.04
const Z_MURO := 42.0
const ALERO := 1.16
const Z_ALERO := 46.0
const CUMBRE := 72.0
const PLANO := 1.085

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/airfield":
			var l := _lienzo()
			_aerodromo(l, i, 1, 0)
			return l
		"building/airfield_anim":
			var l := _lienzo()
			_aerodromo(l, 3, 1, i)
			return l
		"ui/airfield":
			var l := Lienzo.new(24, 24, Vector2(12, 17))
			l.escala = 0.10
			_aerodromo(l, 3, 0, 0)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 33))
			l.escala = 0.21
			_aerodromo(l, 3, 1, 0)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


func _materiales(l: Lienzo) -> void:
	_m = {
		"hormigon": l.material([Color8(64, 70, 70), Color8(112, 122, 120), Color8(164, 170, 160)],
			false, false, Texturas.silleria(8.0, 5.0)),
		"metal": l.material([Color8(42, 54, 64), Color8(82, 108, 120), Color8(132, 158, 164), Color8(190, 198, 186)],
			false, false, Texturas.tablas(4.0)),
		"acero": l.material([Color8(40, 50, 58), Color8(90, 112, 124), Color8(158, 178, 184), Color8(214, 218, 204)]),
		"tejado": l.material([Color8(38, 48, 58), Color8(66, 84, 96), Color8(108, 132, 140), Color8(158, 174, 174)],
			false, false, Texturas.tejas(5.0, 4.0)),
		"oscuro": l.material([Color8(22, 30, 38), Color8(38, 50, 58)]),
		"vidrio": l.material([Color8(30, 70, 86), Color8(78, 142, 160), Color8(156, 196, 194)]),
		"equipo": l.material([Color8(96, 96, 96), Color8(150, 150, 150), Color8(204, 204, 204)], true),
		"senal": l.material([Color8(176, 44, 28), Color8(226, 104, 48), Color8(246, 184, 74)]),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)],
			false, false, Texturas.ruido(0.30, 0.25)),
	}


func _aerodromo(l: Lienzo, fase: int, bandera: bool, animacion: int) -> void:
	_materiales(l)
	match fase:
		0:
			_solar(l)
		1:
			_cimientos(l)
		2:
			_obra(l)
		_:
			_terminado(l, animacion)
	if bandera:
		Edificio.estandarte(l, -1.24, 1.24, 2.0, 78.0 if fase >= 2 else 46.0, _m["metal"], _m["equipo"],
			0.42 + 0.06 * animacion)


func _solar(l: Lienzo) -> void:
	for p: Array in [[-0.96, -0.96], [0.96, -0.96], [-0.96, 0.96], [0.96, 0.96], [0.0, -0.96], [-0.96, 0.0]]:
		l.capsula(Lienzo.casilla(p[0], p[1], 2.0), Lienzo.casilla(p[0], p[1], 22.0), 1.5, 1.5, _m["metal"], "estaca")
	for e: Array in [[-0.96, 0.96, 0.96, 0.96], [0.96, -0.96, 0.96, 0.96]]:
		Edificio.caja(l, minf(e[0], e[2]) - 0.05, maxf(e[0], e[2]) + 0.05, minf(e[1], e[3]) - 0.05,
			maxf(e[1], e[3]) + 0.05, 2.0, 4.0, _m["hormigon"], "cimiento")
	Edificio.troncos(l, -0.70, 0.16, 0.48, _m["metal"], 3)
	Edificio.matas(l, [[-1.10, 1.10, 2.6], [1.12, -0.94, 2.8]], _m["mata"])


func _cimientos(l: Lienzo) -> void:
	Edificio.caja(l, X0, X1, Y0, Y1, 2.0, 4.0, _m["hormigon"], "plataforma")
	Edificio.caja(l, X0, X1, Y0, Y0 + 0.18, 2.0, 13.0, _m["hormigon"], "cimiento")
	Edificio.caja(l, X0, X0 + 0.18, Y0, Y1, 2.0, 13.0, _m["hormigon"], "cimiento")
	Edificio.caja(l, X0, X1, Y1 - 0.18, Y1, 2.0, 10.0, _m["hormigon"], "cimiento")
	Edificio.caja(l, X1 - 0.18, X1, Y0, Y1, 2.0, 10.0, _m["hormigon"], "cimiento")
	for p: Array in [[X0, Y0], [X1, Y0], [X0, Y1], [X1, Y1], [0.0, Y0], [X0, 0.0]]:
		l.capsula(Lienzo.casilla(p[0], p[1], 10.0), Lienzo.casilla(p[0], p[1], 46.0), 1.8, 1.8, _m["metal"], "poste")
	Edificio.troncos(l, -0.78, -0.12, 1.10, _m["metal"], 3)
	Edificio.matas(l, [[-1.10, 1.10, 2.4], [1.12, -0.94, 2.6]], _m["mata"])


func _obra(l: Lienzo) -> void:
	_paredes(l)
	_puerta(l, false)
	Edificio.cabrios(l, ALERO, Z_ALERO, CUMBRE, _m["metal"], [-1.0, -0.5, 0.0, 0.5, 1.0])
	Edificio.franja(l, ALERO, Z_ALERO, CUMBRE, -1.12, -0.40, 0.0, 0.34, _m["tejado"])
	_torre(l, false, 0)
	Edificio.matas(l, [[-1.10, 1.10, 2.4], [1.12, -0.94, 2.6]], _m["mata"])


func _paredes(l: Lienzo) -> void:
	Edificio.bloque(l, X0, X1, 2.0, 13.0, _m["hormigon"], "zócalo")
	Edificio.bloque(l, -1.00, 1.00, 13.0, Z_MURO, _m["metal"], "hangar")
	Edificio.entramado(l, _m["acero"], 13.0, Z_MURO, [-1.00, -0.5, 0.0, 0.5, 1.00], 1.00)
	Edificio.caja(l, X0 - 0.05, X1 + 0.05, Y0 - 0.05, Y1 + 0.05, Z_MURO - 3.0, Z_MURO + 1.0,
		_m["acero"], "solera")


func _puerta(l: Lienzo, acabada: bool) -> void:
	Edificio.hueco(l, true, 0.0, 0.70, 2.0, 34.0, _m["acero"], "marco", PLANO)
	Edificio.hueco(l, true, 0.0, 0.62, 2.0, 31.0, _m["oscuro"], "hangar_abierto", PLANO + 0.01)
	if acabada:
		for x: float in [-0.70, 0.70]:
			Edificio.caja(l, x - 0.04, x + 0.04, PLANO + 0.03, PLANO + 0.07, 3.0, 33.0, _m["senal"], "guia")
		Edificio.caja(l, -0.72, 0.72, Y1, Y1 + 0.12, 1.0, 3.0, _m["hormigon"], "rampa")
		_silueta_avion(l, PLANO + 0.04)


func _silueta_avion(l: Lienzo, plano: float) -> void:
	l.cara([Lienzo.casilla(-0.06, plano, 31.0), Lienzo.casilla(0.06, plano, 31.0),
		Lienzo.casilla(0.08, plano, 10.0), Lienzo.casilla(-0.08, plano, 10.0)], _m["senal"], "silueta_avion")
	l.cara([Lienzo.casilla(-0.06, plano, 24.0), Lienzo.casilla(-0.58, plano, 20.0),
		Lienzo.casilla(-0.52, plano, 16.0), Lienzo.casilla(-0.04, plano, 19.0)], _m["senal"], "silueta_avion")
	l.cara([Lienzo.casilla(0.06, plano, 24.0), Lienzo.casilla(0.58, plano, 20.0),
		Lienzo.casilla(0.52, plano, 16.0), Lienzo.casilla(0.04, plano, 19.0)], _m["senal"], "silueta_avion")
	l.cara([Lienzo.casilla(-0.06, plano, 12.0), Lienzo.casilla(-0.28, plano, 8.0),
		Lienzo.casilla(-0.22, plano, 6.0), Lienzo.casilla(-0.04, plano, 9.0)], _m["senal"], "silueta_avion")
	l.cara([Lienzo.casilla(0.06, plano, 12.0), Lienzo.casilla(0.28, plano, 8.0),
		Lienzo.casilla(0.22, plano, 6.0), Lienzo.casilla(0.04, plano, 9.0)], _m["senal"], "silueta_avion")


func _torre(l: Lienzo, acabada: bool, animacion: int) -> void:
	Edificio.caja(l, 0.58, 1.02, -0.96, -0.56, 42.0, 68.0, _m["hormigon"], "torre_control")
	Edificio.caja(l, 0.54, 1.06, -0.98, -0.54, 67.0, 71.0, _m["acero"], "coronacion")
	Edificio.hueco(l, false, 0.78, 0.10, 50.0, 63.0, _m["vidrio"], "cristal", -0.54)
	Edificio.hueco(l, false, 0.78, 0.10, 50.0, 63.0, _m["vidrio"], "cristal", 0.54)
	if acabada:
		l.capsula(Lienzo.casilla(0.80, -0.75, 71.0), Lienzo.casilla(0.80, -0.75, 88.0), 1.0, 1.0, _m["acero"], "antena")
		l.elipsoide(Lienzo.casilla(0.80, -0.75, 88.0), Basis(Vector3(2.4, 0, 0), Vector3(0, 2.4, 0), Vector3(0, 0, 2.4)),
			_m["senal"] if animacion % 2 == 0 else _m["equipo"], "baliza")


func _avion(l: Lienzo, animacion: int) -> void:
	var gx := -0.18
	var gy := 1.12
	var z := 24.0
	Edificio.caja(l, gx - 0.38, gx + 0.30, gy - 0.11, gy + 0.11, 8.0, 12.0, _m["oscuro"], "tren")
	l.cara([Lienzo.casilla(gx - 0.12, gy - 0.58, z), Lienzo.casilla(gx + 0.10, gy - 0.58, z + 1.0),
		Lienzo.casilla(gx + 0.10, gy + 0.58, z + 1.0), Lienzo.casilla(gx - 0.12, gy + 0.58, z)], _m["acero"], "alas")
	l.cara([Lienzo.casilla(gx - 0.36, gy - 0.24, z), Lienzo.casilla(gx - 0.18, gy - 0.24, z + 0.5),
		Lienzo.casilla(gx - 0.18, gy + 0.24, z + 0.5), Lienzo.casilla(gx - 0.36, gy + 0.24, z)], _m["metal"], "estabilizador")
	l.capsula(Lienzo.casilla(gx - 0.40, gy, z + 1.0), Lienzo.casilla(gx + 0.42, gy, z + 1.0),
		2.8, 2.3, _m["acero"], "fuselaje")
	l.elipsoide(Lienzo.casilla(gx + 0.06, gy, z + 3.0), Basis(Vector3(3.6, 0, 0), Vector3(0, 2.4, 0), Vector3(0, 0, 2.8)),
		_m["vidrio"], "cabina")
	l.cara([Lienzo.casilla(gx + 0.17, gy - 0.10, z + 1.2), Lienzo.casilla(gx + 0.35, gy - 0.10, z + 1.2),
		Lienzo.casilla(gx + 0.35, gy + 0.10, z + 1.2), Lienzo.casilla(gx + 0.17, gy + 0.10, z + 1.2)], _m["senal"], "insignia")
	var angulo: float = float(animacion % 3) * PI / 3.0
	var dy: float = cos(angulo) * 0.20
	var dz: float = sin(angulo) * 0.20
	l.capsula(Lienzo.casilla(gx + 0.46, gy - dy, z + 1.0 - dz), Lienzo.casilla(gx + 0.46, gy + dy, z + 1.0 + dz),
		1.0, 1.0, _m["senal"], "helice")


func _terminado(l: Lienzo, animacion: int) -> void:
	_paredes(l)
	_puerta(l, true)
	Edificio.tejado(l, ALERO, Z_ALERO, CUMBRE, Z_MURO, _m["tejado"], _m["acero"], _m["metal"])
	_torre(l, true, animacion)
	Edificio.caja(l, -0.86, 0.55, 1.04, 1.30, 1.0, 2.0, _m["hormigon"], "plataforma")
	for x: float in [-0.70, 0.48]:
		l.capsula(Lienzo.casilla(x, 1.05, 2.5), Lienzo.casilla(x, 1.30, 2.5), 1.0, 1.0, _m["equipo"], "pista")
	_avion(l, animacion)
	Edificio.matas(l, [[-1.10, 1.10, 2.3], [1.12, -0.94, 2.4]], _m["mata"])
