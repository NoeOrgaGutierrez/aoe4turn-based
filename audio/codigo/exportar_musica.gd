extends SceneTree
## Sintetiza las pistas de música a `.audio/musica_<n>.wav` (carpeta fuera del repositorio) y las analiza: tiempo de
## síntesis, duración, pico, RMS, recortes, desnivel de continua y energía por segundo (para ver que no hay huecos ni
## picos). Dibuja la envolvente en un PNG. Uso:
##   godot --headless --path . --script audio/codigo/exportar_musica.gd -- [compases]
## Termina con código 1 si alguna pista recorta, es silencio o tiene continua.

const SALIDA := ".audio"
const ANCHO := 900
const ALTO := 120


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var compases: int = int(args[0]) if args.size() > 0 else 0
	DirAccess.make_dir_recursive_absolute(SALIDA)
	var fallos: int = 0
	print("%-24s %7s %6s %6s %6s %7s %7s %8s %8s" % ["pista", "seg", "pico", "rms", "recort", "contin", "min_s", "gen_ms", "paso_max"])
	for p in Musica.total():
		var g := GeneradorMusica.new(p, compases)
		var t0: int = Time.get_ticks_usec()
		var pasos: int = 0
		var paso_max: int = 0
		while not g.listo():
			var t1: int = Time.get_ticks_usec()
			g.avanzar(1)
			paso_max = maxi(paso_max, Time.get_ticks_usec() - t1)
			pasos += 1
		var total_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		var b: PackedFloat32Array = _decodificar(g.stream)
		var r: Dictionary = Sinte.analizar(b)
		# Energía (RMS) de cada segundo, para detectar huecos de silencio dentro de la pista.
		var rms_min: float = 1.0
		var seg: int = int(Sinte.RATE)
		var perfil: String = ""
		for s in range(0, int(r.duracion)):
			var suma: float = 0.0
			for i in range(s * seg, (s + 1) * seg):
				suma += b[i] * b[i]
			var rms_s: float = sqrt(suma / float(seg))
			perfil += "%d " % int(rms_s * 100.0)
			if s >= 1 and s < int(r.duracion) - 4:
				rms_min = minf(rms_min, rms_s)
		print("  rms/s x100: ", perfil)
		var aviso: String = ""
		if r.recortadas > 0:
			aviso += " [RECORTA]"
		if r.pico < 0.3 or r.rms < 0.03:
			aviso += " [SILENCIO]"
		if absf(r.continua) > 0.005:
			aviso += " [CONTINUA]"
		if rms_min < 0.01:
			aviso += " [HUECO]"
		if aviso != "":
			fallos += 1
		print("%-24s %7.2f %6.3f %6.3f %6d %7.4f %7.3f %8.0f %7.1fms%s" % [Musica.nombre(p), r.duracion, r.pico, r.rms,
			r.recortadas, r.continua, rms_min, total_ms, float(paso_max) / 1000.0, aviso])
		g.stream.save_to_wav("%s/musica_%d.wav" % [SALIDA, p])
		_dibujar_envolvente(b).save_png("%s/musica_%d.png" % [SALIDA, p])
	quit(1 if fallos > 0 else 0)


static func _decodificar(w: AudioStreamWAV) -> PackedFloat32Array:
	var d: PackedByteArray = w.data
	var b := PackedFloat32Array()
	b.resize(d.size() / 2)
	for i in b.size():
		b[i] = float(d.decode_s16(i * 2)) / 32768.0
	return b


func _dibujar_envolvente(b: PackedFloat32Array) -> Image:
	var img := Image.create(ANCHO, ALTO, false, Image.FORMAT_RGB8)
	img.fill(Color(0.1, 0.1, 0.13))
	var mitad: int = ALTO / 2
	for x in ANCHO:
		var i0: int = x * b.size() / ANCHO
		var i1: int = maxi((x + 1) * b.size() / ANCHO, i0 + 1)
		var lo: float = 0.0
		var hi: float = 0.0
		for i in range(i0, mini(i1, b.size())):
			lo = minf(lo, b[i])
			hi = maxf(hi, b[i])
		for y in range(mitad - int(hi * (mitad - 2) * 2.0), mitad - int(lo * (mitad - 2) * 2.0) + 1):
			img.set_pixel(x, clampi(y, 0, ALTO - 1), Color(0.5, 0.9, 0.6))
	return img
