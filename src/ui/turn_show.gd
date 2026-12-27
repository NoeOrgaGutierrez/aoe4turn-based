class_name TurnShow
extends TurnAnimator
## Turno contado por escenas: cada una (`TurnScenes`) tiene su propia animación, que empieza cuando la cámara llega. Lo que
## no sale en ninguna se mueve a la vez que la primera. Para quien dibuja es un `TurnAnimator` más, con un reloj por unidad.

## Segundos de viaje de la cámara y de pausa al final de una escena, por velocidad.
const PAN := {"normal": 0.55, "fast": 0.3}
const HOLD := {"normal": 0.45, "fast": 0.2}
## En un combate, segundos por paso: los golpes salen de uno en uno, a `TurnAnimator.blow_gap` pasos. Las demás escenas duran lo
## del turno.
const FIGHT_STEP := {"normal": 0.25, "fast": 0.12}
## Lo mínimo que se queda la cámara en una escena sin nada que animar.
const MIN_SCENE := {"normal": 1.1, "fast": 0.6}

## Lo que se deja alrededor de las casillas de una escena para que quepan los dibujos, que suben mucho más que su casilla.
const MARGIN_SIDE := 64.0
const MARGIN_TOP := 110.0
const MARGIN_BOTTOM := 40.0

## Escenas con su sitio en el reloj: `{area (lo que se encuadra), title, at (sale la cámara), play (empieza), end, pan}`.
var scenes: Array[Dictionary] = []
var _parts: Array[TurnAnimator] = []
var _starts: Array[float] = []
var _events: Array = []
var _part_of: Dictionary = {}


## `in_view`: Callable(desde: Rect2 o null, zona: Rect2) -> bool; si la cámara, encuadrando `desde` (null = como está ahora), ya
## está puesta para `zona`, no viaja.
static func build_show(events: Array[Dictionary], picked: Array[Dictionary], cell_to_world: Callable, speed_name: String,
		total_seconds: float, unit_hints: Dictionary, in_view: Callable) -> TurnShow:
	var show := TurnShow.new()
	show.speed = speed_name
	for i in events.size():
		if not events[i].has("n"):
			events[i]["n"] = i
	var by_scene: Array = []
	for i in picked.size():
		by_scene.append([] as Array[Dictionary])
	var rest: Array[Dictionary] = []
	for ev in events:
		var uid: int = int(ev["victim_id"]) if String(ev["type"]) == "defense_shot" else event_unit(ev)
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
		var area: Rect2 = scene_area(picked[i], by_scene[i], cell_to_world)
		var pan: float = 0.0 if in_view.call(camera, area) else float(PAN[speed_name])
		var fight: bool = picked[i].has("fight")
		var part: TurnAnimator = TurnAnimator.build(by_scene[i], cell_to_world, speed_name,
			_fight_seconds(by_scene[i], speed_name) if fight else total_seconds, unit_hints, fight)
		var play: float = clock + pan
		var end: float = play + maxf(part.duration, MIN_SCENE[speed_name]) + float(HOLD[speed_name])
		show.scenes.append({"area": area, "title": picked[i]["title"], "at": clock, "play": play, "end": end, "pan": pan,
			"part": i, "events": by_scene[i]})
		show._add_part(part, play, by_scene[i])
		if pan > 0.0:
			camera = area
		clock = end
	var others: TurnAnimator = TurnAnimator.build(rest, cell_to_world, speed_name, total_seconds, unit_hints)
	show._add_part(others, 0.0, rest)
	show.duration = maxf(clock, others.duration)
	return show


## Zona del mundo en la que cabe todo lo de una escena: sus casillas, los edificios enteros, quién pega a quién y por dónde
## andan los que salen en ella.
static func scene_area(scene: Dictionary, events: Array[Dictionary], cell_to_world: Callable) -> Rect2:
	var cells: Array = (scene["show"] as Array).duplicate()
	for ev in events:
		for k in ["from", "to", "pos"]:
			if ev.get(k) is Vector2i:
				cells.append(ev[k])
		cells.append_array(ev.get("path", []))
	var out := Rect2(cell_to_world.call(cells[0]), Vector2.ZERO)
	for c: Vector2i in cells:
		out = out.expand(cell_to_world.call(c))
	return out.grow_individual(MARGIN_SIDE, MARGIN_TOP, MARGIN_SIDE, MARGIN_BOTTOM)


## Lo que dura un combate: andar, todos los golpes uno a uno, la última caída y el gesto final.
static func _fight_seconds(events: Array[Dictionary], speed_name: String) -> float:
	var groups: int = TurnAnimator.blow_groups(events).size()
	var walk: int = 0
	for ev in events:
		if String(ev["type"]) == "moved":
			walk = maxi(walk, (ev["path"] as Array).size())
	return float(2 * walk + groups * TurnAnimator.blow_gap(groups) + TurnAnimator.HOLD_GIVEN) * float(FIGHT_STEP[speed_name]) + TurnAnimator.WORK_MAX


## Golpes de la escena `scene` que ya han empezado, en orden: eventos.
func blows_so_far(scene: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if scene.is_empty() or time < scene["play"]:
		return out
	var part: TurnAnimator = _parts[scene["part"]]
	for group in TurnAnimator.blow_groups(scene["events"]):
		if part.time < part.blow_start(group[0]):
			break
		for ev: Dictionary in group:
			out.append(ev)
	return out


func landed(hit: Dictionary) -> bool:
	for i in _parts.size():
		if _parts[i]._blow_step.has(hit["n"]):
			return _parts[i].landed(hit) and time >= _starts[i]
	return hit["attacker"] < 0 or not _part_of.has(hit["attacker"]) \
		or (not _waiting(hit["attacker"]) and _part(hit["attacker"]).landed(hit))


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
		_parts[i].sync_blows()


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
