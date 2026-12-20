extends RefCounted
## Fábrica de 3×3 casillas: nave de ladrillo, chimenea activa y tanque en el patio.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)
const HOJAS := {
	"building/factory_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/factory": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/factory": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_factory": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const X0 := -1.04
const X1 := 1.04
const Y0 := -1.04
const Y1 := 1.04
const Z_MURO := 42.0
const PLANO := 1.085

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/factory":
			var l := _lienzo()
			_fabrica(l, i, 1, 0)
			return l
		"building/factory_anim":
			var l := _lienzo()
			_fabrica(l, 3, 1, i)
			return l
		"ui/factory":
			var l := Lienzo.new(24, 24, Vector2(12, 17))
			l.escala = 0.10
			_fabrica(l, 3, 0, 0)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 33))
			l.escala = 0.21
			_fabrica(l, 3, 1, 0)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


func _materiales(l: Lienzo) -> void:
	_m = {
		"ladrillo": l.material([Color8(66, 38, 34), Color8(122, 64, 46), Color8(174, 94, 58), Color8(208, 138, 82)],
			false, false, Texturas.silleria(6.0, 4.0)),
		"piedra": l.material([Color8(60, 58, 56), Color8(108, 104, 96), Color8(158, 150, 134)],
			false, false, Texturas.silleria(7.0, 4.0)),
		"madera": l.material([Color8(48, 32, 24), Color8(92, 60, 38), Color8(138, 96, 56)],
			false, false, Texturas.tablas(4.0)),
		"acero": l.material([Color8(42, 54, 60), Color8(88, 112, 120), Color8(150, 174, 176), Color8(202, 210, 198)]),
		"cubierta": l.material([Color8(38, 48, 52), Color8(74, 94, 98), Color8(126, 148, 146)],
			false, false, Texturas.tablas(4.0)),
		"vidrio": l.material([Color8(34, 72, 82), Color8(82, 140, 150), Color8(156, 196, 190)]),
		"oscuro": l.material([Color8(24, 28, 30), Color8(42, 48, 48)]),
		"pintura": l.material([Color8(86, 38, 28), Color8(150, 62, 38), Color8(206, 112, 58)]),
		"equipo": l.material([Color8(96, 96, 96), Color8(150, 150, 150), Color8(204, 204, 204)], true),
		"humo": l.material([Color8(112, 112, 110), Color8(160, 158, 152), Color8(204, 200, 190)],
			false, false, Texturas.ruido(0.10, 1.0)),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)],
			false, false, Texturas.ruido(0.30, 0.25)),
	}


func _fabrica(l: Lienzo, fase: int, bandera: bool, animacion: int) -> void:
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
		Edificio.estandarte(l, -1.24, 1.24, 2.0, 76.0 if fase >= 2 else 46.0, _m["madera"], _m["equipo"],
			0.42 + 0.06 * animacion)


func _solar(l: Lienzo) -> void:
	for p: Array in [[-0.96, -0.96], [0.96, -0.96], [-0.96, 0.96], [0.96, 0.96], [0.0, -0.96], [-0.96, 0.0]]:
		l.capsula(Lienzo.casilla(p[0], p[1], 2.0), Lienzo.casilla(p[0], p[1], 22.0), 1.5, 1.5, _m["madera"], "estaca")
	for e: Array in [[-0.96, 0.96, 0.96, 0.96], [0.96, -0.96, 0.96, 0.96]]:
		Edificio.caja(l, minf(e[0], e[2]) - 0.05, maxf(e[0], e[2]) + 0.05, minf(e[1], e[3]) - 0.05,
			maxf(e[1], e[3]) + 0.05, 2.0, 4.0, _m["piedra"], "cimiento")
	Edificio.troncos(l, -0.78, 0.12, 0.52, _m["madera"], 3)
	Edificio.matas(l, [[-1.10, 1.10, 2.6], [1.12, -0.94, 2.8]], _m["mata"])


func _cimientos(l: Lienzo) -> void:
	Edificio.caja(l, X0, X1, Y0, Y1, 2.0, 4.0, _m["madera"], "entablado")
	Edificio.caja(l, X0, X1, Y0, Y0 + 0.18, 2.0, 13.0, _m["piedra"], "cimiento")
	Edificio.caja(l, X0, X0 + 0.18, Y0, Y1, 2.0, 13.0, _m["piedra"], "cimiento")
	Edificio.caja(l, X0, X1, Y1 - 0.18, Y1, 2.0, 10.0, _m["piedra"], "cimiento")
	Edificio.caja(l, X1 - 0.18, X1, Y0, Y1, 2.0, 10.0, _m["piedra"], "cimiento")
	for p: Array in [[X0, Y0], [X1, Y0], [X0, Y1], [X1, Y1], [0.0, Y0], [X0, 0.0]]:
		l.capsula(Lienzo.casilla(p[0], p[1], 10.0), Lienzo.casilla(p[0], p[1], 44.0), 1.8, 1.8, _m["madera"], "poste")
	Edificio.troncos(l, -0.78, -0.12, 1.12, _m["madera"], 3)
	Edificio.matas(l, [[-1.10, 1.10, 2.4], [1.12, -0.94, 2.6]], _m["mata"])


func _obra(l: Lienzo) -> void:
	_paredes(l)
	_puerta(l, false)
	for y: float in [-0.72, -0.24, 0.24, 0.72]:
		Edificio.caja(l, -1.04, 1.04, y - 0.035, y + 0.035, Z_MURO, Z_MURO + 5.0, _m["madera"], "viga_cubierta")
	_chimenea(l, 72.0)
	Edificio.caja(l, -0.88, 0.78, -0.88, -0.78, 42.0, 58.0, _m["madera"], "grua")
	Edificio.matas(l, [[-1.10, 1.10, 2.4], [1.12, -0.94, 2.6]], _m["mata"])


func _paredes(l: Lienzo) -> void:
	Edificio.bloque(l, X0, X1, 2.0, 13.0, _m["piedra"], "zócalo")
	Edificio.bloque(l, -1.00, 1.00, 13.0, Z_MURO, _m["ladrillo"], "muro")
	Edificio.entramado(l, _m["madera"], 13.0, Z_MURO, [-1.00, -0.5, 0.0, 0.5, 1.00], 1.00)
	Edificio.caja(l, X0 - 0.05, X1 + 0.05, Y0 - 0.05, Y1 + 0.05, Z_MURO - 3.0, Z_MURO + 1.0,
		_m["madera"], "solera")


func _puerta(l: Lienzo, acabada: bool) -> void:
	Edificio.hueco(l, true, 0.0, 0.62, 2.0, 34.0, _m["madera"], "marco", PLANO)
	Edificio.hueco(l, true, 0.0, 0.54, 2.0, 31.0, _m["oscuro"], "porton", PLANO + 0.01)
	if acabada:
		for z: float in [7.0, 13.0, 19.0, 25.0]:
			l.capsula(Lienzo.casilla(-0.49, PLANO + 0.03, z), Lienzo.casilla(0.49, PLANO + 0.03, z),
				0.7, 0.7, _m["acero"], "lamas")
		Edificio.caja(l, -0.58, 0.58, Y1, Y1 + 0.12, 1.0, 3.0, _m["piedra"], "rampa")
		l.cara([Lienzo.casilla(-0.72, Y1 + 0.14, 28.0), Lienzo.casilla(0.72, Y1 + 0.14, 28.0),
			Lienzo.casilla(0.60, Y1 + 0.14, 26.0), Lienzo.casilla(-0.60, Y1 + 0.14, 26.0)], _m["pintura"], "senal")


func _chimenea(l: Lienzo, altura: float) -> void:
	Edificio.chimenea(l, 0.78, -0.78, 64.0, altura, _m["piedra"])


func _tanque(l: Lienzo) -> void:
	var gx := -0.28
	var gy := 1.25
	var s := 1.25
	Edificio.caja(l, gx - 0.42 * s, gx + 0.42 * s, gy - 0.16 * s, gy + 0.16 * s, 2.0, 9.0 * s, _m["oscuro"], "orugas")
	for x: float in [gx - 0.28 * s, gx - 0.08 * s, gx + 0.12 * s, gx + 0.32 * s]:
		l.elipsoide(Lienzo.casilla(x, gy + 0.17 * s, 5.0 * s),
			Basis(Vector3(2.5 * s, 0, 0), Vector3(0, 2.0 * s, 0), Vector3(0, 0, 2.5 * s)), _m["acero"], "rueda")
		Edificio.caja(l, x - 0.07 * s, x + 0.07 * s, gy - 0.18 * s, gy + 0.18 * s, 4.0, 7.0 * s, _m["pintura"], "rueda")
	Edificio.caja(l, gx - 0.34 * s, gx + 0.34 * s, gy - 0.14 * s, gy + 0.14 * s, 8.0 * s, 15.0 * s, _m["pintura"], "chasis")
	l.elipsoide(Lienzo.casilla(gx, gy, 16.0 * s), Basis(Vector3(8.0 * s, 0, 0), Vector3(0, 5.5 * s, 0), Vector3(0, 0, 4.0 * s)),
		_m["acero"], "torreta")
	l.capsula(Lienzo.casilla(gx + 0.05 * s, gy, 17.0 * s), Lienzo.casilla(gx - 0.48 * s, gy, 17.0 * s),
		2.0 * s, 2.0 * s, _m["acero"], "canon")
	l.elipsoide(Lienzo.casilla(gx + 0.02 * s, gy - 0.01 * s, 20.0 * s),
		Basis(Vector3(3.0 * s, 0, 0), Vector3(0, 2.5 * s, 0), Vector3(0, 0, 3.0 * s)),
		_m["pintura"], "escotilla")


func _cubierta(l: Lienzo) -> void:
	Edificio.caja(l, X0 - 0.08, X1 + 0.08, Y0 - 0.08, Y1 + 0.08, Z_MURO, Z_MURO + 5.0, _m["cubierta"], "cubierta")
	for y: float in [-0.76, -0.28, 0.20, 0.68]:
		Edificio.caja(l, X0, X1, y - 0.025, y + 0.025, Z_MURO + 5.0, Z_MURO + 6.0, _m["acero"], "nervio")
	Edificio.caja(l, -0.84, -0.42, -0.46, 0.18, Z_MURO + 5.0, Z_MURO + 13.0, _m["acero"], "lucernario")
	Edificio.caja(l, -0.82, -0.44, -0.44, 0.16, Z_MURO + 13.0, Z_MURO + 14.0, _m["vidrio"], "cristal")


func _terminado(l: Lienzo, animacion: int) -> void:
	_paredes(l)
	_puerta(l, true)
	_cubierta(l)
	Edificio.hueco(l, false, 0.74, 0.12, 22.0, 35.0, _m["oscuro"], "ventana")
	_chimenea(l, 108.0)
	Edificio.humo(l, Lienzo.casilla(0.78, -0.78, 108.0), _m["humo"], animacion / 3.0, 3, 5.0)
	Edificio.barril(l, 0.70, 1.14, _m["madera"], _m["oscuro"])
	_tanque(l)
	Edificio.matas(l, [[-1.10, 1.10, 2.3], [1.12, -0.94, 2.4]], _m["mata"])
