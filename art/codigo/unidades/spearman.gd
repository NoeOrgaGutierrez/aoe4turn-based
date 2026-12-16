extends "res://art/codigo/lib/unidad.gd"
## Lancero (#220, parte 3): soldado de a pie. Casco de hierro con cresta, sobreveste del color del jugador sobre una
## cota de cuero, calzas pardas, botas y una lanza de asta de madera con punta de hierro que lleva en la mano.
## Quieto y andando; mismo esqueleto y proporciones que el aldeano y el explorador. Fija diseño y paleta de la tropa.

const PIEZAS := {"casco": 10, "cara": 5, "sobreveste": 20, "manga": 6, "calza": 10, "cinto": 4, "asta": 18, "punta": 4}
const HOJAS := {
	"unit/spearman_idle": {"fotogramas": 2, "fps": 2.0, "bucle": true, "piezas": PIEZAS},
	"unit/spearman_walk": {"fotogramas": 6, "fps": 10.0, "bucle": true, "piezas": PIEZAS},
}
## Dibujos para la interfaz: icono del indicador de producción (con color de equipo), icono del botón y retrato. Estos
## dos con la sobreveste azul fija porque la interfaz no tiñe. Miran de frente.
const VISTAS := {
	"icon/spearman": {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 21), "escala": 0.54, "equipo": true},
	"ui/spearman": {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 21), "escala": 0.54, "equipo": false},
	"ui/portrait_spearman": {"tamano": Vector2i(48, 48), "ancla": Vector2(24, 82), "escala": 2.0, "equipo": false,
		"busto": true},
}
const AZUL := [Color8(24, 52, 130), Color8(36, 92, 200), Color8(88, 150, 240)]
var _fijo := false
var _busto := false
var _largo := 52.0 # largo del asta: más corta en los iconos para que quepan en su casilla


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
	var anda: bool = clave.ends_with("walk")
	var fase: float = float(i) / HOJAS[clave]["fotogramas"]
	var e: Dictionary = andar(fase, 0.46) if anda else reposo(float(i))
	# La lanza va en la mano más alejada de la cabeza en pantalla (con la pose en reposo, para no cambiar de mano).
	var ref: Dictionary = reposo(0.0)
	var lado: int = 1
	if absf(brazo(ref, 1, 0.5, 0.75, 0.55)[2].x - ref["cabeza"].x) < 6.0:
		lado = -1
	var ang: float = 0.50 - (sin(TAU * fase) * 0.18 if anda else 0.0)
	e["brazo"][lado] = brazo(e, lado, ang, 0.75, 0.55)
	_vestir(l, e, fase if anda else 0.0, lado)
	return l


func _vista(clave: String) -> Lienzo:
	var v: Dictionary = VISTAS[clave]
	orientar(7)
	var t: Vector2i = v["tamano"]
	var l := Lienzo.new(t.x, t.y, v["ancla"])
	l.escala = 0.9 * float(v["escala"])
	_fijo = not v["equipo"]
	_busto = v.get("busto", false)
	_largo = 32.0
	_vestir(l, reposo(0.0), 0.0, 1)
	_fijo = false
	_busto = false
	_largo = 52.0
	return l


func _vestir(l: Lienzo, e: Dictionary, fase: float, lado_lanza: int) -> void:
	var equipo: int = l.material(AZUL) if _fijo else l.material_equipo()
	var cuero: int = l.material([Color8(46, 29, 21), Color8(78, 49, 31), Color8(112, 73, 45)])
	var calza: int = l.material([Color8(40, 31, 29), Color8(62, 48, 42), Color8(86, 68, 56)])
	var piel: int = l.material([Color8(140, 84, 54), Color8(198, 132, 88), Color8(234, 176, 126)])
	var hierro: int = l.material([Color8(64, 66, 72), Color8(106, 108, 112), Color8(150, 152, 152), Color8(190, 190, 184)])
	var madera: int = l.material([Color8(96, 62, 32), Color8(150, 102, 56), Color8(192, 142, 84)], false, true)
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var cuello: Vector3 = e["cuello"]
	var tronco := Basis(diestra, arriba.cross(diestra).normalized() * -1.0, arriba)

	for lado: int in [1, -1]:
		var p: Array = e["pierna"][lado]
		var g: String = "pierna%d" % lado
		l.capsula(p[0], p[1], 2.7, 2.1, calza, "calza")
		l.capsula(p[1], p[2], 2.0, 1.6, calza, "calza")
		l.capsula(p[2], p[3], 1.8, 1.5, cuero, g)
		var b: Array = e["brazo"][lado]
		g = "brazo%d" % lado
		l.capsula(b[0], b[1], 2.2, 1.8, cuero, "manga")
		l.capsula(b[1], b[2], 1.7, 1.4, cuero, "manga")
		l.capsula(b[2], b[2], 1.5, 1.5, piel, g)

	# Cota de cuero bajo la sobreveste, que llega a medio muslo, y cinturón.
	l.torno(cadera - arriba * 3.6, tronco, [[0.0, 5.6, 4.6], [3.6, 5.2, 4.1]], cuero, "cinto")
	l.torno(cadera - arriba * 0.6, tronco, [[0.0, 5.2, 4.1], [7.0, 4.8, 3.6], [11.6, 5.2, 3.5], [17.4, 4.8, 3.1]],
		equipo, "sobreveste")
	l.torno(cadera + arriba * 0.9, tronco, [[0.0, 5.3, 4.2], [1.4, 5.2, 4.1]], cuero, "cinto")
	# Hombreras de hierro.
	for lado: int in [1, -1]:
		l.elipsoide(e["brazo"][lado][0] + arriba * 0.4, ejes(2.9, 2.9, 2.2), hierro, "hombrera")

	# Cabeza: casco de hierro con cresta; la cara asoma por delante.
	var c: Vector3 = e["cabeza"]
	if _busto:
		c += ARRIBA * 2.4 + frente * 0.8
	l.elipsoide(c + frente * 1.7 - ARRIBA * 1.2, ejes(2.9, 2.7, 3.0), piel, "cara")
	l.elipsoide(c - frente * 0.5 + ARRIBA * 2.6, ejes(4.2, 4.2, 3.0), hierro, "casco")
	l.capsula(c - frente * 3.0 + ARRIBA * 4.8, c + frente * 2.2 + ARRIBA * 5.8, 1.0, 1.0, equipo, "casco")
	if frente.y > 0.1:
		var ojo: Vector3 = c + frente * (3.4 if _busto else 4.2) + ARRIBA * (-1.2 if _busto else -1.2)
		for lado: int in [1, -1]:
			l.marca(ojo + diestra * 1.7 * lado, Color8(40, 31, 29))

	# Lanza: asta recta y vertical, apoyada junto a la mano, con punta de hierro.
	if _busto:
		return
	var mano: Vector3 = e["brazo"][lado_lanza][2]
	var pie := l.encajar(Vector3(mano.x, mano.y, 0.6))
	l.capsula(pie, pie + ARRIBA * _largo, 1.05, 1.05, madera, "asta")
	l.capsula(pie + ARRIBA * (_largo - 1.0), pie + ARRIBA * (_largo + 8.0), 1.9, 0.25, hierro, "punta")
