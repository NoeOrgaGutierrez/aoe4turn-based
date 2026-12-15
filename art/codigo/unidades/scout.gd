extends "res://art/codigo/lib/unidad.gd"
## Explorador (007): capucha y capa del color del jugador, túnica de cuero, mochila con manta enrollada y un palo.

const PIEZAS := {"capucha": 14, "capa": 10, "cara": 5, "tunica": 12, "mochila": 20, "manta": 6, "palo": 18}
const HOJAS := {
	"unit/scout_idle": {"fotogramas": 2, "fps": 2.0, "bucle": true, "piezas": PIEZAS},
	"unit/scout_walk": {"fotogramas": 6, "fps": 12.0, "bucle": true, "piezas": PIEZAS},
}


## Retrato de la interfaz (#182, parte 3): busto de frente con la capa azul fija (la interfaz no tiñe).
const RETRATO := "ui/portrait_scout"
const AZUL := [Color8(24, 52, 130), Color8(36, 92, 200), Color8(88, 150, 240)]
var _retrato := false


func hojas() -> Dictionary:
	var r: Dictionary = HOJAS.duplicate()
	r[RETRATO] = {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)}
	return r


func fotograma(clave: String, d: int, i: int) -> Lienzo:
	if clave == RETRATO:
		return _vista()
	orientar(d)
	var l := Lienzo.new(TAMANO.x, TAMANO.y, ANCLA)
	l.escala = 0.9
	var anda: bool = clave.ends_with("walk")
	var fase: float = float(i) / HOJAS[clave]["fotogramas"]
	var e: Dictionary = andar(fase) if anda else reposo(float(i))
	# La mano del palo se mueve menos que la otra: va apoyándose.
	var ang: float = 0.50 - (sin(TAU * fase) * 0.22 if anda else 0.0)
	# El palo va en la mano que queda más lejos del eje de la cabeza en pantalla: así nunca cruza la cara.
	# Se decide con la pose en reposo para que no cambie de mano entre fotogramas.
	var ref: Dictionary = reposo(0.0)
	var lado_palo := 1
	if absf(brazo(ref, 1, 0.5, 0.75, 0.55)[2].x - ref["cabeza"].x) < 6.0:
		lado_palo = -1
	e["brazo"][lado_palo] = brazo(e, lado_palo, ang, 0.75, 0.55)
	_vestir(l, e, fase if anda else 0.0, lado_palo)
	return l


func _vista() -> Lienzo:
	orientar(7) # de frente a quien mira
	var l := Lienzo.new(48, 48, Vector2(24, 72))
	l.escala = 1.8
	_retrato = true
	_vestir(l, reposo(0.0), 0.0, 1)
	_retrato = false
	return l


func _vestir(l: Lienzo, e: Dictionary, fase: float, lado_palo: int) -> void:
	var equipo: int = l.material(AZUL) if _retrato else l.material_equipo()
	var cuero: int = l.material([Color8(58, 34, 22), Color8(96, 57, 33), Color8(134, 82, 46), Color8(170, 110, 64)])
	var pantalon: int = l.material([Color8(40, 31, 29), Color8(62, 48, 42), Color8(86, 68, 56)])
	var bota: int = l.material([Color8(46, 29, 21), Color8(78, 49, 31), Color8(112, 73, 45)])
	var piel: int = l.material([Color8(140, 84, 54), Color8(198, 132, 88), Color8(234, 176, 126)])
	var lona: int = l.material([Color8(92, 66, 38), Color8(138, 102, 58), Color8(180, 138, 82), Color8(210, 170, 108)])
	var tela: int = l.material([Color8(150, 128, 92), Color8(200, 180, 136), Color8(232, 218, 178)])
	var madera: int = l.material([Color8(96, 62, 32), Color8(150, 102, 56), Color8(192, 142, 84)], false, true)
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var cuello: Vector3 = e["cuello"]
	var tronco := Basis(diestra, arriba.cross(diestra).normalized() * -1.0, arriba)

	for lado: int in [1, -1]:
		var p: Array = e["pierna"][lado]
		var g: String = "pierna%d" % lado
		l.capsula(p[0], p[1], 2.7, 2.1, pantalon, g)
		l.capsula(p[1], p[2], 2.0, 1.6, bota, g)
		l.capsula(p[2], p[3], 1.7, 1.4, bota, g)
		var b: Array = e["brazo"][lado]
		g = "brazo%d" % lado
		l.capsula(b[0], b[1], 2.1, 1.7, cuero, g)
		l.capsula(b[1], b[2], 1.6, 1.3, tela, g)
		l.capsula(b[2], b[2], 1.5, 1.5, piel, g)

	# Túnica con faldón y cinturón.
	l.torno(cadera - arriba * 5.6, tronco, [[0.0, 6.2, 5.6], [5.6, 4.6, 3.7], [10.9, 4.4, 3.3], [17.9, 4.6, 3.2]], cuero, "tunica")
	l.torno(cadera + arriba * 0.6, tronco, [[0.0, 4.9, 4.0], [1.7, 4.8, 3.9]], pantalon, "tunica")

	# Mochila a la espalda, con solapa, bolsillo y la manta enrollada encima.
	var bote: float = absf(sin(TAU * fase)) * 0.5
	var espalda: Vector3 = cuello - frente * 6.2 - arriba * (7.0 + bote)
	if not _retrato: # en el retrato la mochila asoma a los lados de la cabeza y parece orejas
		l.caja(espalda, Basis(diestra * 4.1, frente * 2.3, arriba * 4.7), lona, "mochila")
		l.caja(espalda + arriba * 3.4, Basis(diestra * 4.5, frente * 2.8, arriba * 1.5), cuero, "mochila")
		l.caja(espalda - arriba * 1.9 - frente * 2.6, Basis(diestra * 2.1, frente * 0.6, arriba * 1.6), cuero, "mochila")
		var rollo: Vector3 = espalda + arriba * 6.9
		l.capsula(rollo - diestra * 4.6, rollo + diestra * 4.6, 2.2, 2.2, tela, "manta")

	# Capa corta, que se abre un poco por detrás al andar.
	var vuelo: float = 0.5 * sin(TAU * fase * 2.0)
	l.torno(cuello - arriba * 6.6, tronco, [[0.0, 8.0 + vuelo * 0.4, 5.6 + vuelo], [3.2, 7.2, 5.0], [5.4, 5.2, 4.0],
		[7.6, 2.6, 2.6]], equipo, "capa")

	# Cabeza: la capucha deja ver la cara por delante y cae en pico por detrás.
	var c: Vector3 = e["cabeza"]
	l.elipsoide(c - frente * 0.5 + ARRIBA * 0.2, ejes(4.1, 4.3, 4.7), equipo, "capucha")
	l.capsula(c - frente * 2.6 + ARRIBA * 1.2, c - frente * 5.2 - ARRIBA * 0.2, 2.8, 1.0, equipo, "capucha")
	l.elipsoide(c + frente * 1.7 - ARRIBA * 0.2, ejes(2.9, 2.7, 3.1), piel, "cara")
	if frente.y > 0.1: # los ojos, solo cuando mira hacia nosotros
		for lado: int in [1, -1]:
			l.marca(c + frente * 4.2 + diestra * 1.7 * lado + ARRIBA * 0.2, Color8(40, 31, 29))

	if _retrato:
		return
	# Un solo palo, recto y vertical: se mueve con la mano pero no gira con ella.
	var mano: Vector3 = e["brazo"][lado_palo][2]
	var pie := l.encajar(Vector3(mano.x, mano.y, 0.6))
	l.capsula(pie, pie + ARRIBA * 45.0, 1.05, 1.05, madera, "palo")
