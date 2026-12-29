extends SceneTree
## Vistas de revisión (color de equipo puesto, ampliadas y en el mapa) de hojas que ya están en `assets/art/`.
## Las usa el workflow *Arte · fotos* para enseñar en el issue el arte de cada PR.
##
##     godot --headless --script art/codigo/vistas.gd -- assets/art/unit/scout_walk.png ...
##
## Escribe en `.arte/` y lista por la salida estándar, una por línea, `VISTA <ruta>`.

const Validacion := preload("res://art/codigo/lib/validacion.gd")
const Vista := preload("res://art/codigo/lib/vista.gd")


func _init() -> void:
	var catalogo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Validacion.CATALOGO))
	for archivo: String in OS.get_cmdline_user_args():
		var ruta := "res://" + archivo.trim_prefix("res://")
		for clave: String in catalogo:
			var e: Dictionary = catalogo[clave]
			if e["sheet"] != ruta:
				continue
			var mascara: Image = Validacion.leer(e["mask"]) if e.has("mask") else null
			for v: String in Vista.guardar(clave, Validacion.leer(e["sheet"]), mascara, e):
				print("VISTA ", v.trim_prefix("res://"))
	quit(0)
