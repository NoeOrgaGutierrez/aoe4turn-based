extends RefCounted
## Iconos de la interfaz (017), de 24×24: recursos, órdenes y los de los números del HUD (vida, ataque, armadura...). Mismo
## estilo que el mapa: volúmenes con contorno oscuro de 1 píxel y luz arriba a la izquierda. Los materiales se
## comparten entre iconos (rojo de bayas y de la X, marrón de troncos y del asta...) para no pasar de 32 colores.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")

const TAMANO := Vector2i(24, 24)
const HOJA := {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": Vector2i(12, 12)}
const CLAVES := ["ui/food", "ui/wood", "ui/gold", "ui/stone", "ui/population", "ui/cancel", "ui/rally", "ui/move", "ui/explore",
	"ui/stance_aggressive", "ui/stance_defensive", "ui/stance_hold", "ui/attack_move", "ui/guard", "ui/rest",
	"ui/army_form", "ui/army_split", "ui/repeat", "ui/relocate", "ui/shelter",
	"ui/market", "ui/trading_post", "ui/trader", "ui/trade", "ui/send", "ui/repair", "ui/advance_age",
	"ui/attack", "ui/armor", "ui/range", "ui/life", "ui/speed", "ui/turn", "ui/alert", "ui/death", "ui/age", "ui/techs", "ui/surrender",
	"ui/skip", "ui/villager_stop", "ui/flank", "ui/ford", "ui/cover", "ui/general", "ui/supply", "ui/stance_ambush", "ui/retreat"]

const ROJO := [Color8(96, 14, 34), Color8(170, 28, 48), Color8(222, 58, 68), Color8(250, 134, 124)]
const VERDE := [Color8(26, 58, 30), Color8(62, 112, 40), Color8(118, 170, 62)]
const MADERA := [Color8(46, 29, 21), Color8(92, 60, 36), Color8(140, 96, 56)]
const PIEL := [Color8(140, 84, 54), Color8(198, 132, 88), Color8(234, 176, 126)]
const ORO := [Color8(150, 98, 10), Color8(222, 164, 24), Color8(255, 226, 96)]
const ROCA := [Color8(64, 66, 72), Color8(106, 108, 112), Color8(150, 152, 152), Color8(190, 190, 184)]
const BLANCO := [Color8(150, 152, 152), Color8(214, 214, 204), Color8(244, 242, 232)]
const AZUL := [Color8(24, 52, 130), Color8(36, 92, 200), Color8(88, 150, 240)]

var _m := {}


func hojas() -> Dictionary:
	var r := {}
	for c: String in CLAVES:
		r[c] = HOJA
	return r


func fotograma(clave: String, _d: int, _i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(12, 12))
	_m = {
		"rojo": l.material(ROJO), "verde": l.material(VERDE), "madera": l.material(MADERA),
		"asta": l.material(MADERA, false, true), "piel": l.material(PIEL), "oro": l.material(ORO),
		"roca": l.material(ROCA), "azul": l.material(AZUL), "blanco": l.material(BLANCO),
	}
	match clave:
		"ui/food":
			_comida(l)
		"ui/wood":
			l.escala = 0.9
			_madera(l)
		"ui/gold":
			_oro(l)
		"ui/stone":
			_piedra(l)
		"ui/population":
			_poblacion(l)
		"ui/cancel":
			_cancelar(l)
		"ui/move":
			l.escala = 0.85
			_mover(l)
		"ui/explore":
			l.escala = 0.88
			_brujula(l)
		"ui/attack_move":
			l.escala = 0.85
			_avanzar_atacando(l)
		"ui/stance_aggressive":
			l.escala = 0.88
			_espada(l)
		"ui/stance_defensive":
			l.escala = 0.88
			_escudo(l)
		"ui/stance_hold":
			l.escala = 0.88
			_estaca(l)
		"ui/guard":
			l.escala = 0.88
			_atalaya(l)
		"ui/army_form":
			l.escala = 0.88
			_estandarte(l)
		"ui/army_split":
			l.escala = 0.88
			_estandarte(l)
			_tachado(l)
		"ui/repeat":
			l.escala = 0.88
			_repetir(l)
		"ui/relocate":
			l.escala = 0.88
			_yurta_en_carro(l)
		"ui/shelter":
			l.escala = 0.8
			_a_salvo(l)
		"ui/market":
			l.escala = 0.85
			_tenderete(l)
		"ui/trading_post":
			l.escala = 0.85
			_tienda(l)
		"ui/trader":
			l.escala = 0.85
			_saco(l, Vector3(0, 0, -1.0), 1.0)
		"ui/trade":
			l.escala = 0.85
			_ida_y_vuelta(l)
		"ui/send":
			l.escala = 0.85
			_saco(l, Vector3(-4.6, 0, -2.6), 0.74)
			l.capsula(Vector3(0.0, 6.0, 6.0), Vector3(4.6, 6.0, 6.0), 2.0, 2.0, _m["azul"], "asta")
			l.cara([Vector3(4.0, 6.0, 12.4), Vector3(12.0, 6.0, 6.0), Vector3(4.0, 6.0, -0.4)], _m["azul"], "punta")
		"ui/repair":
			l.escala = 0.88
			_martillo(l)
		"ui/advance_age":
			l.escala = 0.8
			_avanzar_de_era(l)
		"ui/attack":
			l.escala = 0.9
			_espadas(l)
		"ui/armor":
			l.escala = 0.84
			_coraza(l)
		"ui/range":
			l.escala = 0.9
			_arco(l)
		"ui/life":
			l.escala = 0.9
			_corazon(l)
		"ui/speed":
			l.escala = 0.78
			_bota(l)
		"ui/turn":
			l.escala = 0.84
			_reloj_de_arena(l)
		"ui/alert":
			l.escala = 0.9
			_aviso(l)
		"ui/death":
			l.escala = 0.9
			_calavera(l)
		"ui/age":
			l.escala = 0.84
			_columna(l)
		"ui/techs":
			l.escala = 0.9
			_libro(l)
		"ui/surrender":
			l.escala = 0.9
			_bandera_blanca(l)
		"ui/skip":
			l.escala = 0.9
			_saltar(l)
		"ui/flank":
			l.escala = 0.8
			_rodeado(l)
		"ui/ford":
			l.escala = 0.82
			_vado(l)
		"ui/cover":
			l.escala = 0.8
			_cobertura(l)
		"ui/general":
			l.escala = 0.86
			_general(l)
		"ui/supply":
			l.escala = 0.78
			_suministros(l)
		"ui/stance_ambush":
			l.escala = 0.78
			_emboscada(l)
		"ui/retreat":
			l.escala = 0.78
			_retirada(l)
		"ui/villager_stop":
			l.escala = 0.8
			_aldeano(l, Vector3(-1.6, 0, 0), 1.25)
			_tachado(l)
		"ui/rest":
			l.escala = 0.88
			_hoguera(l)
		_:
			l.escala = 0.88
			_reunion(l)
	return l


func _esfera(l: Lienzo, c: Vector3, r: float, mat: String, grupo: String) -> void:
	l.elipsoide(c, Basis(Vector3(r, 0, 0), Vector3(0, r, 0), Vector3(0, 0, r)), _m[mat], grupo)


## Tres bayas rojas con un brillo, rama y hoja.
func _comida(l: Lienzo) -> void:
	l.capsula(Vector3(0, 0, 5), Vector3(1, 0, 9), 0.8, 0.8, _m["asta"], "rama")
	l.elipsoide(Vector3(4.4, 0, 9.4), Basis(Vector3(4.4, 0, 0), Vector3(0, 2.4, 0), Vector3(0, 0, 1.5)), _m["verde"], "hoja")
	for b: Array in [[-4.4, 1.0, -2.0, 4.4], [4.2, 1.0, -2.0, 4.4], [0.0, -2.0, 3.0, 4.2]]:
		_esfera(l, Vector3(b[0], b[1], b[2]), b[3], "rojo", "baya")
	l.marca(Vector3(-5.6, 0, 0.2), ROJO[3])
	l.marca(Vector3(2.8, 0, 0.2), ROJO[3])
	l.marca(Vector3(-1.4, -2.0, 6.4), ROJO[3])


## Pila de troncos en pirámide, con el corte claro de cada uno hacia quien mira.
func _madera(l: Lienzo) -> void:
	var largo := Vector3(4.4, 4.4, 0.0)
	for t: Array in [[-3.4, 0.6, -3.6], [3.8, -2.6, -3.6], [0.0, -1.0, 2.8]]:
		var b := Vector3(t[0], t[1], t[2])
		l.capsula(b - largo, b + largo * 0.8, 3.1, 3.1, _m["madera"], "tronco")
		l.elipsoide(b + largo * 1.12, Basis(Vector3(2.4, -2.4, 0), Vector3(1.0, 1.0, 0), Vector3(0, 0, 3.2)), _m["piel"], "corte")


## Tres lingotes: dos abajo y uno encima.
func _oro(l: Lienzo) -> void:
	for t: Array in [[-5.4, 3.0, -4.6], [5.4, 3.0, -4.6], [0.0, -1.6, 1.4]]:
		l.caja(Vector3(t[0], t[1], t[2]), Basis(Vector3(4.2, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 3.2)), _m["oro"], "lingote")


## Montón de rocas grises.
func _piedra(l: Lienzo) -> void:
	for t: Array in [[-5.0, 1.0, -2.6, 5.2, 4.4], [4.8, 1.8, -3.0, 5.0, 4.0], [-0.4, -1.6, 2.4, 5.4, 4.8]]:
		l.elipsoide(Vector3(t[0], t[1], t[2]), Basis(Vector3(t[3], 0, 0), Vector3(0, t[3] * 0.9, 0), Vector3(0, 0, t[4])),
			_m["roca"], "roca")


## Dos aldeanos de pecho para arriba, el de atrás más pequeño.
func _poblacion(l: Lienzo) -> void:
	for p: Array in [[-4.8, -3.0, 0.84], [3.4, 1.0, 1.0]]:
		_aldeano(l, Vector3(p[0], p[1], 0.0), p[2])


func _aldeano(l: Lienzo, o: Vector3, k: float) -> void:
	l.elipsoide(o + Vector3(0, 0, -6.4 * k), Basis(Vector3(6.2 * k, 0, 0), Vector3(0, 3.4 * k, 0), Vector3(0, 0, 4.6 * k)), _m["azul"], "cuerpo")
	_esfera(l, o + Vector3(0, 0, 3.4 * k), 4.0 * k, "piel", "cabeza")
	l.elipsoide(o + Vector3(0, -0.8, 5.6 * k), Basis(Vector3(4.2 * k, 0, 0), Vector3(0, 3.6 * k, 0), Vector3(0, 0, 2.2 * k)), _m["madera"], "pelo")


## Aspa roja gruesa.
func _cancelar(l: Lienzo) -> void:
	for s: float in [-1.0, 1.0]:
		l.capsula(Vector3(-7.4, 0, -7.4 * s), Vector3(7.4, 0, 7.4 * s), 2.6, 2.6, _m["rojo"], "aspa")


## Bandera azul en un asta clavada en un montoncito de piedras.
func _reunion(l: Lienzo) -> void:
	l.elipsoide(Vector3(-4.0, 1.0, -9.0), Basis(Vector3(5.0, 0, 0), Vector3(0, 4.0, 0), Vector3(0, 0, 2.4)), _m["roca"], "base")
	l.capsula(Vector3(-4.0, 0, -9.0), Vector3(-4.0, 0, 11.0), 1.0, 1.0, _m["asta"], "asta")
	l.cara([Vector3(-3.0, 0, 12.0), Vector3(10.0, 0, 6.5), Vector3(-3.0, 0, -1.5)], _m["azul"], "bandera")


## Flecha azul hacia la derecha: "Mover".
func _mover(l: Lienzo) -> void:
	l.capsula(Vector3(-9.0, 0, 0), Vector3(2.0, 0, 0), 2.6, 2.6, _m["azul"], "asta")
	l.cara([Vector3(1.0, 0, 9.0), Vector3(11.5, 0, 0), Vector3(1.0, 0, -9.0)], _m["azul"], "punta")


## Brújula: aro dorado, esfera clara y aguja roja y azul.
func _brujula(l: Lienzo) -> void:
	l.elipsoide(Vector3(0, 0, 0), Basis(Vector3(11.0, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 11.0)), _m["oro"], "aro")
	l.elipsoide(Vector3(0, 1.5, 0), Basis(Vector3(8.4, 0, 0), Vector3(0, 2.4, 0), Vector3(0, 0, 8.4)), _m["roca"], "esfera")
	l.cara([Vector3(2.8, 5.0, -2.8), Vector3(-2.8, 5.0, 2.8), Vector3(7.4, 5.0, 7.4)], _m["rojo"], "norte")
	l.cara([Vector3(2.8, 5.0, -2.8), Vector3(-2.8, 5.0, 2.8), Vector3(-7.4, 5.0, -7.4)], _m["azul"], "sur")


## Postura agresiva (#243): espada en diagonal con la punta arriba a la derecha y gavilán dorado.
func _espada(l: Lienzo) -> void:
	l.capsula(Vector3(-3.0, 0, -3.0), Vector3(9.0, 0, 9.0), 1.6, 0.6, _m["roca"], "hoja")
	l.capsula(Vector3(-6.4, 0, 0.4), Vector3(0.4, 0, -6.4), 1.3, 1.3, _m["oro"], "gavilan")
	l.capsula(Vector3(-4.0, 0, -4.0), Vector3(-9.0, 0, -9.0), 1.4, 1.4, _m["rojo"], "puno")


## Postura defensiva (#243): escudo azul alargado con borde dorado, cruz clara y umbo dorado delante.
func _escudo(l: Lienzo) -> void:
	l.elipsoide(Vector3(0, -0.6, 0.4), Basis(Vector3(8.6, 0, 0), Vector3(0, 2.0, 0), Vector3(0, 0, 11.0)), _m["oro"], "borde")
	l.elipsoide(Vector3(0, 0.6, 0.4), Basis(Vector3(7.2, 0, 0), Vector3(0, 2.4, 0), Vector3(0, 0, 9.6)), _m["azul"], "escudo")
	l.capsula(Vector3(0, 2.6, -7.0), Vector3(0, 2.6, 8.0), 1.0, 1.0, _m["roca"], "cruz")
	l.capsula(Vector3(-5.8, 2.6, 1.6), Vector3(5.8, 2.6, 1.6), 1.0, 1.0, _m["roca"], "cruz")
	_esfera(l, Vector3(0, 3.4, 1.6), 2.4, "oro", "umbo")


## Postura quieta (#243): estaca de madera clavada en un montón de piedras.
func _estaca(l: Lienzo) -> void:
	l.elipsoide(Vector3(0, 1.0, -8.0), Basis(Vector3(8.0, 0, 0), Vector3(0, 4.0, 0), Vector3(0, 0, 3.0)), _m["roca"], "base")
	l.capsula(Vector3(0, 0, -7.0), Vector3(0, 0, 9.0), 2.6, 2.6, _m["madera"], "estaca")
	l.elipsoide(Vector3(0, 0.6, 4.0), Basis(Vector3(3.2, 0, 0), Vector3(0, 3.2, 0), Vector3(0, 0, 1.3)), _m["rojo"], "cinta")


## Avanzar atacando (#243): la flecha de Mover en rojo con una lanza encima, las dos hacia la derecha.
func _avanzar_atacando(l: Lienzo) -> void:
	l.capsula(Vector3(-9.0, 0, -3.0), Vector3(2.0, 0, -3.0), 2.4, 2.4, _m["rojo"], "asta")
	l.cara([Vector3(1.0, 0, 5.0), Vector3(11.5, 0, -3.0), Vector3(1.0, 0, -11.0)], _m["rojo"], "punta")
	l.capsula(Vector3(-10.0, 1.0, 8.0), Vector3(3.0, 1.0, 8.0), 1.0, 1.0, _m["asta"], "lanza")
	l.cara([Vector3(3.0, 2.0, 11.0), Vector3(11.0, 2.0, 8.0), Vector3(3.0, 2.0, 5.0)], _m["roca"], "hierro")


## Ejército: estandarte azul con cenefa dorada en un asta con punta.
func _estandarte(l: Lienzo) -> void:
	l.capsula(Vector3(-6.5, 0, -11.0), Vector3(-6.5, 0, 9.5), 1.3, 1.3, _m["asta"], "asta")
	l.elipsoide(Vector3(-6.5, 0.4, 11.0), Basis(Vector3(1.9, 0, 0), Vector3(0, 1.9, 0), Vector3(0, 0, 2.2)), _m["oro"], "punta")
	l.cara([Vector3(-5.0, 1.0, 9.0), Vector3(10.0, 1.0, 9.0), Vector3(6.0, 1.0, 3.0), Vector3(10.0, 1.0, -4.0), Vector3(-5.0, 1.0, -4.0)], _m["azul"], "pano")
	l.caja(Vector3(-0.5, 2.0, 3.0), Basis(Vector3(4.0, 0, 0), Vector3(0, 0.6, 0), Vector3(0, 0, 1.4)), _m["oro"], "cenefa")


## Deshacer: aspa roja sobre la esquina de abajo.
func _tachado(l: Lienzo) -> void:
	l.capsula(Vector3(1.0, 5.0, -7.5), Vector3(9.0, 5.0, 0.5), 1.6, 1.6, _m["rojo"], "aspa")
	l.capsula(Vector3(9.0, 5.0, -7.5), Vector3(1.0, 5.0, 0.5), 1.6, 1.6, _m["rojo"], "aspa2")


## Repetir: dos flechas doradas que se persiguen en círculo.
func _repetir(l: Lienzo) -> void:
	for lado: float in [1.0, -1.0]:
		var antes := Vector3.ZERO
		for i in 6:
			var a: float = PI * 0.8 - i * PI * 0.62 / 5.0
			var p := Vector3(cos(a) * 9.0, 0, sin(a) * 10.5) * lado
			if i > 0:
				l.capsula(antes, p, 1.4, 1.4, _m["oro"], "arco%d" % int(lado))
			antes = p
		l.cara([Vector3(2.8, 2.0, 5.5) * lado, Vector3(12.6, 2.0, 5.5) * lado, Vector3(7.7, 2.0, -2.5) * lado], _m["oro"], "punta%d" % int(lado))


## Reubicar: yurta mongola de techo azul montada en un carro de dos ruedas.
func _yurta_en_carro(l: Lienzo) -> void:
	l.cara([Vector3(-9.5, 1.0, 5.0), Vector3(-2.0, 1.0, 11.5), Vector3(2.0, 1.0, 11.5), Vector3(9.5, 1.0, 5.0)], _m["azul"], "techo")
	l.caja(Vector3(0, 0, 1.4), Basis(Vector3(7.6, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 3.6)), _m["piel"], "pared")
	l.caja(Vector3(0, 3.4, 0.6), Basis(Vector3(1.7, 0, 0), Vector3(0, 0.6, 0), Vector3(0, 0, 2.6)), _m["rojo"], "puerta")
	l.capsula(Vector3(-9.4, 1.0, -3.8), Vector3(9.4, 1.0, -3.8), 1.0, 1.0, _m["madera"], "carro")
	for x: float in [-5.4, 5.4]:
		l.elipsoide(Vector3(x, 4.0, -7.0), Basis(Vector3(3.8, 0, 0), Vector3(0, 1.4, 0), Vector3(0, 0, 3.8)), _m["oro"], "rueda%d" % int(x))
		l.elipsoide(Vector3(x, 5.8, -7.0), Basis(Vector3(1.7, 0, 0), Vector3(0, 1.0, 0), Vector3(0, 0, 1.7)), _m["madera"], "eje%d" % int(x))


## Poner a salvo: un aldeano en la puerta de una casa de piedra con tejado rojo.
func _a_salvo(l: Lienzo) -> void:
	l.cara([Vector3(-11.5, 1.0, 2.5), Vector3(0, 1.0, 12.5), Vector3(11.5, 1.0, 2.5)], _m["rojo"], "tejado")
	l.caja(Vector3(0, 0, -4.0), Basis(Vector3(8.6, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 6.6)), _m["roca"], "pared")
	l.elipsoide(Vector3(0, 4.0, -8.4), Basis(Vector3(4.6, 0, 0), Vector3(0, 2.0, 0), Vector3(0, 0, 3.8)), _m["azul"], "cuerpo")
	_esfera(l, Vector3(0, 5.0, -1.8), 3.3, "piel", "cabeza")
	l.elipsoide(Vector3(0, 5.6, 0.2), Basis(Vector3(3.4, 0, 0), Vector3(0, 2.8, 0), Vector3(0, 0, 1.7)), _m["madera"], "pelo")


## Reparar: martillo de hierro con mango de madera y cinta roja.
func _martillo(l: Lienzo) -> void:
	l.capsula(Vector3(-8.5, 0, -9.0), Vector3(2.4, 0, 3.4), 1.7, 1.5, _m["madera"], "mango")
	l.capsula(Vector3(-4.0, 3.0, 9.4), Vector3(8.6, 3.0, -1.6), 3.4, 3.4, _m["roca"], "cabeza")
	l.capsula(Vector3(1.4, 4.6, 4.7), Vector3(3.2, 4.6, 3.1), 3.7, 3.7, _m["rojo"], "cinta")


## Avanzar de era: flecha dorada que sube entre las dos columnas de un monumento, de capiteles azules.
func _avanzar_de_era(l: Lienzo) -> void:
	l.caja(Vector3(0, 0, -10.6), Basis(Vector3(12.0, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 1.8)), _m["roca"], "base")
	for x: float in [-9.6, 9.6]:
		l.caja(Vector3(x, 0, -3.4), Basis(Vector3(1.7, 0, 0), Vector3(0, 2.0, 0), Vector3(0, 0, 5.6)), _m["roca"], "columna%d" % int(x))
		l.caja(Vector3(x, 1.0, 3.4), Basis(Vector3(2.7, 0, 0), Vector3(0, 2.4, 0), Vector3(0, 0, 1.4)), _m["azul"], "capitel%d" % int(x))
	l.caja(Vector3(0, 5.0, -1.6), Basis(Vector3(2.5, 0, 0), Vector3(0, 1.0, 0), Vector3(0, 0, 6.4)), _m["oro"], "asta")
	l.cara([Vector3(-7.6, 6.0, 4.4), Vector3(0, 6.0, 13.0), Vector3(7.6, 6.0, 4.4)], _m["oro"], "punta")


## Montar guardia: atalaya de piedra con almenas y ventana.
func _atalaya(l: Lienzo) -> void:
	l.caja(Vector3(0, 0, -3.0), Basis(Vector3(5.0, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 8.0)), _m["roca"], "torre")
	l.caja(Vector3(0, 0, 5.6), Basis(Vector3(7.4, 0, 0), Vector3(0, 3.6, 0), Vector3(0, 0, 2.0)), _m["roca"], "adarve")
	for x: float in [-5.8, 0.0, 5.8]:
		l.caja(Vector3(x, 0, 9.6), Basis(Vector3(1.7, 0, 0), Vector3(0, 3.6, 0), Vector3(0, 0, 2.0)), _m["roca"], "almena")
	l.caja(Vector3(0, 3.4, -1.0), Basis(Vector3(1.5, 0, 0), Vector3(0, 0.6, 0), Vector3(0, 0, 2.8)), _m["azul"], "ventana")


## Descansar: hoguera de dos leños cruzados.
func _hoguera(l: Lienzo) -> void:
	l.elipsoide(Vector3(0, 0, 0.5), Basis(Vector3(6.0, 0, 0), Vector3(0, 2.4, 0), Vector3(0, 0, 6.6)), _m["rojo"], "llama")
	l.cara([Vector3(-5.4, 1.0, 3.0), Vector3(1.0, 1.0, 12.0), Vector3(5.4, 1.0, 3.0)], _m["rojo"], "llama")
	l.elipsoide(Vector3(0, 2.0, -1.0), Basis(Vector3(3.4, 0, 0), Vector3(0, 2.0, 0), Vector3(0, 0, 5.0)), _m["oro"], "brasa")
	l.capsula(Vector3(-9.0, 3.0, -9.0), Vector3(9.0, 3.0, -5.0), 2.0, 2.0, _m["madera"], "leno")
	l.capsula(Vector3(9.0, 4.0, -9.0), Vector3(-9.0, 4.0, -5.0), 2.0, 2.0, _m["madera"], "leno2")


## Mercado: puesto con toldo azul y blanco y fruta en el mostrador.
func _tenderete(l: Lienzo) -> void:
	for x: float in [-8.6, 8.6]:
		l.capsula(Vector3(x, 0, -10.0), Vector3(x, 0, 5.0), 1.0, 1.0, _m["asta"], "poste%d" % int(x))
	for i in 5:
		var x := -10.0 + i * 4.0
		l.cara([Vector3(x * 0.8, 2.0, 11.5), Vector3((x + 4.0) * 0.8, 2.0, 11.5), Vector3((x + 4.0) * 1.1, 2.0, 2.5), Vector3(x * 1.1, 2.0, 2.5)],
			_m["azul"] if i % 2 == 0 else _m["roca"], "franja%d" % i)
	l.caja(Vector3(0, 2.0, -7.6), Basis(Vector3(9.8, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 3.4)), _m["madera"], "mostrador")
	for q: Array in [[-5.4, "rojo"], [0.0, "oro"], [5.4, "verde"]]:
		_esfera(l, Vector3(q[0], 4.0, -2.8), 2.5, q[1], "fruta%d" % int(q[0]))


## Puesto comercial: tienda redonda de lona a rayas con banderín.
func _tienda(l: Lienzo) -> void:
	for i in 5:
		var x := -10.0 + i * 4.0
		var lona: Variant = _m["rojo"] if i % 2 == 0 else _m["piel"]
		l.cara([Vector3(x * 0.12, 1.0, 9.5), Vector3((x + 4.0) * 0.12, 1.0, 9.5), Vector3((x + 4.0) * 1.12, 1.0, -0.5), Vector3(x * 1.12, 1.0, -0.5)], lona, "techo%d" % i)
		l.caja(Vector3((x + 2.0) * 0.95, 0, -5.6), Basis(Vector3(2.0, 0, 0), Vector3(0, 1.0, 0), Vector3(0, 0, 5.0)), lona, "pared%d" % i)
	l.caja(Vector3(0, 3.0, -6.6), Basis(Vector3(2.2, 0, 0), Vector3(0, 0.6, 0), Vector3(0, 0, 4.0)), _m["madera"], "puerta")
	l.cara([Vector3(0.4, 2.0, 13.4), Vector3(7.0, 2.0, 11.4), Vector3(0.4, 2.0, 9.0)], _m["oro"], "banderin")


## Saco atado con una moneda delante.
func _saco(l: Lienzo, c: Vector3, k: float) -> void:
	l.elipsoide(c + Vector3(0, 0, -3.0) * k, Basis(Vector3(9.0 * k, 0, 0), Vector3(0, 6.0 * k, 0), Vector3(0, 0, 7.6 * k)), _m["madera"], "saco")
	l.elipsoide(c + Vector3(0, 0, 8.6) * k, Basis(Vector3(4.8 * k, 0, 0), Vector3(0, 3.0 * k, 0), Vector3(0, 0, 3.0 * k)), _m["madera"], "boca")
	l.elipsoide(c + Vector3(0, 1.0, 5.2) * k, Basis(Vector3(4.2 * k, 0, 0), Vector3(0, 3.4 * k, 0), Vector3(0, 0, 1.5 * k)), _m["rojo"], "cuerda")
	l.elipsoide(c + Vector3(0, 6.6, -3.4) * k, Basis(Vector3(4.6 * k, 0, 0), Vector3(0, 1.4 * k, 0), Vector3(0, 0, 4.6 * k)), _m["oro"], "moneda")


## Ruta: una flecha que va y otra que vuelve, con una moneda en medio.
func _ida_y_vuelta(l: Lienzo) -> void:
	for lado: float in [1.0, -1.0]:
		l.capsula(Vector3(-9.0, 0, 7.4) * lado, Vector3(3.0, 0, 7.4) * lado, 1.7, 1.7, _m["azul"], "asta%d" % int(lado))
		l.cara([Vector3(2.4, 0, 12.6) * lado, Vector3(11.0, 0, 7.4) * lado, Vector3(2.4, 0, 2.2) * lado], _m["azul"], "punta%d" % int(lado))
	l.elipsoide(Vector3(0, 6.0, 0), Basis(Vector3(3.8, 0, 0), Vector3(0, 1.6, 0), Vector3(0, 0, 3.8)), _m["oro"], "moneda")


## Ataque: dos espadas cruzadas.
func _espadas(l: Lienzo) -> void:
	for lado: float in [-1.0, 1.0]:
		var y: float = lado * 1.5 + 1.5
		l.capsula(Vector3(-3.6 * lado, y, -3.6), Vector3(9.6 * lado, y, 9.8), 1.9, 1.0, _m["blanco"], "hoja%d" % int(lado))
		l.capsula(Vector3(-7.4 * lado, y, -1.0), Vector3(-1.0 * lado, y, -7.4), 1.4, 1.4, _m["oro"], "gavilan%d" % int(lado))
		l.capsula(Vector3(-5.4 * lado, y, -5.4), Vector3(-9.6 * lado, y, -9.6), 1.6, 1.6, _m["rojo"], "puno%d" % int(lado))


## Armadura: peto de acero con hombreras y ribete dorado.
func _coraza(l: Lienzo) -> void:
	for x: float in [-7.8, 7.8]:
		l.elipsoide(Vector3(x, 0, 5.6), Basis(Vector3(4.2, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 4.0)), _m["blanco"], "hombrera%d" % int(x))
	l.cara([Vector3(-6.8, 2.0, 9.6), Vector3(-3.0, 2.0, 9.6), Vector3(0, 2.0, 6.0), Vector3(3.0, 2.0, 9.6), Vector3(6.8, 2.0, 9.6),
		Vector3(7.4, 2.0, -1.0), Vector3(5.4, 2.0, -6.0), Vector3(-5.4, 2.0, -6.0), Vector3(-7.4, 2.0, -1.0)], _m["roca"], "peto")
	l.capsula(Vector3(0, 3.6, 4.0), Vector3(0, 3.6, -5.0), 0.9, 0.9, _m["blanco"], "nervio")
	l.caja(Vector3(0, 3.0, -8.4), Basis(Vector3(6.2, 0, 0), Vector3(0, 1.0, 0), Vector3(0, 0, 1.7)), _m["oro"], "cinto")


## Alcance: arco tensado con la flecha hacia la derecha.
func _arco(l: Lienzo) -> void:
	var antes := Vector3.ZERO
	for i in 7:
		var a: float = lerpf(-1.25, 1.25, i / 6.0)
		var p := Vector3(cos(a) * 11.0 - 5.0, 0, sin(a) * 11.4)
		if i > 0:
			l.capsula(antes, p, 1.6, 1.6, _m["madera"], "arco")
		antes = p
	for z: float in [-10.4, 10.4]:
		l.capsula(Vector3(-1.6, 1.0, z), Vector3(-7.6, 1.0, 0), 0.6, 0.6, _m["blanco"], "cuerda")
	l.capsula(Vector3(-8.6, 3.0, 0), Vector3(7.0, 3.0, 0), 1.0, 1.0, _m["oro"], "flecha")
	l.cara([Vector3(6.4, 4.0, 3.6), Vector3(12.4, 4.0, 0), Vector3(6.4, 4.0, -3.6)], _m["rojo"], "punta")


## Vida: corazón rojo con brillo.
func _corazon(l: Lienzo) -> void:
	for x: float in [-4.7, 4.7]:
		_esfera(l, Vector3(x, 0, 3.6), 5.9, "rojo", "corazon")
	l.cara([Vector3(-10.0, 0, 0.6), Vector3(10.0, 0, 0.6), Vector3(0, 0, -11.0)], _m["rojo"], "corazon")
	l.capsula(Vector3(-5.0, 0, 0.0), Vector3(0, 0, -7.6), 4.4, 2.0, _m["rojo"], "corazon")
	l.capsula(Vector3(5.0, 0, 0.0), Vector3(0, 0, -7.6), 4.4, 2.0, _m["rojo"], "corazon")


## Casillas por turno: bota con vuelta dorada.
func _bota(l: Lienzo) -> void:
	l.capsula(Vector3(-3.6, 0, 7.0), Vector3(-3.6, 0, -4.4), 4.2, 3.8, _m["madera"], "bota")
	l.capsula(Vector3(-3.0, 0, -5.4), Vector3(6.4, 0, -6.2), 3.9, 3.2, _m["madera"], "bota")
	l.caja(Vector3(-3.6, 1.0, 9.0), Basis(Vector3(5.6, 0, 0), Vector3(0, 4.4, 0), Vector3(0, 0, 1.9)), _m["oro"], "vuelta")
	l.caja(Vector3(1.4, 1.0, -10.4), Basis(Vector3(9.0, 0, 0), Vector3(0, 4.0, 0), Vector3(0, 0, 1.3)), _m["roca"], "suela")


## Turnos: reloj de arena.
func _reloj_de_arena(l: Lienzo) -> void:
	l.cara([Vector3(-6.0, 0, 9.0), Vector3(6.0, 0, 9.0), Vector3(1.0, 0, 0), Vector3(6.0, 0, -9.0), Vector3(-6.0, 0, -9.0), Vector3(-1.0, 0, 0)],
		_m["blanco"], "vidrio")
	l.cara([Vector3(-3.9, 2.0, 5.4), Vector3(3.9, 2.0, 5.4), Vector3(0, 2.0, 0.4)], _m["oro"], "arena")
	l.cara([Vector3(-5.0, 2.0, -8.4), Vector3(5.0, 2.0, -8.4), Vector3(0, 2.0, -3.2)], _m["oro"], "arena2")
	for z: float in [-10.2, 10.2]:
		l.caja(Vector3(0, 3.0, z), Basis(Vector3(8.0, 0, 0), Vector3(0, 1.0, 0), Vector3(0, 0, 1.6)), _m["madera"], "tapa%d" % int(z))


## Sin órdenes: admiración dorada.
func _aviso(l: Lienzo) -> void:
	l.capsula(Vector3(0, 0, 8.6), Vector3(0, 0, -1.6), 3.5, 1.9, _m["oro"], "palo")
	_esfera(l, Vector3(0, 0, -8.4), 2.9, "oro", "punto")


## Baja: calavera.
func _calavera(l: Lienzo) -> void:
	l.caja(Vector3(0, 0, -7.0), Basis(Vector3(4.6, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 3.6)), _m["blanco"], "craneo")
	l.elipsoide(Vector3(0, 0, 2.4), Basis(Vector3(9.4, 0, 0), Vector3(0, 6.0, 0), Vector3(0, 0, 8.4)), _m["blanco"], "craneo")
	for x: float in [-3.9, 3.9]:
		l.elipsoide(Vector3(x, 7.0, 4.6), Basis(Vector3(2.7, 0, 0), Vector3(0, 0.8, 0), Vector3(0, 0, 2.9)), _m["madera"], "ojo%d" % int(x))
	l.elipsoide(Vector3(0, 7.0, -0.6), Basis(Vector3(1.1, 0, 0), Vector3(0, 0.8, 0), Vector3(0, 0, 1.4)), _m["madera"], "nariz")
	for x: float in [-1.8, 1.8]:
		l.capsula(Vector3(x, 5.0, -5.6), Vector3(x, 5.0, -8.0), 0.5, 0.5, _m["madera"], "diente")


## Edad: templete con frontón dorado y tres columnas.
func _columna(l: Lienzo) -> void:
	l.cara([Vector3(-11.4, 1.0, 4.0), Vector3(0, 1.0, 11.6), Vector3(11.4, 1.0, 4.0)], _m["oro"], "fronton")
	l.caja(Vector3(0, 0, 2.6), Basis(Vector3(10.4, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 1.5)), _m["roca"], "dintel")
	for x: float in [-7.6, 0.0, 7.6]:
		l.caja(Vector3(x, 0, -3.8), Basis(Vector3(1.9, 0, 0), Vector3(0, 2.0, 0), Vector3(0, 0, 5.0)), _m["roca"], "columna%d" % int(x))
	l.caja(Vector3(0, 1.0, -9.8), Basis(Vector3(11.4, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 1.6)), _m["roca"], "base")


## Mejoras: libro abierto con una flecha dorada que sube.
func _libro(l: Lienzo) -> void:
	for lado: float in [-1.0, 1.0]:
		l.cara([Vector3(0, 0, -10.4), Vector3(11.6 * lado, 0, -7.6), Vector3(11.6 * lado, 0, 5.4), Vector3(0, 0, 2.6)], _m["azul"], "tapa%d" % int(lado))
		l.cara([Vector3(0.6 * lado, 1.0, -7.8), Vector3(9.8 * lado, 1.0, -5.4), Vector3(9.8 * lado, 1.0, 7.4), Vector3(0.6 * lado, 1.0, 4.6)],
			_m["blanco"], "hoja%d" % int(lado))
	l.caja(Vector3(0, 5.0, -1.0), Basis(Vector3(1.9, 0, 0), Vector3(0, 1.0, 0), Vector3(0, 0, 5.4)), _m["oro"], "asta")
	l.cara([Vector3(-6.0, 6.0, 4.0), Vector3(0, 6.0, 12.0), Vector3(6.0, 6.0, 4.0)], _m["oro"], "punta")


## Rendirse: bandera blanca.
func _bandera_blanca(l: Lienzo) -> void:
	l.capsula(Vector3(-7.0, 0, -11.0), Vector3(-7.0, 0, 11.0), 1.3, 1.3, _m["asta"], "asta")
	l.cara([Vector3(-5.6, 1.0, 10.4), Vector3(2.0, 1.0, 8.6), Vector3(10.4, 1.0, 10.4), Vector3(10.4, 1.0, -1.6), Vector3(2.0, 1.0, -3.4),
		Vector3(-5.6, 1.0, -1.6)], _m["blanco"], "pano")


## Saltar: dos puntas azules hacia la derecha y un tope.
func _saltar(l: Lienzo) -> void:
	for x: float in [-10.0, -1.6]:
		l.cara([Vector3(x, 0, 8.6), Vector3(x + 8.6, 0, 0), Vector3(x, 0, -8.6)], _m["azul"], "punta%d" % int(x))
	l.caja(Vector3(9.2, 0, 0), Basis(Vector3(1.7, 0, 0), Vector3(0, 1.0, 0), Vector3(0, 0, 8.4)), _m["azul"], "tope")


## Rodeado: un punto rojo cerrado entre dos arcos dorados.
func _rodeado(l: Lienzo) -> void:
	_esfera(l, Vector3.ZERO, 6.6, "rojo", "blanco")
	for lado: float in [-1.0, 1.0]:
		var antes := Vector3.ZERO
		for i in 7:
			var a: float = lerpf(-1.05, 1.05, i / 6.0)
			var p := Vector3(cos(a) * 11.0 * lado, 0, sin(a) * 11.0)
			if i > 0:
				l.capsula(antes, p, 1.7, 1.7, _m["oro"], "arco%d" % int(lado))
			antes = p


## Vado: tres olas y las piedras por las que se cruza.
func _vado(l: Lienzo) -> void:
	for i in 3:
		var antes := Vector3.ZERO
		for k in 9:
			var p := Vector3(-10.4 + k * 2.6, 0, 7.4 - i * 7.0 + sin(k * PI / 2.0) * 1.7)
			if k > 0:
				l.capsula(antes, p, 1.5, 1.5, _m["azul"], "ola%d" % i)
			antes = p
	l.elipsoide(Vector3(-4.6, 4.0, 3.6), Basis(Vector3(3.8, 0, 0), Vector3(0, 2.0, 0), Vector3(0, 0, 2.5)), _m["roca"], "piedra1")
	l.elipsoide(Vector3(4.8, 4.0, -3.6), Basis(Vector3(4.2, 0, 0), Vector3(0, 2.0, 0), Vector3(0, 0, 2.7)), _m["roca"], "piedra2")


## Cobertura: un árbol con un escudo delante.
func _cobertura(l: Lienzo) -> void:
	l.capsula(Vector3(-2.6, 0, -10.6), Vector3(-2.6, 0, -1.0), 1.9, 1.6, _m["madera"], "tronco")
	_esfera(l, Vector3(-6.6, 0, 1.6), 5.0, "verde", "copa")
	_esfera(l, Vector3(2.0, 0, 2.4), 5.4, "verde", "copa")
	_esfera(l, Vector3(-2.4, 1.0, 6.4), 5.4, "verde", "copa")
	l.elipsoide(Vector3(5.6, 5.0, -5.0), Basis(Vector3(5.4, 0, 0), Vector3(0, 1.4, 0), Vector3(0, 0, 6.6)), _m["oro"], "borde")
	l.elipsoide(Vector3(5.6, 6.4, -5.0), Basis(Vector3(3.9, 0, 0), Vector3(0, 1.4, 0), Vector3(0, 0, 5.1)), _m["azul"], "escudo")


## General: una estrella dorada sobre una cinta azul.
func _general(l: Lienzo) -> void:
	for lado: float in [-1.0, 1.0]:
		l.cara([Vector3(1.5 * lado, -3.0, 0), Vector3(8.0 * lado, -3.0, -1.0), Vector3(9.6 * lado, -3.0, -12.4), Vector3(6.2 * lado, -3.0, -9.8), Vector3(3.0 * lado, -3.0, -12.4)], _m["azul"], "cinta%d" % int(lado))
	var c := Vector3(0, 3.0, 1.6)
	for k in 5: # cada punta, dos caras con distinta luz
		var a := PI / 2 + TAU * k / 5.0
		var punta := Vector3(cos(a) * 11.6, 0, 1.6 + sin(a) * 11.6)
		for lado: float in [-1.0, 1.0]:
			var b := a + lado * PI / 5.0
			l.cara([c, Vector3(cos(b) * 5.2, 0, 1.6 + sin(b) * 5.2), punta], _m["oro"], "estrella")


## Suministros: una rueda de carro con un saco de grano delante.
func _suministros(l: Lienzo) -> void:
	var antes := Vector3.ZERO
	for k in 17:
		var a := TAU * k / 16.0
		var p := Vector3(-1.6 + cos(a) * 9.6, 0, 1.6 + sin(a) * 9.6)
		if k > 0:
			l.capsula(antes, p, 1.7, 1.7, _m["piel"], "llanta")
		antes = p
	for k in 3:
		var d := Vector3(sin(PI * k / 3.0), 0, cos(PI * k / 3.0)) * 8.6
		l.capsula(Vector3(-1.6, -1.0, 1.6) - d, Vector3(-1.6, -1.0, 1.6) + d, 1.3, 1.3, _m["piel"], "radio%d" % k)
	_esfera(l, Vector3(-1.6, 2.0, 1.6), 2.8, "oro", "buje")
	l.elipsoide(Vector3(6.6, 6.0, -6.2), Basis(Vector3(5.2, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 5.0)), _m["blanco"], "saco")
	l.elipsoide(Vector3(6.6, 6.0, 0.2), Basis(Vector3(2.6, 0, 0), Vector3(0, 2.0, 0), Vector3(0, 0, 1.6)), _m["blanco"], "boca")
	l.capsula(Vector3(4.6, 8.0, -1.4), Vector3(8.6, 8.0, -1.4), 0.9, 0.9, _m["azul"], "cuerda")


## Emboscar: dos ojos que miran desde un matorral.
func _emboscada(l: Lienzo) -> void:
	for q: Array in [[-7.0, -2.6, 5.6], [7.0, -2.6, 5.6], [-3.6, 4.2, 6.0], [4.0, 4.2, 6.0], [0.0, -4.4, 6.6]]:
		_esfera(l, Vector3(q[0], 0, q[1]), q[2], "verde", "mata")
	l.elipsoide(Vector3(0, 7.4, 0.4), Basis(Vector3(9.4, 0, 0), Vector3(0, 1.0, 0), Vector3(0, 0, 4.2)), _m["madera"], "sombra")
	for x: float in [-4.0, 4.0]:
		l.elipsoide(Vector3(x, 9.4, 0.4), Basis(Vector3(2.7, 0, 0), Vector3(0, 1.0, 0), Vector3(0, 0, 2.4)), _m["oro"], "ojo%d" % int(x))


## Retirarse: un corazón y una flecha que vuelve.
func _retirada(l: Lienzo) -> void:
	for x: float in [-0.6, 6.6]:
		_esfera(l, Vector3(x, 0, 5.6), 4.4, "rojo", "corazon")
	l.cara([Vector3(-4.6, 0.5, 4.4), Vector3(10.6, 0.5, 4.4), Vector3(3.0, 0.5, -6.4)], _m["rojo"], "corazon")
	l.capsula(Vector3(-3.6, 6.0, -6.4), Vector3(10.0, 6.0, -6.4), 2.3, 2.3, _m["azul"], "asta")
	l.cara([Vector3(-3.0, 6.0, 0.4), Vector3(-11.4, 6.0, -6.4), Vector3(-3.0, 6.0, -13.2)], _m["azul"], "punta")
