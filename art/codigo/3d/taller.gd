extends RefCounted
## Piezas 3D por código (docs/ART.md). Cada material es una superficie; UV/UV2 llevan coordenadas locales para el veteado.
## Un edificio se describe una vez, por partes (`parte()`), y de ahí salen también sus fases de obra (`fase`).
const SH := """
shader_type spatial;
render_mode MODO cull_back;
uniform vec3 escala = vec3(8.0); uniform float fuerza = 0.2; uniform float sucio = 0.25; uniform float brillo = 0.0; uniform float mascara = 0.0; uniform float equipo = 0.0; uniform float arde = 0.0;
varying vec3 loc; varying vec3 mun; varying vec4 col;
float h(vec3 p){ p=fract(p*0.3183099+0.1); p*=17.0; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float n(vec3 x){ vec3 i=floor(x); vec3 f=fract(x); f=f*f*(3.0-2.0*f);
 return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
 mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
float fbm(vec3 p){ return n(p)*0.5+n(p*2.1+5.0)*0.3+n(p*4.3+9.0)*0.2; }
void vertex(){ loc=vec3(UV,UV2.x)+vec3(UV2.y*37.0); mun=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; col=COLOR; }
void fragment(){
 float g=fbm(loc*escala); float m=fbm(mun*3.0+3.0);
 float base=smoothstep(0.35,0.0,mun.y);
 vec3 c=col.rgb*(1.0+(g-0.5)*2.0*fuerza)*(1.0-sucio*smoothstep(0.45,0.8,m));
 c=mix(c,c*vec3(0.62,0.6,0.45),base*sucio*2.0*fbm(mun*9.0));
 ALBEDO=c; ROUGHNESS=mix(1.0,0.38,brillo); METALLIC=brillo*0.55; SPECULAR=0.5*brillo;
 if(arde>0.0) EMISSION=c*arde*0.06;
 if(mascara>0.5){ ALBEDO=vec3(0.0); SPECULAR=0.0; METALLIC=0.0; EMISSION=vec3(equipo); } }
"""
var raiz := Node3D.new()
var st: Dictionary = {}
var mats: Dictionary = {}
var rng := RandomNumberGenerator.new()

## Etapa de un recurso: 0 entero, 1 a medias, 2 casi agotado, 3 agotado.
var etapa := 0
## Fase que se dibuja: 0 cimientos, 1 muros a medias, 2 cubierta a medias, 3 terminado.
var fase := 3
## Altura a la que acaban los muros y a la que acaba la cubierta; el modelo las pone antes de empezar.
var alto_muro := 1.0
var alto_techo := 1.7
var _parte := "muro"
## Bocanadas de humo: [centro, radio, opacidad]. Las pinta el estudio encima de la foto.
var bocanadas: Array = []


## Lo que se dibuje desde ahora es: `cimiento` (siempre), `muro` (sube con la obra), `varas` (desde la fase 1, enteras),
## `armazon` (vigas de la cubierta, solo en la fase 2), `techo` (la fase 2 tiene la parte baja), `detalle` (solo terminado) u `obra` (andamios y materiales, solo
## antes de terminar).
func parte(nombre: String) -> void:
	_parte = nombre


## ¿Se dibuja una pieza con su centro a la altura `y` en esta fase? El azar se gasta igual, así todas las fases coinciden.
func _se_ve(y: float) -> bool:
	match _parte:
		"cimiento": return true
		"obra": return fase < 3
		"armazon": return fase == 2
		"varas": return fase > 0
		"detalle": return fase == 3
		"techo": return fase == 3 or (fase == 2 and y < lerpf(alto_muro, alto_techo, 0.42))
	return y < _corte()


func _corte() -> float:
	return [0.06, alto_muro * 0.5, 99.0, 99.0][fase]


func _init() -> void:
	rng.seed = 7
	material("piedra", Vector3(14, 14, 14), 0.32, 0.25)
	material("cal", Vector3(9, 9, 9), 0.10, 0.22)
	material("madera", Vector3(4, 45, 45), 0.42, 0.2)
	material("teja", Vector3(25, 25, 25), 0.22, 0.32)
	material("ladrillo", Vector3(30, 30, 30), 0.25, 0.25)
	material("tela", Vector3(30, 30, 30), 0.10, 0.1)
	material("vidrio", Vector3(12, 12, 12), 0.45, 0.0)
	material("hoja", Vector3(20, 20, 20), 0.35, 0.0)
	material("paja", Vector3(6, 70, 70), 0.45, 0.2)
	material("tierra", Vector3(12, 12, 12), 0.3, 0.2)
	material("equipo", Vector3(30, 30, 30), 0.10, 0.08, 0.0, 1.0) # claro y sin color: el juego lo tiñe con la máscara
	material("brizna", Vector3.ONE, 0.0, 0.0) # hojas y suelos: el color lo pone cada pieza
	material("luz", Vector3(9, 9, 9), 0.1, 0.0, 0.0, 0.0, 1.6)
	material("oro", Vector3(12, 12, 12), 0.18, 0.05, 0.45)
	material("fruta", Vector3(9, 9, 9), 0.05, 0.0, 0.3)
	material("acero", Vector3(20, 20, 20), 0.12, 0.05, 1.0)
	material("malla", Vector3(75, 75, 75), 0.55, 0.05, 0.6)
	material("cuero", Vector3(25, 25, 25), 0.25, 0.15)
	material("piel", Vector3(15, 15, 15), 0.06, 0.0)

func material(nombre: String, escala: Vector3, fuerza: float, sucio: float, brillo := 0.0, equipo := 0.0, arde := 0.0) -> void:
	var sh := Shader.new(); sh.code = SH.replace("MODO", "" if brillo > 0.0 else "specular_disabled,")
	var m := ShaderMaterial.new(); m.shader = sh
	m.set_shader_parameter("escala", escala); m.set_shader_parameter("fuerza", fuerza); m.set_shader_parameter("sucio", sucio)
	m.set_shader_parameter("brillo", brillo); m.set_shader_parameter("equipo", equipo)
	m.set_shader_parameter("arde", arde)
	mats[nombre] = m
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); st[nombre] = s

func tono(c: Color, v: float) -> Color:
	var k := 1.0 + rng.randf_range(-v, v)
	return Color(c.r * k * (1.0 + rng.randf_range(-v, v) * 0.25), c.g * k, c.b * k * (1.0 + rng.randf_range(-v, v) * 0.25))

func cara(mat: String, p: Array, c: Color, loc: Array, sem: float) -> void:
	var y := 0.0
	for v: Vector3 in p:
		y += v.y / p.size()
	if _se_ve(y):
		_cara(mat, p, c, loc, sem)


func _cara(mat: String, p: Array, c: Color, loc: Array, sem: float) -> void:
	var s: SurfaceTool = st[mat]
	var nn: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
	for t in range(1, p.size() - 1):
		for i: int in [0, t, t + 1]:
			s.set_color(c); s.set_normal(nn); s.set_uv(Vector2(loc[i].x, loc[i].y)); s.set_uv2(Vector2(loc[i].z, sem))
			s.add_vertex(p[i])

## Peñasco de caras planas, con la base en `p`. `r` son los tres radios; `pico` lo hace más afilado hacia arriba.
func penasco(p: Vector3, r: Vector3, c: Color, mat := "piedra", pico := 0.0, rugoso := 0.16) -> void:
	var filas: Array = []
	var giro := rng.randf() * TAU
	for j in 6:
		var k := j / 5.0
		var fila: Array = []
		for i in 9:
			var a := giro + TAU * i / 9 + rng.randf_range(-0.16, 0.16)
			var w := lerpf(cos(k * PI / 2 * 0.96), 1.0 - k, pico) * rng.randf_range(1.0 - rugoso, 1.0 + rugoso)
			var y := lerpf(sin(k * PI / 2), k, pico) * rng.randf_range(1.0 - rugoso * 0.5, 1.0 + rugoso * 0.5)
			fila.append(p + Vector3(cos(a) * r.x * w, y * r.y, sin(a) * r.z * w))
		fila.append(fila[0])
		filas.append(fila)
	var sem := rng.randf()
	for j in 5:
		for i in 9:
			var q: Array = [filas[j][i], filas[j][i + 1], filas[j + 1][i + 1], filas[j + 1][i]]
			var col := tono(c, 0.07)
			for t: Array in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				_cara(mat, t, col, t.map(func(v: Vector3) -> Vector3: return v - p), sem)

## Lámina suelta (brizna, hoja): se ve por las dos caras y recibe la luz según `normal`, no según su plano; así una copa
## o un prado de miles de láminas se sombrea como un volumen.
func lamina(p: Array, normal: Vector3, c: Color) -> void:
	var s: SurfaceTool = st["brizna"]
	for t in range(1, p.size() - 1):
		for i: int in [0, t, t + 1, 0, t + 1, t]:
			s.set_color(c); s.set_normal(normal); s.set_uv(Vector2.ZERO); s.set_uv2(Vector2.ZERO)
			s.add_vertex(p[i])

## Prisma de 8 vertices con esquinas algo irregulares. `bis` achaflana la tapa superior.
func bloque(mat: String, t: Transform3D, tam: Vector3, c: Color, irreg := 0.0, bis := 0.0) -> void:
	var h := tam / 2.0
	var v: Array[Vector3] = []
	for y: float in [-1.0, 1.0]:
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var r := bis if y > 0 else 0.0
			v.append(Vector3(q.x * (h.x - r), y * h.y, q.y * (h.z - r)) + Vector3(rng.randf_range(-irreg, irreg), rng.randf_range(-irreg, irreg), rng.randf_range(-irreg, irreg)))
	var sem := rng.randf()
	if not _se_ve(t.origin.y):
		return
	for f: Array in [[4, 5, 6, 7], [3, 2, 1, 0], [7, 6, 2, 3], [5, 4, 0, 1], [6, 5, 1, 2], [4, 7, 3, 0]]:
		var p: Array = []; var l: Array = []
		for i: int in f:
			p.append(t * v[i]); l.append(v[i])
		_cara(mat, p, c, l, sem)

func caja(mat: String, a: Vector3, b: Vector3, c: Color, irreg := 0.0) -> void:
	if _parte == "muro" and a.y < _corte(): # un muro a medias se corta, no desaparece
		if b.y > _corte():
			b.y = _corte()
			var g := 0.05 # por dentro está hueco: se ve el suelo en sombra, no una losa
			if b.x - a.x > g * 4 and b.z - a.z > g * 4:
				bloque("tierra", Transform3D(Basis(), Vector3((a.x + b.x) / 2.0, b.y - 0.001, (a.z + b.z) / 2.0)), Vector3(b.x - a.x - g * 2, 0.004, b.z - a.z - g * 2), Color(0.10, 0.075, 0.055))
	bloque(mat, Transform3D(Basis(), (a + b) / 2.0), (b - a).abs(), c, irreg)

## Viga entre dos puntos (eje largo = x local, para que la veta siga la viga).
func viga(a: Vector3, b: Vector3, g: float, c: Color, mat := "madera", fondo := -1.0) -> void:
	var x := (b - a).normalized()
	var up := Vector3.UP if absf(x.y) < 0.9 else Vector3(0, 0, 1)
	var z := x.cross(up).normalized()
	bloque(mat, Transform3D(Basis(x, z.cross(x), z), (a + b) / 2.0), Vector3(a.distance_to(b) , g, g if fondo < 0 else fondo), tono(c, 0.12), g * 0.07)

func cilindro(mat: String, base: Vector3, r0: float, r1: float, alto: float, c: Color, lados := 12, franjas := false) -> void:
	var sem := rng.randf()
	if _parte == "muro" and alto > 0.01 and base.y < _corte() and base.y + alto > _corte():
		r1 = lerpf(r0, r1, (_corte() - base.y) / alto)
		alto = _corte() - base.y
		cilindro("tierra", base + Vector3.UP * (alto - 0.003), r1 - 0.05, r1 - 0.05, 0.004, Color(0.10, 0.075, 0.055), 24)
	var ver := _se_ve(base.y + alto / 2.0)
	for i in lados:
		var a0 := TAU * i / lados; var a1 := TAU * (i + 1) / lados
		var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
		var cc := tono(c, 0.13) if franjas else c
		var up := Vector3.UP * alto
		if not ver:
			continue
		_cara(mat, [base + d0 * r0, base + d1 * r0, base + up + d1 * r1, base + up + d0 * r1].map(func(q): return q), cc,
			[Vector3(0, a0, 0), Vector3(0, a1, 0), Vector3(alto, a1, 0), Vector3(alto, a0, 0)], sem)
		_cara(mat, [base + up + d0 * r1, base + up + d1 * r1, base + up], cc, [d0 * r1, d1 * r1, Vector3.ZERO], sem)

## Aparejo de piedras o ladrillos sobre una pared: origen o, eje horizontal u, normal n.
func aparejo(mat: String, o: Vector3, u: Vector3, n: Vector3, largo: float, alto: float, hil: float, lad: float, colores: Array, sal := 0.018, var_l := 0.35) -> void:
	var filas := int(round(alto / hil)); var hh := alto / filas
	for f in filas:
		var x := -rng.randf() * lad * 0.6 if f % 2 else 0.0
		while x < largo - 0.001:
			var w := lad * rng.randf_range(1.0 - var_l, 1.0 + var_l)
			var a := maxf(x, 0.0); var b := minf(x + w, largo)
			if largo - b < lad * 0.3: b = largo
			if b - a > 0.012:
				var s := sal * rng.randf_range(0.6, 1.3)
				bloque(mat, Transform3D(Basis(u, Vector3.UP, u.cross(Vector3.UP)), o + u * (a + b) / 2.0 + Vector3.UP * hh * (f + 0.5) + n * s * 0.5),
					Vector3(b - a - 0.007, hh - 0.007, s + 0.02), tono(colores[rng.randi() % colores.size()], 0.10), 0.003)
			x = b if b == largo else x + w

## Faldon de tejas: esquina alta izquierda a, direccion u a lo largo de la cumbrera, d pendiente abajo.
func faldon(a: Vector3, u: Vector3, d: Vector3, largo: float, bajada: float, colores: Array, ancho := 0.052, paso := 0.058, hundido := 0.012, corte := Callable(), mat := "teja") -> void:
	var n := u.cross(d).normalized()
	if n.y < 0: n = -n
	var filas := int(round(bajada / paso)); paso = bajada / (filas + 0.7); var cols := int(round(largo / ancho)); var w := largo / cols
	for f in range(filas, -1, -1):
		for k in cols + 1:
			var px := (k + (0.5 if f % 2 else 0.0)) * w
			if px > largo + 0.001: continue
			var py := minf(f * paso + paso * 0.7, bajada)
			var p := a + u * px + d * py
			if corte.is_valid() and not corte.call(p): continue
			var comba := -hundido * sin(PI * px / largo) * sin(PI * clampf(py / bajada, 0, 1) * 0.9)
			var bas := Basis(u, n, u.cross(n)).rotated(u, 0.0)
			var dir := 1.0 if u.cross(n).dot(d) > 0 else -1.0
			bas = bas.rotated(u, 0.13 * dir) .rotated(n, rng.randf_range(-0.05, 0.05))
			bloque(mat, Transform3D(bas, p + n * (0.012 + comba + rng.randf_range(0, 0.004))), Vector3(w * 0.93, 0.014, paso * 1.5), tono(colores[rng.randi() % colores.size()], 0.10), 0.002)

func mata(c: Vector3, r: float, col: Color, cuantas := 60, flor := Color(0, 0, 0, 0)) -> void:
	for i in cuantas:
		var d := Vector3(rng.randfn(), absf(rng.randfn()), rng.randfn()).normalized() * r * sqrt(rng.randf())
		var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0))
		bloque("hoja", Transform3D(b, c + d), Vector3(r * 0.42, r * 0.06, r * 0.26), tono(flor if flor.a > 0 and i % 7 == 0 else col, 0.25))

## Superficie de revolucion eliptica y suave. perfil: [y, radio x, radio z, desplazamiento z]; `pliegues` ondula la tela.
func torno(mat: String, t: Transform3D, perfil: Array, c: Color, lados := 16, pliegues := 0.0, forma := Callable()) -> void:
	var s: SurfaceTool = st[mat]; var sem := rng.randf(); var P: Array = []
	if not _se_ve(t.origin.y + (float(perfil[0][0]) + float(perfil[-1][0])) / 2.0):
		return
	for j in perfil.size():
		var fila: Array = []
		for i in lados + 1:
			var a := TAU * i / lados; var q: Array = perfil[j]
			var k := 1.0 + pliegues * sin(a * 7.0) * float(j == 0 or pliegues < 0)
			var v := Vector3(cos(a) * q[1] * k, q[0], sin(a) * q[2] * k + (q[3] if q.size() > 3 else 0.0))
			fila.append(forma.call(v) if forma.is_valid() else v)
		P.append(fila)
	var N: Array = []
	for j in P.size():
		var fila: Array = []
		for i in lados + 1:
			var du: Vector3 = P[j][(i + 1) % lados] - P[j][(i - 1 + lados) % lados]
			var dv: Vector3 = P[mini(j + 1, P.size() - 1)][i] - P[maxi(j - 1, 0)][i]
			var nn := dv.cross(du)
			fila.append(nn.normalized() if nn.length() > 1e-9 else Vector3(0, 1 if j else -1, 0))
		N.append(fila)
	for j in P.size() - 1:
		for i in lados:
			for q: Vector2i in [Vector2i(j, i), Vector2i(j, i + 1), Vector2i(j + 1, i + 1), Vector2i(j, i), Vector2i(j + 1, i + 1), Vector2i(j + 1, i)]:
				var v: Vector3 = P[q.x][q.y]
				s.set_color(c); s.set_normal((t.basis * N[q.x][q.y]).normalized()); s.set_uv(Vector2(v.x, v.y)); s.set_uv2(Vector2(v.z, sem)); s.add_vertex(t * v)

func bola(mat: String, t: Transform3D, r: Vector3, c: Color, lados := 12) -> void:
	var p: Array = []
	for j in 9:
		var a := -PI / 2 + PI * j / 8; p.append([sin(a) * r.y, cos(a) * r.x, cos(a) * r.z])
	torno(mat, t, p, c, lados)

## Miembro redondeado de a hasta b.
func miembro(mat: String, a: Vector3, b: Vector3, r0: float, r1: float, c: Color) -> void:
	var y := (b - a).normalized(); var x := y.cross(Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	var l := a.distance_to(b); var p: Array = []
	for j in 4: var g := -PI / 2 + PI / 2 * j / 3; p.append([sin(g) * r0, cos(g) * r0, cos(g) * r0])
	for j in 4: var g := PI / 2 * j / 3; p.append([l + sin(g) * r1, cos(g) * r1, cos(g) * r1])
	torno(mat, Transform3D(Basis(x, y, x.cross(y)), a), p, c, 10)

## Cubierta cónica de paja, en manojos desde el alero hasta la punta. `hueco(angulo, r)` true = ahí no hay paja (la entrada).
func cono_paja(c: Vector3, r: float, alto: float, colores: Array, filas := 11, hueco := Callable(), mat := "paja") -> void:
	for f in filas:
		var k := float(f) / filas
		var rr := r * (1.0 - k)
		var n := maxi(7, int(TAU * rr / 0.062))
		for i in n:
			var a := TAU * (i + (0.5 if f % 2 else 0.0)) / n + rng.randf_range(-0.03, 0.03)
			var col: Color = tono(colores[rng.randi() % colores.size()], 0.13)
			if hueco.is_valid() and hueco.call(a, rr):
				continue
			var fuera := Vector3(cos(a), 0, sin(a))
			var baja := (fuera * r - Vector3.UP * alto).normalized()
			var lado := Vector3.UP.cross(fuera).normalized()
			var nn := baja.cross(lado).normalized()
			if nn.y < 0:
				nn = -nn
			var largo := Vector2(r, alto).length() / filas * 1.75
			var p := c + fuera * rr + Vector3.UP * alto * k - baja * largo * 0.35 + nn * rng.randf_range(0.0, 0.010)
			var b := Basis(baja, nn, baja.cross(nn)).rotated(nn, rng.randf_range(-0.09, 0.09))
			bloque(mat, Transform3D(b, p), Vector3(largo, 0.032, minf(0.075, TAU * maxf(rr, 0.05) / n * 1.15)), col, 0.004)


## Faldón de paja: como `faldon`, en manojos largos y con el alero grueso.
func faldon_paja(a: Vector3, u: Vector3, d: Vector3, largo: float, bajada: float, colores: Array, corte := Callable()) -> void:
	var n := u.cross(d).normalized()
	if n.y < 0:
		n = -n
	var filas := int(round(bajada / 0.085))
	var cols := int(round(largo / 0.055))
	for f in range(filas, -1, -1):
		for k in cols:
			var px := (k + 0.5 + rng.randf_range(-0.2, 0.2)) * largo / cols
			var py := minf((f + 0.5) * bajada / filas, bajada)
			var p := a + u * px + d * py + n * (0.02 + rng.randf_range(0.0, 0.012))
			var col: Color = tono(colores[rng.randi() % colores.size()], 0.12)
			if corte.is_valid() and not corte.call(p):
				continue
			var b := Basis(d, n, d.cross(n)).rotated(n, rng.randf_range(-0.07, 0.07))
			bloque("paja", Transform3D(b, p), Vector3(0.155, 0.045 if f >= filas - 1 else 0.03, largo / cols * 1.15), col, 0.004)


## Montón de materiales y andamio delante de un muro de `a` a `b` (sobre el suelo, hacia `fuera`), para las fases de obra.
func andamio(a: Vector3, b: Vector3, fuera: Vector3, alto: float) -> void:
	var antes := _parte
	parte("obra")
	var madera := Color(0.42, 0.29, 0.16)
	if fase > 0:
		var n := maxi(2, int(a.distance_to(b) / 0.42) + 1)
		for i in n:
			var p := a.lerp(b, float(i) / (n - 1)) + fuera
			viga(p, p + Vector3.UP * (alto + 0.12), 0.026, madera)
			viga(p + Vector3.UP * alto * 0.6, p - fuera * 0.8 + Vector3.UP * alto * 0.6, 0.02, madera)
		for y: float in [0.6, 1.0]:
			viga(a + fuera + Vector3.UP * alto * y, b + fuera + Vector3.UP * alto * y, 0.02, madera)
			viga(a + fuera * 0.6 + Vector3.UP * (alto * y + 0.015), b + fuera * 0.6 + Vector3.UP * (alto * y + 0.015), 0.012, madera * 1.25, "madera", 0.11)
	else:
		for p: Vector3 in [a, b, a + fuera * 1.5, b + fuera * 1.5]: # estacas y cuerda del replanteo
			viga(p, p + Vector3.UP * 0.16, 0.024, madera)
		viga(a + fuera * 1.5 + Vector3.UP * 0.12, b + fuera * 1.5 + Vector3.UP * 0.12, 0.008, Color(0.75, 0.68, 0.5), "tela")
	parte(antes)


func terminar() -> Node3D:
	for k: String in st:
		var mi := MeshInstance3D.new(); mi.mesh = st[k].commit(); mi.material_override = mats[k]
		if mi.mesh.get_surface_count() > 0: raiz.add_child(mi)
	return raiz
