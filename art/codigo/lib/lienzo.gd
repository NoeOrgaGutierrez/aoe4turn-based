extends RefCounted
## Dibuja un fotograma de pixel art isométrico a partir de volúmenes sencillos.
##
## El asset se describe una sola vez en 3D (cápsulas, elipsoides, cajas, mallas) y el lienzo lo proyecta con la
## cámara del juego (casilla de 64×32). Así las 8 direcciones y todos los fotogramas salen del mismo personaje.
## Cada píxel recibe un tono de la rampa de su material según la luz, siempre arriba a la izquierda.
##
## Ejes: X = derecha de la pantalla, Y = hacia quien mira (por el suelo), Z = altura. Unidades: píxeles del juego.
## El origen (0, 0, 0) cae en `ancla`.

const SUB := 3 # muestras por lado de cada píxel
const CONTORNO := Color8(38, 26, 24)
const ALTO := 0.8660254 # cuánto sube en pantalla una unidad de altura
const LUZ := Vector3(-0.50, -0.62, 0.60) # en ejes de pantalla: derecha, abajo, hacia quien mira

var ancho: int
var alto: int
var ancla: Vector2
## Tamaño del dibujo alrededor del ancla: ajusta una figura entera sin tocar sus medidas.
var escala: float = 1.0
## Píxeles visibles de cada grupo en el último `resolver()`; lo usa la validación.
var visibles: Dictionary = {}

var _materiales: Array[Dictionary] = []
var _grupos: Array[String] = []
var _fondo: PackedFloat32Array
var _quien: PackedInt32Array # material + 256 * grupo, o -1
var _tono: PackedFloat32Array
var _marcas: Array = []
var _luz: Vector3 = LUZ.normalized()


func _init(p_ancho: int, p_alto: int, p_ancla: Vector2) -> void:
	ancho = p_ancho
	alto = p_alto
	ancla = p_ancla
	limpiar()


func limpiar() -> void:
	var n: int = ancho * alto * SUB * SUB
	_fondo.resize(n)
	_fondo.fill(-1e9)
	_quien.resize(n)
	_quien.fill(-1)
	_tono.resize(n)
	_marcas.clear()


## Registra un material. `rampa`: 3 o 4 colores de oscuro a claro. Con `equipo`, la zona toma el color del jugador.
## `textura` (opcional): función (uv: Vector2) -> float que se suma a la luz (−1..1): sillería, tejas, tablas...
func material(rampa: Array, equipo: bool = false, fino: bool = false, textura: Callable = Callable()) -> int:
	_materiales.append({"rampa": rampa, "equipo": equipo, "fino": fino, "textura": textura})
	return _materiales.size() - 1


## Material de color de equipo: grises que el juego multiplica por el color del jugador.
func material_equipo(textura: Callable = Callable()) -> int:
	return material([Color8(80, 80, 80), Color8(111, 111, 111), Color8(142, 142, 142), Color8(173, 173, 173),
		Color8(204, 204, 204)], true, false, textura)


# ---- volúmenes ----

## Cilindro de puntas redondas de `a` a `b`, con radio `ra` en `a` y `rb` en `b`: brazos, piernas, palos, vigas.
func capsula(a: Vector3, b: Vector3, ra: float, rb: float, mat: int, grupo: String) -> void:
	var pa := _pantalla(a)
	var pb := _pantalla(b)
	ra *= escala
	rb *= escala
	var r: float = maxf(ra, rb)
	var eje := Vector2(pb.x - pa.x, pb.y - pa.y)
	var largo2: float = eje.length_squared()
	var id: int = _id(mat, grupo)
	var caja := _caja(minf(pa.x, pb.x) - r, minf(pa.y, pb.y) - r, maxf(pa.x, pb.x) + r, maxf(pa.y, pb.y) + r)
	for j in range(caja.position.y, caja.end.y):
		for i in range(caja.position.x, caja.end.x):
			var p := Vector2((i + 0.5) / SUB, (j + 0.5) / SUB)
			var u: float = 0.0
			if largo2 > 0.0001:
				u = clampf((p - Vector2(pa.x, pa.y)).dot(eje) / largo2, 0.0, 1.0)
			var radio: float = lerpf(ra, rb, u)
			var d: Vector2 = p - Vector2(lerpf(pa.x, pb.x, u), lerpf(pa.y, pb.y, u))
			var q: float = radio * radio - d.length_squared()
			if q <= 0.0:
				continue
			var z: float = sqrt(q)
			_punto(i, j, lerpf(pa.z, pb.z, u) + z, Vector3(d.x, d.y, z) / radio, id, Vector2(u, 0))


## Elipsoide de centro `c`; las columnas de `ejes` son sus tres semiejes.
func elipsoide(c: Vector3, ejes: Basis, mat: int, grupo: String) -> void:
	var m := Basis(_direccion(ejes.x) * escala, _direccion(ejes.y) * escala, _direccion(ejes.z) * escala)
	var inv := m.inverse()
	var pc := _pantalla(c)
	var rx: float = Vector3(m.x.x, m.y.x, m.z.x).length()
	var ry: float = Vector3(m.x.y, m.y.y, m.z.y).length()
	var id: int = _id(mat, grupo)
	var dd: Vector3 = inv * Vector3(0, 0, 1)
	var caja := _caja(pc.x - rx, pc.y - ry, pc.x + rx, pc.y + ry)
	var tra := inv.transposed()
	for j in range(caja.position.y, caja.end.y):
		for i in range(caja.position.x, caja.end.x):
			var o: Vector3 = inv * Vector3((i + 0.5) / SUB - pc.x, (j + 0.5) / SUB - pc.y, 0)
			var qa: float = dd.dot(dd)
			var qb: float = o.dot(dd)
			var disc: float = qb * qb - qa * (o.dot(o) - 1.0)
			if disc <= 0.0:
				continue
			var t: float = (-qb + sqrt(disc)) / qa
			var l: Vector3 = o + dd * t
			_punto(i, j, pc.z + t, (tra * l).normalized(), id, Vector2(l.x, l.z))


## Triángulo con normales y coordenadas de textura por vértice.
func triangulo(v: Array, n: Array, uv: Array, mat: int, grupo: String) -> void:
	var a := _pantalla(v[0])
	var b := _pantalla(v[1])
	var c := _pantalla(v[2])
	var area: float = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
	if absf(area) < 0.0001:
		return
	var na := _direccion(n[0])
	var nb := _direccion(n[1])
	var nc := _direccion(n[2])
	var id: int = _id(mat, grupo)
	var caja := _caja(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)), maxf(a.x, maxf(b.x, c.x)),
		maxf(a.y, maxf(b.y, c.y)))
	for j in range(caja.position.y, caja.end.y):
		for i in range(caja.position.x, caja.end.x):
			var x: float = (i + 0.5) / SUB
			var y: float = (j + 0.5) / SUB
			var wb: float = ((x - a.x) * (c.y - a.y) - (y - a.y) * (c.x - a.x)) / area
			var wc: float = ((b.x - a.x) * (y - a.y) - (b.y - a.y) * (x - a.x)) / area
			var wa: float = 1.0 - wb - wc
			if wa < -0.0001 or wb < -0.0001 or wc < -0.0001:
				continue
			var nn: Vector3 = (na * wa + nb * wb + nc * wc).normalized()
			if nn.z < 0.0: # cara vista por detrás (interior de una capa)
				nn = -nn
			_punto(i, j, a.z * wa + b.z * wb + c.z * wc, nn, id, uv[0] * wa + uv[1] * wb + uv[2] * wc)


## Polígono plano convexo. `uv` en píxeles sobre la cara: u por el primer lado, v perpendicular (para texturas).
func cara(puntos: Array, mat: int, grupo: String) -> void:
	var o: Vector3 = puntos[0]
	var eu: Vector3 = (puntos[1] - o).normalized()
	var nn: Vector3 = eu.cross(puntos[puntos.size() - 1] - o).normalized()
	var ev: Vector3 = nn.cross(eu)
	var uv: Array = puntos.map(func(p: Vector3) -> Vector2: return Vector2((p - o).dot(eu), (p - o).dot(ev)))
	if _direccion(nn).z < 0.0:
		nn = -nn
	for k in range(1, puntos.size() - 1):
		triangulo([o, puntos[k], puntos[k + 1]], [nn, nn, nn], [uv[0], uv[k], uv[k + 1]], mat, grupo)


## Caja de centro `c`; las columnas de `ejes` son sus medias medidas (ancho, fondo, alto).
func caja(c: Vector3, ejes: Basis, mat: int, grupo: String) -> void:
	for e: Array in [[ejes.x, ejes.y, ejes.z], [ejes.y, ejes.x, ejes.z], [ejes.z, ejes.x, ejes.y]]:
		for s: float in [-1.0, 1.0]:
			var f: Vector3 = e[0] * s
			if _direccion(f).z > 0.0001: # solo las tres caras que se ven
				cara([c + f - e[1] - e[2], c + f + e[1] - e[2], c + f + e[1] + e[2], c + f - e[1] + e[2]], mat, grupo)


## Superficie de revolución alrededor de `ejes.z`: anillos [altura, radio en ejes.x, radio en ejes.y]. Capas, faldas,
## torres, columnas.
func torno(base: Vector3, ejes: Basis, anillos: Array, mat: int, grupo: String, lados: int = 20) -> void:
	for k in anillos.size() - 1:
		var lo: Array = anillos[k]
		var hi: Array = anillos[k + 1]
		for s in lados:
			var v: Array = []
			var n: Array = []
			for par: Array in [[lo, s], [lo, s + 1], [hi, s + 1], [hi, s]]:
				var r: Array = par[0]
				var ang: float = TAU * par[1] / lados
				v.append(base + ejes.x * cos(ang) * r[1] + ejes.y * sin(ang) * r[2] + ejes.z * r[0])
				var pend: float = ((lo[1] + lo[2]) - (hi[1] + hi[2])) / 2.0 / maxf(absf(hi[0] - lo[0]), 0.001)
				n.append((ejes.x * cos(ang) + ejes.y * sin(ang) + ejes.z * pend * signf(hi[0] - lo[0])).normalized())
			var uv: Array = [Vector2(s, lo[0]), Vector2(s + 1, lo[0]), Vector2(s + 1, hi[0]), Vector2(s, hi[0])]
			triangulo([v[0], v[1], v[2]], [n[0], n[1], n[2]], [uv[0], uv[1], uv[2]], mat, grupo)
			triangulo([v[0], v[2], v[3]], [n[0], n[2], n[3]], [uv[0], uv[2], uv[3]], mat, grupo)


## Un solo píxel sobre la superficie que pase por `p`: ojos, hebillas, clavos. Los volúmenes menores de un píxel
## aparecen y desaparecen entre fotogramas; esto no. Si algo tapa el punto, no se dibuja.
func marca(p: Vector3, color: Color) -> void:
	_marcas.append([_pantalla(p), color])


## Punto del mundo para edificios: casilla (gx, gy) del mapa, contada desde `ancla`, y altura en píxeles de pantalla.
static func casilla(gx: float, gy: float, z: float = 0.0) -> Vector3:
	return Vector3((gx - gy) * 32.0, (gx + gy) * 32.0, z / ALTO)


## Mueve `p` de lado para que caiga justo entre dos píxeles: lo vertical y fino (palos, postes) mide siempre lo mismo.
func encajar(p: Vector3) -> Vector3:
	return Vector3((roundf(ancla.x + p.x * escala) - ancla.x) / escala, p.y, p.z)


# ---- resultado ----

## Devuelve [sprite, máscara de equipo] ya en píxeles del juego, con contorno y líneas entre piezas.
func resolver() -> Array[Image]:
	var n: int = ancho * alto
	var quien := PackedInt32Array()
	var prof := PackedFloat32Array()
	var luz := PackedFloat32Array()
	quien.resize(n)
	prof.resize(n)
	luz.resize(n)
	visibles = {}
	for y in alto:
		for x in ancho:
			_votar(x, y, quien, prof, luz)
	_limar(quien)
	var img := Image.create_empty(ancho, alto, false, Image.FORMAT_RGBA8)
	var mas := Image.create_empty(ancho, alto, false, Image.FORMAT_RGBA8)
	for y in alto:
		for x in ancho:
			var k: int = y * ancho + x
			var id: int = quien[k]
			var linea := false
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + d
				if q.x < 0 or q.y < 0 or q.x >= ancho or q.y >= alto:
					continue
				var o: int = quien[q.y * ancho + q.x]
				if o < 0:
					continue
				# Contorno por fuera; por dentro, sombra de la pieza que pasa por delante.
				if id < 0 or (o / 256 != id / 256 and prof[q.y * ancho + q.x] > prof[k] + 1.6):
					linea = true
			if id < 0:
				if linea:
					img.set_pixel(x, y, CONTORNO)
				continue
			var m: Dictionary = _materiales[id % 256]
			var rampa: Array = m["rampa"]
			var t: int = clampi(int(luz[k] * rampa.size()), 0, rampa.size() - 1)
			if linea:
				t = 0
			img.set_pixel(x, y, rampa[t])
			if m["equipo"]:
				mas.set_pixel(x, y, Color.WHITE)
			var g: String = _grupos[id / 256]
			visibles[g] = int(visibles.get(g, 0)) + 1
	for par: Array in _marcas:
		var q := Vector2i(floori(par[0].x), floori(par[0].y))
		if Rect2i(0, 0, ancho, alto).has_point(q):
			var k: int = q.y * ancho + q.x
			if quien[k] >= 0 and prof[k] <= par[0].z + 1.2:
				img.set_pixelv(q, par[1])
				mas.set_pixelv(q, Color.TRANSPARENT)
	return [img, mas]


## Quita los píxeles que sobresalen solos de la silueta: a este tamaño se ven como suciedad.
func _limar(quien: PackedInt32Array) -> void:
	var fuera := PackedInt32Array()
	for y in alto:
		for x in ancho:
			if quien[y * ancho + x] < 0:
				continue
			var vecinos: int = 0
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < ancho and q.y < alto and quien[q.y * ancho + q.x] >= 0:
					vecinos += 1
			if vecinos <= 1:
				fuera.append(y * ancho + x)
	for k in fuera:
		quien[k] = -1


## Qué pieza gana un píxel: la que cubre más muestras. Lo fino gana con un tercio, para que un palo no se rompa.
func _votar(x: int, y: int, quien: PackedInt32Array, prof: PackedFloat32Array, luz: PackedFloat32Array) -> void:
	var votos := {}
	var total: int = 0
	for j in SUB:
		for i in SUB:
			var id: int = _quien[(y * SUB + j) * ancho * SUB + x * SUB + i]
			if id >= 0:
				votos[id] = int(votos.get(id, 0)) + 1
				total += 1
	var k: int = y * ancho + x
	quien[k] = -1
	prof[k] = -1e9
	var mejor: int = -1
	var puntos: int = 0
	for id: int in votos:
		var v: int = votos[id]
		if _materiales[id % 256]["fino"] and v * 3 >= SUB * SUB:
			v += SUB * SUB
		if v > puntos:
			puntos = v
			mejor = id
	if mejor < 0 or (total * 2 < SUB * SUB and puntos <= SUB * SUB):
		return
	var sp: float = 0.0
	var sl: float = 0.0
	var c: int = 0
	for j in SUB:
		for i in SUB:
			var s: int = (y * SUB + j) * ancho * SUB + x * SUB + i
			if _quien[s] == mejor:
				sp += _fondo[s]
				sl += _tono[s]
				c += 1
	quien[k] = mejor
	prof[k] = sp / c
	luz[k] = sl / c


func _id(mat: int, grupo: String) -> int:
	var g: int = _grupos.find(grupo)
	if g < 0:
		_grupos.append(grupo)
		g = _grupos.size() - 1
	return mat + 256 * g


## (x, y) en píxeles y profundidad (mayor = más cerca).
func _pantalla(p: Vector3) -> Vector3:
	return Vector3(ancla.x, ancla.y, 0) + _direccion(p) * escala


static func _direccion(v: Vector3) -> Vector3:
	return Vector3(v.x, v.y * 0.5 - v.z * ALTO, v.y * ALTO + v.z * 0.5)


func _caja(x0: float, y0: float, x1: float, y1: float) -> Rect2i:
	var a := Vector2i(maxi(0, floori(x0 * SUB)), maxi(0, floori(y0 * SUB)))
	var b := Vector2i(mini(ancho * SUB, ceili(x1 * SUB)), mini(alto * SUB, ceili(y1 * SUB)))
	return Rect2i(a, (b - a).max(Vector2i.ZERO))


func _punto(i: int, j: int, z: float, n: Vector3, id: int, uv: Vector2) -> void:
	var k: int = j * ancho * SUB + i
	if z <= _fondo[k]:
		return
	var l: float = 0.22 + 0.80 * maxf(0.0, n.dot(_luz))
	var tex: Callable = _materiales[id % 256]["textura"]
	if tex.is_valid():
		l += float(tex.call(uv))
	_fondo[k] = z
	_quien[k] = id
	_tono[k] = clampf(l, 0.0, 0.999)
