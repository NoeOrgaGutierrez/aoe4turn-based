extends RefCounted
## Vivienda de cazadores peninsulares: abrigo bajo de piedra y pieles, con zona exterior de trabajo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")
const Arq := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_espana": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_espana_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _direccion: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var m := B.materiales(l)
	var animada := clave.ends_with("_anim")
	var fase := 3 if animada else i
	var t := i if animada else 0
	_abrigo(l, m, fase, t)
	return l


func _abrigo(l: Lienzo, m: Dictionary, fase: int, t: int) -> void:
	var x := -0.15
	var y := -0.15
	var radio := 24.0
	B.circular(l, m, fase, x, y, radio, 17.0, "roca", "piel_cono", 43.0)
	Arq.anillo_rocas(l, m, x, y, radio + 2.0, 10, 2.2)
	if fase >= 2:
		Arq.puerta_choza(l, m, x, y, radio, 7.0, 14.0)
	if fase == 3:
		for lado: float in [-1.0, 1.0]:
			B.viga(l, m, Vector3(x + lado * 0.39, y + 0.30, 18.0),
				Vector3(x + lado * 0.10, y + 0.06, 41.0), "madera_lisa", 0.8)
		var centro := Lienzo.casilla(x, y, 0.0)
		l.cara([centro + Vector3(-5.0, radio + 1.0, Arq.zw(4.0)),
			centro + Vector3(5.0, radio + 1.0, Arq.zw(4.0)),
			centro + Vector3(5.0, radio + 1.0, Arq.zw(13.0)),
			centro + Vector3(-5.0, radio + 1.0, Arq.zw(13.0))], m["equipo"], "piel_puerta")
		Arq.tinaja(l, m, 0.50, 0.55, 0.65)
		Edificio.troncos(l, -0.72, -0.35, 0.70, m["madera_lisa"], 2)
	Arq.hoguera(l, m, 0.52, 0.72, t, fase == 3, 0.65)
	_secadero(l, m, fase)
	if fase < 3:
		Edificio.caja(l, 0.30, 0.54, 0.38, 0.54, 0.0, 2.0, m["equipo"], "piel_plegada")


func _secadero(l: Lienzo, m: Dictionary, fase: int) -> void:
	for y: float in [-0.62, -0.22]:
		Arq.poste(l, 0.70, y, 0.0, 18.0, 1.1, m["madera_lisa"], "secadero")
	B.viga(l, m, Vector3(0.70, -0.62, 18.0), Vector3(0.70, -0.22, 18.0), "madera_lisa")
	if fase == 3:
		l.cara([Lienzo.casilla(0.70, -0.54, 17.0), Lienzo.casilla(0.70, -0.30, 17.0),
			Lienzo.casilla(0.70, -0.32, 7.0), Lienzo.casilla(0.70, -0.51, 7.0)],
			m["piel_clara"], "piel_secando")
