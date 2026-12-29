extends "res://tests/base_test.gd"
## Pruebas del AudioHub (#229): buses por código, anti-saturación, volumen por distancia, primer clic y que sin
## pantalla (--headless) todo funciona sin fallar.


## Un hub nuevo, preparado pero sin árbol de escena (el runner de tests no tiene uno): la lógica es la misma, solo que
## los reproductores no llegan a sonar.
func _hub() -> AudioHub:
	var hub := AudioHub.new()
	hub.preparar()
	return hub


func _quitar(hub: AudioHub) -> void:
	hub.free()


func test_crea_los_buses_efectos_y_musica_colgando_de_master() -> void:
	AudioHub.asegurar_buses()
	AudioHub.asegurar_buses() # idempotente
	for nombre: String in [AudioHub.BUS_EFECTOS, AudioHub.BUS_MUSICA]:
		var i: int = AudioServer.get_bus_index(nombre)
		assert_true(i > 0, "existe el bus %s" % nombre)
		assert_eq(AudioServer.get_bus_send(i), &"Master", "el bus %s cuelga de Master" % nombre)
	var n: int = 0
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == AudioHub.BUS_EFECTOS:
			n += 1
	assert_eq(n, 1, "el bus Efectos no se duplica")


func test_atenuacion_por_distancia_baja_hasta_el_silencio() -> void:
	assert_eq(AudioHub.atenuacion_db(0.0, 500.0), 0.0, "en el centro suena entero")
	assert_eq(AudioHub.atenuacion_db(500.0, 500.0), AudioHub.DB_EN_BORDE, "en la esquina de la pantalla baja a DB_EN_BORDE")
	var previo: float = 1.0
	for d in range(0, 1000, 50):
		var a: float = AudioHub.atenuacion_db(float(d), 500.0)
		assert_true(a <= previo, "la atenuación nunca sube con la distancia (d=%d)" % d)
		previo = a
	assert_true(AudioHub.atenuacion_db(500.0 * AudioHub.FIN_AUDIBLE, 500.0) <= AudioHub.DB_SILENCIO,
		"lejos de la pantalla ya no se oye")
	assert_eq(AudioHub.atenuacion_db(9999.0, 0.0), 0.0, "sin cámara no atenúa")


func test_un_sonido_fuera_de_pantalla_se_descarta_y_uno_cercano_suena() -> void:
	var hub: AudioHub = _hub()
	hub.fijar_oyente(Vector2(1000, 1000), 600.0)
	assert_true(not hub.sonar(Sonidos.TRABAJO_TALAR, Vector2(1000 + 3000, 1000)), "lejísimos: no suena")
	assert_eq(hub.sonando(), 0, "no ocupa ninguna ranura")
	assert_true(hub.sonar(Sonidos.TRABAJO_TALAR, Vector2(1100, 1000)), "cerca: suena")
	assert_eq(hub.sonando(Sonidos.TRABAJO_TALAR), 1, "ocupa una ranura")
	assert_true(hub.sonar(Sonidos.AVISO_ATAQUE), "un aviso sin posición suena aunque la cámara esté lejos")
	_quitar(hub)


func test_anti_saturacion_limita_voces_y_arranques_por_fotograma() -> void:
	var hub: AudioHub = _hub()
	var empezaron: int = 0
	for i in 40:
		if hub.sonar(Sonidos.TRABAJO_TALAR):
			empezaron += 1
	assert_true(empezaron <= int(Sonidos.datos(Sonidos.TRABAJO_TALAR).voces),
		"40 talas a la vez: no más de las voces del sonido (%d)" % empezaron)
	assert_true(empezaron >= 1, "pero alguna sí suena")
	# Muchos sonidos distintos en el mismo fotograma: tope por fotograma.
	var distintos: int = 0
	for n in [Sonidos.TRABAJO_PICAR_PIEDRA, Sonidos.TRABAJO_PICAR_ORO, Sonidos.TRABAJO_BAYAS,
			Sonidos.TRABAJO_CULTIVAR, Sonidos.TRABAJO_CONSTRUIR, Sonidos.COMBATE_ESPADA, Sonidos.COMBATE_GARROTE,
			Sonidos.COMBATE_FLECHA, Sonidos.COMBATE_MUERTE]:
		if hub.sonar(n):
			distintos += 1
	assert_true(distintos + empezaron <= Limitador.new().max_inicios_fotograma,
		"no empiezan más sonidos por fotograma que el tope (%d)" % (distintos + empezaron))
	_quitar(hub)


func test_un_nombre_desconocido_no_falla() -> void:
	var hub: AudioHub = _hub()
	assert_true(not hub.sonar(&"no_existe"), "un sonido que no existe se ignora")
	_quitar(hub)
	AudioHub.instancia = null
	assert_true(not AudioHub.reproducir(Sonidos.UI_CLIC), "sin AudioHub instalado no pasa nada")


func test_en_la_web_no_suena_hasta_el_primer_clic() -> void:
	var hub: AudioHub = _hub()
	hub.desbloqueado = false
	assert_true(not hub.sonar(Sonidos.AVISO_VICTORIA), "antes del primer clic se descarta")
	var clic := InputEventMouseButton.new()
	clic.pressed = true
	hub._input(clic)
	assert_true(hub.desbloqueado, "el primer clic lo desbloquea")
	assert_true(hub.sonar(Sonidos.AVISO_VICTORIA), "y desde entonces suena")
	_quitar(hub)


func test_los_botones_nuevos_suenan_solos() -> void:
	var hub: AudioHub = _hub()
	var b := Button.new()
	hub._al_entrar_nodo(b) # el hub lo llama solo con cada nodo que entra en el árbol
	assert_true(b.has_meta(&"audio_hub"), "el hub engancha el botón")
	hub._al_entrar_nodo(b)
	b.pressed.emit()
	assert_eq(hub.sonando(Sonidos.UI_CLIC), 1, "pulsar un botón hace un solo clic de la interfaz")
	b.free()
	_quitar(hub)


func test_una_orden_de_grupo_da_una_respuesta_de_la_primera_unidad_viva() -> void:
	var state := GameState.new()
	var aldeano_muerto := Unit.new()
	aldeano_muerto.kind = "villager"
	aldeano_muerto.dead = true
	state.units[1] = aldeano_muerto
	var explorador := Unit.new()
	explorador.kind = "scout"
	state.units[2] = explorador
	var seleccion: Array[int] = [1, 2]
	assert_eq(Enganches.sonido_de_orden_para_seleccion(seleccion, state), Sonidos.ORDEN_EXPLORADOR,
		"responde el primer miembro vivo")


func test_las_opciones_ajustan_los_buses() -> void:
	var hub: AudioHub = _hub()
	hub.aplicar_opciones({"volume": 0.5, "sfx_volume": 0.25, "music_volume": 0.0})
	var efectos: int = AudioServer.get_bus_index(AudioHub.BUS_EFECTOS)
	var musica: int = AudioServer.get_bus_index(AudioHub.BUS_MUSICA)
	assert_true(absf(AudioServer.get_bus_volume_db(efectos) - linear_to_db(0.25)) < 0.01, "volumen de efectos")
	assert_true(AudioServer.is_bus_mute(musica), "música a 0 = bus silenciado")
	assert_true(absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.01, "volumen general en Master")
	hub.aplicar_opciones({"volume": 0.8, "sfx_volume": 0.9, "music_volume": 0.6})
	assert_true(not AudioServer.is_bus_mute(musica), "al subir la música se oye otra vez")
	_quitar(hub)


func test_todos_los_sonidos_tienen_su_grabacion() -> void:
	for n in Sonidos.todos():
		var lista: Array[AudioStream] = BancoSonidos.variantes(n)
		assert_true(not lista.is_empty(), "%s tiene archivo" % n)
		for a in lista:
			assert_true(a.get_length() > 0.005 and a.get_length() < 4.5, "%s dura lo razonable" % n)
	var talas: Dictionary = {}
	for i in 6:
		talas[BancoSonidos.obtener(Sonidos.TRABAJO_TALAR)] = true
	assert_true(talas.size() > 1, "los golpes repetidos van cambiando")
