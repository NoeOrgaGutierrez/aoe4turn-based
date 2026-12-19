extends "res://tests/base_test.gd"
## Opciones de audio (#229): los volúmenes y el conmutador de música se guardan entre partidas y el panel los cambia.

const PRUEBA := "user://prueba_opciones_audio.cfg"


func test_los_ajustes_de_audio_se_guardan_y_se_cargan() -> void:
	DirAccess.remove_absolute(PRUEBA)
	var por_defecto: Dictionary = SaveManager.load_options(PRUEBA)
	assert_eq(por_defecto.sfx_volume, 0.9, "sin archivo: efectos por defecto")
	assert_eq(por_defecto.music_volume, 0.6, "sin archivo: música por defecto")
	assert_eq(por_defecto.music_on, true, "sin archivo: música encendida")
	SaveManager.save_options({"volume": 0.35, "sfx_volume": 0.15, "music_volume": 0.95, "music_on": false,
		"anim_speed": "fast"}, PRUEBA)
	var o: Dictionary = SaveManager.load_options(PRUEBA)
	assert_eq(o.volume, 0.35, "volumen general")
	assert_eq(o.sfx_volume, 0.15, "volumen de efectos")
	assert_eq(o.music_volume, 0.95, "volumen de música")
	assert_eq(o.music_on, false, "música apagada")
	assert_eq(o.anim_speed, "fast", "y lo que ya se guardaba sigue")
	SaveManager.save_options({"volume": 7.0, "sfx_volume": -2.0, "music_volume": 3.0}, PRUEBA)
	o = SaveManager.load_options(PRUEBA)
	assert_true(o.volume == 1.0 and o.sfx_volume == 0.0 and o.music_volume == 1.0, "los volúmenes se limitan a 0..1")
	DirAccess.remove_absolute(PRUEBA)


## Arrastra un deslizador del panel. Fuera del árbol `value` no emite `value_changed`, así que se emite a mano.
func _mover(panel: OptionsPanel, nombre: String, valor: float) -> void:
	var s: HSlider = panel.find_child(nombre, true, false) as HSlider
	s.set_value_no_signal(valor)
	s.value_changed.emit(valor)


## Archivo de opciones real del jugador: se guarda y se repone para que la prueba no lo pise.
func _copia_de_las_opciones_reales() -> Variant:
	if not FileAccess.file_exists(SaveManager.OPTIONS_PATH):
		return null
	return FileAccess.get_file_as_bytes(SaveManager.OPTIONS_PATH)


func _reponer(copia: Variant) -> void:
	if copia == null:
		DirAccess.remove_absolute(SaveManager.OPTIONS_PATH)
		return
	var f := FileAccess.open(SaveManager.OPTIONS_PATH, FileAccess.WRITE)
	f.store_buffer(copia)
	f.close()


func test_el_panel_de_opciones_cambia_y_guarda_los_tres_volumenes_y_la_musica() -> void:
	var copia: Variant = _copia_de_las_opciones_reales()
	var volumen_master: float = AudioServer.get_bus_volume_db(0)
	var panel := OptionsPanel.new()
	for nombre in ["VolumeSlider", "SfxSlider", "MusicSlider"]:
		assert_true(panel.find_child(nombre, true, false) is HSlider, "hay deslizador %s" % nombre)
	var toggle: Button = panel.find_child("MusicToggle", true, false) as Button
	assert_true(toggle != null, "hay conmutador de música")
	_mover(panel, "SfxSlider", 0.3)
	_mover(panel, "MusicSlider", 0.45)
	_mover(panel, "VolumeSlider", 0.65)
	var antes: bool = bool(panel.options.music_on)
	toggle.pressed.emit()
	var guardadas: Dictionary = SaveManager.load_options()
	assert_true(absf(float(guardadas.sfx_volume) - 0.3) < 0.001, "efectos guardados")
	assert_true(absf(float(guardadas.music_volume) - 0.45) < 0.001, "música guardada")
	assert_true(absf(float(guardadas.volume) - 0.65) < 0.001, "general guardado")
	assert_eq(guardadas.music_on, not antes, "el conmutador invierte la música y se guarda")
	assert_true(toggle.text.ends_with("sí" if not antes else "no"), "y el botón lo dice")
	panel.free()
	_reponer(copia)
	AudioServer.set_bus_volume_db(0, volumen_master)


func test_el_panel_avisa_al_hub_y_los_buses_siguen_a_los_deslizadores() -> void:
	var copia: Variant = _copia_de_las_opciones_reales()
	var volumen_master: float = AudioServer.get_bus_volume_db(0)
	var hub := AudioHub.new()
	hub.preparar()
	AudioHub.instancia = hub
	var panel := OptionsPanel.new()
	_mover(panel, "SfxSlider", 0.5)
	_mover(panel, "MusicSlider", 0.0)
	assert_true(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioHub.BUS_EFECTOS)) - linear_to_db(0.5)) < 0.01,
		"el bus de efectos sigue al deslizador")
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioHub.BUS_MUSICA)), "música a 0: bus silenciado")
	panel.free()
	AudioHub.instancia = null
	hub.free()
	_reponer(copia)
	AudioServer.set_bus_volume_db(0, volumen_master)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioHub.BUS_MUSICA), false)
