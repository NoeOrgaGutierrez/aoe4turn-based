extends "res://art/codigo/unidades/horseman.gd"
## Conquistador: jinete con morrión y arcabuz, distinto del caballero de lanza.


func hojas() -> Dictionary:
	var result: Dictionary = super.hojas()
	var renamed := {}
	for key in result:
		var sheet: Dictionary = result[key].duplicate(true)
		if sheet.has("piezas"):
			var pieces: Dictionary = sheet["piezas"]
			pieces["arcabuz"] = pieces["lanza"]
			pieces.erase("lanza")
			sheet["piezas"] = pieces
		renamed[String(key).replace("horseman", "conquistador")] = sheet
	return renamed


func fotograma(clave: String, direccion: int, indice: int) -> Lienzo:
	var base := clave.replace("conquistador", "horseman")
	return super.fotograma(base, direccion, indice)


func _dibujar_arma(l: Lienzo, mano: Vector3, _dir: Vector3, madera: int, hierro: int) -> void:
	if _suelta:
		super._dibujar_arma(l, mano, ARRIBA, madera, hierro)
		return
	var dir := (frente + ARRIBA * 0.35).normalized()
	var culata: Vector3 = mano - dir * 4.5
	var empunadura: Vector3 = mano + dir * 2.0
	var boca: Vector3 = mano + dir * 17.0
	_cap(l, culata, empunadura, 1.8, 1.5, madera, "arcabuz")
	_cap(l, empunadura, boca, 0.9, 0.9, hierro, "arcabuz")
	_cap(l, mano, mano - ARRIBA * 3.5 + dir, 1.2, 0.9, madera, "arcabuz")


func _dibujar_casco(l: Lienzo, cab: Vector3, cuero: int, hierro: int) -> void:
	var laton := l.material([Color8(104, 62, 24), Color8(174, 116, 42), Color8(224, 172, 82)])
	var rojo := l.material([Color8(102, 24, 28), Color8(176, 40, 44), Color8(224, 84, 66)])
	_eli(l, cab - frente * 0.2 + ARRIBA * 1.6, ejes(3.9, 3.9, 3.5), hierro, "casco")
	_cap(l, cab + diestra * -3.2 + ARRIBA * 0.7, cab + diestra * 3.2 + ARRIBA * 0.7, 0.8, 0.8, laton, "casco")
	_cap(l, cab + ARRIBA * 2.5, cab + ARRIBA * 5.0, 0.8, 0.3, rojo, "casco")
