extends RefCounted
## Aspas de molino girando: un cuarto de vuelta en ocho fotogramas (las cuatro aspas son iguales). El eje está en el ancla.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)


func hojas() -> Dictionary:
	var r := {}
	for c in Estilo.CIVS:
		for e in [3, 4, 5]:
			r["effect/aspas_%s_age%d" % [c, e]] = {"tamano": Vector2i(112, 144), "ancla": Vector2i(56, 72), "cuadros": 8, "sin_sombra": true}
	return r


func construir(T: Taller, clave: String, momento: float) -> void:
	var edad := int(clave.get_slice("_age", 1))
	T.parte("detalle")
	var palo: Color = Piezas.ROBLE * 1.7 if edad < 5 else Color(0.80, 0.78, 0.72)
	for k in 4:
		var g := Basis(Z, -(momento + k) * PI / 2.0 + 0.35)
		var u := g * Y
		var v := g * Vector3(1, 0, 0)
		var l := 1.18
		T.viga(Vector3.ZERO, u * l, 0.034, palo, "madera" if edad < 5 else "cal")
		if edad == 5: # aspas de persiana
			for i in 17:
				T.viga(u * (0.26 + i * 0.053) + v * 0.012, u * (0.26 + i * 0.053) + v * 0.22, 0.030, Color(0.86, 0.84, 0.78), "cal", 0.012)
			T.viga(u * 0.24 + v * 0.22, u * l + v * 0.22, 0.018, palo, "cal")
		else:
			T.bloque("tela", Transform3D(g, u * 0.72 + v * 0.13 - Z * 0.012), Vector3(0.21, 0.84, 0.006), Color(0.84, 0.78, 0.64) if edad == 3 else Color(0.80, 0.70, 0.54))
			for i in 10:
				T.viga(u * (0.29 + i * 0.095) - v * 0.02, u * (0.29 + i * 0.095) + v * 0.25, 0.015, palo)
			for q: float in [0.13, 0.25]:
				T.viga(u * 0.29 + v * q, u * 1.15 + v * q, 0.013, palo)
	T.torno("acero" if edad == 5 else "madera", Transform3D(Basis(Vector3(1, 0, 0), PI / 2), Vector3.ZERO), [[-0.05, 0.05, 0.05], [0.05, 0.055, 0.055], [0.08, 0.002, 0.002]], Color(0.20, 0.17, 0.15), 10)
