extends RefCounted
## Junta figura, montura y máquinas en las hojas de unidades de una civilización (`unidades/<civ>.gd`).
const Taller := preload("res://art/codigo/3d/taller.gd")
const Figura := preload("res://art/codigo/3d/figura.gd")
const Montura := preload("res://art/codigo/3d/montura.gd")
const Reposo := preload("res://art/codigo/3d/reposo.gd")
const Artilleria := preload("res://art/codigo/3d/artilleria.gd")
## Animación: [fotogramas, por segundo, en bucle]. Las poses de `idle` no van seguidas: ver `reposo.gd`.
const ANIMS := {"idle": [Reposo.POSES, 5.0, true], "walk": [6, 10.0, true], "attack": [4, 8.0, false], "die": [5, 8.0, false]}
## Los que no luchan: sin animación de ataque.
const PACIFICOS := ["scout", "official", "prelate", "engineer"]
const OFICIOS := ["build", "chop", "farm", "mine", "berries"]
const CARGAS := ["food", "gold", "stone", "wood"]


static func hojas(civ: String, tropas: Array, maquinas: Dictionary) -> Dictionary:
	var r := {}
	for tr: Array in tropas:
		var a := ANIMS.duplicate()
		if tr[0] == "villager":
			a.erase("attack")
			for o: String in OFICIOS:
				a[o] = [4, 6.0, true]
			for c: String in CARGAS:
				a["walk_" + c] = ANIMS["walk"]
		elif tr[0] in PACIFICOS:
			a.erase("attack")
		for anim: String in a:
			var h := {"cuadros": a[anim][0], "fps": a[anim][1], "bucle": a[anim][2]}
			if not (tr[3] as Dictionary).is_empty():
				var ancha: bool = anim == "die" or tr[2].get("arma", "") == "lanza_caballeria"
				h.merge({"tamano": Vector2i(120, 104) if ancha else Vector2i(96, 96), "ancla": Vector2i(60, 76) if ancha else Vector2i(48, 72)})
				if anim == "die" and tr[2].get("arma", "") == "guja": # la hoja cae por debajo del caballo
					h["tamano"].y += 16
			elif anim == "chop": # el hachazo sale por un lado
				h.merge({"tamano": Vector2i(72, 72), "ancla": Vector2i(36, 56)})
			elif tr[2].get("arma", "") == "lanzagranadas":
				h.merge({"tamano": Vector2i(92, 88), "ancla": Vector2i(46, 64)})
			elif tr[2].get("arma", "") == "pica":
				var tumbada: bool = anim in ["attack", "die"]
				h.merge({"tamano": Vector2i(168, 120) if tumbada else Vector2i(80, 112), "ancla": Vector2i(84, 80) if tumbada else Vector2i(40, 90)})
			elif tr[2].get("arma", "") == "mandoble" and anim == "attack":
				h.merge({"tamano": Vector2i(112, 104), "ancla": Vector2i(56, 76)})
			elif anim == "die" and tr[2].get("espalda", "") == "estandarte":
				h.merge({"tamano": Vector2i(112, 104), "ancla": Vector2i(56, 72)})
			elif anim in ["attack", "die"]:
				h.merge({"tamano": Vector2i(96, 80), "ancla": Vector2i(48, 60)})
			elif tr[2].get("arma", "") in ["lanza", "alabarda", "pica", "arco_largo", "guja", "berdiche", "baculo", "vara", "mandoble"] or tr[2].get("espalda", "") == "estandarte" \
					or (anim == "idle" and tr[2].get("arma", "") == "mosquete"): # al hombro, la boca sube al respirar
				h.merge({"tamano": Vector2i(64, 80), "ancla": Vector2i(32, 64)})
			r[_clave(civ, tr[0], tr[1], anim)] = h
	for tipo: String in maquinas:
		for e: int in maquinas[tipo]:
			for anim: String in ANIMS:
				if tipo == "scout" and anim == "attack":
					continue
				var ancho := 112 if anim == "attack" else 96
				if tipo == "catapult": # el brazo sube por encima
					r[_clave(civ, tipo, e, anim)] = {"cuadros": ANIMS[anim][0], "fps": ANIMS[anim][1], "bucle": ANIMS[anim][2],
						"tamano": Vector2i(ancho, 112), "ancla": Vector2i(ancho / 2, 84)}
					continue
				r[_clave(civ, tipo, e, anim)] = {"cuadros": ANIMS[anim][0], "fps": ANIMS[anim][1], "bucle": ANIMS[anim][2],
					"tamano": Vector2i(96, 112) if tipo == "fighter" else Vector2i(ancho, 88), "ancla": Vector2i(48, 88) if tipo == "fighter" else Vector2i(ancho / 2, 60), "vuela": tipo == "fighter"}
	return r


static func _clave(civ: String, tipo: String, edad: int, anim: String) -> String:
	return "unit/%s_%s_%s%s" % [tipo, anim, civ, "" if edad == 1 else "_age%d" % edad]


func construir(T: Taller, civ: String, tropas: Array, clave: String, i: int, n: int) -> void:
	var resto := clave.get_slice("/", 1)
	var edad := int(resto.get_slice("_age", 1)) if "_age" in resto else 1
	resto = resto.get_slice("_" + civ, 0)
	for tr: Array in tropas:
		if tr[1] != edad or not resto.begins_with(String(tr[0]) + "_"):
			continue
		var anim := resto.substr(String(tr[0]).length() + 1)
		if (tr[3] as Dictionary).is_empty():
			Figura.new().construir(T, tr[2], anim, i, n)
			return
		var alza := Montura.new().construir(T, tr[3], anim, i, n)
		Figura.new().construir(T, tr[2], anim if anim != "walk" else "idle", i if anim != "walk" else 0, n, Montura.SILLA + Vector3(0, alza + 0.035 - 0.435, 0), true)
		return
	var corte := resto.rfind("_")
	Artilleria.new().construir(T, resto.left(corte), edad, resto.substr(corte + 1), i, n, civ)
