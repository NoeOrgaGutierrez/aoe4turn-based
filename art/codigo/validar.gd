extends SceneTree
## Comprueba las hojas dibujadas por código (todas, o las que se nombren) y la librería con sus ejemplos.
## Corre en la CI.
##
##     godot --headless --script art/codigo/validar.gd -- [asset]...

const Validacion := preload("res://art/codigo/lib/validacion.gd")
const Assets := preload("res://art/codigo/lib/assets.gd")
const Hoja := preload("res://art/codigo/lib/hoja.gd")


func _init() -> void:
	quit(_validar(OS.get_cmdline_user_args()))


func _validar(pedidos: PackedStringArray) -> int:
	var todos := Assets.lista()
	var fallos: Array[String] = []
	for nombre in pedidos:
		if not todos.has(nombre):
			printerr("No existe el asset «%s»" % nombre)
			return 1
	for nombre: String in todos:
		if pedidos.is_empty() or nombre in pedidos:
			fallos.append_array(Validacion.asset(load(todos[nombre]).new()))
	if pedidos.is_empty():
		var ejemplos := Assets.ejemplos()
		for nombre: String in ejemplos:
			fallos.append_array(_ejemplo(load(ejemplos[nombre]).new()))
	for f in fallos:
		printerr("FALLO  %s" % f)
	print("Arte por código: %d fallos" % fallos.size())
	return 1 if fallos.size() > 0 else 0


func _ejemplo(modelo: RefCounted) -> Array[String]:
	var fallos: Array[String] = []
	for clave: String in modelo.hojas():
		var r := Hoja.dibujar(modelo, clave)
		if r["error"] != "":
			fallos.append(r["error"])
			continue
		var figura: bool = modelo.hojas()[clave].has("piezas")
		for f in Validacion.hoja(r["hoja"], r["mascara"], r["entrada"], figura):
			fallos.append("%s: %s" % [clave, f])
		if Hoja.dibujar(modelo, clave)["hoja"].get_data() != r["hoja"].get_data():
			fallos.append("%s: dos dibujos seguidos no salen iguales" % clave)
	return fallos
