extends RefCounted
## Fuego y humo negro de los edificios dañados y humo claro de las chimeneas: ciclos de ocho fotogramas, pintados píxel a píxel con un ruido que sube.
const CUADROS := 8
const TAM := Vector2i(48, 88)
const ANCLA := Vector2i(24, 80)


func hojas() -> Dictionary:
	var o := {"tamano": TAM, "ancla": ANCLA, "cuadros": CUADROS}
	return {"effect/fuego": o, "effect/humo": o, "effect/humo_claro": o}


func construir(_taller: RefCounted, _clave: String, _t: float) -> void:
	pass


## Ruido que se repite cada `alto` en vertical: así, al subir una vuelta entera, el ciclo cierra.
func _ruido(x: float, y: float, alto: int, semilla: int) -> float:
	var i := Vector2i(floori(x), floori(y))
	var f := Vector2(x - i.x, y - i.y)
	f = f * f * (Vector2(3, 3) - 2.0 * f)
	var v: Array = []
	for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var h := (i.x + q.x) * 374761 + posmod(i.y + q.y, alto) * 668265 + semilla * 9176
		h = (h ^ (h >> 11)) * 1274126177
		v.append(float((h ^ (h >> 16)) & 0xffff) / 65535.0)
	return lerpf(lerpf(v[0], v[1], f.x), lerpf(v[2], v[3], f.x), f.y)


func _fbm(x: float, y: float, sube: float, s: int) -> float:
	return _ruido(x, y + sube * 6.0, 6, s) * 0.62 + _ruido(x * 2.1, y * 2.0 + sube * 12.0, 12, s + 1) * 0.38


func pintar(im: Image, clave: String, t: float) -> void:
	var fuego := clave.ends_with("fuego")
	var claro := clave.ends_with("claro")
	var fino := 0.50 if claro else 1.0
	for y in TAM.y - 2:
		for x in range(1, TAM.x - 1):
			var alto := (ANCLA.y - y) / 78.0 # 0 en la base, 1 arriba
			if alto < 0.0:
				alto *= 6.0
			var dx := (x + 0.5 - ANCLA.x)
			var c := Color(0, 0, 0, 0)
			# humo: columna que se ensancha y se inclina con el viento
			var hx := dx - 9.0 * alto * alto
			var ancho := (5.5 + 11.0 * maxf(alto, 0.0)) * fino
			var n := _fbm(x / 8.0, y / 8.0, t, 3)
			var a := (1.0 - smoothstep(0.35, 1.0, absf(hx) / ancho + (0.5 - n) * 0.9)) * smoothstep(-0.05, 0.14, alto) * (1.0 - smoothstep(0.35, 0.98, alto))
			var g := lerpf(0.07, 0.24, alto) + n * 0.12 + (0.0 if fuego else 0.12)
			if claro:
				g = 0.74 + n * 0.20
				a *= 0.9 - alto * 0.5
			c = Color(g, g * (0.99 if claro else 0.95), g * (1.0 if claro else 0.92), a * (0.80 if fuego else 0.62))
			if fuego: # lenguas: núcleo claro, borde rojo
				var k := alto / 0.52
				var m := _fbm(x / 5.0, y / 6.5, t, 11)
				var borde := absf(dx) / (10.5 * (1.0 - 0.45 * clampf(k, 0, 1))) + maxf(k, -k * 1.6) * 0.95
				var q := 1.22 - borde - (0.62 - m) * 1.25
				if q > 0.0:
					var f := Color(0.72, 0.13, 0.03).lerp(Color(1.0, 0.46, 0.05), smoothstep(0.10, 0.36, q)).lerp(Color(1.0, 0.88, 0.42), smoothstep(0.42, 0.85, q))
					c = c.blend(Color(f, smoothstep(0.0, 0.16, q)))
			if c.a > 0.03:
				im.set_pixel(x, y, c)
