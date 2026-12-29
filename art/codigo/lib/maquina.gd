extends "res://art/codigo/lib/unidad.gd"
## Base de las máquinas (cañón, artillería, tanque, caza): lienzo mayor que el de una persona (96×80, ancla en el
## suelo bajo la máquina), ruedas, placas y prismas, y tripulación a pie con el esqueleto de `unidad.gd`.
##
## La máquina concreta implementa `_id()`, `_materiales()` y `_dibujar()`; las hojas, los iconos y los retratos salen de
## aquí. Todo se describe en un marco propio: `P(a, b, c)` = a la derecha, al frente y arriba del centro de la máquina.

const Polvora := preload("res://art/codigo/lib/polvora.gd")
const MAQUINA := Vector2i(96, 80)
const MAQUINA_ANCLA := Vector2i(48, 62)
const AZUL := [Color8(24, 52, 130), Color8(36, 92, 200), Color8(88, 150, 240)]
const PIEL := [Color8(140, 84, 54), Color8(198, 132, 88), Color8(234, 176, 126)]
const BRUNO := [Color8(46, 29, 21), Color8(78, 49, 31), Color8(112, 73, 45), Color8(150, 102, 56)]
const OSCURO := [Color8(40, 31, 29), Color8(62, 48, 42), Color8(86, 68, 56)]
const HIERRO := [Color8(64, 66, 72), Color8(106, 108, 112), Color8(150, 152, 152), Color8(190, 190, 184)]
## Caída de un tripulante: ángulo del cuerpo (0 de pie, 1,5 tumbado).
const CAIDA := [0.0, 0.40, 0.90, 1.35, 1.52]

var _fijo := false # azul fijo de la interfaz en vez del color de equipo
var _icono := false # dibujo pequeño de interfaz: sin detalles menores
var _retrato := false
var _off := Vector3.ZERO # desplazamiento de toda la máquina (retroceso, sacudida)


# ---- a implementar por cada máquina ----

func _id() -> String:
	return ""


## Píxeles mínimos de cada pieza en la mejor dirección; la validación avisa si una desaparece.
func _piezas() -> Dictionary:
	return {}


## Una máquina en el aire (caza): puede tener su sombra suelta y los pies lejos del ancla.
func _vuelo() -> bool:
	return false


## Cuánto puede cambiar la altura de la silueta entre fotogramas al estar quieta o avanzar.
func _vaiven() -> int:
	return 5


func _materiales(_l: Lienzo) -> Dictionary:
	return {}


## Dibuja el fotograma `i` de `anim`: "idle", "walk", "attack", "die" o "vista" (icono y retrato). Ya está orientada.
func _dibujar(_l: Lienzo, _m: Dictionary, _anim: String, _i: int) -> void:
	pass


## Dirección con la que se ven los iconos y el retrato (6: de tres cuartos, hacia la derecha).
func _vista_dir() -> int:
	return 6


## Escala del icono y del retrato (el tamaño de la máquina cambia mucho de una a otra).
func _vista_escala() -> Vector2:
	return Vector2(0.42, 0.8)


# ---- hojas ----

func _vistas() -> Dictionary:
	var id: String = _id()
	var e: Vector2 = _vista_escala()
	return {
		"icon/" + id: {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 18), "escala": e.x, "equipo": true},
		"ui/" + id: {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 18), "escala": e.x, "equipo": false},
		"ui/portrait_" + id: {"tamano": Vector2i(48, 48), "ancla": Vector2(24, 34), "escala": e.y, "equipo": false},
	}


func hojas() -> Dictionary:
	var id: String = _id()
	var p: Dictionary = _piezas()
	var r := {
		"unit/%s_idle" % id: {"fotogramas": 2, "fps": 2.0, "bucle": true, "piezas": p, "vaiven": _vaiven()},
		"unit/%s_walk" % id: {"fotogramas": 6, "fps": 10.0, "bucle": true, "piezas": p, "vaiven": _vaiven()},
		"unit/%s_attack" % id: {"fotogramas": 4, "fps": 8.0, "bucle": false, "piezas": p, "vaiven": 40},
		"unit/%s_die" % id: {"fotogramas": 5, "fps": 8.0, "bucle": false, "vaiven": 60},
	}
	for clave: String in r:
		r[clave]["tamano"] = MAQUINA
		r[clave]["ancla"] = MAQUINA_ANCLA
	var v: Dictionary = _vistas()
	for clave: String in v:
		r[clave] = {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": v[clave]["tamano"],
			"ancla": Vector2i(v[clave]["tamano"] / 2)}
	if _vuelo():
		for clave: String in r:
			r[clave]["vuelo"] = true
	return r


func fotograma(clave: String, d: int, i: int) -> Lienzo:
	if clave.begins_with("icon/") or clave.begins_with("ui/"):
		return _vista(clave)
	orientar(d)
	_off = Vector3.ZERO
	var l := Lienzo.new(MAQUINA.x, MAQUINA.y, Vector2(MAQUINA_ANCLA))
	var anim: String = clave.get_slice("_", clave.get_slice_count("_") - 1)
	_dibujar(l, _materiales(l), anim, i)
	return l


func _vista(clave: String) -> Lienzo:
	var v: Dictionary = _vistas()[clave]
	orientar(_vista_dir())
	_off = Vector3.ZERO
	var t: Vector2i = v["tamano"]
	var l := Lienzo.new(t.x, t.y, v["ancla"])
	l.escala = v["escala"]
	_fijo = not v["equipo"]
	_icono = true
	_retrato = clave.contains("portrait")
	_dibujar(l, _materiales(l), "vista", 0)
	_fijo = false
	_icono = false
	_retrato = false
	return l


## Material de color de equipo (o el azul fijo de la interfaz).
func _equipo(l: Lienzo) -> int:
	return l.material(AZUL) if _fijo else l.material_equipo()


# ---- geometría ----

## Punto de la máquina: `a` a su derecha, `b` al frente, `c` arriba (más el desplazamiento de toda ella).
func P(a: float, b: float, c: float) -> Vector3:
	return diestra * a + frente * b + ARRIBA * c + _off


## Dirección (sin desplazamiento) en el marco de la máquina.
func V(a: float, b: float, c: float) -> Vector3:
	return diestra * a + frente * b + ARRIBA * c


## Placa vertical: el contorno `pts` (Vector2 de b, altura) extruido del lado `a0` al lado `a1`.
func placa(l: Lienzo, pts: Array, a0: float, a1: float, mat: int, grupo: String) -> void:
	var n: int = pts.size()
	var A: Array = []
	var B: Array = []
	for q: Vector2 in pts:
		A.append(P(a0, q.x, q.y))
		B.append(P(a1, q.x, q.y))
	l.cara(A, mat, grupo)
	l.cara(B, mat, grupo)
	for k in n:
		var j: int = (k + 1) % n
		l.cara([A[k], A[j], B[j], B[k]], mat, grupo)


## Prisma entre dos polígonos de igual número de puntos (a, b) a las alturas `z0` y `z1`; el de arriba puede ser menor
## (cascos con la proa en pendiente, torretas).
func prisma(l: Lienzo, abajo: Array, z0: float, arriba: Array, z1: float, mat: int, grupo: String) -> void:
	var n: int = abajo.size()
	var A: Array = abajo.map(func(q: Vector2) -> Vector3: return P(q.x, q.y, z0))
	var B: Array = arriba.map(func(q: Vector2) -> Vector3: return P(q.x, q.y, z1))
	l.cara(B, mat, grupo)
	for k in n:
		var j: int = (k + 1) % n
		l.cara([A[k], A[j], B[j], B[k]], mat, grupo)


## Rueda de eje `diestra` con centro `c`: llanta, radios y buje. `giro` (radianes) hace girar los radios.
func rueda(l: Lienzo, c: Vector3, radio: float, ancho: float, giro: float, m: Dictionary, radios: int = 8,
		grupo: String = "rueda") -> void:
	var plano := Basis(frente, ARRIBA, diestra)
	var base: Vector3 = c - diestra * ancho * 0.5
	l.torno(base, plano, [[0.0, radio, radio], [ancho, radio, radio]], m["llanta"], grupo, 20)
	for cara: float in [0.0, ancho]:
		l.torno(base + diestra * cara, plano, [[0.0, radio, radio], [0.05, radio - 2.0, radio - 2.0]], m["llanta"], grupo, 20)
	for k in radios:
		var a: float = giro + TAU * k / radios
		var fuera: Vector3 = c + (frente * cos(a) + ARRIBA * sin(a)) * (radio - 1.2)
		l.capsula(c, fuera, 0.95, 0.8, m["radio"], grupo + "_radio")
	l.elipsoide(c, Basis(frente * 2.5, ARRIBA * 2.5, diestra * (ancho * 0.5 + 0.9)), m["buje"], grupo + "_buje")


# ---- tripulación ----

## Mueve el esqueleto `v`: lo escala `k` desde los pies, lo gira `rot` alrededor de ellos y lo sube `sube`; `columna`
## es una dirección y solo gira.
func _mover(v: Variant, rot: Basis, k: float, sube: Vector3, clave: String = "") -> Variant:
	if v is Vector3:
		return rot * (v as Vector3) if clave == "columna" else rot * ((v as Vector3) * k) + sube
	if v is Array:
		var r: Array = []
		for x: Variant in v:
			r.append(_mover(x, rot, k, sube, clave))
		return r
	var d := {}
	for key: Variant in v:
		d[key] = _mover(v[key], rot, k, sube, String(key) if key is String else clave)
	return d


## Materiales de un tripulante: "casaca" (equipo), "calzon", "piel", "bota", "sombrero".
func tripulante(l: Lienzo, e: Dictionary, m: Dictionary, sombrero: String, k: float) -> void:
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var tronco := Basis(diestra, arriba.cross(diestra).normalized() * -1.0, arriba)
	for lado: int in [1, -1]:
		var p: Array = e["pierna"][lado]
		l.capsula(p[0], p[1], 2.7 * k, 2.1 * k, m["calzon"], "calzon")
		l.capsula(p[1], p[2], 2.0 * k, 1.6 * k, m["calzon"], "calzon")
		l.capsula(p[2], p[3], 1.8 * k, 1.5 * k, m["bota"], "bota%d" % lado)
		var b: Array = e["brazo"][lado]
		l.capsula(b[0], b[1], 2.2 * k, 1.8 * k, m["casaca"], "manga")
		l.capsula(b[1], b[2], 1.7 * k, 1.4 * k, m["casaca"], "manga")
		l.capsula(b[2], b[2], 1.5 * k, 1.5 * k, m["piel"], "mano")
	var sc := Basis(tronco.x * k, tronco.y * k, tronco.z * k)
	l.torno(cadera - arriba * 0.6 * k, sc, [[-3.6, 6.0, 4.6], [0.0, 5.3, 4.2], [7.0, 4.9, 3.7], [11.8, 5.2, 3.6],
		[16.6, 4.4, 3.0], [18.4, 2.8, 2.6]], m["casaca"], "casaca")
	l.torno(cadera + arriba * 0.9 * k, sc, [[0.0, 5.4, 4.3], [1.4, 5.3, 4.2]], m["bota"], "cinto")
	var c: Vector3 = e["cabeza"]
	l.elipsoide(c + frente * 1.7 * k - ARRIBA * 1.2 * k, ejes(2.9 * k, 2.7 * k, 3.0 * k), m["piel"], "cara")
	if sombrero == "tricornio":
		l.torno(c + ARRIBA * 1.2 * k, Basis(diestra, frente, ARRIBA), [[0.0, 4.6 * k, 4.6 * k], [0.8 * k, 4.6 * k, 4.6 * k],
			[1.0 * k, 3.0 * k, 3.0 * k], [3.2 * k, 3.0 * k, 3.0 * k]], m["sombrero"], "sombrero")
	else:
		l.elipsoide(c + ARRIBA * 0.5 * k - frente * 0.3 * k, ejes(3.8 * k, 3.9 * k, 3.2 * k), m["sombrero"], "sombrero")
		l.elipsoide(c + frente * 3.2 * k - ARRIBA * 0.8 * k, ejes(2.4 * k, 1.5 * k, 0.6 * k), m["sombrero"], "sombrero")
