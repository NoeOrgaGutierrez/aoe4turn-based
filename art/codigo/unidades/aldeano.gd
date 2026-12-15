extends "res://art/codigo/lib/unidad.gd"
## Aldeano (017): campesino sin capa ni capucha. Jubón del color del jugador, camisa clara, calzón pardo, gorro de paja
## y cinturón. Quieto, andando y andando con carga (comida, madera, oro, piedra). Mismo esqueleto que el explorador.
## Las rampas se comparten entre piezas para no pasar de 32 colores entre todas las hojas.

const ANDAR := 6
var _fijo := false # jubón azul fijo, para la interfaz
var _ojos := 1 # píxeles de alto de cada ojo
var _busto := false # cabeza más alta y gorro echado atrás, para que se vea la cara de frente
const PAJA := [Color8(92, 62, 30), Color8(150, 106, 48), Color8(204, 160, 84), Color8(236, 200, 124)]
const CUERO := [Color8(46, 29, 21), Color8(78, 49, 31), Color8(112, 73, 45)]
const ROCA := [Color8(64, 66, 72), Color8(106, 108, 112), Color8(150, 152, 152), Color8(190, 190, 184)]
const CAMISA := [Color8(150, 128, 92), Color8(200, 180, 136), Color8(232, 218, 178)]
const BASE := {"gorro": 8, "cara": 5, "jubon": 20, "manga": 6, "calzon": 10, "cinto": 4}
const HOJAS := {
	"unit/villager_idle": {"fotogramas": 2, "fps": 2.0, "bucle": true, "carga": ""},
	"unit/villager_walk": {"fotogramas": ANDAR, "fps": 10.0, "bucle": true, "carga": ""},
	"unit/villager_walk_food": {"fotogramas": ANDAR, "fps": 10.0, "bucle": true, "carga": "food"},
	"unit/villager_walk_wood": {"fotogramas": ANDAR, "fps": 10.0, "bucle": true, "carga": "wood"},
	"unit/villager_walk_gold": {"fotogramas": ANDAR, "fps": 10.0, "bucle": true, "carga": "gold"},
	"unit/villager_walk_stone": {"fotogramas": ANDAR, "fps": 10.0, "bucle": true, "carga": "stone"},
	"unit/villager_chop": {"fotogramas": 4, "fps": 6.0, "bucle": true, "carga": "", "vaiven": 14, "trabajo": "hachear", "util": "hacha"},
	"unit/villager_mine": {"fotogramas": 4, "fps": 6.0, "bucle": true, "carga": "", "vaiven": 14, "trabajo": "picar", "util": "pico"},
	"unit/villager_build": {"fotogramas": 4, "fps": 6.0, "bucle": true, "carga": "", "vaiven": 14, "trabajo": "martillear", "util": "martillo"},
	"unit/villager_berries": {"fotogramas": 4, "fps": 5.0, "bucle": true, "carga": "", "vaiven": 14, "trabajo": "recoger", "util": "cestillo"},
	"unit/villager_farm": {"fotogramas": 4, "fps": 5.0, "bucle": true, "carga": "", "vaiven": 14, "trabajo": "azadonar", "util": "azadon"},
}
## Dibujos del mapa recogidos para la interfaz (FR-008): el icono del indicador de producción (con color de equipo), el
## icono del menú y el retrato, estos dos con el jubón azul fijo porque la interfaz no tiñe. Mira de frente.
const VISTAS := {
	"icon/villager": {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 21), "escala": 0.54, "equipo": true},
	"ui/villager": {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 21), "escala": 0.54, "equipo": false},
	"ui/portrait_villager": {"tamano": Vector2i(48, 48), "ancla": Vector2(24, 82), "escala": 2.0, "equipo": false, "ojos": 2, "busto": true},
}
const AZUL := [Color8(24, 52, 130), Color8(36, 92, 200), Color8(88, 150, 240)]
const PIEZAS_UTIL := {
	"hacha": {"mango": 8, "hoja": 6}, "pico": {"mango": 8, "cabeza": 6}, "martillo": {"mango": 6, "cabeza": 5},
	"cestillo": {"cestillo": 8}, "azadon": {"mango": 8, "hoja": 5},
}
const PIEZAS_CARGA := {
	"food": {"cesta": 14, "bayas": 4},
	"wood": {"troncos": 20},
	"gold": {"saco": 14, "oro": 4},
	"stone": {"piedra": 18},
}


func hojas() -> Dictionary:
	var r := {}
	for clave: String in VISTAS:
		r[clave] = {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": VISTAS[clave]["tamano"],
			"ancla": Vector2i(VISTAS[clave]["tamano"] / 2)}
	for clave: String in HOJAS:
		var h: Dictionary = HOJAS[clave].duplicate()
		var piezas: Dictionary = BASE.duplicate()
		piezas.merge(PIEZAS_CARGA.get(h["carga"], {}))
		piezas.merge(PIEZAS_UTIL.get(h.get("util", ""), {}))
		h["piezas"] = piezas
		h.erase("carga")
		h.erase("trabajo")
		h.erase("util")
		r[clave] = h
	return r


func fotograma(clave: String, d: int, i: int) -> Lienzo:
	if VISTAS.has(clave):
		return _vista(clave)
	orientar(d)
	var l := Lienzo.new(TAMANO.x, TAMANO.y, ANCLA)
	l.escala = 0.9
	var anda: bool = clave.contains("walk")
	var carga: String = HOJAS[clave]["carga"]
	var fase: float = float(i) / HOJAS[clave]["fotogramas"]
	if HOJAS[clave].has("trabajo"):
		var et: Dictionary = trabajar(HOJAS[clave]["trabajo"], fase)
		_vestir(l, et, 0.0, "trabajo")
		_util(l, et, HOJAS[clave]["util"])
		return l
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


func _vista(clave: String) -> Lienzo:
	var v: Dictionary = VISTAS[clave]
	orientar(7) # de frente a quien mira
	var t: Vector2i = v["tamano"]
	var l := Lienzo.new(t.x, t.y, v["ancla"])
	l.escala = 0.9 * float(v["escala"])
	_fijo = not v["equipo"]
	_busto = v.get("busto", false)
	_ojos = v.get("ojos", 1)
	_vestir(l, reposo(0.0), 0.0, "")
	_fijo = false
	_busto = false
	_ojos = 1
	return l


func _vestir(l: Lienzo, e: Dictionary, fase: float, carga: String) -> void:
	# Al trabajar inclinado el jubón recibe más luz: sin el tono más claro no se pasa de 32 colores entre todas las hojas.
	var equipo: int = l.material_equipo() if carga != "trabajo" else l.material(
		[Color8(80, 80, 80), Color8(111, 111, 111), Color8(142, 142, 142), Color8(173, 173, 173)], true)
	if _fijo:
		equipo = l.material(AZUL)
	var calzon: int = l.material(CUERO) # misma rampa que el cuero: ahorra colores para la interfaz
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
	var gorro_c: Vector3 = c - frente * 0.3 + ARRIBA * 2.2
	if _busto:
		c += ARRIBA * 2.4 + frente * 0.8
		gorro_c = c - frente * 1.6 + ARRIBA * 2.6
	l.elipsoide(c - frente * 0.9, ejes(3.9, 3.9, 4.4), cuero, "gorro")
	l.elipsoide(c + frente * 1.7 - ARRIBA * 0.5, ejes(2.9, 2.7, 3.1), piel, "cara")
	l.elipsoide(gorro_c, ejes(4.2, 4.2, 2.4), paja, "gorro")
	if frente.y > 0.1:
		var ojo: Vector3 = c + frente * (3.4 if _busto else 4.2) + ARRIBA * (0.9 if _busto else -0.3)
		for lado: int in [1, -1]:
			for k in _ojos:
				l.marca(ojo + diestra * 1.7 * lado - ARRIBA * 0.75 * k, Color8(40, 31, 29))
		if _ojos > 1: # en el retrato, también boca
			for lado: int in [1, 0, -1]:
				l.marca(c + frente * 3.8 + diestra * 0.9 * lado - ARRIBA * 2.4, Color8(140, 84, 54))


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
	var roca: int = l.material(ROCA)
	l.caja(centro, Basis(diestra * 5.2, frente * 4.0, ARRIBA * 4.2), roca, "piedra")
	l.caja(centro + ARRIBA * 3.4 + diestra * 1.4, Basis(diestra * 3.0, frente * 2.6, ARRIBA * 2.0), roca, "piedra")


## Herramienta del trabajo, sujeta por las manos del esqueleto `e`. Su eje sigue al antebrazo derecho y el plano del golpe
## es el que forman ese eje y el frente, así que se ve igual de bien en las 8 direcciones.
func _util(l: Lienzo, e: Dictionary, util: String) -> void:
	var mano_d: Vector3 = e["brazo"][1][2]
	var mano_i: Vector3 = e["brazo"][-1][2]
	var eje: Vector3 = (mano_d - e["brazo"][1][1]).normalized()
	var plano: Vector3 = frente - eje * frente.dot(eje)
	plano = plano.normalized() if plano.length() > 0.2 else diestra.cross(eje).normalized()
	var mango: int = l.material(CUERO, false, true)
	var metal: int = l.material(ROCA)
	var centro: Vector3 = (mano_d + mano_i) * 0.5
	match util:
		"hacha":
			var punta: Vector3 = centro + eje * 9.0
			l.capsula(centro - eje * 4.0, punta, 0.9, 0.9, mango, "mango")
			l.caja(punta - eje * 1.2 + plano * 1.8, Basis(diestra * 0.9, plano * 2.6, eje * 2.4), metal, "hoja")
		"pico":
			var punta: Vector3 = centro + eje * 9.5
			l.capsula(centro - eje * 4.0, punta, 0.9, 0.9, mango, "mango")
			l.capsula(punta - plano * 5.0, punta + plano * 5.0, 0.9, 0.9, metal, "cabeza")
			l.elipsoide(punta, Basis(diestra * 1.3, plano * 1.8, eje * 1.8), metal, "cabeza")
		"martillo":
			var punta: Vector3 = mano_d + eje * 8.0
			l.capsula(mano_d - eje * 2.0, punta, 0.9, 0.9, mango, "mango")
			l.caja(punta, Basis(diestra * 1.2, plano * 3.2, eje * 1.3), metal, "cabeza")
			# Con la otra mano sujeta un tablón contra el que golpea.
			l.caja(mano_i + frente * 1.0, Basis(diestra * 1.2, frente * 2.6, ARRIBA * 0.8), l.material(CUERO), "tabla")
		"azadon":
			var punta: Vector3 = centro + eje * 10.5
			l.capsula(centro - eje * 4.0, punta, 0.9, 0.9, mango, "mango")
			l.caja(punta + plano * 1.6, Basis(diestra * 2.0, plano * 0.9, eje * 2.4), metal, "hoja")
		"cestillo":
			var mimbre: int = l.material(PAJA)
			var baya: int = l.material([Color8(112, 24, 40), Color8(196, 36, 56), Color8(244, 96, 96)])
			l.elipsoide(mano_i - ARRIBA * 1.6, ejes(3.6, 3.6, 2.6), mimbre, "cestillo")
			l.elipsoide(mano_i + ARRIBA * 0.8, ejes(3.0, 3.0, 1.4), baya, "bayas")
