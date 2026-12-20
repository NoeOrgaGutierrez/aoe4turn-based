extends RefCounted
## Arquitectura de las seis edades: paleta de materiales con rampas de 4-5 tonos, texturas (ladrillo, hormigón, cristal,
## adobe, troncos, pieles...) y piezas que se repiten entre edificios (empalizada, almenas, tejados, ventanas, hogueras,
## banderas, sacos, antenas...). Completa `edificio.gd`; todo se mide igual: casillas desde el centro de la huella
## (`Lienzo.casilla`) y alturas de pantalla en píxeles. Los edificios piden `Arq.materiales(l)` una vez por lienzo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

# ---- texturas ----


## Hiladas de ladrillo de `w`×`h` con la junta clara y cada ladrillo con su tono.
static func ladrillo(w: float, h: float) -> Callable:
	return func(p: Vector2) -> float:
		var fila: float = floorf(p.y / h)
		var x: float = p.x / w + fposmod(fila, 2.0) * 0.5
		if fposmod(p.y, h) < 1.1 or fposmod(x, 1.0) * w < 1.1:
			return 0.22
		return (Texturas.azar(int(floorf(x)), int(fila), 3) - 0.5) * 0.40 - 0.06


## Paneles de hormigón con juntas y manchas de humedad.
static func hormigon(w: float, h: float) -> Callable:
	return func(p: Vector2) -> float:
		if fposmod(p.x, w) < 1.0 or fposmod(p.y, h) < 1.0:
			return -0.30
		var mancha: float = (Texturas.azar(int(floorf(p.x / 7.0)), int(floorf(p.y / 11.0)), 4) - 0.5) * 0.20
		return mancha - (0.10 if fposmod(p.y, h) > h - 3.0 else 0.0)


## Cristal con parteluces y un reflejo en diagonal.
static func cristal(w: float, h: float) -> Callable:
	return func(p: Vector2) -> float:
		if fposmod(p.x, w) < 1.0 or fposmod(p.y, h) < 1.0:
			return -0.45
		var d: float = fposmod(p.x * 0.7 + p.y * 0.9, 22.0)
		var panel: float = (Texturas.azar(int(floorf(p.x / w)), int(floorf(p.y / h)), 6) - 0.5) * 0.18
		return panel + (0.30 if d < 3.5 else (0.14 if d < 6.0 else 0.0))


## Adobe: barro seco con grietas y remiendos.
static func adobe() -> Callable:
	return func(p: Vector2) -> float:
		var g: float = Texturas.azar(int(floorf(p.x / 6.0)), int(floorf(p.y / 5.0)), 8)
		var fino: float = (Texturas.azar(int(floorf(p.x / 2.0)), int(floorf(p.y / 2.0)), 9) - 0.5) * 0.18
		return fino + (-0.26 if g > 0.93 else (g - 0.5) * 0.14)


## Troncos horizontales de diámetro `d` (cara de un muro de rollizos): luz arriba, sombra abajo, junta oscura entre ellos.
static func troncos_h(d: float) -> Callable:
	return func(p: Vector2) -> float:
		var fila: float = floorf(p.y / d)
		var t: float = fposmod(p.y, d) / d
		var tono: float = (Texturas.azar(int(fila), 7, 2) - 0.5) * 0.26
		if t < 0.14:
			return -0.46
		return tono + (0.22 if t < 0.42 else (0.0 if t < 0.72 else -0.18))


## Troncos verticales de diámetro `d` (empalizada): redondos, con junta oscura.
static func troncos_v(d: float) -> Callable:
	return func(p: Vector2) -> float:
		var col: float = floorf(p.x / d)
		var t: float = fposmod(p.x, d) / d
		var tono: float = (Texturas.azar(int(col), 11, 2) - 0.5) * 0.26
		if t < 0.14:
			return -0.46
		return tono + (0.20 if t < 0.40 else (0.0 if t < 0.70 else -0.20))


## Pieles cosidas: remiendos de `w`×`h` con costuras y manchas. Para caras planas; `semilla` cambia el reparto de tonos.
static func pieles(w: float, h: float, semilla: int = 5) -> Callable:
	return func(p: Vector2) -> float:
		if fposmod(p.x, w) < 1.0 or fposmod(p.y, h) < 1.0:
			return -0.34
		var parche: float = (Texturas.azar(int(floorf(p.x / w)), int(floorf(p.y / h)), semilla) - 0.5) * 0.62
		var mancha: float = 0.0
		if Texturas.azar(int(floorf(p.x / 2.0)), int(floorf(p.y / 2.0)), 13 + semilla) > 0.90:
			mancha = -0.22
		return parche + mancha


## Pelaje de una piel: rayas cortas de pelo, manchas suaves y algún pelo oscuro suelto. Para los gajos de un cono de pieles.
static func pelaje(semilla: int) -> Callable:
	return func(p: Vector2) -> float:
		var raya: float = (Texturas.azar(int(floorf(p.x * 0.8)), int(floorf(p.y / 4.0)), semilla) - 0.5) * 0.36
		var mancha: float = (Texturas.azar(int(floorf(p.x / 9.0)), int(floorf(p.y / 13.0)), semilla + 7) - 0.5) * 0.34
		if Texturas.azar(int(floorf(p.x)), int(floorf(p.y / 2.0)), 13 + semilla) > 0.93:
			mancha -= 0.2
		return raya + mancha


## Pieles sobre un cono (torno): `s` son segmentos y `z` altura. Gajos de `seg` segmentos con costura y remiendos de alto `h`.
static func pieles_cono(seg: float, h: float) -> Callable:
	return func(p: Vector2) -> float:
		if fposmod(p.x, seg) < 0.35 or fposmod(p.y, h) < 1.2:
			return -0.36
		var parche: float = (Texturas.azar(int(floorf(p.x / seg)), int(floorf(p.y / h)), 5) - 0.5) * 0.62
		if Texturas.azar(int(floorf(p.x * 2.0)), int(floorf(p.y / 3.0)), 13) > 0.90:
			parche -= 0.20
		return parche


## Gajos y hiladas de tejas sobre un cono o una torre (torno).
static func tejas_cono(seg: float, h: float) -> Callable:
	return func(p: Vector2) -> float:
		var fila: float = floorf(p.y / h)
		var x: float = p.x / seg + fposmod(fila, 2.0) * 0.5
		if fposmod(p.y, h) < 1.2:
			return -0.46
		return (Texturas.azar(int(floorf(x)), int(fila), 17) - 0.5) * 0.34 - (0.18 if fposmod(x, 1.0) * seg < 0.3 else 0.0)


## Paja sobre un cono (torno): hebras verticales y atados.
static func paja_cono(seg: float, h: float) -> Callable:
	return func(p: Vector2) -> float:
		if fposmod(p.y, h) < 1.2:
			return -0.36
		return (Texturas.azar(int(floorf(p.x / seg)), int(floorf(p.y / (h * 2.0))), 19) - 0.5) * 0.40 \
			- (0.16 if fposmod(p.x, seg) < 0.25 else 0.0)


## Chapa ondulada.
static func chapa(w: float) -> Callable:
	return func(p: Vector2) -> float:
		return sin(p.x / w * TAU) * 0.26 + (Texturas.azar(int(floorf(p.x / w)), 23, 2) - 0.5) * 0.10


## Hierba y matorral: moteado fino.
static func cesped() -> Callable:
	return Texturas.ruido(0.30, 0.25)


# ---- materiales ----


## Todos los materiales con su rampa de oscuro a claro (4 o 5 tonos). Devuelve {nombre: id}.
static func materiales(l: Lienzo) -> Dictionary:
	var m := {}
	m["tierra"] = l.material([Color8(58, 40, 30), Color8(92, 64, 42), Color8(128, 92, 58), Color8(162, 122, 78)], false, false,
		Texturas.ruido(0.16))
	m["tierra_pisada"] = l.material([Color8(78, 56, 40), Color8(112, 82, 54), Color8(148, 112, 74), Color8(180, 142, 96)], false,
		false, Texturas.ruido(0.12, 3.0))
	m["piedra"] = l.material([Color8(46, 44, 52), Color8(82, 80, 84), Color8(120, 118, 116), Color8(158, 154, 146),
		Color8(194, 190, 176)], false, false, Texturas.silleria(8.0, 5.0))
	m["piedra_lisa"] = l.material([Color8(46, 44, 52), Color8(82, 80, 84), Color8(120, 118, 116), Color8(158, 154, 146),
		Color8(194, 190, 176)])
	m["piedra_clara"] = l.material([Color8(96, 88, 88), Color8(140, 130, 122), Color8(182, 170, 152), Color8(214, 202, 178),
		Color8(238, 226, 198)], false, false, Texturas.silleria(9.0, 5.0))
	m["roca"] = l.material([Color8(52, 48, 54), Color8(88, 84, 86), Color8(122, 118, 114), Color8(158, 152, 142)], false, false,
		Texturas.ruido(0.14, 3.0))
	m["adobe"] = l.material([Color8(98, 58, 42), Color8(140, 90, 60), Color8(180, 124, 82), Color8(212, 156, 106),
		Color8(234, 188, 134)], false, false, adobe())
	m["cal"] = l.material([Color8(120, 102, 92), Color8(168, 148, 124), Color8(208, 188, 156), Color8(232, 216, 182),
		Color8(246, 236, 206)], false, false, Texturas.ruido(0.05))
	m["ladrillo"] = l.material([Color8(84, 36, 38), Color8(122, 52, 46), Color8(158, 76, 54), Color8(190, 104, 68),
		Color8(216, 136, 92)], false, false, ladrillo(7.0, 3.6))
	m["hormigon"] = l.material([Color8(82, 88, 98), Color8(118, 124, 132), Color8(152, 156, 160), Color8(184, 186, 186),
		Color8(212, 212, 208)], false, false, hormigon(14.0, 10.0))
	m["hormigon_oscuro"] = l.material([Color8(48, 54, 66), Color8(72, 80, 92), Color8(100, 108, 118), Color8(130, 138, 146)],
		false, false, hormigon(12.0, 9.0))
	m["cristal"] = l.material([Color8(26, 50, 78), Color8(40, 84, 118), Color8(70, 126, 156), Color8(124, 178, 198),
		Color8(196, 226, 234)], false, false, cristal(8.0, 7.0))
	m["cristal_vano"] = l.material([Color8(22, 38, 60), Color8(36, 62, 90), Color8(58, 96, 126), Color8(104, 148, 172)],
		false, false, cristal(7.0, 6.0))
	m["madera"] = l.material([Color8(44, 28, 24), Color8(78, 50, 34), Color8(116, 76, 46), Color8(154, 106, 62),
		Color8(190, 140, 84)], false, false, Texturas.tablas(4.0))
	m["madera_lisa"] = l.material([Color8(44, 28, 24), Color8(78, 50, 34), Color8(116, 76, 46), Color8(154, 106, 62),
		Color8(190, 140, 84)])
	m["madera_fina"] = l.material([Color8(44, 28, 24), Color8(78, 50, 34), Color8(116, 76, 46), Color8(154, 106, 62),
		Color8(190, 140, 84)], false, true)
	m["madera_oscura"] = l.material([Color8(30, 20, 22), Color8(52, 34, 28), Color8(78, 52, 36), Color8(106, 74, 46)],
		false, false, Texturas.tablas(3.0))
	m["tronco"] = l.material([Color8(46, 30, 26), Color8(80, 54, 36), Color8(114, 80, 50), Color8(148, 108, 66),
		Color8(180, 136, 86)], false, false, troncos_h(7.0))
	m["rollizo"] = l.material([Color8(46, 30, 26), Color8(80, 54, 36), Color8(114, 80, 50), Color8(148, 108, 66),
		Color8(180, 136, 86)], false, false, troncos_v(5.0))
	m["rollizo_liso"] = l.material([Color8(46, 30, 26), Color8(80, 54, 36), Color8(114, 80, 50), Color8(148, 108, 66),
		Color8(180, 136, 86)])
	m["corte"] = l.material([Color8(150, 106, 62), Color8(190, 146, 88), Color8(220, 182, 118), Color8(238, 208, 148)])
	m["paja"] = l.material([Color8(108, 74, 32), Color8(156, 112, 48), Color8(196, 154, 72), Color8(228, 190, 100),
		Color8(246, 220, 138)], false, false, Texturas.paja(2.0, 6.0))
	m["tejado"] = l.material([Color8(74, 32, 34), Color8(116, 50, 42), Color8(160, 76, 52), Color8(196, 106, 64),
		Color8(226, 144, 88)], false, false, Texturas.tejas(6.0, 4.0))
	m["pizarra"] = l.material([Color8(34, 40, 58), Color8(56, 66, 90), Color8(82, 96, 124), Color8(112, 128, 154),
		Color8(146, 162, 184)], false, false, Texturas.tejas(7.0, 4.0))
	m["chapa"] = l.material([Color8(54, 60, 72), Color8(84, 94, 108), Color8(118, 128, 140), Color8(158, 166, 174),
		Color8(198, 204, 208)], false, false, chapa(4.0))
	m["cobre"] = l.material([Color8(32, 72, 70), Color8(48, 108, 96), Color8(82, 148, 122), Color8(130, 186, 150),
		Color8(184, 220, 184)], false, false, Texturas.tejas(8.0, 5.0))
	m["piel"] = l.material([Color8(64, 42, 34), Color8(106, 72, 50), Color8(148, 106, 70), Color8(188, 144, 94),
		Color8(220, 182, 126)], false, false, pieles(9.0, 8.0))
	m["piel_clara"] = l.material([Color8(104, 82, 66), Color8(150, 122, 94), Color8(190, 164, 128), Color8(220, 198, 160),
		Color8(240, 224, 190)], false, false, pieles(9.0, 8.0))
	m["piel_cono"] = l.material([Color8(66, 44, 36), Color8(108, 74, 52), Color8(150, 108, 72), Color8(190, 146, 96),
		Color8(222, 184, 128)], false, false, pieles_cono(3.0, 9.0))
	m["piel_cono_clara"] = l.material([Color8(104, 82, 66), Color8(150, 122, 94), Color8(190, 164, 128), Color8(220, 198, 160),
		Color8(240, 224, 190)], false, false, pieles_cono(3.0, 11.0))
	m["pelo_a"] = l.material([Color8(66, 44, 36), Color8(108, 74, 52), Color8(150, 108, 72), Color8(190, 146, 96),
		Color8(222, 184, 128)], false, false, pelaje(1))
	m["pelo_b"] = l.material([Color8(104, 82, 66), Color8(150, 122, 94), Color8(190, 164, 128), Color8(220, 198, 160),
		Color8(240, 224, 190)], false, false, pelaje(2))
	m["pelo_c"] = l.material([Color8(42, 34, 34), Color8(72, 58, 50), Color8(104, 86, 70), Color8(140, 118, 92),
		Color8(174, 150, 118)], false, false, pelaje(3))
	m["pelo_d"] = l.material([Color8(88, 44, 34), Color8(128, 66, 44), Color8(166, 92, 58), Color8(202, 122, 76),
		Color8(228, 156, 100)], false, false, pelaje(4))
	m["hilo"] = l.material([Color8(36, 26, 24), Color8(60, 44, 34), Color8(88, 66, 46)], false, true)
	m["ocre"] = l.material([Color8(120, 52, 34), Color8(168, 76, 40), Color8(206, 108, 52)])
	m["piel_lisa"] = l.material([Color8(64, 42, 34), Color8(106, 72, 50), Color8(148, 106, 70), Color8(188, 144, 94)])
	m["hueso"] = l.material([Color8(110, 98, 86), Color8(158, 146, 128), Color8(198, 188, 168), Color8(226, 218, 200),
		Color8(246, 240, 226)])
	m["hueso_fino"] = l.material([Color8(110, 98, 86), Color8(158, 146, 128), Color8(198, 188, 168), Color8(226, 218, 200),
		Color8(246, 240, 226)], false, true)
	m["hierro"] = l.material([Color8(36, 38, 48), Color8(72, 76, 90), Color8(110, 116, 132), Color8(152, 160, 174),
		Color8(198, 206, 216)])
	m["hierro_fino"] = l.material([Color8(36, 38, 48), Color8(72, 76, 90), Color8(110, 116, 132), Color8(152, 160, 174),
		Color8(198, 206, 216)], false, true)
	m["bronce"] = l.material([Color8(80, 50, 28), Color8(128, 84, 36), Color8(176, 126, 48), Color8(216, 170, 72),
		Color8(244, 214, 120)])
	m["bronce_fino"] = l.material([Color8(80, 50, 28), Color8(128, 84, 36), Color8(176, 126, 48), Color8(216, 170, 72),
		Color8(244, 214, 120)], false, true)
	m["cuerda"] = l.material([Color8(96, 74, 44), Color8(138, 108, 62), Color8(176, 144, 84), Color8(208, 182, 116)], false, true)
	m["saco"] = l.material([Color8(104, 80, 48), Color8(150, 120, 70), Color8(190, 158, 100), Color8(220, 192, 134),
		Color8(240, 218, 166)], false, false, Texturas.ruido(0.10))
	m["tela"] = l.material([Color8(110, 90, 66), Color8(156, 132, 98), Color8(196, 172, 132), Color8(224, 204, 166)])
	m["vano"] = l.material([Color8(20, 16, 22), Color8(36, 28, 34), Color8(54, 42, 46)])
	m["ventana_luz"] = l.material([Color8(120, 80, 34), Color8(184, 130, 52), Color8(232, 180, 78), Color8(252, 220, 134)])
	m["mata"] = l.material([Color8(28, 52, 30), Color8(46, 84, 36), Color8(74, 120, 46), Color8(110, 156, 62),
		Color8(152, 188, 88)], false, false, cesped())
	m["trigo"] = l.material([Color8(120, 88, 34), Color8(170, 130, 52), Color8(212, 174, 78), Color8(240, 210, 118)], false, false,
		Texturas.ruido(0.14, 1.5))
	m["humo"] = l.material([Color8(92, 90, 98), Color8(128, 126, 132), Color8(164, 162, 166), Color8(198, 196, 198),
		Color8(224, 222, 222)], false, false, Texturas.ruido(0.10, 1.5))
	m["hollin"] = l.material([Color8(40, 38, 44), Color8(68, 66, 72), Color8(98, 96, 102), Color8(132, 130, 134)], false, false,
		Texturas.ruido(0.10, 1.5))
	m["llama_roja"] = l.material([Color8(150, 40, 22), Color8(200, 70, 26), Color8(228, 102, 28)])
	m["llama_naranja"] = l.material([Color8(220, 96, 28), Color8(244, 136, 34), Color8(252, 172, 50)])
	m["llama_amarilla"] = l.material([Color8(250, 172, 52), Color8(255, 210, 84), Color8(255, 240, 150)])
	m["brasa"] = l.material([Color8(70, 30, 26), Color8(120, 46, 30), Color8(180, 74, 34)])
	m["asfalto"] = l.material([Color8(38, 42, 52), Color8(58, 62, 72), Color8(80, 84, 94), Color8(104, 108, 116)], false, false,
		Texturas.ruido(0.10, 2.0))
	m["pintura"] = l.material([Color8(190, 150, 40), Color8(230, 190, 56), Color8(250, 224, 104)])
	m["blanco"] = l.material([Color8(150, 154, 166), Color8(190, 194, 204), Color8(224, 226, 232), Color8(248, 248, 250)])
	m["luz_roja"] = l.material([Color8(150, 20, 28), Color8(214, 36, 40), Color8(255, 96, 90)])
	m["equipo"] = l.material_equipo()
	return m


# ---- piezas redondas ----


## Superficie de revolución en casillas: `anillos` = [[altura_px, radio], ...] (radio en unidades de mundo; 45 ≈ una casilla).
static func giro(l: Lienzo, gx: float, gy: float, z0: float, anillos: Array, mat: int, grupo: String, lados: int = 24) -> void:
	var a: Array = []
	for r: Array in anillos:
		a.append([float(r[0]) / Lienzo.ALTO, float(r[1]), float(r[1])])
	l.torno(Lienzo.casilla(gx, gy, z0), Basis.IDENTITY, a, mat, grupo, lados)


## Poste vertical de `z0` a `z1` con radio `r`.
static func poste(l: Lienzo, gx: float, gy: float, z0: float, z1: float, r: float, mat: int, grupo: String) -> void:
	l.capsula(Lienzo.casilla(gx, gy, z0), Lienzo.casilla(gx, gy, z1), r, r, mat, grupo)


## Estaca con la punta afilada.
static func estaca(l: Lienzo, gx: float, gy: float, z0: float, z1: float, r: float, mat: int, grupo: String = "estaca") -> void:
	l.capsula(Lienzo.casilla(gx, gy, z0), Lienzo.casilla(gx, gy, z1), r, r * 0.35, mat, grupo)


## Varilla entre dos puntos en casillas y alturas.
static func vara(l: Lienzo, a: Vector3, b: Vector3, r: float, mat: int, grupo: String) -> void:
	l.capsula(Lienzo.casilla(a.x, a.y, a.z), Lienzo.casilla(b.x, b.y, b.z), r, r, mat, grupo)


## Empalizada de troncos afilados entre dos puntos (gx, gy), con alturas que varían un poco. `paso` en casillas.
static func palisada(l: Lienzo, a: Vector2, b: Vector2, z1: float, mat: int, paso: float = 0.11, r: float = 2.4) -> void:
	var n: int = maxi(2, int(round(a.distance_to(b) / paso)))
	for k in n + 1:
		var t: float = float(k) / n
		var p: Vector2 = a.lerp(b, t)
		var alto: float = z1 + (Texturas.azar(k, int(a.x * 31.0 + a.y * 17.0), 4) - 0.5) * 6.0
		estaca(l, p.x, p.y, 2.0, alto, r, mat, "empalizada")
	var p0: Vector2 = a.lerp(b, 0.0)
	var p1: Vector2 = a.lerp(b, 1.0)
	for h: float in [z1 * 0.30, z1 * 0.68]:
		l.capsula(Lienzo.casilla(p0.x, p0.y, h), Lienzo.casilla(p1.x, p1.y, h), 1.1, 1.1, mat, "travesano")


## Rocas sueltas: [gx, gy, radio].
static func rocas(l: Lienzo, lista: Array, mat: int) -> void:
	for t: Array in lista:
		var r: float = t[2]
		l.elipsoide(Lienzo.casilla(t[0], t[1], 2.0 + r * 0.5), Basis(Vector3(r * 1.3, 0, 0), Vector3(0, r, 0),
			Vector3(0, 0, r * 0.8)), mat, "roca")


## Saco con la boca atada: [gx, gy].
static func sacos(l: Lienzo, m: Dictionary, lista: Array) -> void:
	for e: Array in lista:
		l.elipsoide(Lienzo.casilla(e[0], e[1], 6.0), Basis(Vector3(4.6, 0, 0), Vector3(0, 3.8, 0), Vector3(0, 0, 6.0)),
			m["saco"], "saco")
		l.elipsoide(Lienzo.casilla(e[0], e[1], 12.0), Basis(Vector3(2.0, 0, 0), Vector3(0, 1.8, 0), Vector3(0, 0, 2.0)),
			m["saco"], "saco")
		l.marca(Lienzo.casilla(e[0], e[1] + 0.07, 10.0), Color8(104, 80, 48))


## Caja o cajón de madera con tablones.
static func cajon(l: Lienzo, m: Dictionary, gx: float, gy: float, medio: float, z1: float) -> void:
	Edificio.caja(l, gx - medio, gx + medio, gy - medio, gy + medio, 2.0, z1, m["madera"], "cajon")
	Edificio.caja(l, gx - medio - 0.01, gx + medio + 0.01, gy - medio - 0.01, gy + medio + 0.01, z1 - 2.0, z1, m["madera_oscura"],
		"cajon")


## Tinaja de barro con la boca oscura.
static func tinaja(l: Lienzo, m: Dictionary, gx: float, gy: float, escala: float = 1.0) -> void:
	l.elipsoide(Lienzo.casilla(gx, gy, 2.0 + 6.0 * escala), Basis(Vector3(5.6, 0, 0) * escala, Vector3(0, 5.6, 0) * escala,
		Vector3(0, 0, 7.0) * escala), m["adobe"], "tinaja")
	l.torno(Lienzo.casilla(gx, gy, 2.0 + 11.0 * escala), Basis.IDENTITY, [[0.0, 3.4 * escala, 3.4 * escala],
		[3.0 * escala, 3.8 * escala, 3.8 * escala]], m["adobe"], "tinaja")
	l.elipsoide(Lienzo.casilla(gx, gy, 2.0 + 14.0 * escala), Basis(Vector3(3.0, 0, 0) * escala, Vector3(0, 3.0, 0) * escala,
		Vector3(0, 0, 0.5)), m["vano"], "tinaja")


## Lanza o pica apoyada: de (gx, gy) con la punta de hierro arriba.
static func lanza(l: Lienzo, m: Dictionary, gx: float, gy: float, alto: float, inclina: float = 0.04) -> void:
	l.capsula(Lienzo.casilla(gx, gy, 2.0), Lienzo.casilla(gx + inclina, gy, alto), 0.7, 0.7, m["madera_fina"], "lanza")
	l.capsula(Lienzo.casilla(gx + inclina, gy, alto), Lienzo.casilla(gx + inclina, gy, alto + 6.0), 1.1, 0.25, m["hierro_fino"],
		"punta")


## Escudo redondo colgado en una cara plana.
static func escudo(l: Lienzo, m: Dictionary, izquierda: bool, g: float, z: float, plano: float, tela: int, r: float = 0.13) -> void:
	Edificio.hueco(l, izquierda, g, r + 0.03, z - 6.0, z + 6.0, m["madera_oscura"], "escudo", plano)
	Edificio.hueco(l, izquierda, g, r, z - 4.5, z + 4.5, tela, "escudo", plano + 0.006)
	var p: Vector3 = Lienzo.casilla(g, plano + 0.02, z) if izquierda else Lienzo.casilla(plano + 0.02, g, z)
	l.marca(p, Color8(198, 206, 216))


## Hoguera de `fase` 0..2 (la llama cambia): círculo de piedras, leños cruzados y llamas; con `olla`, trípode y puchero. `esc` la agranda.
static func hoguera(l: Lienzo, m: Dictionary, gx: float, gy: float, fase: int, llama: bool = true, esc: float = 1.0,
		olla: bool = false) -> void:
	var r: float = 0.20 * esc
	for k in 9:
		var a: float = TAU * k / 9.0
		l.elipsoide(Lienzo.casilla(gx + cos(a) * r, gy + sin(a) * r, 3.0 + 1.0 * esc), Basis(Vector3(4.2, 0, 0) * esc,
			Vector3(0, 3.6, 0) * esc, Vector3(0, 0, 3.4) * esc), m["roca"], "hoguera_piedra")
	l.elipsoide(Lienzo.casilla(gx, gy, 3.0), Basis(Vector3(10.0, 0, 0) * esc, Vector3(0, 8.6, 0) * esc, Vector3(0, 0, 1.4)),
		m["brasa"], "brasa")
	for par: Array in [[-0.13, -0.05, 0.13, 0.05], [-0.10, 0.09, 0.10, -0.09], [-0.02, -0.12, 0.04, 0.12]]:
		l.capsula(Lienzo.casilla(gx + par[0] * esc, gy + par[1] * esc, 5.0), Lienzo.casilla(gx + par[2] * esc, gy + par[3] * esc, 7.0),
			1.6 * esc, 1.6 * esc, m["rollizo_liso"], "lena")
	if llama:
		var alto: Array = [11.0, 15.0, 9.0]
		var h: float = alto[fase % 3] * esc
		var sway: float = 0.025 * esc * (fase - 1)
		# Lenguas de llama que se afinan hacia arriba: la roja es la más ancha, la amarilla la del corazón.
		for tg: Array in [[-0.07, 0.10, 0.62, 2.5], [0.07, -0.04, 0.80, 2.5], [0.0, 0.0, 1.0, 3.4]]:
			var lh: float = h * tg[2] * (1.0 if fase % 2 == 0 or tg[0] == 0.0 else 0.75)
			l.capsula(Lienzo.casilla(gx + tg[0] * esc, gy + tg[1] * esc, 6.0), Lienzo.casilla(gx + tg[0] * esc * 0.5 + sway, gy, 6.0 + lh),
				tg[3] * esc, 0.3, m["llama_roja"], "llama")
		l.capsula(Lienzo.casilla(gx, gy + 0.02, 6.0), Lienzo.casilla(gx + sway * 1.4, gy + 0.02, 6.0 + h * 0.80), 2.3 * esc, 0.3,
			m["llama_naranja"], "llama")
		l.capsula(Lienzo.casilla(gx, gy + 0.04, 6.0), Lienzo.casilla(gx + sway, gy + 0.04, 6.0 + h * 0.45), 1.3 * esc, 0.3,
			m["llama_amarilla"], "llama")
	if olla:
		for a: float in [0.6, 2.4, 4.7]:
			l.capsula(Lienzo.casilla(gx + cos(a) * 0.30 * esc, gy + sin(a) * 0.30 * esc, 3.0), Lienzo.casilla(gx, gy, 27.0 * esc),
				1.2, 0.8, m["madera_fina"], "tripode")
		l.capsula(Lienzo.casilla(gx, gy, 26.0 * esc), Lienzo.casilla(gx, gy, 21.0 * esc), 0.5, 0.5, m["hierro_fino"], "cadena")
		l.elipsoide(Lienzo.casilla(gx, gy, 17.0 * esc), Basis(Vector3(4.4, 0, 0) * esc, Vector3(0, 3.8, 0) * esc,
			Vector3(0, 0, 4.0) * esc), m["hierro"], "olla")
		l.elipsoide(Lienzo.casilla(gx, gy, 20.0 * esc), Basis(Vector3(3.2, 0, 0) * esc, Vector3(0, 2.8, 0) * esc, Vector3(0, 0, 0.7)),
			m["vano"], "olla")


## Bandera de color de equipo en un mástil; `ondeo` (0..2) cambia la curva de la tela.
static func bandera(l: Lienzo, m: Dictionary, gx: float, gy: float, z0: float, z1: float, largo: float, alto: float, ondeo: int,
		mastil: String = "madera_fina") -> void:
	l.capsula(Lienzo.casilla(gx, gy, z0), Lienzo.casilla(gx, gy, z1 + 2.0), 1.1, 1.1, m[mastil], "mastil")
	l.elipsoide(Lienzo.casilla(gx, gy, z1 + 3.0), Basis(Vector3(1.6, 0, 0), Vector3(0, 1.6, 0), Vector3(0, 0, 1.6)), m["bronce"],
		"mastil")
	var top: float = z1 - 0.5
	var tramos: int = 3
	for k in tramos:
		var x0: float = gx + largo * k / tramos
		var x1: float = gx + largo * (k + 1) / tramos
		var o0: float = sin((float(k) + ondeo * 0.9) * 1.1) * 1.6 * k / tramos
		var o1: float = sin((float(k + 1) + ondeo * 0.9) * 1.1) * 1.6 * (k + 1) / tramos
		l.cara([Lienzo.casilla(x0, gy + 0.02, top + o0), Lienzo.casilla(x1, gy + 0.02, top + o1),
			Lienzo.casilla(x1, gy + 0.02, top + o1 - alto), Lienzo.casilla(x0, gy + 0.02, top + o0 - alto)], m["equipo"],
			"bandera")


## Banderín triangular de color de equipo.
static func banderin(l: Lienzo, m: Dictionary, gx: float, gy: float, z: float, largo: float, alto: float, ondeo: int) -> void:
	var o: float = sin(ondeo * 1.7) * 1.4
	l.cara([Lienzo.casilla(gx, gy + 0.02, z), Lienzo.casilla(gx + largo, gy + 0.02, z - alto * 0.5 + o),
		Lienzo.casilla(gx, gy + 0.02, z - alto)], m["equipo"], "bandera")


# ---- muros, vanos y tejados ----


## Ventana en la cara izquierda (gy = plano) o derecha (gx = plano): marco, hueco con cruz de listones y alféizar.
static func ventana(l: Lienzo, m: Dictionary, izquierda: bool, g: float, semi: float, z0: float, z1: float, plano: float,
		relleno: String = "vano", marco: String = "madera_oscura", cruz: bool = true, alfeizar: bool = true) -> void:
	Edificio.hueco(l, izquierda, g, semi + 0.04, z0 - 1.0, z1 + 1.6, m[marco], "marco", plano - 0.004)
	Edificio.hueco(l, izquierda, g, semi, z0, z1, m[relleno], "ventana", plano + 0.005)
	if cruz:
		var zc: float = (z0 + z1) / 2.0
		Edificio.hueco(l, izquierda, g, 0.012, z0, z1, m[marco], "marco", plano + 0.012)
		Edificio.hueco(l, izquierda, g, semi, zc - 0.5, zc + 0.5, m[marco], "marco", plano + 0.012)
	if alfeizar:
		var a: float = semi + 0.07
		if izquierda:
			Edificio.caja(l, g - a, g + a, plano - 0.01, plano + 0.07, z0 - 3.0, z0, m["piedra_lisa"], "alfeizar")
		else:
			Edificio.caja(l, plano - 0.01, plano + 0.07, g - a, g + a, z0 - 3.0, z0, m["piedra_lisa"], "alfeizar")


## Puerta con marco, tablones y herrajes.
static func puerta(l: Lienzo, m: Dictionary, izquierda: bool, g: float, semi: float, z1: float, plano: float,
		hojas: String = "madera", marco: String = "madera_oscura", doble: bool = true) -> void:
	Edificio.hueco(l, izquierda, g, semi + 0.05, 2.0, z1 + 2.0, m[marco], "marco", plano - 0.005)
	Edificio.hueco(l, izquierda, g, semi, 2.0, z1, m[hojas], "puerta", plano + 0.005)
	if doble:
		Edificio.hueco(l, izquierda, g, 0.012, 2.0, z1, m["vano"], "puerta", plano + 0.012)
	for z: float in [z1 * 0.28, z1 * 0.72]:
		var a: Vector3 = Lienzo.casilla(g - semi * 0.9, plano + 0.014, z) if izquierda else Lienzo.casilla(plano + 0.014, g - semi * 0.9, z)
		var b: Vector3 = Lienzo.casilla(g + semi * 0.9, plano + 0.014, z) if izquierda else Lienzo.casilla(plano + 0.014, g + semi * 0.9, z)
		l.capsula(a, b, 0.6, 0.6, m["hierro_fino"], "herraje")


## Almenas sobre el borde superior de un muro rectangular (casillas), a la altura `z`; `alto` y `hueco` en píxeles/casillas.
static func almenas(l: Lienzo, m: Dictionary, gx0: float, gx1: float, gy0: float, gy1: float, z: float, mat_key: String = "piedra",
		alto: float = 5.0, paso: float = 0.20) -> void:
	var mat: int = m[mat_key]
	var x: float = gx0 + 0.06
	while x < gx1 - 0.04:
		Edificio.caja(l, x, minf(x + paso * 0.55, gx1), gy1 - 0.10, gy1, z, z + alto, mat, "almena")
		Edificio.caja(l, x, minf(x + paso * 0.55, gx1), gy0, gy0 + 0.10, z, z + alto, mat, "almena")
		x += paso
	var y: float = gy0 + 0.06
	while y < gy1 - 0.04:
		Edificio.caja(l, gx1 - 0.10, gx1, y, minf(y + paso * 0.55, gy1), z, z + alto, mat, "almena")
		Edificio.caja(l, gx0, gx0 + 0.10, y, minf(y + paso * 0.55, gy1), z, z + alto, mat, "almena")
		y += paso


## Tejado a dos aguas general sobre el rectángulo [gx0,gx1]×[gy0,gy1]. `eje_x`: la cumbrera va a lo largo de gx (el piñón
## se ve a la derecha); si no, a lo largo de gy (el piñón se ve a la izquierda). `alero`: cuánto sobresale (casillas).
static func tejado(l: Lienzo, m: Dictionary, gx0: float, gx1: float, gy0: float, gy1: float, alero: float, z_alero: float,
		cumbre: float, eje_x: bool, cubierta: String, remate: String = "madera_lisa", hastial: String = "") -> void:
	var cub: int = m[cubierta]
	var cx: float = (gx0 + gx1) / 2.0
	var cy: float = (gy0 + gy1) / 2.0
	var ax0: float = gx0 - alero
	var ax1: float = gx1 + alero
	var ay0: float = gy0 - alero
	var ay1: float = gy1 + alero
	if eje_x:
		for s: float in [ay1, ay0]:
			l.cara([Lienzo.casilla(ax0, s, z_alero), Lienzo.casilla(ax1, s, z_alero), Lienzo.casilla(ax1, cy, cumbre),
				Lienzo.casilla(ax0, cy, cumbre)], cub, "tejado")
			l.capsula(Lienzo.casilla(ax0, s, z_alero), Lienzo.casilla(ax1, s, z_alero), 2.3, 2.3, cub, "tejado")
			l.capsula(Lienzo.casilla(ax1, s, z_alero), Lienzo.casilla(ax1, cy, cumbre), 2.0, 2.0, cub, "tejado")
		l.capsula(Lienzo.casilla(ax0, cy, cumbre), Lienzo.casilla(ax1, cy, cumbre), 2.0, 2.0, m[remate], "cumbrera")
		if hastial != "":
			l.cara([Lienzo.casilla(gx1, gy1, z_alero + 2.0), Lienzo.casilla(gx1, gy0, z_alero + 2.0), Lienzo.casilla(gx1, cy, cumbre - 3.0)],
				m[hastial], "muro")
	else:
		for s: float in [ax1, ax0]:
			l.cara([Lienzo.casilla(s, ay0, z_alero), Lienzo.casilla(s, ay1, z_alero), Lienzo.casilla(cx, ay1, cumbre),
				Lienzo.casilla(cx, ay0, cumbre)], cub, "tejado")
			l.capsula(Lienzo.casilla(s, ay0, z_alero), Lienzo.casilla(s, ay1, z_alero), 2.3, 2.3, cub, "tejado")
			l.capsula(Lienzo.casilla(s, ay1, z_alero), Lienzo.casilla(cx, ay1, cumbre), 2.0, 2.0, cub, "tejado")
		l.capsula(Lienzo.casilla(cx, ay0, cumbre), Lienzo.casilla(cx, ay1, cumbre), 2.0, 2.0, m[remate], "cumbrera")
		if hastial != "":
			l.cara([Lienzo.casilla(gx1, gy1, z_alero + 2.0), Lienzo.casilla(gx0, gy1, z_alero + 2.0), Lienzo.casilla(cx, gy1, cumbre - 3.0)],
				m[hastial], "muro")


## Tejado a cuatro aguas (pabellón) sobre [gx0,gx1]×[gy0,gy1] que sube hasta (cx, cy, cumbre).
static func pabellon(l: Lienzo, m: Dictionary, gx0: float, gx1: float, gy0: float, gy1: float, alero: float, z_alero: float,
		cumbre: float, cubierta: String, punta: float = 0.0) -> void:
	var cub: int = m[cubierta]
	var cx: float = (gx0 + gx1) / 2.0
	var cy: float = (gy0 + gy1) / 2.0
	var p := Lienzo.casilla(cx, cy, cumbre)
	var esq: Array = [Lienzo.casilla(gx0 - alero, gy1 + alero, z_alero), Lienzo.casilla(gx1 + alero, gy1 + alero, z_alero),
		Lienzo.casilla(gx1 + alero, gy0 - alero, z_alero), Lienzo.casilla(gx0 - alero, gy0 - alero, z_alero)]
	for k in 4:
		l.cara([esq[k], esq[(k + 1) % 4], p], cub, "tejado")
	for k in 4:
		l.capsula(esq[k], esq[(k + 1) % 4], 2.2, 2.2, cub, "tejado")
		l.capsula(esq[k], p, 1.5, 1.2, cub, "tejado")
	if punta > 0.0:
		l.capsula(p, Lienzo.casilla(cx, cy, cumbre + punta), 0.9, 0.4, m["madera_fina"], "veleta")


## Chimenea de ladrillo (o piedra) con remate; `mat` es la clave del material.
static func chimenea(l: Lienzo, m: Dictionary, gx: float, gy: float, medio: float, z0: float, z1: float,
		mat: String = "ladrillo") -> void:
	Edificio.bloque_en(l, gx, gy, medio, z0, z1 - 5.0, m[mat], "chimenea")
	Edificio.bloque_en(l, gx, gy, medio + 0.035, z1 - 5.0, z1, m[mat], "chimenea")
	Edificio.bloque_en(l, gx, gy, medio * 0.55, z1, z1 + 0.6, m["hollin"], "chimenea")


## Altura de pantalla (píxeles) a unidades de mundo, para sumar a un punto de `Lienzo.casilla`.
static func zw(px: float) -> float:
	return px / Lienzo.ALTO


## Radio (mundo) del cono de una choza a la altura `z`: del alero en `z_muro` a la punta en `z_punta`.
static func radio_cono(radio: float, z_muro: float, z_punta: float, z: float) -> float:
	return lerpf(radio + 4.0, 2.0, clampf((z - z_muro) / (z_punta - z_muro), 0.0, 1.0))


## Cono de pieles cosidas: `n` gajos planos, cada uno de una piel de `claves`, con la costura oscura entre ellos. `desde` y
## `hasta` (grados, 90 = de cara a quien mira) cubren solo un trozo, para las obras a medias.
static func cono_pieles(l: Lienzo, m: Dictionary, gx: float, gy: float, radio: float, z_muro: float, z_punta: float,
		claves: Array, n: int = 24, desde: float = 0.0, hasta: float = 360.0) -> void:
	var c := Lienzo.casilla(gx, gy, 0.0)
	var r: float = radio + 4.0
	var punta: Vector3 = c + Vector3(0.0, 0.0, zw(z_punta))
	var base: Array = []
	for k in n + 1:
		var a: float = deg_to_rad(desde + (hasta - desde) * k / n)
		base.append(c + Vector3(cos(a) * r, sin(a) * r, zw(z_muro)))
	for k in n:
		l.cara([base[k], base[k + 1], punta], m[claves[(k * 5 + k / 3) % claves.size()]], "gajo")
	for k in n + 1:
		l.capsula(base[k], punta, 0.6, 0.35, m["hilo"], "costura")


## Choza cónica: aro de piedras, muro de rollizos, cono de pieles con ataduras y las puntas de los palos que asoman arriba.
static func choza(l: Lienzo, m: Dictionary, gx: float, gy: float, radio: float, z_muro: float, z_punta: float,
		cono: String = "piel_cono", palos: int = 12) -> void:
	giro(l, gx, gy, 0.0, [[0.0, radio + 3.0], [4.0, radio + 3.0]], m["roca"], "zocalo", 28)
	giro(l, gx, gy, 2.0, [[0.0, radio + 1.0], [z_muro - 2.0, radio]], m["tronco"], "muro", 28)
	cono_pieles(l, m, gx, gy, radio, z_muro, z_punta, ["pelo_a", "pelo_b", "pelo_c", "pelo_d"] if cono == "piel_cono" else [cono], 24)
	giro(l, gx, gy, z_muro - 2.0, [[0.0, radio + 1.0], [2.5, radio + 4.0]], m["piel_lisa"], "alero", 28)
	for f: float in [0.30, 0.58, 0.82]:
		var z: float = z_muro + f * (z_punta - z_muro)
		giro(l, gx, gy, z - 1.0, [[0.0, radio_cono(radio, z_muro, z_punta, z) + 0.8], [2.0, radio_cono(radio, z_muro, z_punta, z) + 0.8]],
			m["cuerda"], "atadura", 28)
	var c := Lienzo.casilla(gx, gy, 0.0)
	var z0: float = z_muro + 0.62 * (z_punta - z_muro)
	var r0: float = radio_cono(radio, z_muro, z_punta, z0) + 0.6
	for k in palos:
		var a: float = TAU * (k + 0.5) / palos
		l.capsula(c + Vector3(cos(a) * r0, sin(a) * r0, zw(z0)), c + Vector3(-cos(a) * 3.0, -sin(a) * 1.5, zw(z_punta + 15.0)),
			1.25, 0.9, m["madera_fina"], "palos")


## Armazón del cono sin cubrir: `palos` varas del aro del muro a la punta.
static func armazon_cono(l: Lienzo, m: Dictionary, gx: float, gy: float, radio: float, z_muro: float, z_punta: float,
		palos: int = 14) -> void:
	var c := Lienzo.casilla(gx, gy, 0.0)
	for k in palos:
		var a: float = TAU * k / palos
		l.capsula(c + Vector3(cos(a) * (radio + 4.0), sin(a) * (radio + 4.0), zw(z_muro)),
			c + Vector3(-cos(a) * 3.0, -sin(a) * 1.5, zw(z_punta + 12.0)), 1.5, 0.9, m["madera_fina"], "palos")
	for f: float in [0.35, 0.68]:
		var z: float = z_muro + f * (z_punta - z_muro)
		giro(l, gx, gy, z - 1.0, [[0.0, radio_cono(radio, z_muro, z_punta, z) + 0.5], [1.6, radio_cono(radio, z_muro, z_punta, z) + 0.5]],
			m["cuerda"], "atadura", 28)


## Gajos de piel sobre el armazón, entre dos ángulos (grados, 90 = de cara a quien mira).
static func gajos_cono(l: Lienzo, m: Dictionary, gx: float, gy: float, radio: float, z_muro: float, z_punta: float,
		desde: float, hasta: float, pasos: int, claves: Array = ["pelo_a", "pelo_b", "pelo_c", "pelo_d"]) -> void:
	cono_pieles(l, m, gx, gy, radio, z_muro, z_punta, claves, pasos, desde, hasta)


## Aro de rocas en el suelo, para el solar de una choza.
static func anillo_rocas(l: Lienzo, m: Dictionary, gx: float, gy: float, radio: float, n: int, tam: float) -> void:
	var c := Lienzo.casilla(gx, gy, 0.0)
	for k in n:
		var a: float = TAU * k / n
		var t: float = tam * (0.8 + 0.5 * Texturas.azar(k, 3, 8))
		l.elipsoide(c + Vector3(cos(a) * radio, sin(a) * radio, zw(2.0 + t * 0.5)), Basis(Vector3(t * 1.3, 0, 0), Vector3(0, t, 0),
			Vector3(0, 0, t * 0.8)), m["roca"], "roca")


## Entrada de una choza (cara que mira a quien juega): hueco oscuro con jambas, dintel y la piel recogida a un lado.
static func puerta_choza(l: Lienzo, m: Dictionary, gx: float, gy: float, radio: float, medio: float, alto: float) -> void:
	var c := Lienzo.casilla(gx, gy, 0.0)
	var y: float = radio + 0.9
	l.cara([c + Vector3(-medio, y, zw(2.0)), c + Vector3(medio, y, zw(2.0)), c + Vector3(medio, y, zw(alto)),
		c + Vector3(-medio, y, zw(alto))], m["vano"], "vano")
	for s: float in [-1.0, 1.0]:
		l.capsula(c + Vector3(s * (medio + 1.2), y + 0.6, zw(2.0)), c + Vector3(s * (medio + 1.2), y + 0.6, zw(alto + 2.0)), 1.7,
			1.7, m["rollizo_liso"], "jamba")
	l.capsula(c + Vector3(-medio - 3.0, y + 0.8, zw(alto + 1.5)), c + Vector3(medio + 3.0, y + 0.8, zw(alto + 1.5)), 1.7, 1.7,
		m["rollizo_liso"], "dintel")
	l.elipsoide(c + Vector3(medio + 2.4, y + 1.6, zw(alto * 0.45)), Basis(Vector3(3.2, 0, 0), Vector3(0, 1.8, 0),
		Vector3(0, 0, zw(alto * 0.5))), m["piel_clara"], "piel_puerta")


## Arco de colmillos de mamut alrededor de una puerta: de las jambas hacia arriba, hasta casi tocarse.
static func colmillos(l: Lienzo, m: Dictionary, base: Vector3, semi: float, alto: float) -> void:
	for s: float in [-1.0, 1.0]:
		var prev := Vector3.ZERO
		var n: int = 8
		for k in n + 1:
			var th: float = k * (PI / 2.0 * 0.84) / n
			var p: Vector3 = base + Vector3(s * semi * cos(th), 0.0, zw(2.0 + (alto - 2.0) * sin(th) / sin(PI / 2.0 * 0.84)))
			if k > 0:
				l.capsula(prev, p, 2.7 - 1.9 * (k - 1) / n, 2.7 - 1.9 * k / n, m["hueso"], "colmillo")
			prev = p


## Cráneo de bisonte con cuernos: centro en el mundo `p`.
static func calavera(l: Lienzo, m: Dictionary, p: Vector3, e: float = 1.0) -> void:
	l.elipsoide(p, Basis(Vector3(5.2, 0, 0) * e, Vector3(0, 4.2, 0) * e, Vector3(0, 0, zw(5.4 * e))), m["hueso"], "calavera")
	l.elipsoide(p + Vector3(0, 3.0 * e, -zw(3.2 * e)), Basis(Vector3(3.0, 0, 0) * e, Vector3(0, 3.4, 0) * e, Vector3(0, 0, zw(3.6 * e))),
		m["hueso"], "calavera")
	for s: float in [-1.0, 1.0]:
		l.capsula(p + Vector3(s * 4.0 * e, 0, zw(1.0 * e)), p + Vector3(s * 9.5 * e, 0, zw(2.0 * e)), 1.6 * e, 1.2 * e, m["hueso"], "cuerno")
		l.capsula(p + Vector3(s * 9.5 * e, 0, zw(2.0 * e)), p + Vector3(s * 12.0 * e, 0, zw(8.0 * e)), 1.2 * e, 0.45 * e, m["hueso"], "cuerno")
		l.marca(p + Vector3(s * 2.1 * e, 4.4 * e, zw(0.6 * e)), Color8(20, 16, 22))


# ---- vida alrededor ----


## Mástil con un cartel de tela de color de equipo que cuelga de un travesaño (tienda, taller).
static func pendon(l: Lienzo, m: Dictionary, gx: float, gy: float, z0: float, z1: float, ancho: float, largo: float) -> void:
	l.capsula(Lienzo.casilla(gx, gy, z0), Lienzo.casilla(gx, gy, z1), 1.2, 1.2, m["madera_fina"], "mastil")
	l.capsula(Lienzo.casilla(gx - ancho / 2.0, gy, z1 - 1.0), Lienzo.casilla(gx + ancho / 2.0, gy, z1 - 1.0), 0.9, 0.9,
		m["madera_fina"], "mastil")
	l.cara([Lienzo.casilla(gx - ancho / 2.0 + 0.02, gy + 0.02, z1 - 2.0), Lienzo.casilla(gx + ancho / 2.0 - 0.02, gy + 0.02, z1 - 2.0),
		Lienzo.casilla(gx + ancho / 2.0 - 0.02, gy + 0.02, z1 - 2.0 - largo), Lienzo.casilla(gx, gy + 0.02, z1 - 4.5 - largo),
		Lienzo.casilla(gx - ancho / 2.0 + 0.02, gy + 0.02, z1 - 2.0 - largo)], m["equipo"], "bandera")


# ---- obras, torres y modernidades ----


## Obra de un edificio de [-mx,mx]×[-my,my] casillas y `alto` píxeles con muros de `muro` (clave de material): 0 solar con estacas,
## cuerda y montones; 1 cimientos de piedra; 2 muros a media altura con andamio, tablones y escalera.
static func obra(l: Lienzo, m: Dictionary, mx: float, my: float, alto: float, muro: String, fase: int,
		dentro_huella: bool = false) -> void:
	var esq: Array = [Vector2(-mx, -my), Vector2(mx, -my), Vector2(mx, my), Vector2(-mx, my)]
	var e: float = 0.14
	if fase <= 1:
		for i in 4:
			var a: Vector2 = esq[i]
			var b: Vector2 = esq[(i + 1) % 4]
			estaca(l, a.x, a.y, 2.0, 20.0, 1.6, m["madera_fina"], "estaca_obra")
			l.capsula(Lienzo.casilla(a.x, a.y, 17.0), Lienzo.casilla(b.x, b.y, 17.0), 0.5, 0.5, m["cuerda"], "cuerda")
	if fase == 1:
		Edificio.caja(l, -mx, mx, -my, my, 0.0, 7.0, m["piedra"], "cimiento")
		Edificio.caja(l, -mx + 0.10, mx - 0.10, -my + 0.10, my - 0.10, 7.0, 7.6, m["tierra"], "zanja")
		for k in 3:
			var x: float = -mx * 0.6 + k * mx * 0.6
			l.capsula(Lienzo.casilla(x, -my * 0.3, 8.0), Lienzo.casilla(x, my * 0.3, 8.0), 1.0, 1.0, m["madera_fina"], "encofrado")
	elif fase == 2:
		var h: float = alto * 0.58
		var zp: float = h * 0.80
		Edificio.caja(l, -mx, mx, -my, my, 0.0, h, m[muro], "muro")
		Edificio.hueco(l, true, -mx * 0.35, 0.15, 2.0, minf(h - 6.0, 30.0), m["vano"], "vano", my + 0.006)
		Edificio.hueco(l, false, my * 0.1, 0.12, h * 0.45, h - 7.0, m["vano"], "vano", mx + 0.006)
		for x: float in [-mx * 0.85, 0.0, mx * 0.85, mx + e]:
			poste(l, x, my + e, 0.0, alto * 0.92, 1.4, m["madera_fina"], "andamio")
		for y: float in [-my * 0.85, 0.0, my * 0.85]:
			poste(l, mx + e, y, 0.0, alto * 0.92, 1.4, m["madera_fina"], "andamio")
		for z: float in [zp * 0.5, zp, alto * 0.85]:
			l.capsula(Lienzo.casilla(-mx * 0.85, my + e, z), Lienzo.casilla(mx + e, my + e, z), 1.0, 1.0, m["madera_fina"], "andamio")
			l.capsula(Lienzo.casilla(mx + e, -my * 0.85, z), Lienzo.casilla(mx + e, my + e, z), 1.0, 1.0, m["madera_fina"], "andamio")
		Edificio.caja(l, -mx * 0.85, mx + e + 0.04, my + 0.02, my + e + 0.10, zp, zp + 2.0, m["madera"], "tablon")
		Edificio.caja(l, mx + 0.02, mx + e + 0.10, -my * 0.85, my + e + 0.04, zp, zp + 2.0, m["madera"], "tablon")
		var a0_y: float = my * 0.6 if dentro_huella else my + 0.46
		var a0 := Vector3(-mx * 0.2, a0_y, 2.0)
		var a1 := Vector3(-mx * 0.2, my + e, zp)
		for s: float in [-0.05, 0.05]:
			vara(l, a0 + Vector3(s, 0.0, 0.0), a1 + Vector3(s, 0.0, 0.0), 0.7, m["madera_fina"], "escalera")
		for k in 5:
			var p: Vector3 = a0.lerp(a1, (k + 1.0) / 6.0)
			vara(l, p + Vector3(-0.05, 0.0, 0.0), p + Vector3(0.05, 0.0, 0.0), 0.5, m["madera_fina"], "escalera")
	var bx: float = mx + (0.08 if dentro_huella else 0.42)
	var by: float = -my * 0.5
	for k in 3:
		Edificio.caja(l, bx, bx + 0.16, by + k * 0.17, by + k * 0.17 + 0.15, 1.0, 7.0, m[muro], "bloques")
	for k in 2:
		Edificio.caja(l, bx + 0.02, bx + 0.14, by + k * 0.17 + 0.08, by + k * 0.17 + 0.22, 7.0, 13.0, m[muro], "bloques")
	var acopio_y: float = my * 0.55 if dentro_huella else my + 0.42
	Edificio.caja(l, -mx * 0.95, -mx * 0.30, acopio_y - 0.14, acopio_y, 1.0, 4.5, m["madera"], "tablones")
	Edificio.caja(l, -mx * 0.85, -mx * 0.40, acopio_y - 0.12, acopio_y, 4.5, 8.0, m["madera"], "tablones")
	sacos(l, m, [[mx * 0.55, acopio_y], [mx * 0.80, acopio_y - 0.06]])


## Torre redonda de piedra con borde saliente; con `techo` (clave) remata en cono hasta `z_punta`, si no con almenas redondas.
static func torreon(l: Lienzo, m: Dictionary, gx: float, gy: float, radio: float, z1: float, mat: String, techo: String = "",
		z_punta: float = 0.0, lados: int = 20) -> void:
	giro(l, gx, gy, 0.0, [[0.0, radio + 2.0], [5.0, radio + 1.0], [z1 - 5.0, radio], [z1, radio]], m[mat], "torre", lados)
	giro(l, gx, gy, z1 - 1.0, [[0.0, radio + 0.5], [2.0, radio + 3.0], [5.0, radio + 3.0]], m["piedra_lisa"], "torre_borde", lados)
	if techo != "":
		var h: float = z_punta - z1 - 4.0
		giro(l, gx, gy, z1 + 4.0, [[0.0, radio + 5.0], [h * 0.35, radio + 2.2], [h, 0.8]], m[techo], "torre_techo", lados)
	else:
		var c := Lienzo.casilla(gx, gy, z1 + 3.0)
		for k in 10:
			var a: float = TAU * k / 10.0
			var p: Vector3 = c + Vector3(cos(a) * (radio + 1.6), sin(a) * (radio + 1.6), 0.0)
			l.capsula(p, p + Vector3(0.0, 0.0, zw(6.0)), 1.9, 1.9, m[mat], "almena")


## Cañón de bronce sobre su cureña, con dos ruedas y balas: la boca mira a +gx (`eje` 0) o a +gy (`eje` 1).
static func canon(l: Lienzo, m: Dictionary, gx: float, gy: float, eje: int, esc: float = 1.0) -> void:
	var d := Vector2(1.0, 0.0) if eje == 0 else Vector2(0.0, 1.0)
	var n := Vector2(0.0, 1.0) if eje == 0 else Vector2(1.0, 0.0)
	var c := Vector2(gx, gy)
	var wd := Vector3(d.x - d.y, d.x + d.y, 0.0).normalized()
	var wn := Vector3(n.x - n.y, n.x + n.y, 0.0).normalized()
	var z: float = 9.0 * esc
	var s: float = 0.17 * esc
	var p0: Vector2 = c - d * s
	var p1: Vector2 = c + d * s
	l.capsula(Lienzo.casilla(p0.x, p0.y, z), Lienzo.casilla(p1.x, p1.y, z + 1.5 * esc), 3.2 * esc, 2.4 * esc, m["bronce"], "canon")
	l.capsula(Lienzo.casilla(p1.x, p1.y, z + 1.5 * esc), Lienzo.casilla(p1.x + d.x * 0.03, p1.y + d.y * 0.03, z + 1.6 * esc),
		2.9 * esc, 2.9 * esc, m["bronce"], "canon")
	l.marca(Lienzo.casilla(p1.x + d.x * 0.05, p1.y + d.y * 0.05, z + 1.6 * esc), Color8(20, 16, 22))
	for q: float in [-1.0, 1.0]:
		var w: Vector2 = c + n * q * 0.075 * esc
		l.elipsoide(Lienzo.casilla(w.x, w.y, 5.0 * esc), Basis(wd * 5.4 * esc, wn * 1.1 * esc, Vector3(0.0, 0.0, zw(5.4 * esc))),
			m["madera_oscura"], "rueda")
		l.elipsoide(Lienzo.casilla(w.x, w.y, 5.0 * esc), Basis(wd * 1.6 * esc, wn * 1.4 * esc, Vector3(0.0, 0.0, zw(1.6 * esc))),
			m["hierro"], "cubo")
		var q0: Vector2 = w - d * 0.11 * esc
		l.capsula(Lienzo.casilla(q0.x, q0.y, z - 3.0 * esc), Lienzo.casilla(w.x + d.x * 0.10 * esc, w.y + d.y * 0.10 * esc, z - 2.0 * esc),
			1.3 * esc, 1.3 * esc, m["madera"], "curena")
	for k in 3:
		var b: Vector2 = c - d * 0.25 * esc + n * (k - 1.0) * 0.06 * esc
		l.elipsoide(Lienzo.casilla(b.x, b.y, 3.0), Basis(Vector3(2.0, 0, 0), Vector3(0, 2.0, 0), Vector3(0, 0, 2.0)), m["hierro"], "bala")


## Reloj en la cara izquierda (`izquierda`, gy = `plano`) o derecha: aro, esfera clara, horas y dos manecillas. `r_px`: radio en píxeles.
static func reloj(l: Lienzo, m: Dictionary, izquierda: bool, g: float, z: float, plano: float, r_px: float = 8.0) -> void:
	var s: float = r_px / 45.0
	var p := func(u: float, h: float, o: float) -> Vector3:
		return Lienzo.casilla(g + u * s, plano + o, z + h * r_px) if izquierda else Lienzo.casilla(plano + o, g + u * s, z + h * r_px)
	var aro: Array = []
	var esfera: Array = []
	for k in 12:
		var a: float = TAU * k / 12.0
		aro.append(p.call(cos(a) * 1.22, sin(a) * 1.22, 0.004))
		esfera.append(p.call(cos(a), sin(a), 0.010))
	l.cara(aro, m["bronce"], "reloj_aro")
	l.cara(esfera, m["hueso"], "reloj")
	for k in 4:
		var a: float = TAU * k / 4.0
		l.marca(p.call(cos(a) * 0.82, sin(a) * 0.82, 0.014), Color8(38, 26, 24))
	l.capsula(p.call(0.0, 0.0, 0.016), p.call(0.0, 0.78, 0.016), 0.5, 0.5, m["hierro_fino"], "manecilla")
	l.capsula(p.call(0.0, 0.0, 0.016), p.call(0.55, 0.0, 0.016), 0.5, 0.5, m["hierro_fino"], "manecilla")


## Mástil de antena con travesaños y, si `luz`, una baliza roja arriba.
static func antena(l: Lienzo, m: Dictionary, gx: float, gy: float, z0: float, z1: float, luz: bool = true) -> void:
	poste(l, gx, gy, z0, z1, 1.2, m["hierro"], "antena")
	for f: float in [0.50, 0.68, 0.84]:
		var z: float = lerpf(z0, z1, f)
		var w: float = 0.11 * (1.25 - f)
		l.capsula(Lienzo.casilla(gx - w, gy, z), Lienzo.casilla(gx + w, gy, z), 0.55, 0.55, m["hierro_fino"], "antena")
		l.capsula(Lienzo.casilla(gx, gy - w, z - 3.0), Lienzo.casilla(gx, gy + w, z - 3.0), 0.55, 0.55, m["hierro_fino"], "antena")
	if luz:
		l.elipsoide(Lienzo.casilla(gx, gy, z1 + 2.0), Basis(Vector3(2.2, 0, 0), Vector3(0, 2.2, 0), Vector3(0, 0, 2.4)), m["luz_roja"],
			"baliza")


## Radar giratorio: peana, mástil y un plato que cambia de orientación con `t` (0..2).
static func radar(l: Lienzo, m: Dictionary, gx: float, gy: float, z: float, t: int) -> void:
	giro(l, gx, gy, z, [[0.0, 6.5], [5.0, 5.0]], m["hormigon_oscuro"], "radar", 14)
	poste(l, gx, gy, z + 5.0, z + 12.0, 1.4, m["hierro"], "radar")
	var a: float = 0.5 + t * TAU / 3.0
	var dir := Vector3(cos(a), sin(a), 0.0)
	var c := Lienzo.casilla(gx, gy, z + 19.0)
	l.elipsoide(c, Basis(Vector3(-sin(a), cos(a), 0.0) * 10.0, dir * 2.4, Vector3(0.0, 0.0, zw(7.5))), m["blanco"], "plato")
	l.capsula(c, c + dir * 8.0, 0.8, 0.8, m["hierro_fino"], "plato")


## Helipuerto sobre una losa: círculo pintado con la H, a la altura `z`.
static func helipuerto(l: Lienzo, m: Dictionary, gx: float, gy: float, z: float, radio: float) -> void:
	giro(l, gx, gy, z, [[0.0, radio + 1.5], [2.0, radio + 1.5]], m["hormigon"], "losa", 28)
	giro(l, gx, gy, z + 2.0, [[0.0, radio], [0.5, radio]], m["asfalto"], "helipuerto", 28)
	giro(l, gx, gy, z + 2.6, [[0.0, radio * 0.90], [0.4, radio * 0.90]], m["pintura"], "helipuerto_aro", 28)
	giro(l, gx, gy, z + 3.2, [[0.0, radio * 0.80], [0.4, radio * 0.80]], m["asfalto"], "helipuerto", 28)
	var u: float = radio / 45.0 * 0.42
	var zz: float = z + 4.0
	for q: Array in [[-0.55, -0.55, -0.30, 0.55], [0.30, -0.55, 0.55, 0.55], [-0.40, -0.12, 0.40, 0.12]]:
		l.cara([Lienzo.casilla(gx + q[0] * u * 2.0, gy + q[1] * u * 2.0, zz), Lienzo.casilla(gx + q[2] * u * 2.0, gy + q[1] * u * 2.0, zz),
			Lienzo.casilla(gx + q[2] * u * 2.0, gy + q[3] * u * 2.0, zz), Lienzo.casilla(gx + q[0] * u * 2.0, gy + q[3] * u * 2.0, zz)],
			m["pintura"], "H")


## Reja de hierro con puntas de lanza entre dos puntos (gx, gy).
static func reja(l: Lienzo, m: Dictionary, a: Vector2, b: Vector2, z1: float, paso: float = 0.13) -> void:
	var n: int = maxi(2, int(round(a.distance_to(b) / paso)))
	for k in n + 1:
		var p: Vector2 = a.lerp(b, float(k) / n)
		l.capsula(Lienzo.casilla(p.x, p.y, 2.0), Lienzo.casilla(p.x, p.y, z1), 0.7, 0.6, m["hierro_fino"], "reja")
		l.capsula(Lienzo.casilla(p.x, p.y, z1), Lienzo.casilla(p.x, p.y, z1 + 3.0), 0.9, 0.2, m["hierro_fino"], "reja")
	for h: float in [z1 * 0.22, z1 * 0.86]:
		l.capsula(Lienzo.casilla(a.x, a.y, h), Lienzo.casilla(b.x, b.y, h), 0.7, 0.7, m["hierro_fino"], "reja")


## Farola de hierro con el farol encendido.
static func farola(l: Lienzo, m: Dictionary, gx: float, gy: float, z1: float = 34.0) -> void:
	poste(l, gx, gy, 2.0, z1, 1.0, m["hierro"], "farola")
	l.elipsoide(Lienzo.casilla(gx, gy, z1 + 3.0), Basis(Vector3(2.6, 0, 0), Vector3(0, 2.6, 0), Vector3(0, 0, 3.0)), m["ventana_luz"],
		"farola_luz")
	l.capsula(Lienzo.casilla(gx, gy, z1 + 6.0), Lienzo.casilla(gx, gy, z1 + 8.0), 2.6, 0.4, m["hierro"], "farola")
