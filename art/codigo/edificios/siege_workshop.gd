extends RefCounted
## Taller de asedio de 3×3 casillas: nave de piedra y vigas, tejado de pizarra,
## polipasto exterior y un cañón en reparación bajo el alero.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)
const HOJAS := {
	"building/siege_workshop_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/siege_workshop": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/siege_workshop": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_siege_workshop": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const X0 := -1.04
const X1 := 1.04
const Y0 := -1.04
const Y1 := 1.04
const Z_ZOCALO := 14.0
const Z_MURO := 42.0
const ALERO := 1.16
const Z_ALERO := 46.0
const CUMBRE := 76.0
const PLANO := 1.085

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/siege_workshop":
			var l := _lienzo()
			_taller(l, i, 1, 0)
			return l
		"building/siege_workshop_anim":
			var l := _lienzo()
			_taller(l, 3, 1, i)
			return l
		"ui/siege_workshop":
			var l := Lienzo.new(24, 24, Vector2(12, 17))
			l.escala = 0.10
			_taller(l, 3, 0, 0)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 33))
			l.escala = 0.21
			_taller(l, 3, 1, 0)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


func _materiales(l: Lienzo) -> void:
	_m = {
		"piedra": l.material([Color8(60, 54, 50), Color8(104, 92, 80), Color8(152, 136, 116)],
			false, false, Texturas.silleria(7.0, 4.0)),
		"ladrillo": l.material([Color8(76, 38, 28), Color8(126, 62, 42), Color8(170, 94, 58), Color8(202, 132, 82)],
			false, false, Texturas.silleria(6.0, 4.0)),
		"madera": l.material([Color8(52, 34, 24), Color8(92, 60, 36), Color8(138, 94, 54)],
			false, false, Texturas.tablas(4.0)),
		"viga": l.material([Color8(48, 30, 22), Color8(86, 54, 32), Color8(128, 82, 46)]),
		"tejado": l.material([Color8(38, 42, 48), Color8(70, 76, 82), Color8(108, 116, 120), Color8(148, 154, 154)],
			false, false, Texturas.tejas(5.0, 4.0)),
		"vano": l.material([Color8(28, 22, 24), Color8(48, 36, 34)]),
		"hierro": l.material([Color8(42, 44, 48), Color8(92, 98, 104), Color8(154, 162, 166)]),
		"equipo": l.material([Color8(96, 96, 96), Color8(150, 150, 150), Color8(204, 204, 204)], true),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)],
			false, false, Texturas.ruido(0.30, 0.25)),
		"humo": l.material([Color8(120, 118, 120), Color8(166, 164, 164), Color8(206, 204, 202)],
			false, false, Texturas.ruido(0.10, 1.0)),
	}


func _taller(l: Lienzo, fase: int, con_bandera: bool, animacion: int) -> void:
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
	if con_bandera:
		Edificio.estandarte(l, -1.24, 1.24, 2.0, 78.0 if fase >= 2 else 48.0, _m["viga"], _m["equipo"],
			0.40 + 0.06 * animacion)


func _solar(l: Lienzo) -> void:
	for p: Array in [[-0.96, -0.96], [0.96, -0.96], [-0.96, 0.96], [0.96, 0.96], [0.0, -0.96], [-0.96, 0.0]]:
		l.capsula(Lienzo.casilla(p[0], p[1], 2.0), Lienzo.casilla(p[0], p[1], 22.0), 1.5, 1.5, _m["viga"], "estaca")
	for e: Array in [[-0.96, 0.96, 0.96, 0.96], [0.96, -0.96, 0.96, 0.96]]:
		Edificio.caja(l, minf(e[0], e[2]) - 0.05, maxf(e[0], e[2]) + 0.05, minf(e[1], e[3]) - 0.05,
			maxf(e[1], e[3]) + 0.05, 2.0, 4.0, _m["piedra"], "cimiento")
	Edificio.troncos(l, -0.84, 0.12, 0.44, _m["viga"], 3)
	Edificio.troncos(l, -0.70, 0.12, 0.60, _m["viga"], 2)
	_cannon(l, -0.95, 1.15, 0.0, 0.85)
	Edificio.matas(l, [[-1.10, 1.10, 2.6], [1.12, -0.94, 2.8]], _m["mata"])


func _cimientos(l: Lienzo) -> void:
	Edificio.caja(l, X0, X1, Y0, Y1, 2.0, 4.0, _m["madera"], "entablado")
	Edificio.caja(l, X0, X1, Y0, Y0 + 0.18, 2.0, Z_ZOCALO, _m["piedra"], "cimiento")
	Edificio.caja(l, X0, X0 + 0.18, Y0, Y1, 2.0, Z_ZOCALO, _m["piedra"], "cimiento")
	Edificio.caja(l, X0, X1, Y1 - 0.18, Y1, 2.0, 10.0, _m["piedra"], "cimiento")
	Edificio.caja(l, X1 - 0.18, X1, Y0, Y1, 2.0, 10.0, _m["piedra"], "cimiento")
	for p: Array in [[X0, Y0], [X1, Y0], [X0, Y1], [X1, Y1], [0.0, Y0], [X0, 0.0]]:
		l.capsula(Lienzo.casilla(p[0], p[1], 10.0), Lienzo.casilla(p[0], p[1], 43.0), 1.8, 1.8, _m["viga"], "poste")
	_cannon(l, -0.95, 1.15, 0.0, 0.85)
	Edificio.troncos(l, -0.78, -0.12, 1.12, _m["viga"], 3)
	Edificio.matas(l, [[-1.10, 1.10, 2.4], [1.12, -0.94, 2.6]], _m["mata"])


func _obra(l: Lienzo) -> void:
	_muros(l)
	_puerta(l, false)
	_fronton(l)
	Edificio.cabrios(l, ALERO, Z_ALERO, CUMBRE, _m["viga"], [-1.0, -0.5, 0.0, 0.5, 1.0])
	Edificio.franja(l, ALERO, Z_ALERO, CUMBRE, -1.12, -0.40, 0.0, 0.34, _m["tejado"])
	_puente_grua(l, true)
	_cannon(l, 0.48, 0.42, 0.0, 0.45)


func _muros(l: Lienzo) -> void:
	Edificio.bloque(l, X0, X1, 2.0, Z_ZOCALO, _m["piedra"], "zócalo")
	Edificio.bloque(l, -1.00, 1.00, Z_ZOCALO, Z_MURO, _m["ladrillo"], "muro")
	Edificio.entramado(l, _m["viga"], Z_ZOCALO, Z_MURO, [-1.00, -0.5, 0.0, 0.5, 1.00], 1.00)
	Edificio.caja(l, X0 - 0.05, X1 + 0.05, Y0 - 0.05, Y1 + 0.05, Z_MURO - 3.0, Z_MURO + 1.0, _m["viga"], "solera")


func _fronton(l: Lienzo) -> void:
	l.cara([Lienzo.casilla(X1, Y1, Z_MURO), Lienzo.casilla(X1, Y0, Z_MURO),
		Lienzo.casilla(X1, 0.0, CUMBRE - 4.0)], _m["ladrillo"], "fronton")


func _puerta(l: Lienzo, acabada: bool) -> void:
	Edificio.hueco(l, true, 0.0, 0.36, 2.0, 32.0, _m["viga"], "marco", PLANO)
	Edificio.hueco(l, true, 0.0, 0.29, 2.0, 29.0, _m["madera"] if acabada else _m["vano"], "porton", PLANO + 0.01)
	if acabada:
		for z: float in [7.0, 22.0]:
			l.capsula(Lienzo.casilla(-0.25, PLANO + 0.03, z), Lienzo.casilla(0.25, PLANO + 0.03, z),
				0.8, 0.8, _m["hierro"], "herrajes")
		Edificio.caja(l, -0.38, 0.38, Y1, Y1 + 0.12, 1.0, 3.0, _m["piedra"], "escalon")


func _puente_grua(l: Lienzo, obra: bool) -> void:
	var altura: float = 58.0 if obra else 88.0
	var gx: float = -1.12
	var gy: float = 0.36
	var fin_x: float = 0.36
	var fin_y: float = 0.94
	l.capsula(Lienzo.casilla(gx, gy, 40.0), Lienzo.casilla(gx, gy, altura), 2.0, 2.0, _m["viga"], "grua")
	l.capsula(Lienzo.casilla(gx, gy, altura), Lienzo.casilla(fin_x, fin_y, altura), 2.0, 2.0, _m["viga"], "grua")
	l.capsula(Lienzo.casilla(gx, gy, 62.0), Lienzo.casilla(-0.78, 0.42, altura - 3.0), 1.5, 1.5, _m["viga"], "arriostre")
	l.capsula(Lienzo.casilla(fin_x, fin_y, altura), Lienzo.casilla(fin_x, fin_y, altura - 22.0), 1.4, 1.4, _m["hierro"], "gancho")
	l.capsula(Lienzo.casilla(fin_x, fin_y, altura - 22.0), Lienzo.casilla(fin_x, fin_y, altura - 27.0), 1.2, 1.2, _m["hierro"], "gancho")
	l.elipsoide(Lienzo.casilla(gx, gy, altura), Basis(Vector3(4.0, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 2.0)),
		_m["hierro"], "polea")


func _cannon(l: Lienzo, gx: float, gy: float, z: float, escala: float) -> void:
	Edificio.caja(l, gx - 0.38 * escala, gx + 0.38 * escala, gy - 0.16 * escala, gy + 0.16 * escala,
		z + 2.0, z + 6.0, _m["madera"], "cureña")
	var ejes_rueda := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
	for lado: float in [-0.20, 0.20]:
		l.torno(Lienzo.casilla(gx, gy + lado * escala, z + 5.0), ejes_rueda,
			[[0.0, 4.8 * escala, 4.8 * escala], [2.4, 4.8 * escala, 4.8 * escala]], _m["viga"], "rueda")
	l.capsula(Lienzo.casilla(gx + 0.12 * escala, gy - 0.02, z + 10.0),
		Lienzo.casilla(gx - 0.62 * escala, gy - 0.02, z + 10.0), 3.6 * escala, 3.6 * escala, _m["hierro"], "canon")
	l.capsula(Lienzo.casilla(gx - 0.62 * escala, gy - 0.02, z + 10.0),
		Lienzo.casilla(gx - 0.58 * escala, gy - 0.02, z + 10.0), 4.2 * escala, 4.2 * escala, _m["hierro"], "boca_canon")
	l.elipsoide(Lienzo.casilla(gx - 0.64 * escala, gy - 0.02, z + 10.0),
		Basis(Vector3(3.0 * escala, 0, 0), Vector3(0, 3.0 * escala, 0), Vector3(0, 0, 3.0 * escala)), _m["vano"], "boca")


func _terminado(l: Lienzo, animacion: int) -> void:
	_muros(l)
	_puerta(l, true)
	_fronton(l)
	Edificio.tejado(l, ALERO, Z_ALERO, CUMBRE, Z_MURO, _m["tejado"], _m["viga"], _m["ladrillo"])
	_puente_grua(l, false)
	Edificio.hueco(l, false, 0.72, 0.12, 22.0, 35.0, _m["vano"], "ventana")
	Edificio.barril(l, -0.68, 1.14, _m["madera"], _m["vano"])
	_cannon(l, -0.95, 1.15, 2.0, 0.85)
	Edificio.chimenea(l, 0.78, -0.82, 68.0, 100.0, _m["piedra"])
	Edificio.humo(l, Lienzo.casilla(0.78, -0.82, 100.0), _m["humo"], animacion / 3.0, 2, 5.0)
	Edificio.matas(l, [[-1.10, 1.10, 2.4], [1.12, -0.94, 2.6]], _m["mata"])
