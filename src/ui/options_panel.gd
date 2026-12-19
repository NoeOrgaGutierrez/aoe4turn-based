class_name OptionsPanel
extends MenuLayer
## Opciones básicas (#225): volumen y velocidad de la animación. Se guardan aparte de las partidas (`user://opciones.cfg`).

signal changed(options: Dictionary)

const SPEED_NAMES := {"normal": "Normal", "fast": "Rápida", "skip": "Sin animación"}

var options: Dictionary
var _speed_buttons: Dictionary = {}


func _init() -> void:
	super._init("Opciones", 0.7, 340.0)
	options = SaveManager.load_options()
	var vol_label := add_label("Volumen: %d %%" % roundi(float(options["volume"]) * 100.0))
	var slider := HSlider.new()
	slider.name = "VolumeSlider"
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = float(options["volume"])
	slider.value_changed.connect(func(v: float) -> void:
		options["volume"] = v
		vol_label.text = "Volumen: %d %%" % roundi(v * 100.0)
		_apply())
	box.add_child(slider)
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
	var back := add_button("Cerrar", func() -> void: closed.emit())
	back.grab_focus.call_deferred()


func _set_speed(sp: String) -> void:
	options["anim_speed"] = sp
	for k: String in _speed_buttons:
		(_speed_buttons[k] as Button).button_pressed = k == sp
	_apply()


func _apply() -> void:
	SaveManager.save_options(options)
	SaveManager.apply_volume(float(options["volume"]))
	changed.emit(options)
