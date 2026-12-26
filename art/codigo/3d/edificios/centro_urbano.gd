extends RefCounted
## Centro urbano, uno por edad: gran tienda de cazadores, gran casa redonda en un castro, salón con torre de piedra, lonja
## con reloj, ayuntamiento con torre y centro cívico. El estilo de cada civilización cambia muros, cubiertas y remates.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
var T: Taller
var P: Piezas
var E: Estilo


func hojas() -> Dictionary:
	var r := {}
	for k: String in Estilo.hojas("town_center", {"tamano": Vector2i(192, 256), "ancla": Vector2i(96, 208)}):
		if "inglaterra" in k: # las demás civilizaciones tienen el suyo: centro_<civ>.gd
			r[k] = {"tamano": Vector2i(192, 256), "ancla": Vector2i(96, 208)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	[_campamento, _castro, _salon, _lonja, _ayuntamiento, _civico][E.edad - 1].call()


func _matas(puntos: Array, r := 0.08) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), r, Color(0.22, 0.36, 0.11), 42)


## Gran tienda comunal con dos chozas, arco de colmillos de mamut, tótem y hoguera.
func _campamento() -> void:
	T.alto_muro = 0.7
	T.alto_techo = 1.9
	E.choza(Vector3(-0.42, 0, -0.42), 0.92, 1.78, 0.80)
	E.choza(Vector3(0.92, 0, -0.86), 0.44, 0.92, 1.1, false)
	E.choza(Vector3(-0.92, 0, 0.90), 0.44, 0.92, 0.5, false)
	T.parte("detalle")
	var marfil := Color(0.86, 0.79, 0.64)
	var d := Vector3(cos(0.80), 0, sin(0.80))
	var l := Vector3(-d.z, 0, d.x)
	for k in 2: # dos arcos de colmillos hacia la entrada
		var c := Vector3(-0.42, 0, -0.42) + d * (1.12 + k * 0.30)
		for s: float in [-1.0, 1.0]:
			var antes := c + l * s * 0.30
			for i in 7:
				var t := (i + 1) / 7.0
				var q := c + l * s * (0.30 * cos(t * 1.45) + 0.05 * sin(t * PI)) + Y * 0.66 * sin(t * PI / 2)
				T.miembro("cal", antes, q, 0.045 * (1.15 - t * 0.8), 0.045 * (1.0 - t * 0.8), marfil)
				antes = q
	for q: Array in [[Vector3(0.18, 0, 1.12), 0.14]]:
		P.hoguera(q[0], q[1])
	var to := Vector3(1.16, 0, 0.16) # tótem
	for i in 4:
		T.cilindro("madera", to + Y * i * 0.21, 0.085, 0.075, 0.20, Piezas.TABLA * (1.3 if i % 2 else 1.0), 10)
		T.cilindro("equipo", to + Y * (i * 0.21 + 0.075), 0.090, 0.088, 0.05, Piezas.EQUIPO, 10)
	T.bola("cal", Transform3D(Basis(), to + Y * 0.90), Vector3(0.075, 0.085, 0.09), marfil, 10)
	for s: float in [-1.0, 1.0]:
		T.miembro("cal", to + Vector3(0.05 * s, 0.95, 0), to + Vector3(0.20 * s, 1.08, 0.02), 0.025, 0.008, marfil)
		T.bola("vidrio", Transform3D(Basis(), to + Vector3(0.05 if s > 0 else 0.02, 0.91, 0.05 if s < 0 else 0.055 * s)), Vector3.ONE * 0.022, E.NEGRO, 6)
	for i in 2: # pieles a secar en bastidores
		var a := Vector3(0.62 + i * 0.30, 0, 0.98 - i * 0.34)
		for s: float in [0.0, 0.26]:
			T.viga(a + Vector3(s, 0, -s * 0.4), a + Vector3(s, 0.42, -s * 0.4), 0.026, Piezas.TABLA)
		T.viga(a + Vector3(-0.03, 0.40, 0.01), a + Vector3(0.29, 0.40, -0.115), 0.024, Piezas.TABLA)
		T.bloque("cuero", Transform3D(Basis(Y, 0.38), a + Vector3(0.13, 0.22, -0.052)), Vector3(0.20, 0.28, 0.012), T.tono(E.S.piel_c[i], 0.1), 0.02)
	P.lena(Vector3(-0.42, 0, 1.12), 3, 0.28)
	for q: Vector3 in [Vector3(-0.30, 0, 0.98), Vector3(0.52, 0, 1.24)]:
		P.tinaja(q, 0.055, Color(0.48, 0.27, 0.17))
	_matas([Vector2(-1.3, 0.35), Vector2(1.32, -0.35), Vector2(0.3, -1.3), Vector2(1.25, 0.62), Vector2(-0.6, 1.33)])
	P.humo(Vector3(-0.42, 1.88, -0.42), 0.10)
	T.andamio(Vector3(-0.9, 0, 0.62), Vector3(0.5, 0, 0.62), Z * 0.14, 0.5)


## Castro: gran casa redonda con porche, graneros sobre pilotes y empalizada con puerta.
func _castro() -> void:
	T.alto_muro = 0.62
	T.alto_techo = 2.05
	T.parte("cimiento")
	T.cilindro("tierra", Vector3(-0.22, 0, -0.22), 1.16, 1.06, 0.07, Color(0.36, 0.27, 0.17), 32, true)
	var c := Vector3(-0.22, 0.06, -0.22)
	E.redonda(c, 0.80, 0.60, 2.0, 0.785)
	var d := Vector3(cos(0.785), 0, sin(0.785))
	var l := Vector3(-d.z, 0, d.x)
	T.parte("techo")
	for s: float in [-1.0, 1.0]:
		T.faldon_paja(c + d * 0.62 + Y * 1.06, d, (l * s * 0.30 - Y * 0.27).normalized(), 0.66, 0.44, E.S.techo_c)
	T.parte("detalle")
	var f := c + d * 1.24
	for s: float in [-1.0, 1.0]:
		T.viga(f + l * 0.27 * s - Y * 0.06, f + l * 0.27 * s + Y * 0.70, 0.065, Piezas.ROBLE * 1.5)
		for y: float in [0.22, 0.46]:
			T.torno("equipo", Transform3D(Basis(), f + l * 0.27 * s + Y * y), [[0.0, 0.046, 0.046], [0.07, 0.046, 0.046]], Piezas.EQUIPO, 8)
		T.viga(f + l * 0.40 * s + Y * 0.66, f - l * 0.05 * s + Y * 1.10, 0.045, Piezas.ROBLE * 1.5)
	T.viga(f - l * 0.32 + Y * 0.70, f + l * 0.32 + Y * 0.70, 0.055, Piezas.ROBLE * 1.5)
	T.bloque("equipo", Transform3D(Basis(l, Y, l.cross(Y)), f + d * 0.01 + Y * 0.84), Vector3(0.24, 0.18, 0.02), Piezas.EQUIPO, 0.0, 0.07)
	for a: float in [1.45, 1.85, 0.12, -0.28]:
		var n := Vector3(cos(a), 0, sin(a))
		P.escudo(c + n * 0.86 + Y * 0.26, n, 0.12)
	for g: Vector3 in [Vector3(1.12, 0, -0.98), Vector3(-1.10, 0, 1.06)]: # graneros sobre pilotes
		T.parte("muro")
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			T.viga(g + Vector3(q.x * 0.16, 0, q.y * 0.16), g + Vector3(q.x * 0.16, 0.20, q.y * 0.16), 0.045, Piezas.TABLA)
		T.cilindro("cal", g + Y * 0.20, 0.24, 0.25, 0.28, Color(0.62, 0.48, 0.31), 18, true)
		P.aro(g + Y * 0.24, 0.255, 0.024, Piezas.TABLA, "madera")
		P.aro(g + Y * 0.36, 0.26, 0.024, Piezas.TABLA, "madera")
		T.parte("techo")
		T.cono_paja(g + Y * 0.45, 0.34, 0.42, E.S.techo_c, 6)
	T.parte("detalle")
	_empalizada(Vector3(-0.62, 0, 1.36), Vector3(0.36, 0, 1.36))
	_empalizada(Vector3(1.36, 0, 0.36), Vector3(1.36, 0, -0.52))
	P.hoguera(Vector3(0.26, 0, 1.06), 0.10)
	E.armero(Vector3(-0.72, 0, 0.98), X, Z, 0.40)
	P.tinaja(Vector3(1.08, 0, 0.12), 0.07, Color(0.52, 0.28, 0.17))
	P.tinaja(Vector3(1.20, 0, -0.04), 0.055, Color(0.42, 0.24, 0.16))
	P.lena(Vector3(0.96, 0, -0.46), 3, 0.26)
	_matas([Vector2(-1.32, 0.45), Vector2(0.5, -1.3), Vector2(1.2, 0.62), Vector2(0.62, 1.26)])
	P.humo(c + Y * 2.05, 0.09)
	T.andamio(Vector3(-0.95, 0, 0.80), Vector3(0.55, 0, 0.80), Z * 0.14, 0.6)


func _empalizada(a: Vector3, b: Vector3) -> void:
	var n := int(a.distance_to(b) / 0.075)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var h := T.rng.randf_range(0.30, 0.37)
		T.cilindro("madera", p, 0.036, 0.034, h, T.tono(Piezas.TABLA * 1.15, 0.15), 7)
		T.cilindro("madera", p + Y * h, 0.034, 0.002, 0.07, Piezas.TABLA * 1.6, 7)


## Gran salón de piedra con torre almenada, ala menor de paja y mercado.
func _salon() -> void:
	T.alto_muro = 0.95
	T.alto_techo = 2.0
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.34, 0, -1.30), Vector3(1.10, 0.05, 0.42), Piezas.PIEDRA[1] * 0.9)
	var a := Vector3(-1.24, 0.05, -1.02)
	var b := Vector3(0.62, 0.88, 0.14)
	var cum := E.nave(a, b, X, 1.25, true)
	T.parte("muro")
	for i in 4: # contrafuertes
		var x := -1.18 + i * 0.585
		T.caja("piedra", Vector3(x - 0.055, 0.05, b.z), Vector3(x + 0.055, 0.60, b.z + 0.11), T.tono(Piezas.PIEDRA[2], 0.06), 0.006)
		T.bloque("piedra", Transform3D(Basis(X, 0.7), Vector3(x, 0.62, b.z + 0.05)), Vector3(0.12, 0.03, 0.15), Piezas.PIEDRA[1])
	# torre
	E.torre(Vector3(0.86, 0.05, -0.66), 0.74, 1.72, "almenas")
	T.parte("detalle")
	for i in 3:
		if i != 1:
			E.ventana(Vector3(-0.885 + i * 0.585, 0.52, b.z + 0.012), X, Z, 0.22, 0.38)
	E.puerta(Vector3(-0.30, 0.05, b.z + 0.012), X, Z, 0.34, 0.52)
	for k in 3:
		T.caja("piedra", Vector3(-0.52, 0, b.z), Vector3(-0.08, 0.05 - k * 0.015, b.z + 0.16 + k * 0.06), T.tono(Piezas.PIEDRA[2], 0.05))
	E.tapiz(Vector3(0.86, 1.36, -0.28), X, Z, 0.22, 0.52)
	E.tapiz(Vector3(1.24, 1.36, -0.66), -Z, X, 0.22, 0.52)
	E.ventana(Vector3(0.68, 0.52, -0.278), X, Z, 0.16, 0.26)
	E.ventana(Vector3(1.242, 0.52, -0.52), -Z, X, 0.16, 0.26)
	E.ventana(Vector3(1.242, 1.58, -0.46), -Z, X, 0.12, 0.2)
	T.cilindro("piedra", Vector3(0.64, 1.75, -0.88), 0.15, 0.15, 0.32, Piezas.PIEDRA[0], 14, true) # garita
	T.cono_paja(Vector3(0.64, 2.07, -0.88), 0.21, 0.34, E.S.noble_c, 6, Callable(), "piedra")
	# lucernario de humos
	T.caja("madera", Vector3(-0.68, cum - 0.10, -0.55), Vector3(-0.42, cum + 0.12, -0.33), Piezas.ROBLE * 1.5)
	E.piramide(Vector3(-0.68, cum + 0.12, -0.55), Vector3(-0.42, cum + 0.12, -0.33), 0.18, 0.05, true)
	# ala de entramado y paja, delante a la derecha
	var antes: Dictionary = E.S
	E.S = antes.duplicate()
	E.S.muro = "entramado"
	E.S.muro_c = [Color(0.80, 0.68, 0.48)]
	E.S.vano = "postigo"
	T.parte("cimiento")
	E.zocalo(Vector3(0.62, 0, -0.16), Vector3(1.24, 0, 0.62), 0.09)
	E.nave(Vector3(0.62, 0.08, -0.26), Vector3(1.24, 0.54, 0.62), Z, 1.2)
	T.parte("detalle")
	E.puerta(Vector3(0.93, 0.02, 0.63), X, Z, 0.24, 0.40)
	E.ventana(Vector3(1.25, 0.34, 0.36), -Z, X, 0.16, 0.17)
	E.ventana(Vector3(1.25, 0.34, 0.0), -Z, X, 0.16, 0.17)
	E.S = antes
	E.puesto(Vector3(-1.22, 0, 0.72), 0.50)
	E.puesto(Vector3(-0.56, 0, 0.98), 0.44)
	E.pozo(Vector3(0.26, 0, 0.82))
	P.barril(Vector3(0.52, 0, 0.44), 0.075, 0.19)
	P.barril(Vector3(0.40, 0, 0.36), 0.065, 0.17)
	E.saco(Vector3(-0.60, 0, 0.86))
	E.saco(Vector3(-0.68, 0, 0.94), 0.05)
	E.caja(Vector3(0.98, 0, 0.98))
	E.caja(Vector3(1.14, 0, 0.90), 0.11)
	_matas([Vector2(-1.36, 0.42), Vector2(1.34, 0.70), Vector2(1.34, -0.2), Vector2(0.0, 1.30), Vector2(0.62, 1.2)])
	P.humo(Vector3(-0.55, cum + 0.36, -0.44), 0.08)
	T.andamio(Vector3(-1.24, 0, 0.14), Vector3(0.55, 0, 0.14), Z * 0.24, 0.85)


## Lonja: soportales de piedra, planta volada, hastiales, cubierta grande y torre del reloj.
func _lonja() -> void:
	T.alto_muro = 1.22
	T.alto_techo = 2.2
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.32, 0, -1.22), Vector3(1.22, 0.05, 0.62), Piezas.PIEDRA[0])
	T.parte("muro")
	var x0 := -1.18
	var x1 := 1.04
	var z0 := -1.08
	var z1 := 0.36
	var antes: Dictionary = E.S
	E.S = antes.duplicate()
	E.S.muro = "mamposteria"
	E.S.muro_c = Piezas.PIEDRA
	E.cuerpo(Vector3(x0, 0.05, z0), Vector3(x1, 0.60, z1))
	E.S = antes
	for i in 5: # soportales
		if i != 2:
			E.arco(Vector3(lerpf(x0, x1, (i + 0.5) / 5), 0.05, z1 + 0.012), X, Z, 0.30, 0.46, Color(0.06, 0.05, 0.045), false)
	for i in 3:
		E.arco(Vector3(x1 + 0.012, 0.05, lerpf(z1, z0, (i + 0.5) / 3)), -Z, X, 0.30, 0.46, Color(0.06, 0.05, 0.045), false)
	var v := 0.09
	var x := x0
	while x < x1 + v:
		T.viga(Vector3(x, 0.58, z1 - 0.05), Vector3(x, 0.58, z1 + v + 0.04), 0.046, E.S.marco)
		x += 0.13
	x = z0
	while x < z1 + v:
		T.viga(Vector3(x1 - 0.05, 0.58, x), Vector3(x1 + v + 0.04, 0.58, x), 0.046, E.S.marco)
		x += 0.13
	var a := Vector3(x0 - v, 0.60, z0 - v)
	var b := Vector3(x1 + v, 1.14, z1 + v)
	var cum := E.nave(a, b, X, 1.0)
	for hx: float in [-0.80, 0.66]: # hastiales hacia la plaza
		var ca := Vector3(hx - 0.30, 0.60, b.z - 0.10)
		var cb := Vector3(hx + 0.30, 1.22, b.z + 0.08)
		var zc := (a.z + b.z) / 2
		var fuera := func(p: Vector3) -> bool: return p.z > b.z + 0.07 or p.y + 0.02 > cum - (p.z - zc) * 1.0
		T.parte("muro")
		E.cuerpo(ca, cb)
		E.hastial(Vector3(hx, 1.22, cb.z), X, Z, 0.30, 0.38)
		E.tejado(Vector3(ca.x, 1.22, zc + 0.05), cb, Z, 0.40, 0.07, 0.07, false, fuera)
		T.parte("detalle")
		E.ventana(Vector3(hx, 0.92, cb.z), X, Z, 0.30, 0.28)
	# torre del reloj
	T.parte("muro")
	var c := Vector3(-0.07, 0, b.z - 0.16)
	E.cuerpo(Vector3(c.x - 0.25, 0.05, c.z - 0.25), Vector3(c.x + 0.25, 2.36, c.z + 0.30))
	T.parte("detalle")
	T.caja("madera", Vector3(c.x - 0.29, 2.32, c.z - 0.29), Vector3(c.x + 0.29, 2.38, c.z + 0.34), E.S.marco)
	E.reloj(Vector3(c.x, 2.10, c.z + 0.31), X, Z, 0.17)
	E.reloj(Vector3(c.x + 0.26, 2.10, c.z + 0.02), -Z, X, 0.17)
	E.ventana(Vector3(c.x, 1.18, c.z + 0.31), X, Z, 0.20, 0.26)
	E.ventana(Vector3(c.x, 1.66, c.z + 0.31), X, Z, 0.16, 0.20)
	E.puerta(Vector3(c.x, 0.05, c.z + 0.31), X, Z, 0.32, 0.50)
	E.piramide(Vector3(c.x - 0.25, 2.38, c.z - 0.25), Vector3(c.x + 0.25, 2.38, c.z + 0.30), 0.62, 0.08)
	T.parte("detalle")
	T.viga(Vector3(c.x, 2.96, c.z + 0.02), Vector3(c.x, 3.22, c.z + 0.02), 0.018, E.ORO, "oro")
	T.bola("oro", Transform3D(Basis(), Vector3(c.x, 3.06, c.z + 0.02)), Vector3.ONE * 0.036, E.ORO, 8)
	E.ventana(Vector3(-0.42, 0.90, b.z), X, Z, 0.16, 0.24)
	E.ventana(Vector3(0.28, 0.90, b.z), X, Z, 0.16, 0.24)
	E.ventanas(Vector3(b.x, 0.90, b.z - 0.1), -Z, X, b.z - a.z - 0.2, 3, 0.18, 0.24)
	E.ventana(Vector3(b.x, 1.46, (a.z + b.z) / 2), -Z, X, 0.18, 0.22)
	E.chimenea(Vector3(0.40, cum - 0.30, -0.52), 0.72, 0.19)
	E.chimenea(Vector3(-0.86, cum - 0.30, -0.52), 0.66, 0.19)
	E.tapiz(Vector3(-0.445, 0.60, z1 + 0.10), X, Z, 0.12, 0.34)
	E.tapiz(Vector3(0.40, 0.60, z1 + 0.10), X, Z, 0.12, 0.34)
	E.puesto(Vector3(-1.20, 0, 0.90), 0.50)
	E.puesto(Vector3(0.62, 0, 0.88), 0.50)
	P.barril(Vector3(-0.52, 0, 0.98), 0.075, 0.19)
	P.barril(Vector3(-0.38, 0, 1.08), 0.07, 0.17)
	E.caja(Vector3(0.34, 0, 0.98))
	E.saco(Vector3(0.44, 0, 1.12))
	_matas([Vector2(-1.38, 0.66), Vector2(1.34, 0.50), Vector2(1.36, -0.3), Vector2(1.34, -1.05)])
	P.humo(Vector3(0.40, cum + 0.56, -0.52), 0.06)
	T.andamio(Vector3(x0, 0, z1), Vector3(x1, 0, z1), Z * 0.26, 1.1)


## Ayuntamiento: planta noble con pórtico, alas simétricas, cubierta de mansarda y torre gótica del reloj.
func _ayuntamiento() -> void:
	T.alto_muro = 1.30
	T.alto_techo = 1.95
	var clara: Color = E.S.marco
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.38, 0, -1.30), Vector3(1.38, 0.04, 1.10), Color(0.52, 0.50, 0.46))
	T.parte("muro")
	var a := Vector3(-1.26, 0.04, -1.10)
	var b := Vector3(1.18, 1.18, 0.30)
	E.cuerpo(a, b)
	T.caja("cal", Vector3(a.x - 0.02, 0.04, a.z), Vector3(b.x + 0.03, 0.18, b.z + 0.03), clara * 0.92)
	for y: float in [0.62, 1.14]:
		T.caja("cal", Vector3(a.x - 0.02, y, a.z), Vector3(b.x + 0.04, y + 0.05, b.z + 0.04), clara)
	for x: float in [a.x, b.x - 0.08]:
		T.caja("cal", Vector3(x, 0.18, b.z), Vector3(x + 0.08, 1.14, b.z + 0.022), clara)
	T.caja("cal", Vector3(b.x, 0.18, b.z - 0.08), Vector3(b.x + 0.022, 1.14, b.z), clara)
	T.caja("cal", Vector3(b.x, 0.18, a.z), Vector3(b.x + 0.022, 1.14, a.z + 0.08), clara)
	var alto := 0.46
	E.tejado(Vector3(a.x, 1.19, a.z), Vector3(b.x, 1.19, b.z), X, 0.62, 0.05, 0.03)
	T.parte("muro")
	E.hastial(Vector3(b.x - 0.002, 1.19, (a.z + b.z) / 2), -Z, X, 0.70, 0.60)
	T.parte("detalle")
	E.reloj(Vector3(b.x + 0.005, 1.42, (a.z + b.z) / 2), -Z, X, 0.10)
	for y: float in [0.40, 0.90]:
		for x: float in [-1.02, -0.72, 0.62, 0.92]:
			E.ventana(Vector3(x, y, b.z), X, Z)
		E.ventanas(Vector3(b.x, y, b.z - 0.1), -Z, X, b.z - a.z - 0.2, 4)
	for x: float in [-0.87, 0.77]: # buhardillas
		T.caja("cal", Vector3(x - 0.12, 1.24, 0.02), Vector3(x + 0.12, 1.50, 0.24), clara)
		T.bloque("vidrio", Transform3D(Basis(), Vector3(x, 1.37, 0.245)), Vector3(0.14, 0.17, 0.012), Color(0.14, 0.20, 0.26))
		for s: float in [-1.0, 1.0]:
			T.viga(Vector3(x + 0.15 * s, 1.49, 0.10), Vector3(x, 1.62, 0.10), 0.03, E.S.techo_c[0], "piedra", 0.34)
	# pórtico con columnas y frontón
	T.parte("muro")
	for k in 4:
		T.caja("piedra", Vector3(-0.62, 0.04, b.z), Vector3(0.50, 0.16 - k * 0.032, b.z + 0.34 + k * 0.06), T.tono(clara, 0.03))
	for i in 4:
		var x := -0.52 + i * 0.307
		T.cilindro("cal", Vector3(x, 0.16, b.z + 0.28), 0.040, 0.033, 0.46, clara, 12)
		T.caja("cal", Vector3(x - 0.05, 0.60, b.z + 0.23), Vector3(x + 0.05, 0.64, b.z + 0.33), clara)
	T.caja("cal", Vector3(-0.62, 0.64, b.z), Vector3(0.50, 0.74, b.z + 0.36), clara)
	T.parte("detalle")
	for s: float in [-1.0, 1.0]:
		T.viga(Vector3(-0.06 + 0.60 * s, 0.75, b.z + 0.20), Vector3(-0.06, 0.98, b.z + 0.20), 0.045, clara, "cal", 0.36)
	for p: Array in [[Vector3(-0.60, 0.74, b.z + 0.34), Vector3(0.48, 0.74, b.z + 0.34), Vector3(-0.06, 0.95, b.z + 0.34)]]:
		T.cara("equipo", p, Piezas.EQUIPO, [X, Y, Z], 0.2)
		T.cara("equipo", [p[1], p[0], p[2]], Piezas.EQUIPO, [X, Y, Z], 0.2)
	T.bola("oro", Transform3D(Basis(), Vector3(-0.06, 0.82, b.z + 0.345)), Vector3(0.05, 0.05, 0.015), E.ORO, 10)
	E.puerta(Vector3(-0.06, 0.16, b.z), X, Z, 0.24, 0.36)
	# torre
	var c := Vector3(-0.06, 0, -0.02)
	T.parte("muro")
	E.cuerpo(Vector3(c.x - 0.27, 1.0, c.z - 0.27), Vector3(c.x + 0.27, 2.34, c.z + 0.27))
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var p := c + Vector3(q.x * 0.27, 1.0, q.y * 0.27)
		T.caja("cal", p - Vector3(0.04, 0, 0.04), p + Vector3(0.04, 1.52, 0.04), clara)
		T.parte("detalle")
		T.cilindro("cal", p + Y * 1.52, 0.05, 0.004, 0.22, clara, 8)
		T.parte("muro")
	for y: float in [1.72, 2.32]:
		T.caja("cal", Vector3(c.x - 0.30, y, c.z - 0.30), Vector3(c.x + 0.30, y + 0.045, c.z + 0.30), clara)
	T.parte("detalle")
	for f: Array in [[X, Z], [-Z, X]]:
		var n: Vector3 = f[1]
		var p: Vector3 = c + n * 0.275
		E.placa("cal", p + Y * 2.04, f[0], n, 0.44, 0.46, 0.014, clara)
		E.reloj(p + n * 0.014 + Y * 2.04, f[0], n, 0.185)
		for s: float in [-0.09, 0.09]:
			E.arco(p + f[0] * s + Y * 1.40, f[0], n, 0.09, 0.28, Color(0.08, 0.10, 0.13), true, "vidrio", clara)
	E.piramide(Vector3(c.x - 0.25, 2.36, c.z - 0.25), Vector3(c.x + 0.25, 2.36, c.z + 0.25), 0.82, 0.03)
	T.parte("detalle")
	T.viga(c + Y * 3.16, c + Y * 3.36, 0.018, E.ORO, "oro")
	T.bola("oro", Transform3D(Basis(), c + Y * 3.22), Vector3.ONE * 0.032, E.ORO, 8)
	for x: float in [-1.10, 1.0]:
		E.chimenea(Vector3(x, 1.52, -0.52), 0.52, 0.17, 3)
	for x: float in [-0.80, 0.72]:
		E.tapiz(Vector3(x - 0.07, 1.10, b.z + 0.02), X, Z, 0.10, 0.44)
	# plaza
	for q: Vector3 in [Vector3(-0.86, 0.04, 0.92), Vector3(0.76, 0.04, 0.92)]:
		E.farola(q)
	for x: float in [-1.16, 1.06]:
		T.caja("hoja", Vector3(x - 0.18, 0.04, 0.50), Vector3(x + 0.18, 0.06, 1.0), Color(0.22, 0.38, 0.12))
		for i in 5:
			T.mata(Vector3(x - 0.15 + i * 0.075, 0.08, 1.0), 0.06, Color(0.16, 0.31, 0.09), 30, Color(0.75, 0.18, 0.14))
		E.arbol(Vector3(x, 0.05, 0.70), 0.48)
	P.humo(Vector3(-1.10, 2.16, -0.52), 0.06)
	T.andamio(Vector3(a.x, 0, b.z), Vector3(b.x, 0, b.z), Z * 0.22, 1.1)


## Centro cívico: zócalo de piedra, bloque de cristal y torre, plaza con agua, árboles y placas solares.
func _civico() -> void:
	T.alto_muro = 2.2
	T.alto_techo = 2.5
	var blanco: Color = E.S.muro_c[0]
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.40), Vector3(1.42, 0.03, 1.42), Color(0.60, 0.59, 0.56))
	for i in 9:
		for j in 3:
			T.caja("piedra", Vector3(-1.40 + i * 0.313, 0.03, 0.50 + j * 0.305), Vector3(-1.40 + i * 0.313 + 0.303, 0.036, 0.50 + j * 0.305 + 0.295), T.tono(Color(0.64, 0.62, 0.58), 0.04))
	T.parte("muro")
	# podio
	E.cuerpo(Vector3(-1.26, 0.03, -1.24), Vector3(1.22, 0.56, 0.22))
	# torre de cristal
	var a := Vector3(-1.10, 0.56, -1.12)
	var b := Vector3(-0.22, 2.42, -0.22)
	T.caja("vidrio", a, b, Color(0.12, 0.19, 0.25))
	for piso in 6:
		var y := 0.60 + piso * 0.305
		_vidriera(Vector3(a.x, y, b.z), X, Z, b.x - a.x, 0.255, 5)
		_vidriera(Vector3(b.x, y, b.z), -Z, X, b.z - a.z, 0.255, 5)
		T.caja("cal", Vector3(a.x - 0.02, y + 0.262, a.z), Vector3(b.x + 0.03, y + 0.30, b.z + 0.03), blanco)
	for x: float in [a.x, b.x]:
		T.caja("cal", Vector3(x - 0.03, 0.56, b.z - 0.03), Vector3(x + 0.03, 2.46, b.z + 0.04), blanco)
	T.caja("cal", Vector3(b.x - 0.02, 0.56, a.z - 0.03), Vector3(b.x + 0.04, 2.46, a.z + 0.03), blanco)
	# salón de plenos: tambor de cristal con cubierta en voladizo
	var c := Vector3(0.52, 0.56, -0.48)
	T.cilindro("vidrio", c, 0.50, 0.50, 0.52, Color(0.14, 0.22, 0.28), 28, true)
	for i in 28:
		var ang := TAU * i / 28
		var p := c + Vector3(cos(ang), 0, sin(ang)) * 0.505
		T.viga(p, p + Y * 0.52, 0.022, blanco, "cal")
	E.azotea(Vector3(-1.26, 0.56, -1.24), Vector3(1.22, 0.56, 0.22), Color(0.50, 0.50, 0.48), 0.05)
	E.azotea(Vector3(a.x, 2.42, a.z), b, Color(0.50, 0.50, 0.48), 0.07)
	T.parte("techo")
	T.cilindro("cal", c + Y * 0.52, 0.60, 0.62, 0.05, blanco, 32)
	T.cilindro("equipo", c + Y * 0.535, 0.626, 0.626, 0.03, Piezas.EQUIPO, 32)
	T.torno("acero", Transform3D(Basis(), c + Y * 0.57), [[0.0, 0.42, 0.42], [0.10, 0.36, 0.36], [0.18, 0.22, 0.22], [0.21, 0.001, 0.001]], Color(0.62, 0.68, 0.72), 24)
	T.parte("detalle")
	for i in 4:
		E.placa("equipo", Vector3(b.x + 0.035, 2.05 - i * 0.305, -0.40), -Z, X, 0.16, 0.22, 0.012, Piezas.EQUIPO)
	E.placa("equipo", Vector3(-0.66, 2.36, b.z + 0.03), X, Z, 0.86, 0.09, 0.018, Piezas.EQUIPO)
	E.placa("equipo", Vector3(b.x + 0.03, 2.36, -0.67), -Z, X, 0.88, 0.09, 0.018, Piezas.EQUIPO)
	for i in 3: # placas solares y antena
		for j in 2:
			var q := Vector3(-0.92 + i * 0.24, 2.53, -0.88 + j * 0.34)
			var g := Basis(X, 0.38)
			T.bloque("acero", Transform3D(g, q), Vector3(0.21, 0.014, 0.25), Color(0.60, 0.62, 0.64))
			T.bloque("vidrio", Transform3D(g, q + g * Vector3(0, 0.01, 0)), Vector3(0.19, 0.006, 0.23), T.tono(Color(0.07, 0.13, 0.30), 0.12))
	T.viga(Vector3(-0.34, 2.44, -0.98), Vector3(-0.34, 2.96, -0.98), 0.022, Color(0.75, 0.75, 0.76), "acero")
	T.bloque("luz", Transform3D(Basis(), Vector3(-0.34, 2.98, -0.98)), Vector3.ONE * 0.035, Color(1.0, 0.15, 0.08))
	# entrada y escaparates del podio
	P.cristal(Vector3(-0.78, 0.29, 0.236), X, Z, 0.80, 0.38, 5)
	P.cristal(Vector3(0.80, 0.29, 0.236), X, Z, 0.70, 0.38, 4)
	E.puerta(Vector3(0.04, 0.03, 0.234), X, Z, 0.40, 0.42)
	P.cristal(Vector3(1.236, 0.30, -0.30), -Z, X, 0.80, 0.34, 5)
	P.cristal(Vector3(1.236, 0.30, -0.98), -Z, X, 0.36, 0.34, 2)
	T.caja("equipo", Vector3(-0.32, 0.48, 0.22), Vector3(0.40, 0.52, 0.56), Piezas.EQUIPO)
	for x: float in [-0.29, 0.37]:
		T.viga(Vector3(x, 0.03, 0.53), Vector3(x, 0.48, 0.53), 0.024, E.S.marco, "acero")
	# fuente en la plaza
	T.caja("piedra", Vector3(-1.22, 0.03, 0.74), Vector3(-0.42, 0.10, 1.24), Color(0.68, 0.66, 0.62))
	T.caja("vidrio", Vector3(-1.17, 0.10, 0.79), Vector3(-0.47, 0.104, 1.19), Color(0.10, 0.32, 0.42))
	for i in 4:
		var p := Vector3(-1.07 + i * 0.165, 0.10, 0.99)
		for k in 5:
			T.bola("tela", Transform3D(Basis(), p + Y * k * 0.045), Vector3(0.016, 0.03, 0.016) * (1.3 - k * 0.15), Color(0.80, 0.88, 0.92), 6)
	for q: Vector3 in [Vector3(0.62, 0.03, 0.92), Vector3(1.18, 0.03, 0.92), Vector3(0.90, 0.03, 1.24)]:
		T.caja("piedra", q - Vector3(0.09, 0, 0.09), q + Vector3(0.09, 0.05, 0.09), Color(0.66, 0.64, 0.60))
		E.arbol(q, 0.50, Color(0.24, 0.43, 0.13))
	E.farola(Vector3(-0.20, 0.03, 1.20))
	E.farola(Vector3(0.36, 0.03, 0.80))
	for i in 12:
		T.mata(Vector3(-1.34, 0.06, -1.0 + i * 0.12), 0.06, Color(0.16, 0.31, 0.09), 26)
	T.andamio(Vector3(-1.2, 0, 0.22), Vector3(1.2, 0, 0.22), Z * 0.26, 1.0)


## Franja acristalada de una planta con reflejos.
func _vidriera(o: Vector3, u: Vector3, n: Vector3, l: float, h: float, hojas_: int) -> void:
	for i in hojas_:
		var c := o + u * l * (i + 0.5) / hojas_ + Y * h / 2
		E.placa("vidrio", c, u, n, l / hojas_ - 0.014, h, 0.012, T.tono(Color(0.24, 0.37, 0.45) if (i * 7 + int(o.y * 10)) % 3 else Color(0.40, 0.54, 0.62), 0.12))
