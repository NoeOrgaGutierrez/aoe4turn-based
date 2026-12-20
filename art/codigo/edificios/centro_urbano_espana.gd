extends RefCounted
## Centros urbanos españoles por era: castro, poblado de adobe, alcázar, casa de Indias, palacio industrial y sede moderna.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")
const Arq := preload("res://art/codigo/lib/arquitectura.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)
func hojas() -> Dictionary:
	var result := {}
	for edad in range(1, 7):
		var base := "building/town_center_espana_age%d" % edad
		result[base] = {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA}
		result[base + "_anim"] = {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA}
	return result


func fotograma(clave: String, _direccion: int, indice: int) -> Lienzo:
	var edad := clampi(clave.get_slice("_age", 1).to_int(), 1, 6)
	var animado := clave.ends_with("_anim")
	var fase := 3 if animado else indice
	var t := indice if animado else 0
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var m := Arq.materiales(l)
	if fase < 3:
		Arq.obra(l, m, 0.90, 0.78, 60.0, "adobe", fase)
		Arq.bandera(l, m, -0.48, 0.96, 27.0, 49.0, 0.34, 11.0, fase)
		Edificio.matas(l, [[-1.28, 1.20, 2.5], [1.25, -1.08, 2.8]], m["mata"])
		return l
	_centro(l, m, edad, t)
	return l


func _centro(l: Lienzo, m: Dictionary, edad: int, t: int) -> void:
	var mx := 0.90
	var my := 0.72
	var alto := 48.0 if edad < 4 else 54.0
	var muro := "adobe" if edad <= 2 else ("piedra" if edad == 3 else "cal")
	Edificio.caja(l, -mx - 0.06, mx + 0.06, -my - 0.06, my + 0.06, 0.0, 5.0, m["piedra"], "cimiento")
	if edad == 1:
		Arq.giro(l, 0.0, 0.0, 0.0, [[0.0, 52.0], [5.0, 55.0], [9.0, 52.0]], m["roca"], "castro", 24)
	Edificio.caja(l, -mx, mx, -my, my, 5.0, alto, m[muro], "muro")
	for x in [-0.74, 0.0, 0.74]:
		Arq.poste(l, x, my + 0.015, 4.0, alto + 2.0, 2.0, m["madera_oscura"], "viga")
	if edad <= 2:
		Arq.pabellon(l, m, -mx, mx, -my, my, 0.18, alto, alto + 35.0, "paja")
		if edad == 2:
			for x in [-0.70, 0.0, 0.70]:
				Arq.poste(l, x, my + 0.025, 5.0, alto + 3.0, 2.6, m["madera_oscura"], "entramado")
			Arq.giro(l, 0.0, 0.0, alto - 4.0, [[0.0, 38.0], [2.0, 38.0]], m["madera"], "solera", 16)
	elif edad == 3:
		Arq.pabellon(l, m, -mx, mx, -my, my, 0.18, alto, alto + 30.0, "pizarra")
		Arq.giro(l, 0.0, -0.02, alto + 16.0, [[0.0, 22.0], [8.0, 20.0], [15.0, 18.0]], m["piedra"], "torre", 16)
		for x in [-0.75, -0.35, 0.35, 0.75]:
			Edificio.caja(l, x - 0.055, x + 0.055, -my - 0.06, my + 0.06, alto - 3.0, alto + 3.0, m["piedra"], "almenas")
	elif edad == 4:
		Arq.pabellon(l, m, -mx, mx, -my, my, 0.20, alto, alto + 38.0, "tejado")
		for x in [-0.46, 0.46]:
			Arq.poste(l, x, my + 0.22, 4.0, 30.0, 2.0, m["cal"], "soportal")
	elif edad == 5:
		Arq.tejado(l, m, -mx, mx, -my, my, 0.18, alto, alto + 26.0, true, "pizarra", "madera_fina", "cal")
	else:
		Edificio.caja(l, -mx - 0.12, mx + 0.12, -my - 0.12, my + 0.12, alto, alto + 7.0, m["hormigon"], "azotea")
		Arq.antena(l, m, 0.0, -0.05, alto + 7.0, alto + 32.0)
		Arq.pabellon(l, m, -0.30, 0.30, -0.30, 0.30, 0.04, alto + 7.0, alto + 15.0, "hierro")
	Arq.puerta(l, m, true, 0.0, 0.16, 29.0, my + 0.025, "madera", "madera_oscura", true)
	for x in [-0.52, 0.52]:
		Arq.ventana(l, m, true, x, 0.11, 25.0, 39.0, my + 0.026, "vano", "madera_oscura")
		Arq.ventana(l, m, false, x, 0.10, 25.0, 39.0, mx + 0.026, "vano", "madera_oscura")
	# Postigos de color de equipo integrados en la fachada (nunca en banderas).
	for x in [-0.52, 0.52]:
		l.cara([Lienzo.casilla(x - 0.055, my + 0.035, 27.0), Lienzo.casilla(x + 0.055, my + 0.035, 27.0),
			Lienzo.casilla(x + 0.055, my + 0.035, 36.0), Lienzo.casilla(x - 0.055, my + 0.035, 36.0)], m["equipo"], "postigo")
	if edad >= 4:
		Edificio.caja(l, -0.24, 0.24, my + 0.08, my + 0.16, 4.0, 12.0, m["madera"], "banco")
	if edad < 5:
		Edificio.caja(l, -0.68, -0.48, -0.52, -0.34, alto + 14.0, alto + 30.0, m["ladrillo"], "chimenea")
		Edificio.humo(l, Lienzo.casilla(-0.58, -0.43, alto + 30.0), m["humo"], float(t) / 3.0, 2)
	elif edad == 5:
		Edificio.caja(l, -0.68, -0.48, -0.52, -0.34, alto + 19.0, alto + 36.0, m["ladrillo"], "chimenea")
		Edificio.humo(l, Lienzo.casilla(-0.58, -0.43, alto + 36.0), m["humo"], float(t) / 3.0, 2)
	Edificio.matas(l, [[-1.27, 1.18, 2.4], [1.25, -1.08, 2.6], [1.16, 0.92, 1.8]], m["mata"])
