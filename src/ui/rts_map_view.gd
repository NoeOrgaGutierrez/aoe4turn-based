class_name RtsMapView
extends IsoMapView
## El mapa de una partida en tiempo real: dibuja lo mismo que `IsoMapView`, pero todo se mueve a la vez y sin parar (`RtsAnimator`).
## No hay turno que enseñar: fuera las siluetas de lo que se hará, los turnos que tarda y las escenas de la cámara.

## Segundos que un caído se queda en el suelo.
const LIES := 12.0
## Cada cuánto se copia lo que se ha descubierto o se ha dejado de ver, en segundos.
const FOG_EVERY := 0.25

var _live: RtsAnimator
var _drawn: Dictionary = {} # escuadra -> cuándo se dibujó por última vez
var _fog_in: float = 0.0


func bind(game_session: GameSession) -> void:
	session = game_session
	_facing.clear()
	_live = RtsAnimator.new(session as RtsSession, cell_to_world)
	animator = _live
	session.state_changed.connect(refresh)
	(session as RtsSession).ticked.connect(_on_ticked)
	refresh()


## Nada que saltar: el tiempo es el de la partida.
func skip_animation() -> void:
	pass


func show_final_state() -> void:
	pass


func walking_now() -> bool:
	return false


func can_replay() -> bool:
	return false


func spare_blows() -> Dictionary:
	return {}


func _update_plans() -> void:
	plans.clear()
	reach = {}


func refresh() -> void:
	if session == null or session.state == null:
		super.refresh()
		return
	var m: GameMap = session.state.map
	var key: Array = [m.get_instance_id(), session.state.seed]
	if key != _shown_key:
		_shown_key = key
		_synced = []
		depth.clear()
		_sync_shown_resources()
	_airborne = true


func _on_ticked(events: Array[Dictionary]) -> void:
	_live.take(events)
	for ev in events:
		match String(ev["type"]):
			"attacked", "defense_shot":
				var hit: Dictionary = _hit_of(ev)
				hit["lands"] = _live.time + (RtsAnimator.SHOT * 0.9 if hit["ranged"] else RtsAnimator.BLOW * 0.5)
				hit["was"] = -1 # con golpes seguidos, lo que falta por caer se suma a la vida de ahora
				_hits.append(hit)
			"died":
				_fall(ev)
	RtsSounds.play(events, session, cell_to_world, get_viewport())


## Caen las figuras que le quedaban a una unidad.
func _fall(ev: Dictionary) -> void:
	var id: int = int(ev["victim_id"])
	var v: Vision = _drawn_vision()
	if v != null and not v.is_visible(ev["pos"]):
		return
	var u := Unit.new()
	u.id = id
	u.kind = String(ev["kind"])
	u.owner = String(ev.get("owner", ""))
	u.pos = ev["pos"]
	u.dead = true
	var spots: Array = _ranks.get(id, [Vector2.ZERO])
	for spot: Vector2 in spots:
		corpses.append({"u": u, "pos": cell_to_world(u.pos) + spot, "row": int(_facing.get(id, 0)), "at": _live.time + RtsAnimator.BLOW * 0.5})
	_ranks.erase(id)


## Las que acaban de perder una figura la dejan en el suelo; las demás cierran filas (`_close_ranks`).
func figure_spots(u: Unit) -> Array[Vector2]:
	if u.squad > 1 and not u.dead:
		_drawn[u.id] = _live.time
		_drop_fallen(u)
	return super.figure_spots(u)


func _drop_fallen(u: Unit) -> void:
	var now: int = standing(u)
	if (_ranks.get(u.id, []) as Array).size() < now: # le han llegado refuerzos o se ha curado
		_ranks[u.id] = formation_of(u).slice(0, now)
	super._drop_fallen(u)


func _process(delta: float) -> void:
	if session == null or session.state == null or _live == null:
		return
	var before: float = _live.time
	_live.sync()
	var step: float = maxf(_live.time - before, 0.0)
	_clock += delta
	_gesture_clock += step
	_idle_frame = int(_clock * BUILDING_FPS)
	_update_hover()
	_spread_farmers(step)
	markers.advance(delta)
	while not _hits.is_empty() and _live.time > float(_hits[0]["lands"]) + 1.0:
		_hits.pop_front()
	while not corpses.is_empty() and _live.time > float(corpses[0]["at"]) + LIES:
		corpses.pop_front()
	for id: int in _ranks.keys():
		if not session.state.units.has(id) or _live.time - float(_drawn.get(id, 0.0)) > 1.0:
			_ranks.erase(id)
			_wheel.erase(id)
			_drawn.erase(id)
	_close_ranks(step)
	_fog_in -= delta
	if _fog_in <= 0.0:
		_fog_in = FOG_EVERY
		_sync_shown_resources()
		_count_sites()
	drawer.queue_redraw()


## Segundos que le faltan a cada obra propia con los que trabajan ahora en ella.
func _count_sites() -> void:
	_site_turns.clear()
	var rts: Rts = session.state.rts
	for b: Building in session.state.buildings.values():
		if b.owner == session.me and not b.complete and not b.is_ruined():
			var turns: float = rts.site_turns(b)
			if turns > 0.0:
				_site_turns[b.id] = IconText.span(rts.seconds(turns * rts.turn_ticks()))


func _drawn_vision() -> Vision:
	return session.screen_vision()
