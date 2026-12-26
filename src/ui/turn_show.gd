class_name TurnShow
extends TurnAnimator
## Turno contado por escenas: cada una (`TurnScenes`) tiene su propia animación, que empieza cuando la cámara llega. Lo que
## no sale en ninguna se mueve a la vez que la primera. Para quien dibuja es un `TurnAnimator` más, con un reloj por unidad.

## Segundos de viaje de la cámara y de pausa al final de una escena, por velocidad.
const PAN := {"normal": 0.55, "fast": 0.3}
const HOLD := {"normal": 0.45, "fast": 0.2}
## Duración de la animación de una escena con combate; las demás usan la del turno.
const FIGHT := {"normal": 2.0, "fast": 0.9}
## Lo mínimo que se queda la cámara en una escena sin nada que animar.
const MIN_SCENE := {"normal": 1.1, "fast": 0.6}

## Escenas con su sitio en el reloj: `{world, title, at (sale la cámara), play (empieza), end, pan}`.
var scenes: Array[Dictionary] = []
var _parts: Array[TurnAnimator] = []
var _starts: Array[float] = []
var _events: Array = []
var _part_of: Dictionary = {}


## `in_view`: Callable(desde: Vector2 o null, mundo) -> bool; si el punto ya se ve con la cámara en `desde` (null = donde
## está ahora), la cámara no viaja.
static func build_show(events: Array[Dictionary], picked: Array[Dictionary], cell_to_world: Callable, speed_name: String,
		total_seconds: float, unit_hints: Dictionary, in_view: Callable) -> TurnShow:
	var show := TurnShow.new()
	show.speed = speed_name
	var by_scene: Array = []
	for i in picked.size():
		by_scene.append([] as Array[Dictionary])
	var rest: Array[Dictionary] = []
	for ev in events:
		var uid: int = event_unit(ev)
		var at: int = -1
		for i in picked.size():
			if (picked[i]["units"] as Dictionary).has(uid) \
					or (uid < 0 and (picked[i]["buildings"] as Dictionary).has(int(ev.get("building_id", -1)))):
				at = i
				break
		if at < 0:
			rest.append(ev)
		else:
			by_scene[at].append(ev)
	var clock: float = 0.0
	var camera: Variant = null
	for i in picked.size():
		var world: Vector2 = cell_to_world.call(picked[i]["cell"])
		var pan: float = 0.0 if in_view.call(camera, world) else float(PAN[speed_name])
		var seconds: float = maxf(FIGHT[speed_name], total_seconds) if picked[i].has("fight") else total_seconds
		var part: TurnAnimator = TurnAnimator.build(by_scene[i], cell_to_world, speed_name, seconds, unit_hints)
		var play: float = clock + pan
		var end: float = play + maxf(part.duration, MIN_SCENE[speed_name]) + float(HOLD[speed_name])
		show.scenes.append({"world": world, "title": picked[i]["title"], "at": clock, "play": play, "end": end, "pan": pan})
		show._add_part(part, play, by_scene[i])
		if pan > 0.0:
			camera = world
		clock = end
	var others: TurnAnimator = TurnAnimator.build(rest, cell_to_world, speed_name, total_seconds, unit_hints)
	show._add_part(others, 0.0, rest)
	show.duration = maxf(clock, others.duration)
	return show


func _add_part(part: TurnAnimator, start: float, events: Array[Dictionary]) -> void:
	for st in part.steps:
		_part_of[int(st["unit_id"])] = _parts.size()
		steps.append(st)
	_parts.append(part)
	_starts.append(start)
	_events.append(events)


## Partes con sus eventos y el instante en que empiezan: `[{animator, start, events}]` (para el sonido). La última es la
## de lo que no sale en ninguna escena.
func parts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in _parts.size():
		out.append({"animator": _parts[i], "start": _starts[i], "events": _events[i]})
	return out


## Escena en la que está ahora la cámara; {} si ya han acabado.
func scene_now() -> Dictionary:
	for s in scenes:
		if time < s["end"]:
			return s
	return {}


func advance(delta: float) -> void:
	super.advance(delta)
	_sync()


func skip() -> void:
	super.skip()
	_sync()


func _sync() -> void:
	for i in _parts.size():
		_parts[i].time = clampf(time - _starts[i], 0.0, _parts[i].duration)


func _part(uid: int) -> TurnAnimator:
	return _parts[_part_of[uid]] if _part_of.has(uid) else null


## ¿Aún no le ha llegado el turno en la función?
func _waiting(uid: int) -> bool:
	return time < _starts[_part_of[uid]]


func has_unit(uid: int) -> bool:
	return _part_of.has(uid)


func step_of(uid: int) -> Dictionary:
	return _part(uid).step_of(uid) if _part_of.has(uid) else {}


func position_of(uid: int) -> Vector2:
	return _part(uid).position_of(uid) if _part_of.has(uid) else Vector2.INF


func facing_of(uid: int) -> Vector2i:
	return _part(uid).facing_of(uid) if _part_of.has(uid) else Vector2i.ZERO


func strike_facing_of(uid: int) -> Vector2i:
	return _part(uid).strike_facing_of(uid) if _part_of.has(uid) else Vector2i.ZERO


func action_start(uid: int) -> float:
	return _starts[_part_of[uid]] + _part(uid).action_start(uid) if _part_of.has(uid) else 0.0


func is_striking(uid: int) -> bool:
	return _part_of.has(uid) and not _waiting(uid) and _part(uid).is_striking(uid)


func action_progress(uid: int) -> float:
	return _part(uid).action_progress(uid) if _part_of.has(uid) and not _waiting(uid) else 0.0


## Quien espera su escena o ya la ha acabado está en reposo; los caídos se quedan en el suelo.
func anim_of(uid: int) -> String:
	if not _part_of.has(uid) or _waiting(uid):
		return "idle"
	var part: TurnAnimator = _part(uid)
	var anim: String = part.anim_of(uid)
	return anim if not part.is_finished() or anim == "die" else "idle"


func active_effects() -> Array[Dictionary]:
	return _active(func(part: TurnAnimator) -> Array[Dictionary]: return part.active_effects())


func active_shots() -> Array[Dictionary]:
	return _active(func(part: TurnAnimator) -> Array[Dictionary]: return part.active_shots())


func _active(what: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in _parts.size():
		if time >= _starts[i] and not _parts[i].is_finished():
			out.append_array(what.call(_parts[i]))
	return out
