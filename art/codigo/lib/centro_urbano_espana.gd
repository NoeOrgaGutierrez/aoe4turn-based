extends RefCounted
## Centros de las culturas peninsulares y de España, de la Piedra a la época Moderna.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")
const Arq := preload("res://art/codigo/lib/arquitectura.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)


static func hojas(edad: int) -> Dictionary:
	var resultado := {}
	var clave := _clave(edad)
	resultado[clave] = {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA}
	resultado[clave + "_anim"] = {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA}
	return resultado


static func _clave(edad: int) -> String:
	return "building/town_center_espana" + ("_age%d" % edad if edad > 1 else "")


static func fotograma(edad: int, clave: String, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var m := Arq.materiales(l)
	var animada := clave.ends_with("_anim")
	var fase := 3 if animada else i
	var t := i if animada else 0
	_centro(l, m, edad, fase, t)
	return l


static func _centro(l: Lienzo, m: Dictionary, edad: int, fase: int, t: int) -> void:
	var muros: Array[String] = ["roca", "adobe", "piedra", "cal", "ladrillo", "hormigon"]
	if fase < 3:
		Arq.obra(l, m, 0.88, 0.70, 50.0 if edad <= 2 else 68.0, muros[edad - 1], fase)
		Edificio.hueco(l, true, 0.0, 0.10, 4.0, 12.0, m["equipo"], "marca_equipo", 0.705)
		return
	match edad:
		1:
			_piedra(l, m, t)
		2:
			_bronce(l, m, t)
		3:
			_medieval(l, m)
		4:
			_municipio(l, m, false)
		5:
			_municipio(l, m, true)
		6:
			_moderno(l, m)


static func _piedra(l: Lienzo, m: Dictionary, t: int) -> void:
	Arq.giro(l, 0.0, 0.0, 0.0, [[0.0, 43.0], [8.0, 43.0], [21.0, 41.0]],
		m["roca"], "abrigo")
	Arq.giro(l, 0.0, 0.0, 20.0, [[0.0, 45.0], [12.0, 40.0], [24.0, 29.0], [32.0, 12.0],
		[34.0, 1.0]], m["piel_cono"], "cubierta")
	Arq.puerta_choza(l, m, 0.0, 0.0, 43.0, 9.0, 20.0)
	var c := Lienzo.casilla(0.0, 0.0, 0.0)
	l.cara([c + Vector3(-8.0, 45.0, Arq.zw(4.0)), c + Vector3(8.0, 45.0, Arq.zw(4.0)),
		c + Vector3(8.0, 45.0, Arq.zw(19.0)), c + Vector3(-8.0, 45.0, Arq.zw(19.0))],
		m["equipo"], "piel_puerta")
	Edificio.caja(l, 0.38, 0.82, 0.71, 0.93, 1.0, 12.0, m["piel"], "pieles")
	Arq.lanza(l, m, 0.74, 0.81, 32.0, -0.10)
	Edificio.troncos(l, -0.85, -0.42, 0.85, m["madera_lisa"])
	Arq.hoguera(l, m, -0.74, 1.02, t, true, 0.7)
	Arq.rocas(l, [[0.92, 0.80, 4.0], [1.08, 0.66, 3.5]], m["roca"])


static func _bronce(l: Lienzo, m: Dictionary, t: int) -> void:
	Edificio.caja(l, -0.90, 0.90, -0.70, 0.70, 0.0, 6.0, m["piedra"], "zocalo")
	Edificio.caja(l, -0.86, 0.86, -0.66, 0.66, 6.0, 45.0, m["adobe"], "muro")
	Arq.tejado(l, m, -0.86, 0.86, -0.66, 0.66, 0.08, 46.0, 70.0, true, "paja", "madera_lisa", "adobe")
	Arq.puerta(l, m, true, 0.0, 0.18, 27.0, 0.67, "equipo", "madera_oscura")
	for x: float in [-0.56, 0.56]:
		Arq.ventana(l, m, true, x, 0.07, 25.0, 35.0, 0.67, "vano", "madera_oscura", false, false)
	for x: float in [-0.74, -0.36, 0.36, 0.74]:
		Arq.poste(l, x, 0.70, 5.0, 43.0, 1.0, m["madera_lisa"], "entramado")
	Edificio.caja(l, 0.87, 1.10, -0.45, 0.35, 0.0, 23.0, m["adobe"], "anexo")
	Arq.tejado(l, m, 0.87, 1.10, -0.45, 0.35, 0.04, 24.0, 34.0, false, "paja")
	Arq.tinaja(l, m, 1.02, 0.25, 0.8)
	Arq.tinaja(l, m, -0.78, 0.83, 0.7)
	Arq.chimenea(l, m, -0.50, -0.25, 0.09, 52.0, 67.0, "adobe")
	Edificio.humo(l, Lienzo.casilla(-0.50, -0.25, 68.0), m["humo"], float(t) / 3.0, 2, 4.0)


static func _medieval(l: Lienzo, m: Dictionary) -> void:
	Edificio.caja(l, -0.90, 0.90, -0.70, 0.70, 0.0, 7.0, m["piedra_clara"], "cimiento")
	Edificio.caja(l, -0.84, 0.84, -0.65, 0.65, 7.0, 56.0, m["piedra"], "muro")
	Arq.tejado(l, m, -0.84, 0.84, -0.65, 0.65, 0.06, 56.0, 75.0, true, "tejado", "madera_lisa", "piedra")
	Edificio.caja(l, 0.48, 0.92, -0.38, 0.12, 6.0, 90.0, m["piedra_clara"], "torre")
	Arq.almenas(l, m, 0.48, 0.92, -0.38, 0.12, 90.0, "piedra_clara", 5.0, 0.18)
	Arq.ventana(l, m, false, -0.12, 0.04, 69.0, 80.0, 0.93, "vano", "piedra_lisa", false, false)
	Arq.puerta(l, m, true, 0.0, 0.19, 29.0, 0.66, "equipo", "madera_oscura")
	for x: float in [-0.55, 0.55]:
		Arq.ventana(l, m, true, x, 0.07, 31.0, 43.0, 0.66, "vano", "piedra_lisa", false)
	Arq.ventana(l, m, false, 0.0, 0.08, 28.0, 42.0, 0.85, "vano", "piedra_lisa", false)
	Edificio.caja(l, 0.45, 0.83, 0.40, 0.66, 0.0, 34.0, m["piedra_clara"], "contrafuerte")
	Edificio.hueco(l, false, 0.49, 0.04, 15.0, 26.0, m["vano"], "saetera", 0.84)


static func _municipio(l: Lienzo, m: Dictionary, industrial: bool) -> void:
	var material := "ladrillo" if industrial else "cal"
	Edificio.caja(l, -0.90, 0.90, -0.70, 0.70, 0.0, 7.0, m["piedra_clara"], "cimiento")
	Edificio.caja(l, -0.84, 0.84, -0.65, 0.65, 7.0, 64.0, m[material], "ayuntamiento")
	Arq.tejado(l, m, -0.84, 0.84, -0.65, 0.65, 0.07, 65.0, 83.0, true, "tejado", "madera_lisa", material)
	Arq.puerta(l, m, true, 0.0, 0.18, 28.0, 0.66, "equipo", "madera_oscura")
	for x: float in [-0.57, -0.29, 0.29, 0.57]:
		Arq.ventana(l, m, true, x, 0.075, 37.0, 53.0, 0.66, "cristal_vano", "piedra_lisa", true)
	for y: float in [-0.35, 0.18]:
		Arq.ventana(l, m, false, y, 0.08, 36.0, 53.0, 0.85, "cristal_vano", "piedra_lisa")
	if industrial:
		Edificio.caja(l, -0.23, 0.23, -0.19, 0.19, 64.0, 95.0, m["piedra_clara"], "reloj")
		Arq.pabellon(l, m, -0.23, 0.23, -0.19, 0.19, 0.04, 95.0, 105.0, "tejado")
		Arq.reloj(l, m, true, 0.0, 83.0, 0.20, 6.0)
		Edificio.caja(l, -0.73, 0.73, 0.66, 0.74, 30.0, 33.0, m["piedra_clara"], "cornisa")
		for x: float in [-0.69, 0.69]:
			Arq.poste(l, x, 0.68, 8.0, 60.0, 1.8, m["piedra_clara"], "pilastra")
	else:
		for x: float in [-0.68, -0.35, 0.35, 0.68]:
			Arq.poste(l, x, 0.79, 0.0, 27.0, 2.1, m["piedra_clara"], "soportal")
		Edificio.caja(l, -0.78, 0.78, 0.65, 0.83, 27.0, 31.0, m["piedra_clara"], "soportal")
		Edificio.caja(l, -0.24, 0.24, 0.66, 0.78, 54.0, 57.0, m["piedra_clara"], "balcon")
		for x: float in [-0.20, -0.10, 0.0, 0.10, 0.20]:
			Arq.poste(l, x, 0.78, 57.0, 64.0, 0.7, m["hierro_fino"], "balcon")
		l.capsula(Lienzo.casilla(-0.22, 0.78, 64.0), Lienzo.casilla(0.22, 0.78, 64.0),
			0.7, 0.7, m["hierro_fino"], "balcon")


static func _moderno(l: Lienzo, m: Dictionary) -> void:
	Edificio.caja(l, -0.92, 0.92, -0.73, 0.73, 0.0, 6.0, m["piedra_clara"], "plataforma")
	Edificio.caja(l, -0.84, 0.84, -0.65, 0.65, 6.0, 55.0, m["cal"], "ayuntamiento")
	Edificio.caja(l, -0.88, 0.88, -0.69, 0.69, 55.0, 60.0, m["hormigon_oscuro"], "azotea")
	Edificio.caja(l, -0.32, 0.35, -0.45, 0.25, 60.0, 78.0, m["cristal"], "lucernario")
	Edificio.caja(l, -0.35, 0.38, -0.48, 0.28, 78.0, 81.0, m["hormigon_oscuro"], "cubierta")
	Arq.puerta(l, m, true, 0.0, 0.22, 27.0, 0.66, "cristal_vano", "hierro")
	for x: float in [-0.58, -0.31, 0.31, 0.58]:
		Arq.ventana(l, m, true, x, 0.075, 32.0, 48.0, 0.66, "cristal_vano", "hormigon_oscuro", false)
	Edificio.hueco(l, true, 0.0, 0.30, 48.0, 54.0, m["equipo"], "placa_equipo", 0.68)
	Edificio.caja(l, -0.34, 0.34, 0.66, 0.87, 28.0, 30.0, m["hormigon_oscuro"], "marquesina")
	for y: float in [-0.35, 0.13]:
		Arq.ventana(l, m, false, y, 0.10, 30.0, 48.0, 0.85, "cristal_vano", "hormigon_oscuro", false)
