class_name RtsAnimator
extends TurnAnimator
## Lo que `IsoMapView` pregunta a la animación de un turno, contestado con lo que pasa ahora mismo en una partida en tiempo real
## (`Rts`): dónde va cada unidad, hacia dónde mira, si está pegando y qué vuela por el aire. `time` son segundos de juego.

## Segundos que dura el gesto de un golpe y el de un disparo.
const BLOW := 0.6
const SHOT := 0.8
## Pulsos parada a partir de los que deja de mover las piernas.
const HALT := 3
## Segundos que se guardan un golpe recibido y el polvo de una obra.
const KEEP := 1.5

var session: RtsSession
var to_world: Callable
var _shots: Array[Dictionary] = [] # {uid, at, shot}
var _dust: Array[Dictionary] = [] # {type, pos, at}
var _blows: Dictionary = {} # unidad -> {at, push}: el último golpe que ha recibido


func _init(for_session: RtsSession, cell_to_world: Callable) -> void:
	session = for_session
	to_world = cell_to_world
	action_time = BLOW
	duration = INF
	sync()


## Pone el reloj en el momento que se dibuja.
func sync() -> void:
	time = (_rts().tick + session.part) / float(_rts().rules["ticks_per_second"])
	while not _shots.is_empty() and time - float(_shots[0]["at"]) > SHOT:
		_shots.pop_front()
	while not _dust.is_empty() and time - float(_dust[0]["at"]) > KEEP:
		_dust.pop_front()


## Apunta lo que ha pasado en un pulso para enseñarlo.
func take(events: Array[Dictionary]) -> void:
	var now: float = _rts().tick / float(_rts().rules["ticks_per_second"])
	for ev in events:
		match String(ev["type"]):
			"attacked":
				if bool(ev["ranged"]):
					_shots.append({"uid": int(ev["attacker_id"]), "at": now, "shot": {"from": to_world.call(ev["from"]),
						"to": to_world.call(ev["to"]), "men": int(ev["men"])}})
				_struck(ev, now + (SHOT * 0.95 if bool(ev["ranged"]) else BLOW * 0.5))
			"defense_shot":
				_shots.append({"uid": -1, "at": now, "shot": _wall_shot(ev, {"from": to_world.call(ev["from"]), "to": to_world.call(ev["to"])})})
				_struck(ev, now + SHOT * 0.95)
			"built", "spawned", "came_out":
				_dust.append({"type": "dust", "pos": to_world.call(ev["pos"]), "at": now})
			"healed":
				_dust.append({"type": "heal", "pos": to_world.call(ev["pos"]), "at": now})
			"gathered":
				var fx: String = WorldEffects.type_for_action(gather_action(String(ev["resource_type"]), int(ev["resource_id"])))
				if fx != "":
					_dust.append({"type": fx, "pos": to_world.call(ev["pos"]), "at": now})


func _struck(ev: Dictionary, at: float) -> void:
	if ev.has("victim_id"):
		var push: Vector2 = (to_world.call(ev["to"]) as Vector2) - (to_world.call(ev["from"]) as Vector2)
		_blows[int(ev["victim_id"])] = {"at": at, "push": push.normalized()}


func _rts() -> Rts:
	return session.state.rts


func _unit(uid: int) -> Unit:
	return session.state.units.get(uid)


## Lo que ha pasado del último golpe de `uid` (0 a 1); 1 si hace rato o no ha dado ninguno.
func action_progress(uid: int) -> float:
	var b: RtsBody = _rts().bodies.get(uid)
	var u: Unit = _unit(uid)
	if b == null or u == null:
		return 1.0
	return clampf((time - action_start(uid)) / (SHOT if session.data.unit_range(u) > 1 else BLOW), 0.0, 1.0)


func action_start(uid: int) -> float:
	var b: RtsBody = _rts().bodies.get(uid)
	return -INF if b == null else b.hit / float(_rts().rules["ticks_per_second"])


func is_striking(uid: int) -> bool:
	return action_progress(uid) < 1.0


func _walks(uid: int) -> bool:
	var b: RtsBody = _rts().bodies.get(uid)
	return b != null and b.from != Rts.NONE and b.until > b.start and _rts().tick < b.until + (HALT if not _unit(uid).path.is_empty() else 0)


func anim_of(uid: int) -> String:
	var u: Unit = _unit(uid)
	if u == null:
		return "idle"
	if _walks(uid):
		return "walk_" + u.carry_type if u.carry_amount > 0 else "walk"
	return "attack" if is_striking(uid) else "idle"


func position_of(uid: int) -> Vector2:
	var u: Unit = _unit(uid)
	if u == null:
		return Vector2.INF
	var b: RtsBody = _rts().bodies.get(uid)
	if b == null or b.from == Rts.NONE or b.until <= b.start or b.at != u.pos:
		return to_world.call(u.pos)
	return (to_world.call(b.from) as Vector2).lerp(to_world.call(u.pos), clampf((_rts().tick + session.part - b.start) / float(b.until - b.start), 0.0, 1.0))


func facing_of(uid: int) -> Vector2i:
	if not _walks(uid):
		return Vector2i.ZERO
	var d: Vector2i = _unit(uid).pos - (_rts().bodies[uid] as RtsBody).from
	return Vector2i(signi(d.x), signi(d.y))


func strike_facing_of(uid: int, _figure: int = 0) -> Vector2i:
	var b: RtsBody = _rts().bodies.get(uid)
	if b == null or b.aim == Rts.NONE:
		return Vector2i.ZERO
	return Ranks.toward(b.aim - _unit(uid).pos) if b.aim != _unit(uid).pos else Vector2i.ZERO


## Entre golpe y golpe sigue mirando a quien pega.
func look_of(uid: int) -> Vector2i:
	return strike_facing_of(uid) if time - action_start(uid) < 3.0 else Vector2i.ZERO


func last_push(uid: int) -> Vector2:
	return _blows.get(uid, {}).get("push", Vector2.ZERO)


func nudge_of(uid: int, figure: int = 0) -> Vector2:
	var out := Vector2.ZERO
	var u: Unit = _unit(uid)
	if u == null:
		return out
	var p: float = action_progress(uid)
	if p < 1.0 and session.data.unit_range(u) <= 1:
		var b: RtsBody = _rts().bodies[uid]
		p = clampf((p - 0.06 * figure) / 0.82, 0.0, 1.0)
		out += ((to_world.call(b.aim) as Vector2) - (to_world.call(u.pos) as Vector2)).normalized() * LUNGE * sin(PI * p)
	if _blows.has(uid):
		var back: float = (time - float(_blows[uid]["at"])) / BLOW
		if back > 0.0 and back < 0.5:
			out += (_blows[uid]["push"] as Vector2) * RECOIL * sin(PI * sqrt(back * 2.0))
		elif back > 5.0:
			_blows.erase(uid)
	return out


## ¿Ha llegado ya el golpe? `lands` lo pone `RtsMapView`.
func landed(hit: Dictionary) -> bool:
	return time >= float(hit["lands"])


func active_shots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in _shots:
		_fly(out, s["uid"], s["shot"], (time - float(s["at"])) / SHOT)
	return out


func active_effects() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in _dust:
		var t: float = (time - float(e["at"])) / WORK_MAX
		if t < 1.0:
			out.append({"type": e["type"], "pos": e["pos"], "t": t})
	return out


func is_finished() -> bool:
	return false


func advance(_delta: float) -> void:
	pass
