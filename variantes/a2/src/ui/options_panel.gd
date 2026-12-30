class_name OptionsPanel
extends MenuLayer
## Opciones básicas (#225, #229): volúmenes (general, efectos y música), música de fondo y velocidad de la animación.
## Se guardan aparte de las partidas (`user://opciones.cfg`).

signal changed(options: Dictionary)

const SPEED_NAMES := {"normal": "Normal", "fast": "Rápida", "skip": "Sin animación"}

var options: Dictionary
var _speed_buttons: Dictionary = {}
var _music_button: Button
var _camera_button: Button


func _init() -> void:
	super._init("Opciones", 0.7, 340.0)
	options = SaveManager.load_options()
	var vol_label := add_label("Volumen general: %d %%" % roundi(float(options["volume"]) * 100.0))
	var slider := HSlider.new()
	slider.name = "VolumeSlider"
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = float(options["volume"])
	slider.value_changed.connect(func(v: float) -> void:
		options["volume"] = v
		vol_label.text = "Volumen general: %d %%" % roundi(v * 100.0)
		_apply())
	box.add_child(slider)
	_add_volume("SfxSlider", "Efectos", "sfx_volume")
	_add_volume("MusicSlider", "Música", "music_volume")
	_music_button = add_button("", func() -> void: _set_music(not bool(options["music_on"])))
	_music_button.name = "MusicToggle"
	_set_music(bool(options["music_on"]), false)
	add_label("Velocidad de la animación del turno")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for sp: String in TurnAnimator.SPEEDS:
		var b := add_button(String(SPEED_NAMES.get(sp, sp)), func() -> void: _set_speed(sp), row)
		b.name = sp.capitalize() + "Button"
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_speed_buttons[sp] = b
	_set_speed(String(options["anim_speed"]))
	_camera_button = add_button("", func() -> void: _set_camera(not bool(options["guided_camera"])))
	_camera_button.name = "CameraToggle"
	_set_camera(bool(options["guided_camera"]), false)
	add_label(MusicaSubida.CREDITO).name = "MusicCredit"
	var lista := LinkButton.new()
	lista.name = "MusicCreditLink"
	lista.text = "Ver la lista de canciones"
	lista.uri = MusicaSubida.LISTA_CREDITOS
	lista.add_theme_font_size_override("font_size", 12)
	box.add_child(lista)
	var back := add_button("Cerrar", func() -> void: closed.emit())
	back.grab_focus.call_deferred()


func _set_speed(sp: String) -> void:
	options["anim_speed"] = sp
	for k: String in _speed_buttons:
		(_speed_buttons[k] as Button).button_pressed = k == sp
	_apply()


## Deslizador de volumen 0..1 de `options[clave]` con su etiqueta.
func _add_volume(nombre: String, texto: String, clave: String) -> void:
	var label := add_label("%s: %d %%" % [texto, roundi(float(options[clave]) * 100.0)])
	var s := HSlider.new()
	s.name = nombre
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(options[clave])
	s.value_changed.connect(func(v: float) -> void:
		options[clave] = v
		label.text = "%s: %d %%" % [texto, roundi(v * 100.0)]
		_apply())
	box.add_child(s)


func _set_music(on: bool, aplicar: bool = true) -> void:
	options["music_on"] = on
	_music_button.text = "Música de fondo: " + ("sí" if on else "no")
	if aplicar:
		_apply()


func _set_camera(on: bool, aplicar: bool = true) -> void:
	options["guided_camera"] = on
	_camera_button.text = "La cámara enseña el turno: " + ("sí" if on else "no")
	if aplicar:
		_apply()


func _apply() -> void:
	SaveManager.save_options(options)
	SaveManager.apply_volume(float(options["volume"]))
	AudioHub.aplicar(options)
	changed.emit(options)
