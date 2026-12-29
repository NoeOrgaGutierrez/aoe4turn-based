extends RefCounted
## Piezas extra para edificios de piedra, hierro y madera que no cubre `edificio.gd`: caras en un plano, arcos, almenas,
## ruedas, tejados que no están centrados en la huella y cabrios a juego. Todo se mide en casillas desde el centro de la
## huella y en alturas de pantalla, igual que `Edificio`.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")


## Polígono convexo en el plano gx = `gx` (cara derecha). `pts`: Vector2(gy, altura).
static func cara_x(l: Lienzo, gx: float, pts: Array, mat: int, grupo: String) -> void:
	l.cara(pts.map(func(p: Vector2) -> Vector3: return Lienzo.casilla(gx, p.x, p.y)), mat, grupo)


## Polígono convexo en el plano gy = `gy` (cara izquierda). `pts`: Vector2(gx, altura).
static func cara_y(l: Lienzo, gy: float, pts: Array, mat: int, grupo: String) -> void:
	l.cara(pts.map(func(p: Vector2) -> Vector3: return Lienzo.casilla(p.x, gy, p.y)), mat, grupo)


## Contorno de un vano con arco de medio punto, centrado en `u`, de medio ancho `mitad` (casillas) y de `z0` a `z1`.
static func arco(u: float, mitad: float, z0: float, z1: float, lados: int = 8) -> Array:
	var r: float = mitad * 32.0
	var zc: float = maxf(z0, z1 - r)
	var pts: Array = [Vector2(u - mitad, z0), Vector2(u + mitad, z0), Vector2(u + mitad, zc)]
	for k in range(1, lados):
		var a: float = PI * k / lados
		pts.append(Vector2(u + mitad * cos(a), zc + minf(r, z1 - zc) * sin(a)))
	pts.append(Vector2(u - mitad, zc))
	return pts


## Rueda vertical de radio `r` (píxeles) centrada en `c` a la altura `z`, en el plano gy = `p` (`en_gy`) o gx = `p`.
static func rueda(l: Lienzo, en_gy: bool, p: float, c: float, z: float, r: float, madera: int, hierro: int,
		radios: int = 8, aro: float = 1.5, giro: float = 0.0) -> void:
	var pt := func(a: float, rr: float) -> Vector3:
		var u: float = c + rr * cos(a) / 32.0
		var h: float = z + rr * sin(a)
		return Lienzo.casilla(u, p, h) if en_gy else Lienzo.casilla(p, u, h)
	var lados: int = 14
	for k in lados:
		l.capsula(pt.call(giro + TAU * k / lados, r), pt.call(giro + TAU * (k + 1) / lados, r), aro, aro, madera, "rueda")
	for k in radios:
		l.capsula(pt.call(0.0, 0.0), pt.call(giro + TAU * k / radios, r), 1.0, 1.0, madera, "rueda")
	l.elipsoide(pt.call(0.0, 0.0), Basis(Vector3(2.2, 0, 0), Vector3(0, 2.2, 0), Vector3(0, 0, 2.2)), hierro, "rueda")


## Disco plano (polígono regular) en el plano gy = `p` (`en_gy`) o gx = `p`, centrado en `c` a la altura `z`, de radio `r`.
static func disco(l: Lienzo, en_gy: bool, p: float, c: float, z: float, r: float, mat: int, grupo: String,
		lados: int = 14) -> void:
	var pts: Array = []
	for k in lados:
		var a: float = TAU * k / lados
		pts.append(Vector2(c + r * cos(a) / 32.0, z + r * sin(a)))
	if en_gy:
		cara_y(l, p, pts, mat, grupo)
	else:
		cara_x(l, p, pts, mat, grupo)


## Bandera ondeante en el plano gy = `gy`: sale de (`gx`, altura `z`) hacia +gx, de `largo` casillas y `alto` píxeles, en
## `n` tiras que suben y bajan según `fase` (radianes). `punta` la hace acabar en pico (0 = rectangular, 1 = triangular).
static func bandera(l: Lienzo, gx: float, gy: float, z: float, largo: float, alto: float, fase: float, mat: int,
		n: int = 6, amplitud: float = 2.4, punta: float = 0.45) -> void:
	for k in n:
		var t0: float = float(k) / n
		var t1: float = float(k + 1) / n
		var o0: float = amplitud * sin(fase + t0 * 5.0) * t0
		var o1: float = amplitud * sin(fase + t1 * 5.0) * t1
		var a0: float = alto * (1.0 - punta * t0)
		var a1: float = alto * (1.0 - punta * t1)
		l.cara([Lienzo.casilla(gx + largo * t0, gy, z + o0), Lienzo.casilla(gx + largo * t1, gy, z + o1),
			Lienzo.casilla(gx + largo * t1, gy, z + o1 - a1), Lienzo.casilla(gx + largo * t0, gy, z + o0 - a0)], mat, "bandera")


## Almenas sobre el borde de un rectángulo a la altura `z`: merlones de `alto` píxeles cada `paso` casillas.
static func almenas(l: Lienzo, gx0: float, gx1: float, gy0: float, gy1: float, z: float, alto: float, mat: int,
		paso: float = 0.30, ancho: float = 0.13, grosor: float = 0.09) -> void:
	var nx: int = maxi(1, roundi((gx1 - gx0) / paso))
	var ny: int = maxi(1, roundi((gy1 - gy0) / paso))
	for k in nx + 1:
		var g: float = gx0 + (gx1 - gx0) * k / nx
		for s: float in [gy0, gy1]:
			var d: float = grosor if s == gy0 else -grosor
			Edificio.caja(l, g - ancho / 2, g + ancho / 2, minf(s, s + d), maxf(s, s + d), z, z + alto, mat, "almena")
	for k in range(1, ny):
		var g: float = gy0 + (gy1 - gy0) * k / ny
		for s: float in [gx0, gx1]:
			var d: float = grosor if s == gx0 else -grosor
			Edificio.caja(l, minf(s, s + d), maxf(s, s + d), g - ancho / 2, g + ancho / 2, z, z + alto, mat, "almena")


## Tejado a dos aguas con la cumbrera a lo largo de gx, para un edificio que no está centrado: el alero va de (`gx0`, `gy0`)
## a (`gx1`, `gy1`). Las dos vertientes llevan un canto grueso y el piñón de la derecha se dibuja aparte (`fronton`).
static func tejado(l: Lienzo, gx0: float, gx1: float, gy0: float, gy1: float, z_alero: float, cumbre: float,
		cubierta: int, viga: int, grueso: float = 2.6) -> void:
	var gm: float = (gy0 + gy1) / 2.0
	for s: float in [gy1, gy0]:
		l.cara([Lienzo.casilla(gx0, s, z_alero), Lienzo.casilla(gx1, s, z_alero), Lienzo.casilla(gx1, gm, cumbre),
			Lienzo.casilla(gx0, gm, cumbre)], cubierta, "tejado")
		l.capsula(Lienzo.casilla(gx0, s, z_alero), Lienzo.casilla(gx1, s, z_alero), grueso, grueso, cubierta, "tejado")
		l.capsula(Lienzo.casilla(gx1, s, z_alero), Lienzo.casilla(gx1, gm, cumbre), grueso * 0.8, grueso * 0.8, cubierta,
			"tejado")
	l.capsula(Lienzo.casilla(gx0, gm, cumbre), Lienzo.casilla(gx1, gm, cumbre), 2.2, 2.2, viga, "cumbrera")


## Piñón triangular en el plano gx = `gx`, de `gy0` a `gy1` y de `z0` a la cumbre.
static func fronton(l: Lienzo, gx: float, gy0: float, gy1: float, z0: float, cumbre: float, mat: int) -> void:
	cara_x(l, gx, [Vector2(gy1, z0), Vector2(gy0, z0), Vector2((gy0 + gy1) / 2.0, cumbre)], mat, "muro")


## Cabrios de un tejado sin cubrir (a juego con `tejado`): uno cada `paso` casillas, más las correas.
static func cabrios(l: Lienzo, gx0: float, gx1: float, gy0: float, gy1: float, z_alero: float, cumbre: float, viga: int,
		paso: float = 0.34) -> void:
	var gm: float = (gy0 + gy1) / 2.0
	var n: int = maxi(1, roundi((gx1 - gx0) / paso))
	for k in n + 1:
		var g: float = gx0 + (gx1 - gx0) * k / n
		for s: float in [gy1, gy0]:
			l.capsula(Lienzo.casilla(g, s, z_alero), Lienzo.casilla(g, gm, cumbre), 1.3, 1.3, viga, "cabrios")
	l.capsula(Lienzo.casilla(gx0, gm, cumbre), Lienzo.casilla(gx1, gm, cumbre), 1.8, 1.8, viga, "cumbrera")
	for s: float in [gy1, gy0]:
		var t: float = 0.45
		var z: float = z_alero + (cumbre - z_alero) * t
		l.capsula(Lienzo.casilla(gx0, s + (gm - s) * t, z), Lienzo.casilla(gx1, s + (gm - s) * t, z), 1.1, 1.1, viga, "cabrios")


## Franja de cubierta en la vertiente delantera (la de gy mayor), de `a` a `b` en gx y entre los tramos `t0` y `t1` (0..1
## de alero a cumbrera), para las fases de obra.
static func franja(l: Lienzo, gy0: float, gy1: float, z_alero: float, cumbre: float, a: float, b: float, t0: float,
		t1: float, cubierta: int) -> void:
	var gm: float = (gy0 + gy1) / 2.0
	var p := func(g: float, t: float) -> Vector3:
		return Lienzo.casilla(g, gy1 + (gm - gy1) * t, z_alero + (cumbre - z_alero) * t)
	l.cara([p.call(a, t0), p.call(b, t0), p.call(b, t1), p.call(a, t1)], cubierta, "tejado")
