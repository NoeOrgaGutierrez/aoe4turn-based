extends RefCounted
## Vivienda española por era, de adobe y teja a casa urbana moderna; todas conservan la huella de 2×2.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")
const Arq := preload("res://art/codigo/lib/arquitectura.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
func hojas() -> Dictionary:
	var result := {}
	for edad in range(1, 7):
		var base := "building/house_espana_age%d" % edad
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
		Arq.obra(l, m, 0.68, 0.60, 36.0, "adobe", fase, true)
		l.cara([Lienzo.casilla(-0.38, 0.62, 4.0), Lienzo.casilla(-0.18, 0.62, 4.0),
			Lienzo.casilla(-0.18, 0.62, 18.0), Lienzo.casilla(-0.38, 0.62, 18.0)],
			m["equipo"], "postigo_obra")
		return l
	_casa(l, m, edad, t)
	return l


func _casa(l: Lienzo, m: Dictionary, edad: int, t: int) -> void:
	var mx := 0.68
	var my := 0.58
	var alto := 32.0
	Edificio.caja(l, -mx - 0.04, mx + 0.04, -my - 0.04, my + 0.04, 0.0, 4.0, m["piedra"], "cimiento")
	Arq.puerta(l, m, true, 0.0, 0.14, 23.0, my + 0.02, "madera", "madera_oscura", false)
	match edad:
		1:
			Edificio.caja(l, -mx, mx, -my, my, 4.0, alto - 6.0, m["adobe"], "choza_ibera")
			Arq.pabellon(l, m, -mx, mx, -my, my, 0.18, alto, alto + 26.0, "paja")
			Arq.poste(l, 0.0, -my - 0.03, alto, alto + 31.0, 2.3, m["madera"], "cumbrera")
		2:
			Edificio.caja(l, -mx, mx, -my, my, 4.0, alto + 3.0, m["adobe"], "casa_celtiberica")
			Arq.tejado(l, m, -mx, mx, -my, my, 0.16, alto + 3.0, alto + 27.0, true, "tejado", "madera_fina", "adobe")
			for x in [-0.42, 0.42]:
				l.capsula(Lienzo.casilla(x, my + 0.04, 8.0), Lienzo.casilla(x, my + 0.04, 28.0),
					1.8, 1.8, m["madera_oscura"], "trabaza")
		3:
			Edificio.caja(l, -mx, mx, -my, my, 4.0, alto + 12.0, m["piedra"], "casa_medieval")
			Arq.pabellon(l, m, -mx, mx, -my, my, 0.14, alto + 12.0, alto + 38.0, "pizarra")
			for x in [-0.52, 0.52]:
				Edificio.caja(l, x - 0.09, x + 0.09, -my - 0.04, my + 0.04,
					alto + 1.0, alto + 18.0, m["piedra"], "torrejon")
		4:
			Edificio.caja(l, -mx, mx, -my, my, 4.0, alto + 15.0, m["cal"], "casa_de_indias")
			Arq.pabellon(l, m, -mx, mx, -my, my, 0.16, alto + 15.0, alto + 43.0, "tejado")
			for x in [-0.46, 0.46]:
				Arq.poste(l, x, my + 0.14, 3.0, 32.0, 1.8, m["cal"], "balcon")
			Edificio.caja(l, -0.24, 0.24, my + 0.10, my + 0.18, alto + 5.0, alto + 20.0, m["hierro"], "mirador")
		5:
			Edificio.caja(l, -mx, mx, -my, my, 4.0, alto + 18.0, m["ladrillo"], "casa_industrial")
			Arq.tejado(l, m, -mx, mx, -my, my, 0.12, alto + 18.0, alto + 38.0, true, "pizarra", "madera_fina", "ladrillo")
			Edificio.caja(l, -0.48, -0.28, -0.50, -0.30, alto + 12.0, alto + 42.0, m["ladrillo"], "chimenea")
		_:
			Edificio.caja(l, -mx - 0.06, mx + 0.06, -my - 0.05, my + 0.05,
				4.0, alto + 22.0, m["hormigon"], "vivienda_moderna")
			Edificio.caja(l, -mx - 0.06, mx + 0.06, -my - 0.05, my + 0.05,
				alto + 22.0, alto + 27.0, m["hormigon"], "azotea")
			Arq.ventana(l, m, true, 0.0, 0.26, 24.0, 38.0, my + 0.026, "cristal", "madera_oscura", false)
			Arq.antena(l, m, 0.32, -0.12, alto + 27.0, alto + 42.0)
	for x in [-0.42, 0.42]:
		Arq.ventana(l, m, true, x, 0.10, 20.0, 28.0, my + 0.025, "vano", "madera_oscura")
		l.cara([Lienzo.casilla(x - 0.05, my + 0.04, 20.0), Lienzo.casilla(x + 0.05, my + 0.04, 20.0),
			Lienzo.casilla(x + 0.05, my + 0.04, 27.0), Lienzo.casilla(x - 0.05, my + 0.04, 27.0)],
			m["equipo"], "postigo")
	l.cara([Lienzo.casilla(-0.28, my + 0.06, 8.0), Lienzo.casilla(0.28, my + 0.06, 8.0),
		Lienzo.casilla(0.28, my + 0.06, 23.0), Lienzo.casilla(-0.28, my + 0.06, 23.0)],
		m["equipo"], "panel_entrada")
	if edad < 6:
		Edificio.caja(l, -0.50, -0.34, -0.42, -0.24, alto + 10.0, alto + 24.0, m["ladrillo"], "chimenea")
		Edificio.humo(l, Lienzo.casilla(-0.42, -0.32, alto + 24.0), m["humo"], float(t) / 3.0, 2)
	Arq.tinaja(l, m, 0.70, 0.78, 0.7)
	Edificio.matas(l, [[-0.88, 0.86, 2.0], [0.86, -0.70, 2.0]], m["mata"])
