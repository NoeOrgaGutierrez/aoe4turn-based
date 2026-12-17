extends "res://art/codigo/lib/unidad.gd"
## Arquero (#221, parte 2): tropa a distancia, ligera. Capucha verde, jubón corto del color del jugador sobre camisa de
## cuero, calzas pardas, botas, carcaj a la espalda con plumas y un arco largo de madera en la mano. Quieto y andando;
## mismo esqueleto y proporciones que el lancero (más delgado: sin hombreras ni casco). Fija el diseño y la paleta.

const PIEZAS := {"capucha": 12, "cara": 5, "jubon": 14, "manga": 6, "calza": 10, "cinto": 4, "arco": 10, "carcaj": 6}
const HOJAS := {
	"unit/archer_idle": {"fotogramas": 2, "fps": 2.0, "bucle": true, "piezas": PIEZAS},
	"unit/archer_walk": {"fotogramas": 6, "fps": 10.0, "bucle": true, "piezas": PIEZAS},
	# Disparo (#221, parte 3): tensa, suelta y recoge; se ve entero una vez por flecha. Muerte: cae hacia atrás y queda
	# tumbado (sin piezas mínimas: al tumbarse la figura cambia mucho de altura).
	"unit/archer_attack": {"fotogramas": 4, "fps": 8.0, "bucle": false, "piezas": PIEZAS, "vaiven": 10},
	"unit/archer_die": {"fotogramas": 5, "fps": 8.0, "bucle": false, "vaiven": 60},
}
## Disparo: por fotograma [ángulo y codo del brazo del arco, ángulo y codo del brazo de la cuerda, separación del codo
## de la cuerda, inclinación del tronco, cuánto se estira la cuerda (px), con flecha].
const DISPARO := [
	[1.45, 0.10, 1.30, -2.50, 0.55, -0.02, 4.0, true],
	[1.52, 0.04, 1.50, -3.35, 0.75, -0.06, 8.5, true],
	[1.52, 0.04, 1.30, -2.30, 0.95, -0.02, 0.0, false],
	[1.20, 0.25, 0.90, 0.60, 0.40, 0.02, 0.0, false],
]
## Caída: ángulo del cuerpo (0 de pie, 1,5 tumbado).
const CAIDA := [0.0, 0.40, 0.7, 1.35, 1.52]
## Dibujos para la interfaz: icono del indicador de producción (con color de equipo), icono del botón y retrato. Estos
## dos con el jubón azul fijo porque la interfaz no tiñe. Miran de frente.
const VISTAS := {
	"icon/archer": {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 21), "escala": 0.54, "equipo": true},
	"ui/archer": {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 21), "escala": 0.54, "equipo": false},
	"ui/portrait_archer": {"tamano": Vector2i(48, 48), "ancla": Vector2(24, 82), "escala": 2.0, "equipo": false,
		"busto": true},
}
const AZUL := [Color8(24, 52, 130), Color8(36, 92, 200), Color8(88, 150, 240)]
var _fijo := false
var _busto := false
var _alto := 13.0 # semialtura del arco: más corto en los iconos para que quepa en su casilla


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
	l.escala = 0.9
	if clave.ends_with("attack"):
		return _disparar(l, i)
	if clave.ends_with("die"):
		return _caer(l, i)
	var anda: bool = clave.ends_with("walk")
	var fase: float = float(i) / HOJAS[clave]["fotogramas"]
	var e: Dictionary = andar(fase, 0.46) if anda else reposo(float(i))
	# El arco va en la mano más alejada de la cabeza en pantalla (con la pose en reposo, para no cambiar de mano).
	var ref: Dictionary = reposo(0.0)
	var lado: int = -1 if absf(brazo(ref, 1, 0.5, 0.75, 0.55)[2].x - ref["cabeza"].x) < 6.0 else 1
	var ang: float = 0.45 - (sin(TAU * fase) * 0.16 if anda else 0.0)
	e["brazo"][lado] = brazo(e, lado, ang, 0.75, 0.55)
	_vestir(l, e, lado)
	return l


## Mano del arco: la más alejada de la cabeza en pantalla (con la pose en reposo, para no cambiar de mano).
func _lado_arco() -> int:
	var ref: Dictionary = reposo(0.0)
	return -1 if absf(brazo(ref, 1, 0.5, 0.75, 0.55)[2].x - ref["cabeza"].x) < 6.0 else 1


func _disparar(l: Lienzo, i: int) -> Lienzo:
	var f: Array = DISPARO[i]
	var lado: int = _lado_arco()
	# Postura de tirador: pies abiertos, pierna de atrás estirada y la de delante algo flexionada.
	var base := {
		1: {"muslo": 0.30 * lado, "rodilla": 0.30 if lado == 1 else 0.06, "brazo": 0.0, "codo": 0.0},
		-1: {"muslo": -0.30 * lado, "rodilla": 0.06 if lado == 1 else 0.30, "brazo": 0.0, "codo": 0.0},
	}
	var e: Dictionary = _montar(base, f[5], 0.0)
	e["brazo"][lado] = brazo(e, lado, f[0], f[1], 0.10)
	e["brazo"][-lado] = brazo(e, -lado, f[2], f[3], f[4])
	_vestir(l, e, lado, f[6], f[7])
	return l


func _caer(l: Lienzo, i: int) -> Lienzo:
	var a: float = CAIDA[i]
	var lado: int = _lado_arco()
	# Cae hacia atrás: gira todo el cuerpo alrededor de los pies; las rodillas ceden y los brazos se sueltan.
	var rot := Basis(diestra, a)
	if (rot * ARRIBA).dot(frente) > 0.0:
		rot = Basis(diestra, -a)
	var k: float = minf(a / 0.9, 1.0)
	var base := {
		1: {"muslo": 0.04 + 0.35 * k, "rodilla": 0.04 + 0.7 * k, "brazo": 0.05 + 0.5 * k, "codo": 0.25 + 0.2 * k},
		-1: {"muslo": -0.04 + 0.1 * k, "rodilla": 0.02 + 0.5 * k, "brazo": -0.02 + 0.3 * k, "codo": 0.25 + 0.3 * k},
	}
	var e: Dictionary = _girar(_montar(base, 0.02 - 0.1 * k, 0.0), rot, ARRIBA * (4.0 * sin(a)) + frente * (18.0 * sin(a)))
	# El arco se suelta y cae con él: queda en el suelo junto al cuerpo.
	_vestir(l, e, lado, 0.0, false, a > 0.0)
	return l


## Gira el esqueleto con `rot` (alrededor de los pies) y lo sube `sube`; `columna` es una dirección y solo gira.
func _girar(v: Variant, rot: Basis, sube: Vector3, clave: String = "") -> Variant:
	if v is Vector3:
		return rot * (v as Vector3) if clave == "columna" else rot * (v as Vector3) + sube
	if v is Array:
		var r: Array = []
		for x: Variant in v:
			r.append(_girar(x, rot, sube, clave))
		return r
	var d := {}
	for k: Variant in v:
		d[k] = _girar(v[k], rot, sube, String(k) if k is String else clave)
	return d


func _vista(clave: String) -> Lienzo:
	var v: Dictionary = VISTAS[clave]
	orientar(7)
	var t: Vector2i = v["tamano"]
	var l := Lienzo.new(t.x, t.y, v["ancla"])
	l.escala = 0.9 * float(v["escala"])
	_fijo = not v["equipo"]
	_busto = v.get("busto", false)
	_alto = 10.0
	_vestir(l, reposo(0.0), 1)
	_fijo = false
	_busto = false
	_alto = 13.0
	return l


## `tira`: cuánto se estira la cuerda hacia la mano de atrás (px, 0 = recta); `flecha`: lleva una flecha en la cuerda;
## `suelto`: el arco no está en la mano (muerto): yace en el suelo.
func _vestir(l: Lienzo, e: Dictionary, lado_arco: int, tira: float = 0.0, flecha: bool = false, suelto: bool = false) -> void:
	var equipo: int = l.material(AZUL) if _fijo else l.material_equipo()
	var cuero: int = l.material([Color8(46, 29, 21), Color8(78, 49, 31), Color8(112, 73, 45)])
	var calza: int = l.material([Color8(40, 31, 29), Color8(62, 48, 42), Color8(86, 68, 56)])
	var piel: int = l.material([Color8(140, 84, 54), Color8(198, 132, 88), Color8(234, 176, 126)])
	var verde: int = l.material([Color8(28, 58, 34), Color8(48, 100, 52), Color8(82, 146, 72)])
	var madera: int = l.material([Color8(96, 62, 32), Color8(150, 102, 56), Color8(192, 142, 84)], false, true)
	var cuerda: int = l.material([Color8(150, 146, 128), Color8(206, 202, 184), Color8(236, 232, 214)])
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var cuello: Vector3 = e["cuello"]
	var tronco := Basis(diestra, arriba.cross(diestra).normalized() * -1.0, arriba)

	# Carcaj a la espalda (detrás del tronco), con las plumas de las flechas asomando sobre el hombro.
	if not _busto:
		var base: Vector3 = cadera + arriba * 5.0 - frente * 5.2 + diestra * 1.2
		var tope: Vector3 = cuello - frente * 4.6 + diestra * 2.0
		l.capsula(base, tope, 2.1, 2.1, cuero, "carcaj")
		l.capsula(tope, tope + arriba * 4.5 + diestra * 0.6, 1.2, 1.0, verde, "carcaj")

	for lado: int in [1, -1]:
		var p: Array = e["pierna"][lado]
		var g: String = "pierna%d" % lado
		l.capsula(p[0], p[1], 2.5, 2.0, calza, "calza")
		l.capsula(p[1], p[2], 1.9, 1.5, calza, "calza")
		l.capsula(p[2], p[3], 1.8, 1.5, cuero, g)
		var b: Array = e["brazo"][lado]
		g = "brazo%d" % lado
		l.capsula(b[0], b[1], 2.0, 1.7, cuero, "manga")
		l.capsula(b[1], b[2], 1.6, 1.4, cuero, "manga")
		l.capsula(b[2], b[2], 1.5, 1.5, piel, g)

	# Jubón corto del color del jugador sobre la camisa de cuero, y cinturón.
	l.torno(cadera - arriba * 2.4, tronco, [[0.0, 5.2, 4.2], [2.6, 4.9, 3.9]], cuero, "cinto")
	l.torno(cadera + arriba * 0.2, tronco, [[0.0, 5.0, 4.0], [5.5, 4.6, 3.5], [10.5, 4.9, 3.4], [15.6, 4.5, 3.0]],
		equipo, "jubon")
	l.torno(cadera + arriba * 0.9, tronco, [[0.0, 5.1, 4.1], [1.3, 5.0, 4.0]], cuero, "cinto")

	# Cabeza: capucha verde con la cara asomando; la punta de la capucha cae por detrás.
	var c: Vector3 = e["cabeza"]
	if _busto:
		c += ARRIBA * 2.4 + frente * 0.8
	l.elipsoide(c + frente * 1.9 - ARRIBA * 1.0, ejes(2.8, 2.6, 2.8), piel, "cara")
	l.elipsoide(c - frente * 1.0 + ARRIBA * 2.3, ejes(4.5, 4.5, 3.5), verde, "capucha")
	l.capsula(c - frente * 3.0 + ARRIBA * 3.6, c - frente * 5.6 + ARRIBA * 1.0, 1.5, 0.8, verde, "capucha")
	if frente.y > 0.1:
		var ojo: Vector3 = c + frente * (3.6 if _busto else 4.4) + ARRIBA * -1.2
		for lado: int in [1, -1]:
			l.marca(ojo + diestra * 1.7 * lado, Color8(40, 31, 29))

	# Arco largo: arco de madera curvado hacia delante, agarrado por el centro, con la cuerda tensa detrás.
	if _busto:
		return
	var mano: Vector3 = e["brazo"][lado_arco][2]
	var vientre: Vector3 = (frente + diestra * float(lado_arco) * 0.8).normalized() * 3.4
	var eje := ARRIBA
	var agarre: Vector3
	if suelto:
		# Caído: tumbado en el suelo, de lado respecto a la caída, junto a la mano.
		eje = diestra
		agarre = Vector3(mano.x, mano.y, 1.2) + diestra * float(lado_arco) * 1.0
		vientre = frente * -1.6
	else:
		agarre = l.encajar(Vector3(mano.x, mano.y, maxf(mano.z, _alto + 2.0)))
	var punta_a: Vector3 = agarre + eje * _alto - vientre * 0.4
	var punta_b: Vector3 = agarre - eje * _alto - vientre * 0.4
	l.capsula(agarre, agarre + eje * (_alto * 0.5) + vientre, 1.1, 1.0, madera, "arco")
	l.capsula(agarre, agarre - eje * (_alto * 0.5) + vientre, 1.1, 1.0, madera, "arco")
	l.capsula(agarre + eje * (_alto * 0.5) + vientre, punta_a, 1.0, 0.7, madera, "arco")
	l.capsula(agarre - eje * (_alto * 0.5) + vientre, punta_b, 1.0, 0.7, madera, "arco")
	if tira > 0.0 and not suelto:
		# Cuerda tirada hasta la mano de atrás (con la flecha puesta, si la lleva).
		var atras: Vector3 = e["brazo"][-lado_arco][2]
		var nudo: Vector3 = (punta_a + punta_b) * 0.5 - frente * tira
		nudo = nudo.lerp(atras, 0.5)
		l.capsula(punta_a, nudo, 0.35, 0.35, cuerda, "cuerda")
		l.capsula(nudo, punta_b, 0.35, 0.35, cuerda, "cuerda")
		if flecha:
			var punta: Vector3 = agarre + frente * 5.0
			l.capsula(nudo, punta, 0.55, 0.55, madera, "flecha")
			l.capsula(punta, punta + frente * 3.0, 1.0, 0.2, cuerda, "flecha")
	else:
		l.capsula(punta_a, punta_b, 0.35, 0.35, cuerda, "cuerda")
