extends RefCounted
## Centro urbano de 3×3 casillas: salón de cal con entramado sobre zócalo de sillería, doble puerta, ventanas, tejado de tejas
## a dos aguas y una torre central con campanario y tejado en pirámide. Barriles, sacos, matas y estandarte.
## Mismos helpers y nivel de detalle que la casa, a escala de 3×3 (muros a 1,05 casillas del centro).
## `building/town_center` son las cuatro fases de obra: solar, zócalo y postes, muros con el armazón del tejado y terminado.
## `building/town_center_anim` hace subir el humo de la chimenea. Los iconos salen del mismo dibujo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)
const HOJAS := {
	"building/town_center": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/town_center_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/town_center": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_town_center": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const SUELO := 1.32
const M := 1.05 # medio lado de los muros
const Z_ZOCALO := 14.0
const Z_MURO := 40.0
const ALERO := 1.16
const Z_ALERO := 44.0
const CUMBRE := 72.0
const T := 0.40 # medio lado de la torre
const Z_TORRE := 102.0
const Z_PUNTA := 124.0
const PLANO := 1.085 # plano de puertas y ventanas, delante del muro

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/town_center":
			var l := _lienzo()
			_centro(l, i, 0.0, 0, true)
			return l
		"building/town_center_anim":
			var l := _lienzo()
			_centro(l, 3, i / 3.0, 4, true)
			return l
		"ui/town_center":
			var l := Lienzo.new(24, 24, Vector2(12, 17))
			l.escala = 0.10
			_centro(l, 3, 0.0, -1, false)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 33))
			l.escala = 0.21
			_centro(l, 3, 0.0, -1, false)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


func _materiales(l: Lienzo) -> void:
	_m = {
		"tierra": l.material([Color8(88, 60, 36), Color8(122, 88, 52), Color8(156, 116, 70)], false, false, Texturas.ruido(0.16)),
		"piedra": l.material([Color8(70, 66, 66), Color8(114, 110, 106), Color8(166, 162, 152)], false, false,
			Texturas.silleria(8.0, 5.0)),
		"cal": l.material([Color8(150, 124, 88), Color8(190, 164, 118), Color8(218, 196, 150), Color8(236, 220, 182)],
			false, false, Texturas.ruido(0.05)),
		"viga": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)], false, false, Texturas.tablas(4.0)),
		"viga_lisa": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)]),
		"tejado": l.material([Color8(84, 40, 30), Color8(128, 64, 40), Color8(166, 92, 52), Color8(204, 128, 72)],
			false, false, Texturas.tejas(6.0, 4.0)),
		"vano": l.material([Color8(32, 24, 28), Color8(54, 42, 44)]),
		"saco": l.material([Color8(120, 84, 34), Color8(170, 126, 52), Color8(210, 166, 76)], false, false, Texturas.ruido(0.10)),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)], false, false,
			Texturas.ruido(0.30, 0.25)),
		"humo": l.material([Color8(120, 118, 120), Color8(166, 164, 164), Color8(206, 204, 202)], false, false,
			Texturas.ruido(0.10, 1.5)),
		"equipo": l.material([Color8(96, 96, 96), Color8(150, 150, 150), Color8(204, 204, 204)], true),
	}


## `fase` 0..3 (solar, zócalo, muros con armazón, terminado); `humo_fase` desplaza el humo; `bolas_humo` 0 = humo corto,
## -1 = sin humo (iconos).
func _centro(l: Lienzo, fase: int, humo_fase: float, bolas_humo: int, con_bandera: bool) -> void:
	_materiales(l)
	Edificio.bloque(l, -SUELO, SUELO, 0.0, 2.0, _m["tierra"], "suelo")
	match fase:
		0:
			_solar(l)
		1:
			_zocalo(l)
		2:
			_muros_obra(l)
		_:
			_terminado(l, humo_fase, bolas_humo)
	if con_bandera:
		Edificio.estandarte(l, -1.26, 1.26, 2.0, 74.0 if fase >= 2 else 48.0, _m["viga_lisa"], _m["equipo"], 0.46)


func _solar(l: Lienzo) -> void:
	for e: Array in [[-0.92, -0.92], [0.92, -0.92], [-0.92, 0.92], [0.92, 0.92], [0.0, -0.92], [-0.92, 0.0]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 2.0), Lienzo.casilla(e[0], e[1], 20.0), 1.4, 1.4, _m["viga_lisa"], "estaca")
	for e: Array in [[-0.92, 0.92, 0.92, 0.92], [0.92, -0.92, 0.92, 0.92]]:
		Edificio.caja(l, minf(e[0], e[2]) - 0.06, maxf(e[0], e[2]) + 0.06, minf(e[1], e[3]) - 0.06, maxf(e[1], e[3]) + 0.06,
			2.0, 4.0, _m["piedra"], "cimiento")
	Edificio.troncos(l, -0.70, 0.10, 0.40, _m["viga_lisa"], 3)
	Edificio.troncos(l, -0.60, 0.00, 0.56, _m["viga_lisa"], 2)
	for t: Array in [[-0.2, -0.30, 3.6], [0.10, -0.40, 2.8], [0.42, 0.00, 3.2], [0.58, 0.28, 2.6]]:
		var r: float = t[2]
		l.elipsoide(Lienzo.casilla(t[0], t[1], 2.0 + r * 0.5), Basis(Vector3(r * 1.3, 0, 0), Vector3(0, r, 0),
			Vector3(0, 0, r * 0.8)), _m["piedra"], "piedras")
	Edificio.caja(l, -0.60, -0.10, -0.70, -0.52, 2.0, 5.0, _m["cal"], "tablones")
	Edificio.caja(l, -0.55, -0.15, -0.70, -0.58, 5.0, 8.0, _m["viga"], "tablones")
	Edificio.matas(l, [[-1.10, 1.10, 3.0], [-0.94, 1.14, 2.2], [1.14, -0.94, 3.0], [1.18, -0.70, 2.2]], _m["mata"])


func _zocalo(l: Lienzo) -> void:
	Edificio.caja(l, -M, M, -M, M, 2.0, 3.0, _m["viga"], "entablado")
	Edificio.caja(l, -M, M, -M, -0.90, 2.0, 18.0, _m["piedra"], "zocalo")
	Edificio.caja(l, -M, -0.90, -M, M, 2.0, 18.0, _m["piedra"], "zocalo")
	Edificio.caja(l, -M, M, 0.90, M, 2.0, 10.0, _m["piedra"], "zocalo")
	Edificio.caja(l, 0.90, M, -M, M, 2.0, 10.0, _m["piedra"], "zocalo")
	for e: Array in [[-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0], [1.0, 1.0], [0.0, -1.0], [-1.0, 0.0]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 10.0), Lienzo.casilla(e[0], e[1], 40.0), 1.7, 1.7, _m["viga_lisa"], "poste")
	Edificio.bloque(l, -0.40, 0.40, 2.0, 22.0, _m["piedra"], "base_torre")
	Edificio.troncos(l, -0.70, -0.10, 1.18, _m["viga_lisa"], 3)
	Edificio.matas(l, [[-1.12, 1.14, 2.6], [1.18, -0.90, 3.0]], _m["mata"])


func _muros_obra(l: Lienzo) -> void:
	_muros(l)
	Edificio.hueco(l, true, 0.0, 0.30, 2.0, 32.0, _m["vano"], "vano", PLANO)
	for g: float in [-0.68, 0.68]:
		Edificio.hueco(l, true, g, 0.12, 24.0, 35.0, _m["vano"], "vano", PLANO)
	for g: float in [-0.62, 0.0, 0.62]:
		Edificio.hueco(l, false, g, 0.12, 24.0, 35.0, _m["vano"], "vano", PLANO)
	_frontones(l, true)
	Edificio.cabrios(l, ALERO, Z_ALERO, CUMBRE, _m["viga_lisa"], [-1.02, -0.68, -0.34, 0.0, 0.34, 0.68, 1.02])
	Edificio.franja(l, ALERO, Z_ALERO, CUMBRE, -1.12, -0.40, 0.0, 0.34, _m["tejado"])
	# Torre a medio hacer: sillería hasta media altura y andamio de postes.
	Edificio.bloque(l, -T, T, Z_ALERO, 74.0, _m["piedra"], "torre")
	for e: Array in [[-0.5, -0.5], [0.5, -0.5], [-0.5, 0.5], [0.5, 0.5]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 50.0), Lienzo.casilla(e[0], e[1], 88.0), 1.2, 1.2, _m["viga_lisa"], "andamio")
	Edificio.troncos(l, -0.70, -0.10, 1.18, _m["viga_lisa"], 3)
	Edificio.matas(l, [[-1.12, 1.14, 2.6], [1.18, -0.90, 3.0]], _m["mata"])


func _muros(l: Lienzo) -> void:
	Edificio.bloque(l, -M, M, 2.0, Z_ZOCALO, _m["piedra"], "zocalo")
	Edificio.bloque(l, -1.03, 1.03, Z_ZOCALO, Z_MURO, _m["cal"], "muro")
	Edificio.entramado(l, _m["viga_lisa"], Z_ZOCALO, Z_MURO, [-1.03, -0.62, -0.20, 0.20, 0.62, 1.03], 1.03)


## Piñón del tejado a la derecha y viguetas del suelo del tejado.
func _frontones(l: Lienzo, obra: bool) -> void:
	l.cara([Lienzo.casilla(1.03, 1.03, Z_MURO), Lienzo.casilla(1.03, -1.03, Z_MURO), Lienzo.casilla(1.03, 0.0, CUMBRE - 3.0)],
		_m["cal"], "muro")
	if obra:
		l.cara([Lienzo.casilla(-1.03, 1.03, Z_MURO + 1.5), Lienzo.casilla(1.03, 1.03, Z_MURO + 1.5),
			Lienzo.casilla(1.03, -1.03, Z_MURO + 1.5), Lienzo.casilla(-1.03, -1.03, Z_MURO + 1.5)], _m["viga"], "viguetas")


func _terminado(l: Lienzo, humo_fase: float, bolas_humo: int) -> void:
	_muros(l)
	# Doble puerta con marco grueso y peldaños; ventanas con marco en las dos caras.
	_abertura(l, true, 0.0, 0.30, 2.0, 32.0)
	l.capsula(Lienzo.casilla(0.0, PLANO + 0.01, 3.0), Lienzo.casilla(0.0, PLANO + 0.01, 33.0), 0.6, 0.6, _m["viga_lisa"], "puerta")
	l.marca(Lienzo.casilla(-0.07, PLANO + 0.03, 16.0), Color8(166, 162, 152))
	l.marca(Lienzo.casilla(0.07, PLANO + 0.03, 16.0), Color8(166, 162, 152))
	Edificio.caja(l, -0.44, 0.44, 1.03, 1.20, 1.0, 3.0, _m["piedra"], "peldano")
	Edificio.caja(l, -0.36, 0.36, 1.20, 1.30, 0.5, 2.0, _m["piedra"], "peldano")
	for g: float in [-0.68, 0.68]:
		_abertura(l, true, g, 0.12, 24.0, 35.0)
	for g: float in [-0.62, 0.0, 0.62]:
		_abertura(l, false, g, 0.12, 24.0, 35.0)
	_frontones(l, false)
	_abertura(l, false, 0.0, 0.09, 46.0, 54.0)
	Edificio.tejado(l, ALERO, Z_ALERO, CUMBRE, Z_MURO, _m["tejado"], _m["viga_lisa"], _m["cal"])
	# Sombra del alero sobre el muro.
	l.cara([Lienzo.casilla(-1.03, 1.065, 34), Lienzo.casilla(1.03, 1.065, 34), Lienzo.casilla(1.03, 1.065, Z_MURO),
		Lienzo.casilla(-1.03, 1.065, Z_MURO)], _m["viga_lisa"], "muro")
	_torre(l)
	Edificio.chimenea(l, 0.74, -0.34, 56.0, 94.0, _m["piedra"])
	Edificio.barril(l, 1.12, 0.62, _m["viga"], _m["vano"])
	Edificio.barril(l, 1.12, 0.84, _m["viga"], _m["vano"])
	Edificio.barril(l, 0.74, 1.18, _m["viga"], _m["vano"])
	_saco(l, -0.80, 1.20)
	_saco(l, -0.60, 1.22)
	Edificio.troncos(l, -1.18, -0.60, 1.16, _m["viga_lisa"], 3)
	Edificio.matas(l, [[-1.14, 1.12, 3.4], [-0.98, 1.18, 2.4], [0.42, 1.20, 2.8], [1.20, -0.90, 3.4], [1.22, -0.70, 2.4]],
		_m["mata"])
	var base := Lienzo.casilla(0.74, -0.34, 96.0)
	if bolas_humo > 0:
		Edificio.humo(l, base, _m["humo"], humo_fase, bolas_humo)
	elif bolas_humo == 0:
		Edificio.humo(l, base, _m["humo"], 0.0, 2)


## Torre central: sillería, campanario con arcos oscuros, alero y pirámide de tejas.
func _torre(l: Lienzo) -> void:
	Edificio.bloque(l, -T, T, 56.0, Z_TORRE, _m["piedra"], "torre")
	Edificio.bloque(l, -T - 0.05, T + 0.05, 74.0, 78.0, _m["piedra"], "torre")
	for g: float in [-0.12, 0.12]:
		Edificio.hueco(l, true, g, 0.07, 84.0, 97.0, _m["vano"], "campanario", T + 0.01)
		Edificio.hueco(l, false, g, 0.07, 84.0, 97.0, _m["vano"], "campanario", T + 0.01)
	Edificio.hueco(l, true, 0.0, 0.05, 60.0, 70.0, _m["vano"], "tronera", T + 0.01)
	Edificio.hueco(l, false, 0.0, 0.05, 60.0, 70.0, _m["vano"], "tronera", T + 0.01)
	var a := T + 0.14
	var c := Lienzo.casilla(0.0, 0.0, Z_PUNTA)
	var esq := [Lienzo.casilla(-a, a, Z_TORRE), Lienzo.casilla(a, a, Z_TORRE), Lienzo.casilla(a, -a, Z_TORRE),
		Lienzo.casilla(-a, -a, Z_TORRE)]
	for k in 4:
		l.cara([esq[k], esq[(k + 1) % 4], c], _m["tejado"], "tejado")
	for k in 4:
		l.capsula(esq[k], esq[(k + 1) % 4], 1.6, 1.6, _m["tejado"], "tejado")
	l.capsula(c, Lienzo.casilla(0.0, 0.0, Z_PUNTA + 8.0), 0.8, 0.5, _m["viga_lisa"], "veleta")


## Puerta o ventana con marco de madera, en el plano de este edificio.
func _abertura(l: Lienzo, izquierda: bool, g: float, m: float, z0: float, z1: float) -> void:
	Edificio.hueco(l, izquierda, g, m + 0.05, z0, z1 + 2.0, _m["viga_lisa"], "marco", PLANO - 0.005)
	Edificio.hueco(l, izquierda, g, m, z0, z1, _m["viga"] if z0 < 3.0 else _m["vano"], "vano", PLANO + 0.005)


func _saco(l: Lienzo, gx: float, gy: float) -> void:
	l.elipsoide(Lienzo.casilla(gx, gy, 6.0), Basis(Vector3(4.4, 0, 0), Vector3(0, 3.4, 0), Vector3(0, 0, 4.4)), _m["saco"], "saco")
