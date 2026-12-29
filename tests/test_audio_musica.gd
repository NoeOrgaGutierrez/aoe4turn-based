extends "res://tests/base_test.gd"
## Pruebas de la música de fondo (#229): cada pista se sintetiza entera y sin recortar, poco a poco, y la lista de
## reproducción no repite pista, deja hueco, se puede apagar y espera al primer clic.

const COMPASES := 2


func _decodificar(w: AudioStreamWAV) -> PackedFloat32Array:
	var d: PackedByteArray = w.data
	var b := PackedFloat32Array()
	b.resize(d.size() / 2)
	for i in b.size():
		b[i] = float(d.decode_s16(i * 2)) / 32768.0
	return b


func _sintetizar(pista: int, compases: int = COMPASES) -> AudioStreamWAV:
	var g := GeneradorMusica.new(pista, compases)
	g.avanzar(60_000_000)
	assert_true(g.listo(), "la pista %d se termina" % pista)
	return g.stream


func test_cada_pista_dura_lo_previsto_suena_y_no_recorta() -> void:
	var huellas: Array[int] = []
	for p in Musica.total():
		var w: AudioStreamWAV = _sintetizar(p)
		var b: PackedFloat32Array = _decodificar(w)
		var r: Dictionary = Sinte.analizar(b)
		assert_true(absf(r.duracion - Musica.duracion(p, COMPASES)) < 0.05, "%s: dura lo calculado" % Musica.nombre(p))
		assert_true(r.pico > 0.42 and r.pico <= GeneradorMusica.PICO + 0.01, "%s: pico %f en su nivel" % [Musica.nombre(p), r.pico])
		assert_eq(r.recortadas, 0, "%s: sin recortes" % Musica.nombre(p))
		assert_true(r.rms > 0.04 and r.rms < 0.2, "%s: ni silencio ni estruendo (rms %f)" % [Musica.nombre(p), r.rms])
		assert_true(absf(r.continua) < 0.005, "%s: sin desnivel de continua" % Musica.nombre(p))
		assert_true(absf(b[0]) < 0.01 and absf(b[b.size() - 1]) < 0.01, "%s: entra y sale con fundido" % Musica.nombre(p))
		huellas.append(hash(w.data))
	assert_true(huellas[0] != huellas[1] and huellas[1] != huellas[2] and huellas[0] != huellas[2], "las pistas son distintas")


func test_la_misma_pista_sale_siempre_igual() -> void:
	assert_eq(hash(_sintetizar(1).data), hash(_sintetizar(1).data), "la síntesis es determinista")


func test_la_sintesis_se_reparte_en_trozos_y_el_progreso_solo_sube() -> void:
	var g := GeneradorMusica.new(0, COMPASES)
	for i in 60:
		assert_true(not g.avanzar(1), "con un presupuesto mínimo no termina de golpe")
	assert_true(g.progreso() > 0.0 and g.progreso() < 1.0, "pero ya ha avanzado (%f)" % g.progreso())
	var previo: float = g.progreso()
	var vueltas: int = 0
	while not g.avanzar(1) and vueltas < 100000:
		assert_true(g.progreso() >= previo, "el progreso no retrocede")
		previo = g.progreso()
		vueltas += 1
	assert_true(g.listo() and g.stream != null, "al final está listo")
	assert_true(vueltas > 20, "hacen falta muchos trozos pequeños (%d), no uno grande" % vueltas)
	assert_eq(g.progreso(), 1.0, "progreso completo")


func test_elegir_siguiente_nunca_repite_ni_vuelve_a_la_anterior() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for actual in Musica.total():
		for anterior in range(-1, Musica.total()):
			for i in 20:
				var s: int = Musica.elegir_siguiente(actual, anterior, rng)
				assert_true(s != actual and s >= 0 and s < Musica.total(), "no repite la que suena")
				if anterior >= 0 and anterior != actual:
					assert_true(s != anterior, "ni la anterior (hay %d pistas)" % Musica.total())


## Avanza la lista hasta que arranque una pista (sintetiza al instante) y devuelve cuál; -1 si no arranca.
func _arrancar(l: ListaMusica, puede_sonar: bool = true) -> int:
	for i in 200:
		var p: int = l.actualizar(0.5, 60_000_000, puede_sonar)
		if p >= 0:
			return p
	return -1


func _lista() -> ListaMusica:
	var l := ListaMusica.new(11)
	l.compases = 1
	l.hueco_min = 2.0
	l.hueco_max = 2.0
	return l


func test_la_lista_encadena_pistas_distintas_con_hueco_y_prepara_la_siguiente() -> void:
	var l: ListaMusica = _lista()
	var primera: int = _arrancar(l)
	assert_true(primera >= 0 and l.sonando, "arranca una pista")
	assert_true(l.stream(primera) != null, "con su audio listo")
	l.actualizar(0.1, 60_000_000)
	assert_true(l.esta_lista(l.siguiente), "mientras suena ya está sintetizada la siguiente")
	assert_eq(l.actualizar(5.0, 1, true), -1, "sonando no arranca otra")
	var antes: int = primera
	var antepenultima: int = -1
	for i in 6:
		l.al_terminar()
		assert_eq(l.actualizar(1.0, 1), -1, "hueco de silencio: 1 s de 2")
		assert_eq(l.actualizar(0.5, 1), -1, "hueco de silencio: 1,5 s de 2")
		var siguiente: int = _arrancar(l)
		assert_true(siguiente >= 0 and siguiente != antes, "la siguiente es otra pista")
		assert_true(siguiente != antepenultima, "y no la que sonó antes")
		antepenultima = antes
		antes = siguiente


func test_apagar_la_musica_la_calla_y_encenderla_la_reanuda() -> void:
	var l: ListaMusica = _lista()
	_arrancar(l)
	l.fijar_activa(false)
	assert_true(not l.sonando, "apagada: ya no suena")
	for i in 50:
		assert_eq(l.actualizar(1.0, 60_000_000), -1, "apagada: no arranca nada")
	l.fijar_activa(true)
	assert_eq(l.actualizar(0.5, 60_000_000), -1, "al encender espera un momento")
	assert_true(_arrancar(l) >= 0, "y vuelve a sonar")


func test_en_la_web_sintetiza_antes_del_clic_pero_no_suena_hasta_el_clic() -> void:
	var l: ListaMusica = _lista()
	assert_eq(_arrancar(l, false), -1, "sin desbloquear no empieza")
	assert_true(l.esta_lista(l.siguiente), "pero la pista ya está sintetizada para cuando haga falta")
	assert_true(_arrancar(l, true) >= 0, "tras el primer clic empieza enseguida")


func test_el_hub_mueve_la_musica_y_el_conmutador_la_calla() -> void:
	var hub := AudioHub.new()
	hub.preparar()
	hub.lista.compases = 1
	var pista: int = -1
	for i in 3000:
		hub.mover_musica(0.05)
		pista = hub.pista_actual()
		if pista >= 0:
			break
	assert_true(pista >= 0 and hub.lista.sonando, "el hub arranca una pista (con presupuesto por fotograma)")
	hub.aplicar_opciones({"volume": 0.8, "sfx_volume": 0.9, "music_volume": 0.6, "music_on": false})
	assert_true(not hub.lista.sonando and not hub.lista.activa, "music_on = false apaga la lista")
	hub.mover_musica(1.0)
	assert_true(not hub.lista.sonando, "y no vuelve a arrancar sola")
	hub.aplicar_opciones({"volume": 0.8, "sfx_volume": 0.9, "music_volume": 0.6, "music_on": true})
	assert_true(hub.lista.activa, "music_on = true la enciende")
	hub.free()


func test_las_canciones_subidas_van_por_civilizacion_y_si_no_hay_suenan_las_generales() -> void:
	var m := MusicaSubida.new()
	m.leer_lista('{"rus": ["rus/a.mp3", "rus/b.mp3"], "general": ["general/g.mp3"], "china": []}')
	assert_eq(m.elegir(), "general/g.mp3", "en el menú, las generales")
	m.civ = "china"
	assert_eq(m.elegir(), "general/g.mp3", "una civilización sin canciones usa las generales")
	m.civ = "rus"
	for i in 10:
		var antes: String = m.actual
		m.actual = m.elegir()
		assert_true(m.actual.begins_with("rus/") and m.actual != antes, "las suyas, sin repetir la última")
	m.leer_lista("[]")
	assert_eq(m.elegir(), "", "una lista rota no da canciones")
	assert_true(not m.mover(0.1, true, 1.0), "y entonces suena la música sintetizada")


func test_el_nombre_del_archivo_dice_en_que_era_suena() -> void:
	var m := MusicaSubida.new()
	m.civ = "rus"
	m.leer_lista(JSON.stringify({"rus": ["rus/Marcha%20Era%201.mp3?v=1", "rus/EDAD3-4_nieve.mp3?v=2", "rus/primavera2.mp3"]}))
	assert_eq(m.disponibles(), ["rus/Marcha%20Era%201.mp3?v=1"], "era 1: la suya")
	m.era = 4
	assert_eq(m.disponibles(), ["rus/EDAD3-4_nieve.mp3?v=2"], "era 4: entra en el tramo 3-4")
	m.era = 2
	assert_eq(m.disponibles(), ["rus/primavera2.mp3"], "era 2: la que no lleva era («primavera2» no cuenta)")
	m.leer_lista('{"rus": ["rus/era1.mp3", "rus/era3.mp3", "rus/era6.mp3"]}')
	m.era = 5
	assert_eq(m.disponibles(), ["rus/era3.mp3"], "si solo hay de otras eras, la anterior más cercana")


func test_la_situacion_elige_entre_calma_y_lucha() -> void:
	var m := MusicaSubida.new()
	m.civ = "rus"
	m.leer_lista('{"rus": ["rus/era1%20calma.mp3", "rus/Lucha_era1.mp3", "rus/era2-calma.mp3", "rus/era4%20lucha.mp3", "rus/era4.mp3"]}')
	assert_eq(m.disponibles(), ["rus/era1%20calma.mp3"], "era 1 en calma")
	m.lucha = true
	assert_eq(m.disponibles(), ["rus/Lucha_era1.mp3"], "era 1 luchando")
	m.era = 2
	assert_eq(m.disponibles(), ["rus/Lucha_era1.mp3"], "sin lucha de la era 2, la de la anterior antes que la de calma")
	m.era = 4
	assert_eq(m.disponibles(), ["rus/era4%20lucha.mp3"], "la que dice lucha antes que la que no dice nada")
	m.lucha = false
	assert_eq(m.disponibles(), ["rus/era4.mp3"], "en calma, la de la era sin situación")


func test_hay_lucha_con_golpes_propios_o_el_rival_a_la_vista() -> void:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.new_game(7, "normal")
	var mia: Unit = s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == "player")[0]
	var suya: Unit = s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == "rival")[0]
	var sit := Situacion.new()
	assert_true(not sit.en_lucha(s.state, s.data, "player"), "al empezar hay calma")
	sit.apuntar([{"type": "attacked", "attacker_id": suya.id, "victim_id": suya.id}], s.state, "player")
	assert_true(not sit.en_lucha(s.state, s.data, "player"), "los combates de otros no cuentan")
	sit.apuntar([{"type": "attacked", "attacker_id": suya.id, "victim_id": 9999},
		{"type": "died", "victim_id": 9999, "owner": "player"}], s.state, "player")
	assert_true(sit.en_lucha(s.state, s.data, "player"), "un golpe a una tropa propia que cae")
	s.state.turn += 1
	assert_true(sit.en_lucha(s.state, s.data, "player"), "dura el turno siguiente")
	s.state.turn += 1
	assert_true(not sit.en_lucha(s.state, s.data, "player"), "y luego vuelve la calma")
	var soldado := Unit.create(9000, "spearman", mia.pos + Vector2i(3, 0), s.data)
	soldado.owner = "rival"
	s.state.units[soldado.id] = soldado
	assert_true(sit.en_lucha(s.state, s.data, "player"), "una tropa del rival a la vista y cerca")
	soldado.pos = suya.pos
	assert_true(not sit.en_lucha(s.state, s.data, "player"), "lejos y sin verla, no")
