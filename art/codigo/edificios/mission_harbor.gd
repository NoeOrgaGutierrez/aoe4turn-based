extends RefCounted
## Misión-puerto: casa de piedra encalada, torre-campanario, portal de embarque y carga de alimentos y oro.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Arq := preload("res://art/codigo/lib/arquitectura.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)
const HOJAS := {
	"building/mission_harbor": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/mission_harbor_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/mission_harbor": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_mission_harbor": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _direccion: int, indice: int) -> Lienzo:
	var l: Lienzo
	if clave == "ui/mission_harbor":
		l = Lienzo.new(24, 24, Vector2(12, 17))
		l.escala = 0.10
	elif clave == "ui/portrait_mission_harbor":
		l = Lienzo.new(48, 48, Vector2(24, 33))
		l.escala = 0.21
	else:
		l = Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var m := Arq.materiales(l)
	if clave == "building/mission_harbor":
		if indice < 3:
			Arq.obra(l, m, 0.90, 0.78, 58.0, "piedra", indice)
			Arq.bandera(l, m, -0.48, 0.96, 27.0, 49.0, 0.34, 11.0, indice)
		else:
			_terminado(l, m, 0)
	elif clave == "building/mission_harbor_anim":
		_terminado(l, m, indice)
	else:
		l.escala = 0.12 if clave == "ui/mission_harbor" else 0.25
		_terminado(l, m, 0, true)
	return l


func _terminado(l: Lienzo, m: Dictionary, t: int, compacto: bool = false) -> void:
	var s := 1.0 if not compacto else 0.78
	var color_equipo: int = m["madera"] if compacto else m["equipo"]
	var alto := 48.0
	Edificio.caja(l, -0.92 * s, 0.92 * s, -0.74 * s, 0.74 * s, 0.0, 5.0, m["piedra"], "cimiento")
	Edificio.caja(l, -0.88 * s, 0.88 * s, -0.70 * s, 0.70 * s, 5.0, alto, m["cal"], "muros")
	Arq.tejado(l, m, -0.88 * s, 0.88 * s, -0.70 * s, 0.70 * s, 0.16 * s, alto, alto + 32.0 * s,
			true, "tejado", "madera_fina", "cal")
	# Torre de misión con campana y cruz, visible desde el camino y con la altura de un faro.
	Edificio.caja(l, -0.24 * s, 0.24 * s, -0.26 * s, 0.18 * s, alto + 20.0 * s, alto + 54.0 * s,
			m["piedra"], "campanario")
	Arq.pabellon(l, m, -0.28 * s, 0.28 * s, -0.30 * s, 0.22 * s, 0.08 * s, alto + 54.0 * s,
			alto + 68.0 * s, "tejado")
	Arq.poste(l, 0.0, -0.05, alto + 68.0 * s, alto + 80.0 * s, 1.0 * s, m["hierro"], "cruz")
	Arq.puerta(l, m, true, 0.0, 0.18 * s, 30.0 * s, 0.73 * s, "madera", "madera_oscura", true)
	l.cara([Lienzo.casilla(-0.15 * s, 0.76 * s, 3.0 * s), Lienzo.casilla(0.15 * s, 0.76 * s, 3.0 * s),
		Lienzo.casilla(0.15 * s, 0.76 * s, 29.0 * s), Lienzo.casilla(-0.15 * s, 0.76 * s, 29.0 * s)],
		color_equipo, "puerta_color")
	for x in [-0.55, 0.55]:
		Arq.ventana(l, m, true, x * s, 0.11 * s, 25.0 * s, 38.0 * s, 0.73 * s, "vano", "madera_oscura")
	# Contraventanas del color del jugador: el tinte cubre una fracción pequeña de los muros.
	for x in [-0.55, 0.55]:
		l.cara([Lienzo.casilla((x - 0.05) * s, 0.76 * s, 26.0 * s), Lienzo.casilla((x + 0.05) * s, 0.76 * s, 26.0 * s),
			Lienzo.casilla((x + 0.05) * s, 0.76 * s, 36.0 * s), Lienzo.casilla((x - 0.05) * s, 0.76 * s, 36.0 * s)],
			color_equipo, "contraventana")
	# Pórtico con cajas, ánforas, sacos de grano y lingotes para el intercambio.
	for x in [-0.34, 0.34]:
		Arq.poste(l, x * s, 0.92 * s, 3.0 * s, 26.0 * s, 1.7 * s, m["madera"], "porche")
	Arq.pabellon(l, m, -0.40 * s, 0.40 * s, 0.64 * s, 1.02 * s, 0.12 * s, 25.0 * s, 37.0 * s, "tejado")
	Arq.sacos(l, m, [[-0.68 * s, 0.96 * s], [-0.52 * s, 0.92 * s], [0.62 * s, 0.96 * s]])
	Arq.tinaja(l, m, 0.78 * s, 0.78 * s, 0.8 * s)
	for i in 3:
		Edificio.caja(l, (0.32 + i * 0.10) * s, (0.40 + i * 0.10) * s, 0.80 * s, 0.88 * s,
				2.0 * s, 5.0 * s, m["bronce"], "lingotes")
	Edificio.humo(l, Lienzo.casilla(-0.54 * s, -0.40 * s, alto + 37.0 * s), m["humo"], float(t) / 3.0, 2)
	Edificio.matas(l, [[-1.22 * s, 1.16 * s, 2.5 * s], [1.18 * s, -1.02 * s, 2.3 * s]], m["mata"])
