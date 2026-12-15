extends RefCounted
## Campamento minero de 2×2 casillas: caseta de sillería con tejado de tejas, puerta y ventanas, un montón de pepitas de
## oro y otro de piedra, pico clavado, carretilla y barril. Mismos helpers y nivel de detalle que la casa.
## `building/mining_camp` son las cuatro fases de obra: solar, zócalo de piedra, muros con el armazón del tejado y terminado.
## `building/mining_camp_anim` hace brillar el oro. Los iconos salen del mismo dibujo.
## El oro y la piedra van dibujados en el mismo dibujo: no hay clave nueva en el catálogo (decisión D1).

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/mining_camp": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/mining_camp_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/mining_camp": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_mining_camp": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const ALERO := 0.86
const Z_ALERO := 44.0
const CUMBRE := 66.0
const Z_MURO := 42.0

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/mining_camp":
			var l := _lienzo()
			_campamento(l, i, 0.0, true)
			return l
		"building/mining_camp_anim":
			var l := _lienzo()
			_campamento(l, 3, i / 3.0, true)
			return l
		"ui/mining_camp":
			var l := Lienzo.new(24, 24, Vector2(12, 18))
			l.escala = 0.14
			_campamento(l, 3, -1.0, false)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 34))
			l.escala = 0.30
			_campamento(l, 3, -1.0, false)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


func _materiales(l: Lienzo) -> void:
	_m = {
		"tierra": l.material([Color8(70, 56, 52), Color8(104, 82, 66), Color8(142, 114, 88)], false, false, Texturas.ruido(0.16)),
		"piedra": l.material([Color8(70, 66, 66), Color8(114, 110, 106), Color8(166, 162, 152)], false, false,
			Texturas.silleria(8.0, 5.0)),
		"roca": l.material([Color8(54, 54, 62), Color8(94, 94, 104), Color8(140, 140, 150), Color8(188, 188, 196)], false, false,
			Texturas.ruido(0.22)),
		"oro": l.material([Color8(126, 78, 12), Color8(190, 126, 18), Color8(240, 184, 40), Color8(255, 232, 120)], false, false,
			Texturas.ruido(0.18)),
		"viga": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)], false, false, Texturas.tablas(4.0)),
		"viga_lisa": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)]),
		"tabla": l.material([Color8(92, 60, 36), Color8(130, 88, 52), Color8(176, 128, 76), Color8(206, 158, 98)],
			false, false, Texturas.tablas(3.0)),
		"tejado": l.material([Color8(84, 40, 30), Color8(128, 64, 40), Color8(166, 92, 52), Color8(204, 128, 72)],
			false, false, Texturas.tablas(2.0)),
		"vano": l.material([Color8(32, 24, 28), Color8(54, 42, 44)]),
		"hierro": l.material([Color8(54, 54, 62), Color8(94, 94, 104), Color8(140, 140, 150)]),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)], false, false,
			Texturas.ruido(0.30, 0.25)),
		"equipo": l.material([Color8(96, 96, 96), Color8(150, 150, 150), Color8(204, 204, 204)], true),
	}


## `fase` 0..3 (solar, zócalo, muros con armazón, terminado); `t` (0..1) mueve los brillos del oro; `t < 0` sin brillos.
func _campamento(l: Lienzo, fase: int, t: float, con_bandera: bool) -> void:
	_materiales(l)
	Edificio.bloque(l, -0.88, 0.88, 0.0, 2.0, _m["tierra"], "suelo")
	match fase:
		0:
			_solar(l)
		1:
			_zocalo(l)
		2:
			_muros_obra(l)
		_:
			_terminado(l)
	if fase >= 2:
		_montones(l, fase)
	if fase == 3 and t >= 0.0:
		_brillos(l, t)
	if con_bandera:
		Edificio.estandarte(l, -0.84, 0.84, 2.0, 56.0 if fase >= 2 else 40.0, _m["viga_lisa"], _m["equipo"], 0.30)


func _solar(l: Lienzo) -> void:
	# Estacas, cimientos, rocas por picar, el pico clavado y unos tablones.
	for e: Array in [[-0.58, -0.58], [0.58, -0.58], [-0.58, 0.58], [0.58, 0.58]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 2.0), Lienzo.casilla(e[0], e[1], 18.0), 1.3, 1.3, _m["viga_lisa"], "estaca")
	for e: Array in [[-0.58, 0.0], [0.58, 0.0]]:
		Edificio.caja(l, e[0] - 0.12, e[0] + 0.12, -0.12, 0.12, 2.0, 5.0, _m["piedra"], "cimiento")
	_roca(l, -0.20, -0.20, 4.2)
	_roca(l, 0.20, 0.10, 3.2)
	_piedras(l, [[0.30, 0.52, 3.2], [0.14, 0.62, 2.4], [-0.40, 0.30, 2.6]])
	_pico(l, 0.48, -0.30)
	Edificio.caja(l, -0.50, -0.10, 0.30, 0.42, 2.0, 5.0, _m["tabla"], "tablones")
	Edificio.matas(l, [[-0.74, 0.80, 3.0], [-0.62, 0.84, 2.2], [0.80, -0.62, 3.0]], _m["mata"])


func _zocalo(l: Lienzo) -> void:
	# Zócalo de sillería en anillo con el suelo de tablas dentro, postes de esquina y piedra para seguir.
	Edificio.caja(l, -0.70, 0.70, -0.70, 0.70, 2.0, 3.0, _m["tabla"], "entablado")
	Edificio.caja(l, -0.70, 0.70, -0.70, -0.58, 2.0, 16.0, _m["piedra"], "zocalo")
	Edificio.caja(l, -0.70, -0.58, -0.70, 0.70, 2.0, 16.0, _m["piedra"], "zocalo")
	Edificio.caja(l, -0.70, 0.70, 0.58, 0.70, 2.0, 10.0, _m["piedra"], "zocalo")
	Edificio.caja(l, 0.58, 0.70, -0.70, 0.70, 2.0, 10.0, _m["piedra"], "zocalo")
	for e: Array in [[-0.66, -0.66], [0.66, -0.66], [-0.66, 0.66], [0.66, 0.66]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 10.0), Lienzo.casilla(e[0], e[1], 34.0), 1.6, 1.6, _m["viga_lisa"], "poste")
	_roca(l, -0.30, 0.86, 3.6)
	_piedras(l, [[0.40, 0.88, 3.0], [0.84, 0.30, 3.2], [0.88, 0.00, 2.4]])
	_pico(l, 0.86, -0.30)
	Edificio.matas(l, [[-0.78, 0.86, 2.6], [0.88, -0.58, 3.0]], _m["mata"])


func _muros_obra(l: Lienzo) -> void:
	# Muros de sillería levantados, vanos abiertos y el tejado solo en cabrios con un tramo de tejas.
	Edificio.bloque(l, -0.70, 0.70, 2.0, Z_MURO, _m["piedra"], "muro")
	Edificio.hueco(l, true, 0.0, 0.17, 2.0, 25.0, _m["vano"], "vano")
	for g: float in [-0.47, 0.47]:
		Edificio.hueco(l, true, g, 0.11, 22.0, 32.0, _m["vano"], "vano")
		Edificio.hueco(l, false, g, 0.11, 22.0, 32.0, _m["vano"], "vano")
	Edificio.cabrios(l, ALERO, Z_ALERO, CUMBRE, _m["viga_lisa"], [-0.80, -0.40, 0.0, 0.40, 0.80])
	Edificio.franja(l, ALERO, Z_ALERO, CUMBRE, -0.86, -0.10, 0.0, 0.34, _m["tejado"])
	_pico(l, 0.86, -0.30)
	Edificio.matas(l, [[-0.78, 0.88, 2.6], [0.88, -0.58, 3.0]], _m["mata"])


func _terminado(l: Lienzo) -> void:
	Edificio.bloque(l, -0.70, 0.70, 2.0, Z_MURO, _m["piedra"], "muro")
	Edificio.abertura(l, true, 0.0, 0.15, 2.0, 25.0, _m["viga_lisa"], _m["viga"], "puerta")
	l.marca(Lienzo.casilla(0.10, 0.74, 13.0), Color8(166, 162, 152))
	Edificio.caja(l, -0.18, 0.18, 0.70, 0.82, 1.0, 3.0, _m["piedra"], "peldano")
	for g: float in [-0.47, 0.47]:
		Edificio.abertura(l, true, g, 0.10, 22.0, 31.0, _m["viga_lisa"], _m["vano"], "ventana")
		Edificio.abertura(l, false, g, 0.10, 22.0, 31.0, _m["viga_lisa"], _m["vano"], "ventana")
	Edificio.tejado(l, ALERO, Z_ALERO, CUMBRE, Z_MURO, _m["tejado"], _m["viga_lisa"], _m["piedra"])
	l.cara([Lienzo.casilla(-0.70, 0.725, 33), Lienzo.casilla(0.70, 0.725, 33), Lienzo.casilla(0.70, 0.725, Z_MURO),
		Lienzo.casilla(-0.70, 0.725, Z_MURO)], _m["viga_lisa"], "muro")
	Edificio.barril(l, 0.62, 0.88, _m["viga"], _m["vano"])
	_carretilla(l, 0.20, 0.90)
	_pico(l, 0.88, -0.30)
	Edificio.matas(l, [[-0.82, 0.88, 3.4], [0.88, -0.52, 3.4], [0.90, -0.34, 2.4]], _m["mata"])


## Montón de pepitas de oro a la izquierda y de roca a la derecha; `fase` 2 (a medias) o 3 (lleno).
func _montones(l: Lienzo, fase: int) -> void:
	var lleno: bool = fase >= 3
	var oro := [[-0.46, 0.90, 8.0, 1.0], [-0.20, 0.88, 6.4, 0.9], [-0.34, 0.80, 5.4, 1.0], [-0.62, 0.78, 4.6, 0.8]]
	for k in (oro.size() if lleno else 2):
		var o: Array = oro[k]
		var r: float = o[2]
		l.elipsoide(Lienzo.casilla(o[0], o[1], 2.0 + r * 0.6 * o[3]), Basis(Vector3(r * 1.4, 0, 0), Vector3(0, r, 0),
			Vector3(0, 0, r * 0.8 * o[3])), _m["oro"], "oro")
	if lleno:
		for p: Array in [[-0.48, 0.92, 15.0], [-0.26, 0.90, 12.0], [-0.38, 0.84, 11.0]]:
			l.elipsoide(Lienzo.casilla(p[0], p[1], p[2]), Basis(Vector3(1.8, 0, 0), Vector3(0, 1.8, 0), Vector3(0, 0, 1.4)),
				_m["oro"], "oro")
	var blq := [[0.90, 0.18, 5.6], [0.88, -0.12, 4.8], [0.90, 0.44, 4.0], [0.86, 0.04, 4.0]]
	for k in (blq.size() if lleno else 2):
		_roca(l, blq[k][0], blq[k][1], blq[k][2])


func _roca(l: Lienzo, gx: float, gy: float, r: float) -> void:
	l.elipsoide(Lienzo.casilla(gx, gy, 2.0 + r * 0.7), Basis(Vector3(r * 1.3, 0, 0), Vector3(0, r, 0), Vector3(0, 0, r * 0.9)),
		_m["roca"], "roca")


func _piedras(l: Lienzo, lista: Array) -> void:
	for p: Array in lista:
		_roca(l, p[0], p[1], p[2])


## Pico clavado: mango de madera y cabeza de hierro curva.
func _pico(l: Lienzo, gx: float, gy: float) -> void:
	l.capsula(Lienzo.casilla(gx, gy, 3.0), Lienzo.casilla(gx, gy - 0.02, 22.0), 0.9, 0.9, _m["viga_lisa"], "pico")
	l.capsula(Lienzo.casilla(gx - 0.14, gy - 0.02, 21.0), Lienzo.casilla(gx + 0.14, gy - 0.02, 21.0), 1.0, 1.0, _m["hierro"], "pico")
	l.capsula(Lienzo.casilla(gx - 0.14, gy - 0.02, 21.0), Lienzo.casilla(gx - 0.18, gy - 0.02, 18.0), 0.7, 0.5, _m["hierro"], "pico")
	l.capsula(Lienzo.casilla(gx + 0.14, gy - 0.02, 21.0), Lienzo.casilla(gx + 0.18, gy - 0.02, 18.0), 0.7, 0.5, _m["hierro"], "pico")


## Carretilla de tablas con roca, un poco de oro y una rueda.
func _carretilla(l: Lienzo, gx: float, gy: float) -> void:
	Edificio.caja(l, gx - 0.14, gx + 0.14, gy - 0.07, gy + 0.07, 5.0, 10.0, _m["tabla"], "carretilla")
	l.capsula(Lienzo.casilla(gx + 0.12, gy, 7.0), Lienzo.casilla(gx + 0.34, gy, 11.0), 0.8, 0.8, _m["viga_lisa"], "carretilla")
	l.elipsoide(Lienzo.casilla(gx - 0.15, gy, 6.0), Basis(Vector3(2.6, 0, 0), Vector3(0, 0.8, 0), Vector3(0, 0, 3.4)),
		_m["viga"], "rueda")
	_roca(l, gx - 0.04, gy, 2.2)
	l.elipsoide(Lienzo.casilla(gx + 0.06, gy, 12.0), Basis(Vector3(2.0, 0, 0), Vector3(0, 1.6, 0), Vector3(0, 0, 1.4)),
		_m["oro"], "oro")


## Destellos sobre el oro: tres puntos que se encienden por turnos.
func _brillos(l: Lienzo, t: float) -> void:
	var pos := [[-0.48, 0.92, 21.0], [-0.26, 0.90, 17.0], [-0.62, 0.80, 11.0]]
	for k in 3:
		var f: float = fposmod(t * 3.0 - k, 3.0)
		if f < 1.0:
			var p: Array = pos[k]
			l.marca(Lienzo.casilla(p[0], p[1], p[2]), Color8(255, 252, 214))
			# Cruz de cinco píxeles: el centro claro y los brazos en el tono alto del oro.
			for d: Array in [[0.0, 3.0], [0.0, -3.0], [0.06, 0.0], [-0.06, 0.0]]:
				l.marca(Lienzo.casilla(p[0] + d[0], p[1], p[2] + d[1]), Color8(255, 232, 120))
