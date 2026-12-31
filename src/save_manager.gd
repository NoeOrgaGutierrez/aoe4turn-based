class_name SaveManager
extends RefCounted
## Guardado de partidas en disco (#225), sin interfaz. Cada ranura es un JSON en `user://saves/` (en la web `user://`
## persiste en IndexedDB). El archivo es un envoltorio {name, time, turn, state}; `state` es `GameState.to_dict()`.
## Ranuras: 1..MANUAL_SLOTS manuales y AUTO_SLOT (0) para el autoguardado de cada turno.

const AUTO_SLOT := 0
const MANUAL_SLOTS := 5
const OPTIONS_PATH := "user://opciones.cfg"

## Carpeta de guardados (los tests la cambian a una temporal).
static var dir: String = "user://saves"
## Ranura a cargar al recargar la escena (desde la pausa); -1 = ninguna. Lo lee `main.gd`.
static var pending_load: int = -1
## Al volver al menú desde la pantalla final, abrir directamente «Nueva partida».
static var pending_new_game: bool = false


static func slots() -> Array[int]:
	var out: Array[int] = [AUTO_SLOT]
	for i in range(1, MANUAL_SLOTS + 1):
		out.append(i)
	return out


static func path_of(slot: int) -> String:
	return "%s/slot%d.json" % [dir, slot]


static func is_valid_slot(slot: int) -> bool:
	return slot >= AUTO_SLOT and slot <= MANUAL_SLOTS


## Nombre por defecto de una ranura manual.
static func default_name(state: GameState) -> String:
	return "Partida · Turno %d" % state.turn if state.rts == null else "Tiempo real · " + clock(state)


## Lo que lleva jugado una partida en tiempo real, «12:34».
static func clock(state: GameState) -> String:
	var s: int = int(state.rts.seconds(state.rts.tick))
	return "%d:%02d" % [s / 60, s % 60]


## Resumen de la ranura: {status: "empty"|"ok"|"incompatible", name, time, turn}. Nunca lanza errores.
static func slot_info(slot: int) -> Dictionary:
	var info: Dictionary = {"status": "empty", "name": "", "time": 0, "turn": 0}
	if not is_valid_slot(slot) or not FileAccess.file_exists(path_of(slot)):
		return info
	info["status"] = "incompatible"
	var env: Dictionary = _read(slot)
	if env.is_empty():
		return info
	info["name"] = String(env.get("name", ""))
	info["time"] = int(env.get("time", 0))
	info["turn"] = int(env.get("turn", 0))
	if env.has("clock"):
		info["clock"] = String(env["clock"])
	info["status"] = "ok"
	return info


## Guarda `state` en la ranura. `time` = fecha unix (por defecto, ahora). Devuelve si se pudo escribir.
static func save(slot: int, state: GameState, slot_name: String = "", time: int = -1,
		ui_state: Dictionary = {}) -> bool:
	if not is_valid_slot(slot) or state == null:
		return false
	DirAccess.make_dir_recursive_absolute(dir)
	var env: Dictionary = {
		"name": slot_name if slot_name != "" else default_name(state),
		"time": time if time >= 0 else int(Time.get_unix_time_from_system()),
		"turn": state.turn,
		"state": state.to_dict(),
	}
	if state.rts != null:
		env["clock"] = clock(state)
	if not ui_state.is_empty():
		env["ui_state"] = ui_state.duplicate(true)
	var f: FileAccess = FileAccess.open(path_of(slot), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(env))
	f.close()
	return true


## Autoguardado en su ranura propia; no pisa las manuales.
static func autosave(state: GameState, ui_state: Dictionary = {}) -> bool:
	return save(AUTO_SLOT, state, "Autoguardado", -1, ui_state)


## Carga la ranura: {ok, state, ui_state, reason}. `reason`: "empty" o "incompatible" (ilegible o de otra versión).
static func load_slot(slot: int, data: GameData = null) -> Dictionary:
	var info: Dictionary = slot_info(slot)
	if info["status"] == "empty":
		return {"ok": false, "state": null, "ui_state": {}, "reason": "empty"}
	if info["status"] != "ok":
		return {"ok": false, "state": null, "ui_state": {}, "reason": "incompatible"}
	var env: Dictionary = _read(slot)
	var state: GameState = GameState.from_dict(env["state"], data)
	if state == null:
		return {"ok": false, "state": null, "ui_state": {}, "reason": "incompatible"}
	var ui_state: Variant = env.get("ui_state", {})
	return {"ok": true, "state": state, "ui_state": ui_state if ui_state is Dictionary else {}, "reason": ""}


static func delete(slot: int) -> bool:
	if not is_valid_slot(slot) or not FileAccess.file_exists(path_of(slot)):
		return false
	return DirAccess.remove_absolute(path_of(slot)) == OK


## Ranura legible más reciente (autoguardado incluido); -1 si no hay ninguna. Con la misma fecha gana la de número mayor.
static func latest() -> int:
	var best: int = -1
	var best_time: int = -1
	for s in slots():
		var info: Dictionary = slot_info(s)
		if info["status"] == "ok" and int(info["time"]) >= best_time:
			best = s
			best_time = int(info["time"])
	return best


## Contenido del envoltorio o {} si no se puede leer o no tiene la forma esperada o la versión del estado.
static func _read(slot: int) -> Dictionary:
	var f: FileAccess = FileAccess.open(path_of(slot), FileAccess.READ)
	if f == null:
		return {}
	var json := JSON.new() # parse() (no parse_string) no escribe errores en el registro con un archivo roto
	var parse_error: int = json.parse(f.get_as_text())
	f.close()
	if parse_error != OK or not (json.data is Dictionary):
		return {}
	var env: Dictionary = json.data
	var st: Variant = env.get("state")
	if not (st is Dictionary) or not GameState.supports_save_version(
			int((st as Dictionary).get("version", 1))):
		return {}
	for k in ["turn", "seed", "map", "player", "next_id"]:
		if not (st as Dictionary).has(k):
			return {}
	return env


## Opciones (aparte de las partidas): volúmenes general, de efectos y de música (0..1), música encendida y velocidad de
## la animación. `path` solo lo cambian las pruebas, para no pisar las opciones reales.
static func load_options(path: String = OPTIONS_PATH) -> Dictionary:
	var out: Dictionary = {"volume": 0.8, "anim_speed": "normal", "sfx_volume": 0.9, "music_volume": 0.6, "music_on": true,
		"guided_camera": true}
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		out["volume"] = clampf(float(cfg.get_value("opciones", "volumen", 0.8)), 0.0, 1.0)
		out["sfx_volume"] = clampf(float(cfg.get_value("opciones", "efectos", 0.9)), 0.0, 1.0)
		out["music_volume"] = clampf(float(cfg.get_value("opciones", "musica", 0.6)), 0.0, 1.0)
		out["music_on"] = bool(cfg.get_value("opciones", "musica_activa", true))
		out["guided_camera"] = bool(cfg.get_value("opciones", "camara_guiada", true))
		var sp: String = String(cfg.get_value("opciones", "animacion", "normal"))
		out["anim_speed"] = sp if TurnAnimator.SPEEDS.has(sp) else "normal"
	return out


static func save_options(opts: Dictionary, path: String = OPTIONS_PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("opciones", "volumen", float(opts.get("volume", 0.8)))
	cfg.set_value("opciones", "efectos", float(opts.get("sfx_volume", 0.9)))
	cfg.set_value("opciones", "musica", float(opts.get("music_volume", 0.6)))
	cfg.set_value("opciones", "musica_activa", bool(opts.get("music_on", true)))
	cfg.set_value("opciones", "camara_guiada", bool(opts.get("guided_camera", true)))
	cfg.set_value("opciones", "animacion", String(opts.get("anim_speed", "normal")))
	cfg.save(path)


## Aplica el volumen al bus Master.
static func apply_volume(volume: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(clampf(volume, 0.0001, 1.0)))
