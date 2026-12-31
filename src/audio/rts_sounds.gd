class_name RtsSounds
extends RefCounted
## Sonidos de una partida en tiempo real: los de cada suceso en cuanto pasa, solo lo que cae cerca de la pantalla y sin que treinta hachas
## suenen a la vez. Los avisos (te atacan, obra lista) se oyen desde cualquier sitio, pero no se repiten a cada golpe.

## Sonidos de trabajo por pulso, y de combate.
const WORKS := 1
const FIGHTS := 3
## Segundos entre dos avisos iguales.
const REST := {"attack": 12.0, "unit": 2.0}

static var _last: Dictionary = {}


static func play(events: Array[Dictionary], session: GameSession, cell_to_world: Callable, viewport: Viewport) -> void:
	if events.is_empty() or viewport == null:
		return
	var state: GameState = session.state
	var data: GameData = session.data
	var v: Vision = state.vision_of(session.me) if not session.watching else null
	var screen: Rect2 = (viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()).grow(300.0)
	var works: int = 0
	var fights: int = 0
	for ev in events:
		var cell: Vector2i = ev.get("pos", ev.get("from", Vector2i(-1, -1)))
		var at: Vector2 = cell_to_world.call(cell)
		var heard: bool = screen.has_point(at) and (v == null or v.is_visible(cell))
		match String(ev["type"]):
			"gathered":
				if heard and works < WORKS:
					works += 1
					Enganches.al_animar_trabajo(TurnAnimator.gather_action(String(ev["resource_type"]), int(ev["resource_id"])), at, String(ev["resource_type"]))
			"depleted":
				if heard and String(ev["resource_type"]) == "wood":
					Enganches.al_caer_arbol(at)
			"attacked":
				var by: Unit = state.units.get(int(ev["attacker_id"]))
				if heard and by != null and fights < FIGHTS:
					fights += 1
					Enganches.al_atacar(by.kind, bool(ev["ranged"]), at, cell_to_world.call(ev["to"]), data)
				if by == null or by.owner != session.me:
					_warn_hit(ev, session)
			"defense_shot":
				if heard and fights < FIGHTS:
					fights += 1
					AudioHub.reproducir(Enganches.sonido_de_disparo(String(ev.get("shot", "flecha"))), at)
				_warn_hit(ev, session)
			"died":
				if heard and fights < FIGHTS + 1:
					fights += 1
					Enganches.al_morir(at)
			"ruined":
				if heard:
					Enganches.al_caer_edificio(at)
			"built":
				var b: Building = state.buildings.get(int(ev["building_id"]))
				if b != null and b.owner == session.me and not session.watching:
					Enganches.al_terminar_edificio()
			"spawned":
				var u: Unit = state.units.get(int(ev["unit_id"]))
				if u != null and u.owner == session.me and not session.watching and _rested("unit"):
					Enganches.al_producirse()
			"age_advanced":
				if String(ev.get("owner", "")) == session.me and not session.watching:
					Enganches.al_avanzar_epoca()


static func _warn_hit(ev: Dictionary, session: GameSession) -> void:
	if session.watching:
		return
	var hurt: Variant = session.state.units.get(int(ev["victim_id"])) if ev.has("victim_id") else session.state.buildings.get(int(ev.get("building_id", -1)))
	if hurt != null and hurt.owner == session.me and _rested("attack"):
		Enganches.al_ser_atacado()


static func _rested(what: String) -> bool:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(what, -100.0)) < float(REST[what]):
		return false
	_last[what] = now
	return true
