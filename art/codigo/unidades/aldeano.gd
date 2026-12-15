extends "res://art/codigo/lib/unidad.gd"
## Aldeano (017): campesino sin capa ni capucha. Jubón del color del jugador, camisa clara, calzón pardo, gorro de paja
## y cinturón. Quieto, andando y andando con carga (comida, madera, oro, piedra). Mismo esqueleto que el explorador.
## Las rampas se comparten entre piezas para no pasar de 32 colores entre todas las hojas.

const ANDAR := 6
const PAJA := [Color8(92, 62, 30), Color8(150, 106, 48), Color8(204, 160, 84), Color8(236, 200, 124)]
const CUERO := [Color8(46, 29, 21), Color8(78, 49, 31), Color8(112, 73, 45)]
const CAMISA := [Color8(150, 128, 92), Color8(200, 180, 136), Color8(232, 218, 178)]
const BASE := {"gorro": 8, "cara": 5, "jubon": 20, "manga": 6, "calzon": 10, "cinto": 4}
const HOJAS := {
	"unit/villager_idle": {"fotogramas": 2, "fps": 2.0, "bucle": true, "carga": ""},
	"unit/villager_walk": {"fotogramas": ANDAR, "fps": 10.0, "bucle": true, "carga": ""},
	"unit/villager_walk_food": {"fotogramas": ANDAR, "fps": 10.0, "bucle": true, "carga": "food"},
	"unit/villager_walk_wood": {"fotogramas": ANDAR, "fps": 10.0, "bucle": true, "carga": "wood"},
	"unit/villager_walk_gold": {"fotogramas": ANDAR, "fps": 10.0, "bucle": true, "carga": "gold"},
	"unit/villager_walk_stone": {"fotogramas": ANDAR, "fps": 10.0, "bucle": true, "carga": "stone"},
}
const PIEZAS_CARGA := {
	"food": {"cesta": 14, "bayas": 4},
	"wood": {"troncos": 20},
	"gold": {"saco": 14, "oro": 4},
	"stone": {"piedra": 18},
}


func hojas() -> Dictionary:
	var r := {}
	for clave: String in HOJAS:
		var h: Dictionary = HOJAS[clave].duplicate()
		var piezas: Dictionary = BASE.duplicate()
		piezas.merge(PIEZAS_CARGA.get(h["carga"], {}))
		h["piezas"] = piezas
		h.erase("carga")
		r[clave] = h
	return r


func fotograma(clave: String, d: int, i: int) -> Lienzo:
	orientar(d)
	var l := Lienzo.new(TAMANO.x, TAMANO.y, ANCLA)
	l.escala = 0.9
	var anda: bool = clave.contains("walk")
	var carga: String = HOJAS[clave]["carga"]
	var fase: float = float(i) / HOJAS[clave]["fotogramas"]
	var e: Dictionary = andar(fase, 0.46 if carga != "" else 0.50) if anda else reposo(float(i))
	# Con oro o piedra va en brazos: los dos brazos al frente, sujetando el bulto contra el pecho.
	if carga == "gold" or carga == "stone":
		for lado: int in [1, -1]:
			e["brazo"][lado] = brazo(e, lado, 0.95, 1.05, -0.28)
	# Con madera sujeta el haz con una mano por encima del hombro.
	elif carga == "wood":
		e["brazo"][1] = brazo(e, 1, -0.25, 1.6, 0.30)
	_vestir(l, e, fase if anda else 0.0, carga)
	return l


func _vestir(l: Lienzo, e: Dictionary, fase: float, carga: String) -> void:
	var equipo: int = l.material_equipo()
	var calzon: int = l.material([Color8(54, 40, 30), Color8(84, 62, 44), Color8(116, 88, 62)])
	var cuero: int = l.material(CUERO)
	var piel: int = l.material([Color8(140, 84, 54), Color8(198, 132, 88), Color8(234, 176, 126)])
	var camisa: int = l.material(CAMISA)
	var paja: int = l.material(PAJA)
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var cuello: Vector3 = e["cuello"]
	var tronco := Basis(diestra, arriba.cross(diestra).normalized() * -1.0, arriba)

	for lado: int in [1, -1]:
		var p: Array = e["pierna"][lado]
		var g: String = "pierna%d" % lado
		l.capsula(p[0], p[1], 2.7, 2.1, calzon, g)
		l.capsula(p[1], p[2], 2.0, 1.6, calzon, g)
		l.capsula(p[2], p[3], 1.7, 1.4, cuero, g)
		var b: Array = e["brazo"][lado]
		g = "brazo%d" % lado
		l.capsula(b[0], b[1], 2.1, 1.7, camisa, "manga")
		l.capsula(b[1], b[2], 1.6, 1.3, camisa, "manga")
		l.capsula(b[2], b[2], 1.5, 1.5, piel, g)

	# Calzón corto bajo el jubón, que llega a medio muslo y lleva cinturón.
	l.torno(cadera - arriba * 3.4, tronco, [[0.0, 5.4, 4.4], [3.4, 4.9, 3.8]], calzon, "calzon")
	l.torno(cadera - arriba * 0.6, tronco, [[0.0, 5.0, 3.9], [7.0, 4.6, 3.4], [11.6, 4.8, 3.3], [17.4, 4.4, 3.0]],
		equipo, "jubon")
	l.torno(cadera + arriba * 0.9, tronco, [[0.0, 5.1, 4.0], [1.4, 5.0, 3.9]], cuero, "cinto")

	# Carga: a la espalda (comida, madera) o en brazos (oro, piedra).
	var bote: float = absf(sin(TAU * fase)) * 0.5
	match carga:
		"food":
			_cesta(l, cuello - frente * 6.0 - arriba * (8.0 + bote), arriba)
		"wood":
			_troncos(l, cuello - frente * 5.2 - arriba * (9.6 + bote), arriba)
		"gold":
			_saco(l, cuello + frente * 5.8 - arriba * (7.0 - bote))
		"stone":
			_piedra(l, cuello + frente * 5.8 - arriba * (7.4 - bote))

	# Cabeza: pelo y gorro de paja; la cara se ve por delante.
	var c: Vector3 = e["cabeza"]
	l.elipsoide(c - frente * 0.9, ejes(3.9, 3.9, 4.4), cuero, "gorro")
	l.elipsoide(c + frente * 1.7 - ARRIBA * 0.5, ejes(2.9, 2.7, 3.1), piel, "cara")
	l.elipsoide(c - frente * 0.3 + ARRIBA * 2.2, ejes(4.2, 4.2, 2.4), paja, "gorro")
	if frente.y > 0.1:
		for lado: int in [1, -1]:
			l.marca(c + frente * 4.2 + diestra * 1.7 * lado - ARRIBA * 0.3, Color8(40, 31, 29))


func _cesta(l: Lienzo, centro: Vector3, arriba: Vector3) -> void:
	var mimbre: int = l.material(PAJA)
	var baya: int = l.material([Color8(112, 24, 40), Color8(196, 36, 56), Color8(244, 96, 96)])
	l.torno(centro - arriba * 4.0, Basis(diestra, frente, arriba), [[0.0, 4.2, 4.2], [3.4, 5.6, 5.6], [7.2, 6.0, 6.0]],
		mimbre, "cesta")
	l.elipsoide(centro + arriba * 3.6, ejes(5.0, 5.0, 2.6), baya, "bayas")


func _troncos(l: Lienzo, centro: Vector3, arriba: Vector3) -> void:
	var corteza: int = l.material(CUERO)
	var corte: int = l.material(CAMISA)
	# Tres leños en pirámide con el eje al frente: de lado se ve su largo y por detrás el corte claro.
	var largo: Vector3 = frente * 6.5
	for s: Array in [[-2.4, -1.6], [2.4, -1.6], [0.0, 1.9]]:
		var b: Vector3 = centro + diestra * s[0] + arriba * s[1]
		l.capsula(b - largo, b + largo, 2.3, 2.3, corteza, "troncos")
		l.elipsoide(b - largo, Basis(diestra * 1.9, frente * 0.6, arriba * 1.9), corte, "troncos")


func _saco(l: Lienzo, centro: Vector3) -> void:
	var tela: int = l.material(PAJA)
	var oro: int = l.material([Color8(150, 98, 10), Color8(222, 164, 24), Color8(255, 226, 96)])
	l.elipsoide(centro, ejes(5.6, 4.0, 4.8), tela, "saco")
	l.elipsoide(centro + ARRIBA * 4.6, ejes(3.2, 2.6, 1.8), tela, "saco")
	for k: int in [-1, 0, 1]:
		l.elipsoide(centro + ARRIBA * 5.8 + diestra * 2.0 * k, ejes(1.8, 1.8, 1.5), oro, "oro")


func _piedra(l: Lienzo, centro: Vector3) -> void:
	var roca: int = l.material([Color8(64, 66, 72), Color8(106, 108, 112), Color8(150, 152, 152), Color8(190, 190, 184)])
	l.caja(centro, Basis(diestra * 5.2, frente * 4.0, ARRIBA * 4.2), roca, "piedra")
	l.caja(centro + ARRIBA * 3.4 + diestra * 1.4, Basis(diestra * 3.0, frente * 2.6, ARRIBA * 2.0), roca, "piedra")
