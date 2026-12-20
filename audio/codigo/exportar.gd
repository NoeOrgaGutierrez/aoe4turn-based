extends SceneTree
## Exporta los sonidos del banco a `.audio/` (carpeta fuera del repositorio) para escucharlos o abrirlos en un editor,
## y los analiza numéricamente (duración, pico, RMS, recortes, continua). Dibuja además la forma de onda en un PNG para
## revisarla a la vista. Uso:
##   godot --headless --path . --script audio/codigo/exportar.gd -- [nombre ...]
## Sin nombres exporta todos. Termina con código 1 si algún sonido es silencio, recorta, dura demasiado o no existe.

const SALIDA := ".audio"
const ANCHO := 900
const ALTO := 120


func _init() -> void:
	var nombres: Array[StringName] = []
	for a: String in OS.get_cmdline_user_args():
		nombres.append(StringName(a))
	if nombres.is_empty():
		nombres = Sonidos.todos()
	DirAccess.make_dir_recursive_absolute(SALIDA)
	var fallos: int = 0
	print("%-26s %6s %6s %6s %7s %7s" % ["sonido", "seg", "pico", "rms", "recort", "contin"])
	for n in nombres:
		var b: PackedFloat32Array = BancoSonidos.buffer(n)
		if b.is_empty():
			print("%-26s NO EXISTE" % n)
			fallos += 1
			continue
		var r: Dictionary = Sinte.analizar(b)
		var aviso: String = ""
		if r.pico < 0.5 or r.rms < 0.01:
			aviso += " [SILENCIO]"
		if r.recortadas > 0:
			aviso += " [RECORTA]"
		if r.duracion > 4.5:
			aviso += " [LARGO]"
		if absf(r.continua) > 0.01:
			aviso += " [CONTINUA]"
		if aviso != "":
			fallos += 1
		print("%-26s %6.2f %6.3f %6.3f %7d %7.4f%s" % [n, r.duracion, r.pico, r.rms, r.recortadas, r.continua, aviso])
		BancoSonidos.obtener(n).save_to_wav("%s/%s.wav" % [SALIDA, n])
		_dibujar_onda(b).save_png("%s/%s.png" % [SALIDA, n])
	print("Exportados a %s: %d sonidos, %d con problemas." % [SALIDA, nombres.size(), fallos])
	quit(1 if fallos > 0 else 0)


## Forma de onda (mínimo y máximo por columna) sobre fondo oscuro.
func _dibujar_onda(b: PackedFloat32Array) -> Image:
	var img := Image.create(ANCHO, ALTO, false, Image.FORMAT_RGB8)
	img.fill(Color(0.1, 0.1, 0.13))
	var mitad: int = ALTO / 2
	for x in ANCHO:
		img.set_pixel(x, mitad, Color(0.25, 0.25, 0.3))
	for x in ANCHO:
		var i0: int = x * b.size() / ANCHO
		var i1: int = maxi((x + 1) * b.size() / ANCHO, i0 + 1)
		var lo: float = 0.0
		var hi: float = 0.0
		for i in range(i0, mini(i1, b.size())):
			lo = minf(lo, b[i])
			hi = maxf(hi, b[i])
		for y in range(mitad - int(hi * (mitad - 2)), mitad - int(lo * (mitad - 2)) + 1):
			img.set_pixel(x, clampi(y, 0, ALTO - 1), Color(0.4, 0.8, 1.0))
	return img
