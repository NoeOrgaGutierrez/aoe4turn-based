extends "res://art/codigo/lib/lienzo.gd"
## Una parcela, varios volúmenes: la traslación conserva la profundidad del z-buffer.

const B := preload("res://art/codigo/lib/centros_culturales.gd")
const E := B.E
const A := B.A

const PLANTAS := {
	"espana": [0, 1, 2, 3, 2, 4],
	"inglaterra": [1, 0, 3, 2, 4, 1],
	"rus": [2, 1, 0, 4, 3, 2],
	"eeuu": [3, 4, 1, 0, 2, 3],
	"francia": [4, 2, 4, 1, 0, 0],
	"china": [0, 3, 2, 0, 1, 4],
	"japon": [1, 4, 1, 3, 4, 2],
	"mongolia": [4, 0, 3, 4, 1, 1],
}
# Principal, dependencia y pabellón: patios en L, diagonal, lateral, longitudinal y abierto.
const SITIOS := [
	[Vector2(-0.45, -0.46), Vector2(0.91, -0.65), Vector2(-0.87, 0.94), Vector2(0.58, 0.80)],
	[Vector2(0.19, -0.65), Vector2(-0.97, -0.08), Vector2(0.95, 0.86), Vector2(-0.30, 0.85)],
	[Vector2(-0.51, -0.28), Vector2(0.91, -0.78), Vector2(0.92, 0.89), Vector2(-0.30, 0.95)],
	[Vector2(-0.29, -0.57), Vector2(-0.94, 0.84), Vector2(0.96, 0.09), Vector2(0.24, 0.94)],
	[Vector2(-0.40, -0.53), Vector2(0.92, -0.50), Vector2(-0.93, 0.88), Vector2(0.42, 0.86)],
]
# Cada dependencia tiene una función y una cubierta; no son el mismo cobertizo recoloreado.
const DEPENDENCIAS := {
	"espana": ["piel", "granero", "lonja", "arcada", "archivo_teja", "cristal"],
	"inglaterra": ["secadero", "choza", "lonja", "tudor", "archivo_ladrillo", "ladrillo"],
	"rus": ["troncos", "granero_tronco", "torre", "guardia", "archivo_cobre", "ladrillo"],
	"eeuu": ["corteza", "granero", "madera", "archivo_ladrillo", "porche", "cristal"],
	"francia": ["piel", "paja", "mercado", "arcada", "mansarda", "invernadero"],
	"china": ["granero", "adobe", "alero", "galeria_roja", "tienda", "alero_cristal"],
	"japon": ["granero", "palafito", "pabellon", "puerta_japonesa", "archivo_ladrillo", "lamas"],
	"mongolia": ["cono", "ger", "ger_doble", "adobe", "pabellon_dorado", "pabellon_azul"],
}

var desplazamiento := Vector3.ZERO
var prefijo: String = ""
var _sitios: Array


func _pantalla(p: Vector3) -> Vector3:
	return super._pantalla(p) + _direccion(desplazamiento)


func _id(mat: int, grupo: String) -> int:
	return super._id(mat, prefijo + grupo)


func principal(civ: String, edad: int) -> void:
	_sitios = SITIOS[PLANTAS[civ][edad - 1]]
	escala = 0.68 if edad > 2 else 0.72
	desplazamiento = casilla(_sitios[0].x, _sitios[0].y, 1.5)
	prefijo = "principal_"


func completar(m: Dictionary, civ: String, edad: int, fase: int, t: int) -> void:
	escala = 1.0
	desplazamiento = Vector3.ZERO
	prefijo = ""
	var suelo: String = "tierra_pisada" if edad < 3 or civ == "mongolia" and edad < 4 else "piedra"
	E.caja(self, -1.38, 1.38, -1.38, 1.38, -1.0, 0.0, m[suelo], "parcela")
	# El patio permanece libre: las piezas altas se distribuyen por el perímetro.
	var patio: Vector2 = _sitios[3]
	E.caja(self, patio.x - 0.35, patio.x + 0.35, patio.y - 0.28, patio.y + 0.28,
		0.0, 0.7, m["tierra_pisada" if edad < 3 else "piedra_clara"], "patio")
	prefijo = "dependencia_"
	_dependencia(m, DEPENDENCIAS[civ][edad - 1], _sitios[1], fase)
	prefijo = "pabellon_"
	_complemento(m, civ, edad, _sitios[2], fase)
	prefijo = "recinto_"
	_cierre(m, civ, edad, fase)
	if fase == 3:
		_vida(m, civ, edad, patio, t)
	prefijo = ""


func _dependencia(m: Dictionary, tipo: String, p: Vector2, f: int) -> void:
	var x := p.x
	var y := p.y
	var sx: float = 0.32
	var sy: float = 0.34
	var pared: String = "madera"
	var cubierta: String = "madera"
	var z: float = 24.0
	var elevada := tipo in ["granero", "granero_tronco", "palafito"]
	var abierta := tipo in ["secadero", "porche", "lonja", "mercado", "arcada", "pabellon",
		"pabellon_dorado", "pabellon_azul", "pergola", "marquesina"]
	match tipo:
		"piel", "secadero": pared = "rollizo"; cubierta = "piel_clara"; z = 17.0
		"granero", "paja", "palafito": pared = "adobe" if tipo == "paja" else "madera"; cubierta = "paja"
		"granero_tronco", "troncos": pared = "tronco"; cubierta = "madera"
		"choza": pared = "adobe"; cubierta = "paja"
		"corteza": pared = "tronco"; cubierta = "piel_clara"
		"guardia": pared = "cal"; cubierta = "cobre"
		"adobe": pared = "adobe"; cubierta = "madera"
		"tudor": pared = "cal"; cubierta = "pizarra"; z = 32.0
		"archivo_teja": pared = "cal"; cubierta = "tejado"
		"archivo_ladrillo", "ladrillo": pared = "ladrillo"; cubierta = "pizarra"
		"archivo_cobre": pared = "adobe"; cubierta = "cobre"
		"arcada": pared = "piedra_clara"; cubierta = "tejado"
		"mansarda": pared = "piedra_clara"; cubierta = "pizarra"; z = 30.0
		"alero", "galeria_roja", "pabellon", "puerta_japonesa": pared = "cal"; cubierta = "teja_gris"
		"tienda": pared = "cal"; cubierta = "teja_gris"; z = 32.0
		"cristal", "invernadero", "alero_cristal": pared = "cristal"; cubierta = "hormigon"
		"pergola": pared = "madera_oscura"; cubierta = "madera"
		"marquesina": pared = "hierro"; cubierta = "cristal"
		"lamas": pared = "hormigon"; cubierta = "cobre"
		"pabellon_dorado": pared = "cal"; cubierta = "bronce"
		"pabellon_azul": pared = "piedra_clara"; cubierta = "cristal"
		"torre": pared = "tronco"; cubierta = "madera"; z = 43.0; sx = 0.26; sy = 0.27
	if tipo in ["cono", "ger", "ger_doble", "choza"]:
		var tela := "piel" if tipo == "cono" else ("paja_radial" if tipo == "choza" else "fieltro")
		B.circular(self, m, f, x, y, 14.0, 12.0 if tipo == "cono" else 19.0,
			"piel" if tipo == "cono" else ("adobe" if tipo == "choza" else "fieltro"),
			tela, 40.0 if tipo in ["cono", "ger_doble"] else 30.0)
		if f == 3:
			B.puerta(self, m, x, y + 0.31, 16.0)
			if tipo.begins_with("ger"):
				B.anillos(self, m, x, y, 8.0, 14.3, "madera_oscura", [[0.0, 1.0], [1.5, 1.0]])
		return
	var base: float = 8.0 if elevada else 2.0
	E.caja(self, x - sx, x + sx, y - sy, y + sy, 0.0, 2.0, m["piedra"], "cimiento")
	if f == 0:
		return
	if elevada or abierta:
		for dx: float in [-sx + 0.04, sx - 0.04]:
			for dy: float in [-sy + 0.04, sy - 0.04]:
				A.poste(self, x + dx, y + dy, 1.0, B.altura(f, z), 1.3,
					m["madera_oscura" if cubierta != "tejado" else "piedra_clara"], "soporte")
	if not abierta:
		E.caja(self, x - sx, x + sx, y - sy, y + sy, base, B.altura(f, z, base), m[pared], "muro")
		if f == 3:
			B.puerta(self, m, x, y + sy + 0.012, minf(19.0, z - base))
			if z > 26.0:
				B.ventanas(self, m, [x - 0.18, x + 0.18], y + sy + 0.015, 20.0, 7.0)
	if f < 3:
		if abierta:
			E.caja(self, x - sx, x + sx, y + sy - 0.025, y + sy + 0.025,
				5.0, 9.0, m["equipo"], "travesano_obra")
		else:
			E.hueco(self, true, x, 0.10, base + 1.0, base + 8.0, m["equipo"],
				"puerta_obra", y + sy + 0.015)
	if tipo == "pergola":
		if f >= 2:
			for k in 6:
				var px := x - sx + float(k) * 2.0 * sx / 5.0
				B.viga(self, m, Vector3(px, y - sy - 0.04, z), Vector3(px, y + sy + 0.04, z),
					"madera_oscura", 0.95)
			for py: float in [y - sy, y + sy]:
				B.viga(self, m, Vector3(x - sx, py, z - 1), Vector3(x + sx, py, z - 1),
					"madera_oscura", 1.2)
	elif tipo == "marquesina":
		if f >= 2:
			E.caja(self, x - sx - 0.04, x + sx + 0.04, y - sy - 0.04, y + sy + 0.04,
				z, z + 2.0, m["cristal"], "cubierta")
	elif tipo in ["alero", "galeria_roja", "pabellon", "puerta_japonesa", "alero_cristal"]:
		B.oriental(self, m, f, x, y, sx + 0.05, sy + 0.05, z, z + 13.0, cubierta)
	elif tipo == "mansarda":
		B.mansarda(self, m, f, x - sx - 0.03, x + sx + 0.03, y - sy - 0.03, y + sy + 0.03, z, z + 14.0)
	elif tipo in ["ladrillo", "cristal", "lamas"]:
		if f >= 2:
			E.caja(self, x - sx - 0.03, x + sx + 0.03, y - sy - 0.03, y + sy + 0.03,
				z, z + 3.0, m[cubierta], "azotea")
	else:
		B.tejado(self, m, f, x - sx - 0.04, x + sx + 0.04, y - sy - 0.04, y + sy + 0.04,
			z, z + 15.0, "cristal" if tipo == "invernadero" else cubierta,
			tipo not in ["secadero", "porche"], pared if not abierta else "")
	if f != 3:
		return
	if tipo in ["tudor", "galeria_roja", "lamas"]:
		for dx: float in [-0.28, 0.0, 0.28]:
			A.poste(self, x + dx, y + sy + 0.025, base, z, 0.9,
				m["laca" if tipo == "galeria_roja" else "madera_oscura"], "entramado")
	if elevada:
		for k in 3:
			E.caja(self, x - 0.13, x + 0.13, y + sy, y + sy + 0.07 * (3 - k),
				float(k) * 2.5, float(k + 1) * 2.5, m["madera"], "escalera")
	if tipo == "secadero":
		for dx: float in [-0.13, 0.13]:
			E.hueco(self, true, x + dx, 0.075, 8.0, 19.0, m["piel"], "piel_colgada", y + sy - 0.02)
		B.viga(self, m, Vector3(x - sx, y + sy, 20), Vector3(x + sx, y + sy, 20), "madera_oscura")
	elif abierta:
		E.caja(self, x - 0.23, x + 0.23, y - 0.09, y + 0.09, 8.0, 11.0, m["madera_lisa"], "mesa")
		A.tinaja(self, m, x + 0.10, y, 0.35)
	if tipo in ["cristal", "invernadero", "alero_cristal", "lamas"]:
		for dx: float in [-0.25, 0.0, 0.25]:
			A.poste(self, x + dx, y + sy + 0.02, 2.0, z, 0.8, m["hierro"], "montante")


func _complemento(m: Dictionary, civ: String, edad: int, p: Vector2, f: int) -> void:
	var tipo: String
	match civ:
		"espana": tipo = ["secadero", "paja", "mercado", "arcada", "porche", "pergola"][edad - 1]
		"inglaterra": tipo = ["piel", "secadero", "porche", "mercado", "porche", "cristal"][edad - 1]
		"rus": tipo = ["piel", "secadero", "porche", "troncos", "arcada", "cristal"][edad - 1]
		"eeuu": tipo = ["secadero", "porche", "mercado", "porche", "mercado", "marquesina"][edad - 1]
		"francia": tipo = ["secadero", "porche", "lonja", "invernadero", "arcada", "pergola"][edad - 1]
		"china": tipo = ["paja", "porche", "galeria_roja", "puerta_japonesa", "alero", "galeria_roja"][edad - 1]
		"japon": tipo = ["secadero", "paja", "pabellon", "puerta_japonesa", "pabellon", "pergola"][edad - 1]
		"mongolia": tipo = ["secadero", "cono", "ger", "porche", "pabellon_dorado", "pabellon_azul"][edad - 1]
	_dependencia(m, tipo, p, f)


func _cierre(m: Dictionary, civ: String, edad: int, f: int) -> void:
	if f < 1:
		return
	var x: float = -1.30
	var y: float = 1.28
	var material: String = "rollizo_liso" if edad < 3 else ("cal" if civ in ["china", "japon", "espana"] else "piedra")
	# Un tramo bajo a cada lado de la entrada, nunca una muralla delante del patio.
	for tramo: Vector2 in [Vector2(-1.25, -0.58), Vector2(0.67, 1.25)]:
		if edad < 3 or civ == "mongolia" and edad < 4:
			for k in 5:
				var px := lerpf(tramo.x, tramo.y, float(k) / 4.0)
				A.poste(self, px, y, 0.0, 7.0 if f > 1 else 3.0, 0.9, m[material], "estaca")
			if f >= 2:
				B.viga(self, m, Vector3(tramo.x, y, 5), Vector3(tramo.y, y, 5), material, 0.7)
		else:
			E.caja(self, tramo.x, tramo.y, y - 0.04, y + 0.04, 0.0, 4.0, m[material], "pretil")
			if f >= 2 and edad >= 5:
				for k in 5:
					A.poste(self, lerpf(tramo.x, tramo.y, float(k) / 4.0), y, 4.0, 10.0,
						0.55, m["hierro"], "verja")
	if f == 3 and edad >= 3:
		for py: float in [0.42, 0.88]:
			E.caja(self, x - 0.035, x + 0.035, py - 0.13, py + 0.13, 0.0, 7.0, m[material], "lindero")


func _vida(m: Dictionary, civ: String, edad: int, p: Vector2, t: int) -> void:
	if edad <= 2:
		A.hoguera(self, m, p.x, p.y, t, true, 0.48)
		for dx: float in [-0.30, 0.30]:
			E.caja(self, p.x + dx - 0.04, p.x + dx + 0.04, p.y - 0.17, p.y + 0.17,
				1.0, 5.0, m["madera_lisa"], "asiento")
		if civ in ["espana", "china", "japon", "eeuu"]:
			A.tinaja(self, m, p.x + 0.16, p.y - 0.30, 0.45)
		return
	if civ in ["espana", "francia"] or civ == "china" and edad == 6:
		_fuente(m, p, t, edad)
	elif civ == "japon":
		E.caja(self, p.x - 0.23, p.x + 0.23, p.y - 0.17, p.y + 0.17, 0.0, 3.0, m["piedra_clara"], "estanque")
		E.caja(self, p.x - 0.19, p.x + 0.19, p.y - 0.13, p.y + 0.13, 2.8, 3.2,
			m["cristal" if t != 1 else "cristal_vano"], "agua")
		A.rocas(self, [[p.x - 0.28, p.y + 0.08, 3.5]], m["roca"])
	elif civ == "mongolia":
		A.giro(self, p.x, p.y, 0.0, [[0.0, 12.0], [4.0, 12.0]], m["piedra_clara"], "asamblea")
		E.caja(self, p.x - 0.12, p.x + 0.12, p.y - 0.10, p.y + 0.10, 4.0, 8.0, m["madera"], "mesa")
	else:
		_pozo(m, p, edad)
	# Banco, iluminación o jardín según la época; la animación siempre está a la vista.
	if edad >= 5:
		var poste := Vector2(0.35, 1.22)
		A.poste(self, poste.x, poste.y, 0.0, 25.0, 0.8, m["hierro"], "farola")
		E.caja(self, poste.x - 0.04, poste.x + 0.04, poste.y - 0.04, poste.y + 0.04,
			23.0, 28.0, m["ventana_luz" if t == 1 else "cristal"], "farol")
		B.jardin(self, m, -0.35, 1.12)
	elif civ not in ["espana", "francia", "japon"]:
		E.caja(self, p.x - 0.09, p.x + 0.09, p.y + 0.12, p.y + 0.14,
			8.0, 11.0, m["ventana_luz" if t == 1 else "hierro"], "actividad")


func _fuente(m: Dictionary, p: Vector2, t: int, edad: int) -> void:
	A.giro(self, p.x, p.y, 0.0, [[0.0, 12.0], [4.0, 12.0]], m["piedra_clara"], "brocal")
	A.giro(self, p.x, p.y, 3.5, [[0.0, 9.0], [0.8, 9.0]],
		m["cristal" if t != 1 else "cristal_vano"], "agua")
	if edad < 6:
		A.poste(self, p.x, p.y, 3.0, 16.0, 1.7, m["piedra_clara"], "surtidor")
		A.giro(self, p.x, p.y, 13.0, [[0.0, 5.5], [2.0, 5.5]], m["piedra_clara"], "taza")


func _pozo(m: Dictionary, p: Vector2, edad: int) -> void:
	if edad >= 5:
		A.giro(self, p.x, p.y, 0.0, [[0.0, 10.0], [5.0, 10.0]], m["piedra_clara"], "jardin")
		E.matas(self, [[p.x, p.y, 4.0]], m["mata"])
		E.caja(self, p.x - 0.22, p.x + 0.22, p.y + 0.20, p.y + 0.28,
			4.0, 7.0, m["madera_lisa"], "banco")
		for dx: float in [-0.16, 0.16]:
			A.poste(self, p.x + dx, p.y + 0.24, 0.0, 4.0, 0.8, m["hierro"], "pata_banco")
		return
	A.giro(self, p.x, p.y, 0.0, [[0.0, 10.0], [8.0, 10.0]], m["piedra"], "pozo")
	A.giro(self, p.x, p.y, 7.8, [[0.0, 7.0], [0.5, 7.0]], m["vano"], "agua_pozo")
	if edad <= 4:
		for dx: float in [-0.24, 0.24]:
			A.poste(self, p.x + dx, p.y, 1.0, 24.0, 1.0, m["madera_oscura"], "poste_pozo")
		B.tejado(self, m, 3, p.x - 0.31, p.x + 0.31, p.y - 0.18, p.y + 0.18, 24.0, 31.0, "madera")
