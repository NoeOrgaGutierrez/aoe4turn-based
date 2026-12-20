extends "res://art/codigo/lib/unidad.gd"
## Jinete (#221, parte 5): caballo pardo con crines y cola oscuras, manta del color del jugador bajo la silla y un jinete de
## armadura ligera (casco de hierro con ceñidor, coraza de cuero, capa corta del color del jugador) con una lanza corta.
## Quieto (respira y mueve la cola) y andando al paso (patas en diagonal). Mide casi el doble de largo que un lancero.

const PIEZAS := {"cuerpo": 90, "cabeza": 20, "pata": 12, "crin": 6, "manta": 6, "casco": 10, "coraza": 14, "lanza": 8}
const HOJAS := {
	"unit/horseman_idle": {"fotogramas": 2, "fps": 2.0, "bucle": true, "piezas": PIEZAS},
	"unit/horseman_walk": {"fotogramas": 6, "fps": 10.0, "bucle": true, "piezas": PIEZAS},
	# Estocada (#221, parte 6): alza la lanza, la baja al frente, embiste (el caballo se encabrita y se lanza) y recoge.
	# Caída: el caballo se derrumba de costado con el jinete; sin piezas mínimas (la figura cambia mucho de forma).
	"unit/horseman_attack": {"fotogramas": 4, "fps": 8.0, "bucle": false, "piezas": PIEZAS, "vaiven": 10},
	"unit/horseman_die": {"fotogramas": 5, "fps": 8.0, "bucle": false, "vaiven": 60},
}
## Estocada por fotograma: [cuánto baja la lanza (0 arriba, 1 al frente), cuánto adelanta la mano, encabritado (rad),
## avance del cuerpo (px)].
const ESTOCADA := [
	[0.15, -2.0, 0.10, -1.0],
	[0.75, 0.0, 0.16, 0.5],
	[1.0, 3.5, 0.04, 2.0],
	[0.50, 1.0, 0.0, 1.0],
]
## Caída: ángulo con que vuelca de costado (0 de pie, 1,5 tumbado).
const CAIDA := [0.0, 0.30, 0.65, 1.2, 1.5]
## Dibujos para la interfaz: icono del indicador de producción (con color de equipo), icono del botón y retrato. Estos
## dos con el color azul fijo porque la interfaz no tiñe.
const VISTAS := {
	"icon/horseman": {"tamano": Vector2i(24, 24), "ancla": Vector2(11, 20), "escala": 0.42, "equipo": true, "dir": 5},
	"ui/horseman": {"tamano": Vector2i(24, 24), "ancla": Vector2(11, 20), "escala": 0.42, "equipo": false, "dir": 5},
	"ui/portrait_horseman": {"tamano": Vector2i(48, 48), "ancla": Vector2(22, 46), "escala": 0.85, "equipo": false,
		"dir": 5},
}
const AZUL := [Color8(24, 52, 130), Color8(36, 92, 200), Color8(88, 150, 240)]
const MUSLO_C := 7.4 # tramo alto de la pata
const CANA_C := 7.6 # tramo bajo de la pata
var _fijo := false
var _rot := Basis.IDENTITY # giro de toda la figura alrededor de los pies (encabritarse, caer)
var _sube := Vector3.ZERO
var _baja_lanza := 0.0 # 0 lanza en alto, 1 apuntando al frente
var _mano_extra := 0.0
var _suelta := false # muerto: la lanza queda en el suelo


func hojas() -> Dictionary:
	var r: Dictionary = HOJAS.duplicate()
	for clave: String in VISTAS:
		r[clave] = {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": VISTAS[clave]["tamano"],
			"ancla": Vector2i(VISTAS[clave]["tamano"] / 2)}
	return r


func fotograma(clave: String, d: int, i: int) -> Lienzo:
	if VISTAS.has(clave):
		return _vista(clave)
	orientar(d)
	var l := Lienzo.new(TAMANO.x, TAMANO.y, ANCLA)
	l.escala = 1.1
	if clave.ends_with("attack"):
		var f: Array = ESTOCADA[i]
		_baja_lanza = f[0]
		l.escala = 1.1 if i == 0 else 1.0
		_mano_extra = f[1]
		# Encabritado: gira hacia atrás alrededor de las patas traseras; luego avanza.
		_rot = Basis(diestra, f[2])
		if (_rot * ARRIBA).dot(frente) < 0.0:
			_rot = Basis(diestra, -f[2])
		_sube = frente * f[3]
		_dibujar(l, 0.0, false, float(i))
		_reiniciar()
		return l
	if clave.ends_with("die"):
		var a: float = CAIDA[i]
		l.escala = 1.1 * (1.0 - 0.28 * minf(a / 1.5, 1.0)) # tumbado ocupa más: se encoge para caber en la celda
		# Vuelca de costado: gira alrededor de la línea de los cascos y se desliza un poco hacia el lado de la caída.
		# Cae hacia el lado que mira al jugador, así el jinete queda a la vista y las patas detrás.
		var lado: Vector3 = diestra
		if lado.y < -0.001 or (absf(lado.y) <= 0.001 and lado.x < 0.0):
			lado = -lado
		_rot = Basis(frente, a)
		if (_rot * ARRIBA).dot(lado) < 0.0:
			_rot = Basis(frente, -a)
		_sube = -lado * (13.0 * sin(a))
		_suelta = a > 0.7
		_dibujar(l, 0.0, false, 0.0)
		_reiniciar()
		return l
	var anda: bool = clave.ends_with("walk")
	var fase: float = float(i) / HOJAS[clave]["fotogramas"]
	_dibujar(l, fase if anda else 0.0, anda, float(i))
	return l


func _reiniciar() -> void:
	_rot = Basis.IDENTITY
	_sube = Vector3.ZERO
	_baja_lanza = 0.0
	_mano_extra = 0.0
	_suelta = false


# Todo se dibuja a través de estos cuatro: aplican el giro de la figura entera.
func _p(v: Vector3) -> Vector3:
	return _rot * v + _sube


func _cap(l: Lienzo, a: Vector3, b: Vector3, ra: float, rb: float, mat: int, g: String) -> void:
	l.capsula(_p(a), _p(b), ra, rb, mat, g)


func _eli(l: Lienzo, c: Vector3, e: Basis, mat: int, g: String) -> void:
	l.elipsoide(_p(c), _rot * e, mat, g)


func _tor(l: Lienzo, base: Vector3, e: Basis, anillos: Array, mat: int, g: String) -> void:
	l.torno(_p(base), _rot * e, anillos, mat, g)


func _mar(l: Lienzo, p: Vector3, c: Color) -> void:
	l.marca(_p(p), c)


func _vista(clave: String) -> Lienzo:
	var v: Dictionary = VISTAS[clave]
	orientar(v["dir"])
	var t: Vector2i = v["tamano"]
	var l := Lienzo.new(t.x, t.y, v["ancla"])
	l.escala = 1.0 * float(v["escala"])
	_fijo = not v["equipo"]
	_dibujar(l, 0.0, false, 0.0)
	_fijo = false
	return l


## Una pata: [cadera, rodilla, pezuña]. `f` es la fase del ciclo (rad), `delante` si es de las manos del caballo.
func _pata(cadera: Vector3, f: float, delante: bool, anda: bool) -> Array:
	var a: float = (sin(f) * 0.2) if anda else 0.0
	var doblar: float = (maxf(0.0, cos(f)) * 0.65) if anda else 0.0
	var s: float = 1.0 if delante else -1.0
	# La mano (delante) dobla la caña hacia atrás; el corvejón (detrás) también, algo menos.
	var rodilla: Vector3 = cadera + (frente * sin(a) - ARRIBA * cos(a)) * MUSLO_C
	var b: float = a - doblar * (1.0 if delante else 0.8) - (0.10 * s)
	var pezuna: Vector3 = rodilla + (frente * sin(b) - ARRIBA * cos(b)) * CANA_C
	return [cadera, rodilla, pezuna]


func _dibujar(l: Lienzo, fase: float, anda: bool, respira: float) -> void:
	var equipo: int = l.material(AZUL) if _fijo else l.material_equipo()
	var pelo: int = l.material([Color8(66, 38, 22), Color8(112, 66, 36), Color8(160, 100, 56), Color8(196, 134, 80)])
	var oscuro: int = l.material([Color8(22, 16, 16), Color8(40, 30, 28), Color8(64, 50, 44)])
	var cuero: int = l.material([Color8(46, 29, 21), Color8(78, 49, 31), Color8(112, 73, 45)])
	var piel: int = l.material([Color8(140, 84, 54), Color8(198, 132, 88), Color8(234, 176, 126)])
	var hierro: int = l.material([Color8(54, 60, 70), Color8(110, 118, 130), Color8(170, 178, 188), Color8(214, 220, 228)])
	var madera: int = l.material([Color8(96, 62, 32), Color8(150, 102, 56), Color8(192, 142, 84)], false, true)

	# Patas: en el paso van en diagonal (mano derecha con pata izquierda).
	var f0: float = TAU * fase
	var rebote: float = (absf(sin(f0 * 2.0)) * 0.6) if anda else (0.5 * sin(respira * PI))
	var patas: Array = []
	var pos: Array = [[1, 7.0, 0.0, true], [-1, 7.0, PI, true], [1, -8.0, PI, false], [-1, -8.0, 0.0, false]]
	var bajo: float = 1e9
	for p: Array in pos:
		var cad: Vector3 = punto(2.9 * float(p[0]), float(p[1]), 15.0)
		var pt: Array = _pata(cad, f0 + float(p[2]), p[3], anda)
		patas.append(pt)
		bajo = minf(bajo, (pt[2] as Vector3).z)
	var sube := ARRIBA * (-bajo + 0.4)
	for k: int in patas.size():
		var pt: Array = patas[k]
		var h: Vector3 = (pt[0] as Vector3) + sube + ARRIBA * rebote * 0.0
		var r: Vector3 = (pt[1] as Vector3) + sube
		var z: Vector3 = (pt[2] as Vector3) + sube
		_cap(l, h, r, 3.3 if pos[k][3] else 3.6, 1.8, pelo, "pata")
		_cap(l, r, z - ARRIBA * 1.2, 1.6, 1.3, pelo, "pata")
		_cap(l, z - ARRIBA * 1.0, z + ARRIBA * 0.3, 1.5, 1.7, oscuro, "pata")
	var c0: Vector3 = ARRIBA * (-bajo + 0.4 + rebote) # elevación del tronco: sigue a las patas apoyadas

	# Tronco: pecho, barril y grupa.
	_eli(l, c0 + punto(0, 6.0, 20.5), ejes(5.4, 6.2, 6.8), pelo, "cuerpo")
	_eli(l, c0 + punto(0, -0.5, 19.5), ejes(5.6, 8.2, 6.4), pelo, "cuerpo")
	_eli(l, c0 + punto(0, -7.5, 19.8), ejes(5.5, 6.0, 6.4), pelo, "cuerpo")
	# Cuello, cabeza y morro.
	var nuca: Vector3 = c0 + punto(0, 11.0, 27.5)
	_cap(l, c0 + punto(0, 7.0, 21.5), nuca, 3.6, 2.5, pelo, "cuerpo")
	var frente_c: Vector3 = nuca + punto(0, 2.0, 2.4)
	var hocico: Vector3 = nuca + punto(0, 7.2, -2.6) + ARRIBA * (0.4 * sin(respira * PI) if not anda else 0.0)
	_cap(l, frente_c, hocico, 2.5, 1.7, pelo, "cabeza")
	_cap(l, hocico - frente * 0.6, hocico + frente * 0.9, 1.8, 1.7, oscuro, "cabeza")
	for lado: int in [1, -1]:
		var oreja: Vector3 = frente_c + diestra * 1.4 * lado - frente * 0.6
		_cap(l, oreja, oreja + ARRIBA * 3.0 + diestra * 0.3 * lado, 0.9, 0.4, pelo, "cabeza")
	if frente.y > 0.0 or frente.x != 0.0:
		var ojo: Vector3 = frente_c + frente * 1.6 + ARRIBA * 0.2
		for lado: int in [1, -1]:
			_mar(l, ojo + diestra * 2.2 * lado, Color8(22, 16, 16))
	# Crines a lo largo del cuello y cola con vaivén.
	_cap(l, frente_c - frente * 0.4 + ARRIBA * 1.2, nuca - frente * 2.0 + ARRIBA * 2.6, 1.0, 1.6, oscuro, "crin")
	_cap(l, nuca - frente * 2.0 + ARRIBA * 2.6, c0 + punto(0, 6.0, 26.6), 1.6, 1.4, oscuro, "crin")
	var vaiven: float = (sin(f0 * 2.0) * 1.6) if anda else (1.2 * sin(respira * PI))
	var raiz: Vector3 = c0 + punto(0, -12.5, 23.0)
	var medio: Vector3 = raiz + punto(vaiven * 0.5, -3.2, -3.0)
	_cap(l, raiz, medio, 1.5, 1.7, oscuro, "crin")
	_cap(l, medio, medio + punto(vaiven, -2.0, -7.0), 1.7, 0.9, oscuro, "crin")

	# Manta del color del jugador bajo la silla, y silla de cuero con estribos.
	_eli(l, c0 + punto(0, -1.5, 24.6), ejes(6.5, 6.4, 1.7), equipo, "manta")
	_eli(l, c0 + punto(0, -1.5, 26.0), ejes(4.2, 4.0, 1.1), cuero, "silla")
	# Riendas: del hocico a las manos del jinete.
	var mano_r: Vector3 = c0 + punto(1.2, 5.0, 31.5)
	_cap(l, hocico - ARRIBA * 0.2, mano_r, 0.35, 0.35, cuero, "rienda")

	# Jinete sentado: tronco recto, piernas colgando a los lados con botas, brazos al frente.
	var cad: Vector3 = c0 + punto(0, -1.5, 27.0)
	var arriba: Vector3 = (ARRIBA * cos(0.10) + frente * sin(0.10)).normalized()
	var cuello: Vector3 = cad + arriba * TORSO
	var tronco := Basis(diestra, arriba.cross(diestra).normalized() * -1.0, arriba)
	for lado: int in [1, -1]:
		var muslo: Vector3 = cad + diestra * 2.4 * lado
		var rod: Vector3 = muslo + punto(3.2 * lado, 4.6, -3.0)
		var tob: Vector3 = rod + punto(0.9 * lado, -1.0, -7.8)
		_cap(l, muslo, rod, 2.5, 2.0, cuero, "pierna")
		_cap(l, rod, tob, 2.0, 1.6, cuero, "bota")
	# Capa corta del color del jugador (cae por la espalda sobre la grupa) y coraza de cuero con ceñidor.
	_cap(l, cuello - frente * 1.0 + ARRIBA * -1.0, cad - frente * 4.6 + ARRIBA * -0.5, 3.2, 3.6, equipo, "capa")
	_tor(l, cad + arriba * 0.2, tronco, [[0.0, 5.0, 4.0], [5.5, 4.6, 3.6], [10.5, 4.9, 3.6], [13.2, 4.4, 3.0]], equipo,
		"coraza")
	_tor(l, cad + arriba * 0.5, tronco, [[0.0, 5.1, 4.1], [1.4, 5.0, 4.0]], hierro, "coraza")
	var hombro: Vector3 = cuello - arriba * 1.6
	var mano_lanza: Vector3 = c0 + punto(-6.2, 4.0, 30.5) + frente * _mano_extra - ARRIBA * (2.0 * _baja_lanza)
	for lado: int in [1, -1]:
		var h: Vector3 = hombro + diestra * HOMBRO * lado
		var mano: Vector3 = mano_r if lado == 1 else mano_lanza
		var codo: Vector3 = (h + mano) * 0.5 + punto(1.4 * lado, -1.0, -2.2)
		_cap(l, h, codo, 2.0, 1.7, cuero, "manga")
		_cap(l, codo, mano, 1.6, 1.4, cuero, "manga")
		_cap(l, mano, mano, 1.5, 1.5, piel, "mano")
	# Arma de mano, enlazada con la articulación para que no flote al cambiar de dirección o atacar.
	var t: float = 0.21 + _baja_lanza * 1.24 # inclinación: de casi vertical (algo al frente) a horizontal
	var dir: Vector3 = ARRIBA * cos(t) + frente * sin(t)
	_dibujar_arma(l, mano_lanza, dir, madera, hierro)

	# Cabeza: casco de hierro con ceñidor, la cara asomando bajo el borde.
	var cab: Vector3 = cuello + arriba * 4.6 + frente * 0.5
	_eli(l, cab + frente * 1.9 - ARRIBA * 1.0, ejes(2.8, 2.6, 2.8), piel, "cara")
	_dibujar_casco(l, cab, cuero, hierro)
	if frente.y > 0.1:
		var o: Vector3 = cab + frente * 4.4 + ARRIBA * -1.2
		for lado: int in [1, -1]:
			_mar(l, o + diestra * 1.7 * lado, Color8(40, 31, 29))
	if frente.y > 0.1:
		# Barra de la nariz del casco, solo visible de frente.
		_cap(l, cab + frente * 3.6 + ARRIBA * 2.2, cab + frente * 4.2 - ARRIBA * 1.2, 0.5, 0.5, hierro, "casco")


func _dibujar_arma(l: Lienzo, mano: Vector3, dir: Vector3, madera: int, hierro: int) -> void:
	var cola: Vector3 = mano - dir * 9.2
	var punta: Vector3 = mano + dir * 14.3
	if _suelta:
		cola = punto(-5.0, -10.0, 1.0)
		punta = punto(-5.0, 12.0, 1.0)
	_cap(l, cola, punta, 0.55, 0.55, madera, "lanza")
	_cap(l, punta, punta + (dir if not _suelta else frente) * 4.8, 1.1, 0.2, hierro, "lanza")


func _dibujar_casco(l: Lienzo, cab: Vector3, cuero: int, hierro: int) -> void:
	_eli(l, cab - frente * 0.2 + ARRIBA * 1.6, ejes(3.9, 3.9, 3.5), hierro, "casco")
	_cap(l, cab + diestra * -3.4 + ARRIBA * 0.2, cab + diestra * 3.4 + ARRIBA * 0.2, 0.9, 0.9, cuero, "casco")
