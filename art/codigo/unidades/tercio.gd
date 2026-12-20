extends "res://art/codigo/unidades/spearman.gd"
## Tercio: morrión, coraza de acero con bandas doradas y pica larga.


func hojas() -> Dictionary:
	var result: Dictionary = super.hojas()
	var renamed := {}
	for key in result:
		renamed[String(key).replace("spearman", "tercio")] = result[key]
	return renamed


func fotograma(clave: String, direccion: int, indice: int) -> Lienzo:
	var base := clave.replace("tercio", "spearman")
	return super.fotograma(base, direccion, indice)


func _tunica(l: Lienzo, _equipo: int) -> int:
	return l.material([Color8(34, 38, 48), Color8(76, 84, 98), Color8(122, 132, 148), Color8(174, 184, 194),
			Color8(218, 222, 226)])


func _casco(l: Lienzo, _bronce: int) -> int:
	return l.material([Color8(34, 38, 48), Color8(76, 84, 98), Color8(122, 132, 148), Color8(174, 184, 194),
			Color8(218, 222, 226)])


func _detalle_equipo(l: Lienzo, e: Dictionary, equipo: int) -> void:
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var tr: Basis = _tronco(e)
	var hombro: Vector3 = e["cuello"] - arriba * 0.8 - tr.x * 2.8 + tr.y * 3.8
	var cintura: Vector3 = cadera + arriba * 5.0 + tr.x * 2.8 + tr.y * 3.8
	l.capsula(hombro, cintura, 2.0, 2.0, equipo, "banda_equipo")
