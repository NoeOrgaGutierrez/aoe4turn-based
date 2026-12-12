class_name UserSettings
extends RefCounted
## Configuración de usuario (no forma parte de la partida; FR-022). Se guarda en `user://`.

const PATH := "user://settings.cfg"
const SECTION := "animation"


## Velocidad de animación guardada (`normal|fast|skip`); "normal" si no hay o no es válida.
static func load_speed(path: String = PATH) -> String:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return "normal"
	var s: String = String(cfg.get_value(SECTION, "speed", "normal"))
	return s if TurnAnimator.SPEEDS.has(s) else "normal"


static func save_speed(speed: String, path: String = PATH) -> bool:
	if not TurnAnimator.SPEEDS.has(speed):
		return false
	var cfg := ConfigFile.new()
	cfg.load(path) # conserva otras opciones si el archivo ya existía
	cfg.set_value(SECTION, "speed", speed)
	return cfg.save(path) == OK
