extends RefCounted
## Piezas comunes de los edificios (casa, aserradero, molino...): bloques, entramado, tejado a dos aguas, puertas y
## ventanas, chimenea, barriles, matas, estandarte y humo. Salen de `ejemplos/cabana.gd`.
## Todo se mide en casillas desde el centro de la huella (`Lienzo.casilla`) y en alturas de pantalla.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
## Plano de las caras de los muros, un poco por delante del muro (0,68) para que puertas y ventanas se vean.
const PLANO := 0.73


## Caja que va de `gx0` a `gx1` y de `gy0` a `gy1` casillas, entre dos alturas.
static func caja(l: Lienzo, gx0: float, gx1: float, gy0: float, gy1: float, z0: float, z1: float, mat: int,
		grupo: String) -> void:
	var c := Lienzo.casilla((gx0 + gx1) / 2, (gy0 + gy1) / 2, (z0 + z1) / 2)
	l.caja(c, Basis(Lienzo.casilla((gx1 - gx0) / 2, 0), Lienzo.casilla(0, (gy1 - gy0) / 2),
		Lienzo.casilla(0, 0, (z1 - z0) / 2)), mat, grupo)


## Bloque cuadrado centrado, de `a` a `b` casillas.
static func bloque(l: Lienzo, a: float, b: float, z0: float, z1: float, mat: int, grupo: String) -> void:
	caja(l, a, b, a, b, z0, z1, mat, grupo)


## Bloque cuadrado de medio lado `m` centrado en (gx, gy).
static func bloque_en(l: Lienzo, gx: float, gy: float, m: float, z0: float, z1: float, mat: int, grupo: String) -> void:
	caja(l, gx - m, gx + m, gy - m, gy + m, z0, z1, mat, grupo)


## Rectángulo plano en la cara izquierda (gy = plano) o derecha (gx = plano), centrado en `g` con medio ancho `m`.
static func hueco(l: Lienzo, izquierda: bool, g: float, m: float, z0: float, z1: float, mat: int, grupo: String,
		plano: float = PLANO) -> void:
	var p := func(u: float, z: float) -> Vector3:
		return Lienzo.casilla(u, plano, z) if izquierda else Lienzo.casilla(plano, u, z)
	l.cara([p.call(g - m, z0), p.call(g + m, z0), p.call(g + m, z1), p.call(g - m, z1)], mat, grupo)


## Puerta o ventana con marco de madera alrededor del vano.
static func abertura(l: Lienzo, izquierda: bool, g: float, m: float, z0: float, z1: float, marco: int, relleno: int,
		grupo: String) -> void:
	hueco(l, izquierda, g, m + 0.045, z0, z1 + 2.0, marco, grupo, PLANO - 0.005)
	hueco(l, izquierda, g, m, z0, z1, relleno, grupo, PLANO + 0.005)


## Entramado de vigas en las dos caras que se ven: dos soleras y postes en `postes` (casillas).
static func entramado(l: Lienzo, viga: int, z0: float, z1: float, postes: Array, lado: float = 0.70) -> void:
	for h: float in [z0 + 1.0, z1 - 1.0]:
		l.capsula(Lienzo.casilla(-lado, lado, h), Lienzo.casilla(lado, lado, h), 1.5, 1.5, viga, "entramado")
		l.capsula(Lienzo.casilla(lado, -lado, h), Lienzo.casilla(lado, lado, h), 1.5, 1.5, viga, "entramado")
	for g: float in postes:
		l.capsula(Lienzo.casilla(g, lado, z0), Lienzo.casilla(g, lado, z1), 1.4, 1.4, viga, "entramado")
		l.capsula(Lienzo.casilla(lado, g, z0), Lienzo.casilla(lado, g, z1), 1.4, 1.4, viga, "entramado")


## Punto de la vertiente izquierda del tejado: `t` va de 0 (alero) a 1 (cumbrera).
static func en_vertiente(gx: float, t: float, alero: float, z_alero: float, cumbre: float) -> Vector3:
	return Lienzo.casilla(gx, alero * (1.0 - t), z_alero + (cumbre - z_alero) * t)


## Tejado a dos aguas con la cumbrera a lo largo de gx y el piñón a la derecha. `cubierta` es la paja o las tejas,
## `viga` los bordes y `muro` el piñón. Con `solo_tramo` (0..1) cubre solo esa parte de la vertiente (obra a medias).
static func tejado(l: Lienzo, alero: float, z_alero: float, cumbre: float, z_muro: float, cubierta: int, viga: int,
		muro: int, grueso: float = 2.6) -> void:
	for s: float in [1.0, -1.0]:
		l.cara([Lienzo.casilla(-alero, s * alero, z_alero), Lienzo.casilla(alero, s * alero, z_alero),
			Lienzo.casilla(alero, 0, cumbre), Lienzo.casilla(-alero, 0, cumbre)], cubierta, "tejado")
		l.capsula(Lienzo.casilla(-alero, s * alero, z_alero), Lienzo.casilla(alero, s * alero, z_alero), grueso, grueso,
			cubierta, "tejado")
		l.capsula(Lienzo.casilla(alero, s * alero, z_alero), Lienzo.casilla(alero, 0, cumbre), grueso * 0.8, grueso * 0.8,
			cubierta, "tejado")
	l.capsula(Lienzo.casilla(-alero, 0, cumbre), Lienzo.casilla(alero, 0, cumbre), 2.2, 2.2, viga, "cumbrera")
	l.cara([Lienzo.casilla(0.68, 0.68, z_muro), Lienzo.casilla(0.68, -0.68, z_muro),
		Lienzo.casilla(0.68, 0.0, cumbre - 3.0)], muro, "muro")


## Esqueleto del tejado sin cubrir: cabrios de alero a cumbrera en `gxs`, correas y cumbrera.
static func cabrios(l: Lienzo, alero: float, z_alero: float, cumbre: float, viga: int, gxs: Array) -> void:
	for g: float in gxs:
		for s: float in [1.0, -1.0]:
			l.capsula(Lienzo.casilla(g, s * alero, z_alero), Lienzo.casilla(g, 0, cumbre), 1.3, 1.3, viga, "cabrios")
	l.capsula(Lienzo.casilla(-alero, 0, cumbre), Lienzo.casilla(alero, 0, cumbre), 1.8, 1.8, viga, "cumbrera")
	for t: float in [0.45]:
		for s: float in [1.0, -1.0]:
			var z: float = z_alero + (cumbre - z_alero) * t
			l.capsula(Lienzo.casilla(-alero, s * alero * (1.0 - t), z), Lienzo.casilla(alero, s * alero * (1.0 - t), z),
				1.1, 1.1, viga, "cabrios")


## Franja de cubierta en la vertiente izquierda, de `gx0` a `gx1` y de `t0` a `t1`.
static func franja(l: Lienzo, alero: float, z_alero: float, cumbre: float, gx0: float, gx1: float, t0: float, t1: float,
		cubierta: int) -> void:
	l.cara([en_vertiente(gx0, t0, alero, z_alero, cumbre), en_vertiente(gx1, t0, alero, z_alero, cumbre),
		en_vertiente(gx1, t1, alero, z_alero, cumbre), en_vertiente(gx0, t1, alero, z_alero, cumbre)], cubierta, "tejado")


## Chimenea de piedra con remate.
static func chimenea(l: Lienzo, gx: float, gy: float, z0: float, z1: float, piedra: int) -> void:
	bloque_en(l, gx, gy, 0.13, z0, z1 - 4.0, piedra, "chimenea")
	bloque_en(l, gx, gy, 0.17, z1 - 4.0, z1, piedra, "chimenea")


## Barril con aros.
static func barril(l: Lienzo, gx: float, gy: float, madera: int, oscuro: int) -> void:
	l.torno(Lienzo.casilla(gx, gy, 2), Basis.IDENTITY, [[0.0, 3.6, 3.6], [5.0, 4.6, 4.6], [10.0, 3.8, 3.8]], madera, "barril")
	l.elipsoide(Lienzo.casilla(gx, gy, 11), Basis(Vector3(3.6, 0, 0), Vector3(0, 3.6, 0), Vector3(0, 0, 0.6)), oscuro, "barril")


## Pila de troncos a lo largo de gx: hilera de abajo y otra encima.
static func troncos(l: Lienzo, gx0: float, gx1: float, gy: float, madera: int, cantidad: int = 3) -> void:
	for k in cantidad:
		var y: float = gy + (k - (cantidad - 1) / 2.0) * 0.07
		l.capsula(Lienzo.casilla(gx0, y, 3.0), Lienzo.casilla(gx1, y, 3.0), 2.4, 2.4, madera, "troncos")
	if cantidad >= 3:
		l.capsula(Lienzo.casilla(gx0 + 0.04, gy, 7.0), Lienzo.casilla(gx1 - 0.04, gy, 7.0), 2.2, 2.2, madera, "troncos")


## Matas de hierba: [gx, gy, radio].
static func matas(l: Lienzo, lista: Array, mata: int) -> void:
	for m: Array in lista:
		var r: float = m[2]
		l.elipsoide(Lienzo.casilla(m[0], m[1], 2.0 + r * 0.6), Basis(Vector3(r * 1.3, 0, 0), Vector3(0, r, 0),
			Vector3(0, 0, r)), mata, "mata")


## Mástil con una bandera de color de equipo que cuelga de su punta hacia +gx (`largo` casillas).
static func estandarte(l: Lienzo, gx: float, gy: float, z0: float, z1: float, poste: int, tela: int,
		largo: float = 0.34) -> void:
	l.capsula(Lienzo.casilla(gx, gy, z0), Lienzo.casilla(gx, gy, z1), 1.2, 1.2, poste, "mastil")
	var alto: float = (z1 - z0) * 0.42
	l.cara([Lienzo.casilla(gx, gy + 0.02, z1 - 1.0), Lienzo.casilla(gx + largo, gy + 0.02, z1 - 1.0),
		Lienzo.casilla(gx + largo, gy + 0.02, z1 - 1.0 - alto), Lienzo.casilla(gx, gy + 0.02, z1 - 1.0 - alto)], tela, "estandarte")


## Columna de humo: bolas que suben, crecen y se encogen al final. `fase` (0..1) las desplaza para el bucle.
## `s` crece de 0 a `alto`; la bola de abajo se apoya en `base` (punto de pantalla encima de la chimenea).
static func humo(l: Lienzo, base: Vector3, humo_mat: int, fase: float, bolas: int, paso: float = 5.0) -> void:
	for j in bolas:
		var s: float = (j + fase) * paso
		if s > (bolas - 1) * paso + 0.01:
			continue
		var r: float = 2.6 + s * 0.09 - maxf(0.0, s - 13.0) * 0.30
		var p := base + Vector3(2.4 * sin(s * 0.33), 0, s / Lienzo.ALTO)
		l.elipsoide(p, Basis(Vector3(r, 0, 0), Vector3(0, r, 0), Vector3(0, 0, r)), humo_mat, "humo")
