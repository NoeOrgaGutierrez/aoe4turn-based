extends RefCounted
## Casa de 2×2 casillas, edad 1 (prehistoria): choza de ramas, pieles y troncos. Muro bajo de rollizos con una falda de pieles,
## domo de ramas atadas con paja y los palos cruzados arriba, entrada con la piel recogida, hoguera, secadero de pieles,
## leña y una tinaja. `building/house` son las cuatro fases de obra: solar, aro de piedras y muro bajo, armazón de ramas y
## terminada. `building/house_anim` mueve la llama, el humo y la bandera. Los iconos salen del mismo dibujo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")
const Arq := preload("res://art/codigo/lib/arquitectura.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/house_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/house": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_house": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const R := 27.0 # radio del muro, en unidades de mundo
const Z_MURO := 18.0
const ALTO_DOMO := 40.0

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/house":
			var l := _lienzo()
			_casa(l, i, 0, 0, true)
			return l
		"building/house_anim":
			var l := _lienzo()
			_casa(l, 3, i, 4, true)
			return l
		"ui/house":
			var l := Lienzo.new(24, 24, Vector2(12, 18))
			l.escala = 0.14
			_casa(l, 3, 0, -1, false)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 34))
			l.escala = 0.30
			_casa(l, 3, 0, -1, false)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


## `fase` 0..3 (solar, muro bajo, armazón, terminada); `t` 0..2 mueve llama, humo y bandera; `bolas_humo` 0 = humo corto,
## -1 = sin humo (iconos).
func _casa(l: Lienzo, fase: int, t: int, bolas_humo: int, con_bandera: bool) -> void:
	_m = Arq.materiales(l)
	match fase:
		0:
			_solar(l)
		1:
			_muro_bajo(l)
		2:
			_armazon(l, t)
		_:
			_terminada(l, t, bolas_humo)
	if con_bandera:
		_mastil(l, t, fase)


## Radio del domo a `z` px sobre el muro: una media esfera un poco aplastada.
func _perfil() -> Array:
	var a: Array = []
	var n: int = 7
	for k in n + 1:
		var th: float = float(k) / n * (PI / 2.0) * 0.93
		a.append([ALTO_DOMO * sin(th), (R + 2.0) * cos(th) + 1.0])
	return a


func _solar(l: Lienzo) -> void:
	Arq.anillo_rocas(l, _m, 0.0, 0.0, R + 6.0, 12, 3.6)
	var c := Lienzo.casilla(0.0, 0.0, 0.0)
	for k in 7:
		var a: float = TAU * (k + 0.5) / 7.0
		var p: Vector3 = c + Vector3(cos(a) * R, sin(a) * R, 0.0)
		l.capsula(p + Vector3(0, 0, 1.0), p + Vector3(0, 0, Arq.zw(12.0 + 4.0 * (k % 3))), 1.3, 1.0, _m["madera_fina"], "estaca")
	l.elipsoide(Lienzo.casilla(0.1, 0.05, 2.0), Basis(Vector3(11.0, 0, 0), Vector3(0, 7.0, 0), Vector3(0, 0, 0.8)), _m["pelo_a"], "pieles")
	Arq.hoguera(l, _m, 0.18, 0.86, 0, false, 0.9)
	Edificio.troncos(l, 0.35, 0.85, -0.82, _m["rollizo_liso"], 3)
	_secadero(l, false)
	Edificio.matas(l, [[-0.84, 0.80, 2.6], [0.86, -0.50, 2.8], [0.60, 0.86, 2.0]], _m["mata"])


func _muro_bajo(l: Lienzo) -> void:
	Arq.anillo_rocas(l, _m, 0.0, 0.0, R + 6.0, 12, 3.6)
	Arq.giro(l, 0.0, 0.0, 0.0, [[0.0, R + 3.0], [3.0, R + 3.0]], _m["roca"], "zocalo", 24)
	Arq.giro(l, 0.0, 0.0, 2.0, [[0.0, R + 1.0], [Z_MURO - 6.0, R]], _m["tronco"], "muro", 24)
	var c := Lienzo.casilla(0.0, 0.0, 0.0)
	for k in 9:
		var a: float = TAU * (k + 0.5) / 9.0
		var alto: float = 30.0 + 6.0 * (k % 3)
		l.capsula(c + Vector3(cos(a) * (R + 1.0), sin(a) * (R + 1.0), Arq.zw(Z_MURO - 8.0)),
			c + Vector3(cos(a) * (R - 5.0), sin(a) * (R - 5.0), Arq.zw(alto)), 1.4, 1.0, _m["madera_fina"], "poste")
	Arq.hoguera(l, _m, 0.18, 0.86, 0, false, 0.9)
	Edificio.troncos(l, 0.35, 0.85, -0.82, _m["rollizo_liso"], 3)
	_secadero(l, false)
	Edificio.matas(l, [[-0.84, 0.80, 2.6], [0.86, -0.50, 2.8]], _m["mata"])


## Varas del domo: de cada punto del aro del muro, siguiendo la curva, hasta pasar la cima.
func _varas(l: Lienzo, n: int, radio_extra: float) -> void:
	var c := Lienzo.casilla(0.0, 0.0, 0.0)
	var per: Array = _perfil()
	for k in n:
		var a: float = TAU * (k + 0.18) / n
		var prev := Vector3.ZERO
		for j in per.size():
			var rr: float = per[j][1] + radio_extra
			var p: Vector3 = c + Vector3(cos(a) * rr, sin(a) * rr, Arq.zw(Z_MURO + per[j][0]))
			if j > 0:
				l.capsula(prev, p, 1.5 - 0.5 * j / per.size(), 1.5 - 0.5 * (j + 1.0) / per.size(), _m["madera_fina"], "vara")
			prev = p
		l.capsula(prev, c + Vector3(-cos(a) * 4.0, -sin(a) * 2.0, Arq.zw(Z_MURO + ALTO_DOMO + 9.0)), 1.0, 0.8, _m["madera_fina"], "vara")


func _armazon(l: Lienzo, t: int) -> void:
	Arq.anillo_rocas(l, _m, 0.0, 0.0, R + 6.0, 12, 3.6)
	Arq.giro(l, 0.0, 0.0, 0.0, [[0.0, R + 3.0], [3.0, R + 3.0]], _m["roca"], "zocalo", 24)
	Arq.giro(l, 0.0, 0.0, 2.0, [[0.0, R + 1.0], [Z_MURO - 2.0, R]], _m["tronco"], "muro", 24)
	Arq.giro(l, 0.0, 0.0, Z_MURO - 2.0, [[0.0, R + 1.0], [4.0, R + 3.0], [7.0, R + 3.0]], _m["pelo_b"], "falda", 24)
	_varas(l, 12, 1.2)
	Arq.giro(l, 0.0, 0.0, Z_MURO + 14.0, [[0.0, 24.0], [1.6, 24.0]], _m["cuerda"], "atadura", 24)
	# La parte baja del domo, ya con paja.
	var per: Array = _perfil()
	Arq.giro(l, 0.0, 0.0, Z_MURO, per.slice(0, 3), _m["paja"], "paja", 24)
	Arq.puerta_choza(l, _m, 0.0, 0.0, R, 8.0, 16.0)
	Arq.hoguera(l, _m, 0.18, 0.86, t, true, 0.9)
	Edificio.troncos(l, 0.35, 0.85, -0.82, _m["rollizo_liso"], 3)
	_secadero(l, false)
	Edificio.matas(l, [[-0.84, 0.80, 2.6], [0.86, -0.50, 2.8]], _m["mata"])


func _terminada(l: Lienzo, t: int, bolas_humo: int) -> void:
	Arq.anillo_rocas(l, _m, 0.0, 0.0, R + 6.0, 12, 3.6)
	Arq.giro(l, 0.0, 0.0, 0.0, [[0.0, R + 3.0], [3.0, R + 3.0]], _m["roca"], "zocalo", 24)
	Arq.giro(l, 0.0, 0.0, 2.0, [[0.0, R + 1.0], [Z_MURO - 2.0, R]], _m["tronco"], "muro", 24)
	Arq.giro(l, 0.0, 0.0, Z_MURO - 2.0, [[0.0, R + 1.0], [4.0, R + 3.0], [7.0, R + 3.0]], _m["pelo_b"], "falda", 24)
	Arq.giro(l, 0.0, 0.0, Z_MURO, _perfil(), _m["paja"], "paja", 24)
	_varas(l, 10, 2.4)
	for z: float in [12.0, 26.0]:
		var r: float = (R + 2.0) * cos(asin(z / ALTO_DOMO)) + 1.0
		Arq.giro(l, 0.0, 0.0, Z_MURO + z - 1.0, [[0.0, r + 2.6], [1.6, r + 2.6]], _m["cuerda"], "atadura", 24)
	Arq.puerta_choza(l, _m, 0.0, 0.0, R, 8.0, 16.0)
	var base := Lienzo.casilla(0.0, 0.0, Z_MURO + ALTO_DOMO + 12.0)
	if bolas_humo > 0:
		Edificio.humo(l, base, _m["humo"], t / 3.0, bolas_humo)
	elif bolas_humo == 0:
		Edificio.humo(l, base, _m["humo"], 0.0, 2)
	Arq.hoguera(l, _m, 0.18, 0.86, t, true, 0.9)
	Arq.tinaja(l, _m, 0.62, 0.72, 0.8)
	Edificio.troncos(l, 0.35, 0.85, -0.82, _m["rollizo_liso"], 3)
	_secadero(l, true)
	Arq.rocas(l, [[-0.40, 0.92, 2.6], [0.92, 0.36, 3.0]], _m["roca"])
	Edificio.matas(l, [[-0.84, 0.80, 2.6], [0.86, -0.50, 2.8], [0.50, 0.90, 2.0], [-0.20, -0.95, 2.4]], _m["mata"])


## Armazón de dos postes con travesaño y, ya terminada la casa, pieles puestas a secar.
func _secadero(l: Lienzo, con_pieles: bool) -> void:
	var g: float = -0.74
	for u: float in [0.10, 0.68]:
		Arq.poste(l, g, u, 2.0, 30.0, 1.4, _m["rollizo_liso"], "secadero")
	l.capsula(Lienzo.casilla(g, 0.10, 28.0), Lienzo.casilla(g, 0.68, 28.0), 1.0, 1.0, _m["madera_fina"], "secadero")
	if not con_pieles:
		return
	for k in 2:
		var u: float = 0.26 + 0.28 * k
		var mat: String = "piel_clara" if k == 0 else "pelo_d"
		l.cara([Lienzo.casilla(g, u - 0.09, 27.0), Lienzo.casilla(g, u + 0.09, 27.0), Lienzo.casilla(g, u + 0.07, 14.0),
			Lienzo.casilla(g, u, 11.0), Lienzo.casilla(g, u - 0.07, 14.0)], _m[mat], "piel_colgada")


## Mástil pequeño con la bandera del jugador, clavado en el rincón de delante.
func _mastil(l: Lienzo, t: int, fase: int) -> void:
	var alto: float = 52.0 if fase >= 2 else 30.0
	Arq.poste(l, 0.90, 0.05, 2.0, alto, 1.8, _m["rollizo_liso"], "mastil_poste")
	if fase >= 2:
		Arq.calavera(l, _m, Lienzo.casilla(0.90, 0.05, alto - 8.0), 0.5)
	Arq.bandera(l, _m, 0.90, 0.05, alto - 2.0, alto + 6.0, 0.30, alto * 0.30, t)
