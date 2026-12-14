extends SceneTree
## Dibuja el arte hecho por código, lo guarda en `assets/art/` y deja vistas ampliadas en `.arte/` para revisarlo.
##
##     godot --headless --script art/codigo/generar.gd -- scout        # un asset o varios
##     godot --headless --script art/codigo/generar.gd -- --todo       # todos
##     godot --headless --script art/codigo/generar.gd -- --ejemplos   # los de guía: solo las vistas
##
## Después: `validar.gd` y mirar cada vista (docs/ART.md).

const Hoja := preload("res://art/codigo/lib/hoja.gd")
const Assets := preload("res://art/codigo/lib/assets.gd")
const Vista := preload("res://art/codigo/lib/vista.gd")


func _init() -> void:
	quit(_generar(Array(OS.get_cmdline_user_args())))


func _generar(pedidos: Array) -> int:
	var ejemplos: bool = "--ejemplos" in pedidos
	var todos: Dictionary = Assets.ejemplos() if ejemplos else Assets.lista()
	if pedidos.is_empty():
		print("Uso: -- <asset>... | --todo | --ejemplos. Hay: %s" % ", ".join(todos.keys()))
		return 1
	for nombre: String in (todos.keys() if ejemplos or "--todo" in pedidos else pedidos):
		if not todos.has(nombre):
			printerr("No existe el asset «%s». Hay: %s" % [nombre, ", ".join(todos.keys())])
			return 1
		var guion: GDScript = load(todos[nombre])
		if guion == null or not guion.can_instantiate():
			printerr("%s no se puede cargar: corrige los errores de arriba" % todos[nombre])
			return 1
		var modelo: RefCounted = guion.new()
		for clave: String in modelo.hojas():
			var t := Time.get_ticks_msec()
			var r := Hoja.dibujar(modelo, clave)
			var error: String = r["error"]
			if error == "" and not ejemplos:
				error = Hoja.guardar(clave, r)
			if error != "":
				printerr(error)
				return 1
			print("%s: %.1f s" % [clave, (Time.get_ticks_msec() - t) / 1000.0])
			for ruta: String in Vista.guardar(clave, r["hoja"], r["mascara"], r["entrada"]):
				print("  míralo: %s" % ruta.trim_prefix("res://"))
	return 0
