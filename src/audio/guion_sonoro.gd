class_name GuionSonoro
extends RefCounted
## Guion sonoro de un turno (#229): de los eventos de `turn_resolved` y del `TurnAnimator` que los anima saca la lista
## ordenada de sonidos con el instante (segundos de la animación) en que deben sonar, para que oído y vista vayan a la
## par. Lógica pura: no toca el árbol ni el audio (la vista la reproduce). Cada entrada es
## `{t: float, sonido: StringName, pos: Variant (Vector2 del mundo o null), aviso: bool}`.
##
## Contexto (`contexto(session)` o un diccionario a mano en las pruebas):
## `{me: String, unidades: {id: {kind, owner}}, edificios: {id: {kind, owner}}, visible: Callable(casilla)->bool}`.
## `visible` es opcional (vacío = todo se ve). Lo ajeno que está en niebla no suena; los avisos solo hablan de lo mío.

## Golpes de trabajo por unidad y turno, y dónde caen dentro de la fase de acción (fracciones de `action_time`).
const GOLPES_TRABAJO := 3
const INICIO_TRABAJO := 0.1
const ANCHO_TRABAJO := 0.8
## Cuánto se retrasa cada unidad respecto a la anterior (por id) para que treinta talas no suenen al unísono.
const DESFASE_POR_ID := 0.012
const DESFASE_IDS := 7
## Si el turno no tiene fase de acción, duración a suponer (s).
const ACCION_POR_DEFECTO := 0.4
## Las entradas no pasan de esta parte de la animación: la vista puede acabar justo al llegar a su duración.
const TOPE_DURACION := 0.92
const GOLPE_CUERPO := 0.35


## Contexto del turno que acaba de resolverse. Con `visible` solo suena lo que veo (o es mío).
static func contexto(session: GameSession) -> Dictionary:
	var unidades: Dictionary = {}
	var edificios: Dictionary = {}
	var visible := Callable()
	var state: GameState = session.state
	if state != null:
		for id: int in state.units:
			var u: Unit = state.units[id]
			unidades[id] = {"kind": u.kind, "owner": u.owner}
		for id: int in state.buildings:
			var b: Building = state.buildings[id]
			edificios[id] = {"kind": b.kind, "owner": b.owner}
		var vision: Vision = state.vision_of(session.me)
		if vision != null:
			visible = Callable(vision, "is_visible")
	return {"me": session.me, "unidades": unidades, "edificios": edificios, "visible": visible}


## Aldeanos de `state` que construyen o cultivan sin evento propio este turno (el trabajo de obra no tiene evento
## hasta que acaba): `[{accion, cell, owner}]`. Los que ya tienen trabajo en `animador` no se repiten.
static func trabajo_en_reposo(state: GameState, animador: TurnAnimator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = state.units.keys()
	ids.sort()
	for id: int in ids:
		var u: Unit = state.units[id]
		if u.dead or u.order == null or not u.order.is_active():
			continue
		if animador != null and bool(animador.step_of(id).get("_work", false)):
			continue
		var b: Building = state.buildings.get(u.order.target_building_id)
		if b == null:
			continue
		if u.order.type == Order.TYPE_BUILD and not b.complete and b.is_adjacent(u.pos):
			out.append({"accion": "build", "cell": u.pos, "owner": u.owner})
		elif u.order.type == Order.TYPE_FARM and b.occupies(u.pos):
			out.append({"accion": "farm", "cell": u.pos, "owner": u.owner})
	return out


## Guion del turno, ordenado por tiempo. `cell_to_world`: casilla -> Vector2 del mundo. `reposo`: ver `trabajo_en_reposo`.
## `con_pasos`: añade pasos (ver `Enganches.PASOS_ACTIVOS`).
static func construir(events: Array[Dictionary], animador: TurnAnimator, cell_to_world: Callable, ctx: Dictionary,
		reposo: Array[Dictionary] = [], con_pasos: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if animador == null:
		return out
	var t0: float = animador.move_phase
	var acc: float = animador.action_time if animador.action_time > 0.0 else ACCION_POR_DEFECTO
	var yo: String = String(ctx.get("me", ""))
	var aviso_ataque: float = -1.0
	for ev: Dictionary in events:
		match String(ev["type"]):
			"gathered":
				var uid: int = int(ev["unit_id"])
				var accion: String = TurnAnimator.gather_action(String(ev["resource_type"]), int(ev["resource_id"]))
				_golpes(out, Enganches.sonido_de_trabajo(accion, String(ev["resource_type"])), t0, acc, uid,
					ev["pos"], _dueno_unidad(ctx, uid), cell_to_world, ctx)
			"depleted":
				if String(ev["resource_type"]) == "wood":
					_poner(out, t0 + acc * 0.85, Sonidos.TRABAJO_ARBOL_CAE, ev["pos"], "", cell_to_world, ctx)
			"deposited":
				var uid: int = int(ev["unit_id"])
				_poner(out, t0 + acc * 0.2 + _desfase(uid), Sonidos.TRABAJO_DEPOSITAR, ev["pos"],
					_dueno_unidad(ctx, uid), cell_to_world, ctx)
			"built":
				var dueno: String = _dueno_edificio(ctx, int(ev["building_id"]))
				_poner(out, t0 + acc * 0.2, Sonidos.TRABAJO_CONSTRUIR, ev["pos"], dueno, cell_to_world, ctx)
				if dueno == yo:
					_aviso(out, t0 + acc * 0.55, Sonidos.AVISO_EDIFICIO_LISTO)
			"spawned":
				if _dueno_edificio(ctx, int(ev["building_id"])) == yo:
					_aviso(out, t0 + acc * 0.1, Sonidos.AVISO_UNIDAD_LISTA)
			"treasure":
				if String(ev["owner"]) == yo:
					_poner(out, t0 + acc * 0.2, Sonidos.TRABAJO_DEPOSITAR, ev["pos"], yo, cell_to_world, ctx)
			"age_advanced":
				if String(ev.get("owner", "")) == yo:
					_aviso(out, t0 + acc * 0.55, Sonidos.AVISO_EPOCA)
			"attacked":
				var t: float = _golpe(out, ev, animador, acc, cell_to_world, ctx)
				if _ataque_a_lo_mio(ev, ctx, yo) and (aviso_ataque < 0.0 or t < aviso_ataque):
					aviso_ataque = t
			"defense_shot": # torre o centro urbano
				var suelta: float = animador.blow_start(ev)
				var sonido: StringName = Enganches.sonido_de_disparo(String(ev.get("shot", "flecha")))
				_poner(out, suelta + acc * TurnAnimator.SHOT_START, sonido, ev["from"], String(ev["owner"]), cell_to_world, ctx)
				if Enganches.sonido_de_impacto(sonido) != &"":
					_poner(out, suelta + acc * TurnAnimator.SHOT_END, Enganches.sonido_de_impacto(sonido), ev["to"], String(ev["owner"]), cell_to_world, ctx)
			"died":
				var uid: int = int(ev["victim_id"])
				_poner(out, animador.action_start(uid) + acc * 0.05, Sonidos.COMBATE_MUERTE, ev["pos"],
					String(ev.get("owner", "")), cell_to_world, ctx)
			"ruined":
				_poner(out, t0 + acc * 0.3, Sonidos.COMBATE_EDIFICIO_CAE, ev["pos"],
					_dueno_edificio(ctx, int(ev["building_id"])), cell_to_world, ctx)
	for r: Dictionary in reposo:
		_golpes(out, Enganches.sonido_de_trabajo(String(r["accion"])), t0, acc, int(r.get("id", r["cell"].x)),
			r["cell"], String(r.get("owner", "")), cell_to_world, ctx)
	if aviso_ataque >= 0.0:
		_aviso(out, aviso_ataque, Sonidos.AVISO_ATAQUE)
	if con_pasos:
		_pasos(out, animador, cell_to_world, ctx)
	var tope: float = animador.duration * TOPE_DURACION
	for e: Dictionary in out:
		e["t"] = clampf(float(e["t"]), 0.0, maxf(tope, 0.0))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
	return out


## Golpes de un trabajo repetido (hacha, pico, martillo...) a lo largo de la fase de acción.
static func _golpes(out: Array[Dictionary], sonido: StringName, t0: float, acc: float, uid: int, cell: Vector2i,
		dueno: String, cell_to_world: Callable, ctx: Dictionary) -> void:
	if sonido == &"":
		return
	for i in GOLPES_TRABAJO:
		var t: float = t0 + acc * (INICIO_TRABAJO + ANCHO_TRABAJO * float(i) / float(GOLPES_TRABAJO))
		_poner(out, t + _desfase(uid), sonido, cell, dueno, cell_to_world, ctx)


## Golpe o disparo de un `attacked`: devuelve cuándo suena el primer sonido.
static func _golpe(out: Array[Dictionary], ev: Dictionary, animador: TurnAnimator, acc: float,
		cell_to_world: Callable, ctx: Dictionary) -> float:
	var uid: int = int(ev["attacker_id"])
	var kind: String = String(ctx["unidades"].get(uid, {}).get("kind", ""))
	var dueno: String = _dueno_unidad(ctx, uid)
	var lejos: bool = bool(ev.get("ranged", false))
	var sonido: StringName = Enganches.sonido_de_ataque(kind, lejos)
	var inicio: float = animador.blow_start(ev)
	var t: float = inicio + acc * (TurnAnimator.SHOT_START if lejos else GOLPE_CUERPO)
	_poner(out, t, sonido, ev["from"], dueno, cell_to_world, ctx)
	var impacto: StringName = Enganches.sonido_de_impacto(sonido)
	if impacto != &"" and lejos:
		_poner(out, inicio + acc * TurnAnimator.SHOT_END, impacto, ev["to"], dueno, cell_to_world, ctx)
	return t


## ¿Ataca alguien ajeno a algo mío (unidad o edificio)?
static func _ataque_a_lo_mio(ev: Dictionary, ctx: Dictionary, yo: String) -> bool:
	var atacante: String = _dueno_unidad(ctx, int(ev["attacker_id"]))
	var victima: String = _dueno_unidad(ctx, int(ev["victim_id"])) if ev.has("victim_id") \
		else _dueno_edificio(ctx, int(ev.get("building_id", -1)))
	return victima == yo and atacante != yo


static func _pasos(out: Array[Dictionary], animador: TurnAnimator, cell_to_world: Callable, ctx: Dictionary) -> void:
	for st: Dictionary in animador.steps:
		var celdas: Array = st["cells"]
		var uid: int = int(st["unit_id"])
		var caballo: bool = String(ctx["unidades"].get(uid, {}).get("kind", "")) == "horseman"
		var sonido: StringName = Sonidos.PASO_CABALLO if caballo else Sonidos.PASO_SUELO
		for k in range(1, celdas.size(), 2):
			if celdas[k] == celdas[k - 1]:
				continue # parada mientras duran los golpes
			_poner(out, float(k) * animador.step_time, sonido, celdas[k], _dueno_unidad(ctx, uid), cell_to_world, ctx)


## Añade un sonido posicional si lo oigo (es mío, o está en una casilla que veo).
static func _poner(out: Array[Dictionary], t: float, sonido: StringName, cell: Vector2i, dueno: String,
		cell_to_world: Callable, ctx: Dictionary) -> void:
	if sonido == &"" or not _se_oye(ctx, cell, dueno):
		return
	out.append({"t": t, "sonido": sonido, "pos": cell_to_world.call(cell), "aviso": false})


static func _aviso(out: Array[Dictionary], t: float, sonido: StringName) -> void:
	out.append({"t": t, "sonido": sonido, "pos": null, "aviso": true})


static func _se_oye(ctx: Dictionary, cell: Vector2i, dueno: String) -> bool:
	if dueno == String(ctx.get("me", "")):
		return true
	var visible: Callable = ctx.get("visible", Callable())
	return visible.is_null() or bool(visible.call(cell))


static func _desfase(uid: int) -> float:
	return float(posmod(uid, DESFASE_IDS)) * DESFASE_POR_ID


static func _dueno_unidad(ctx: Dictionary, id: int) -> String:
	return String(ctx["unidades"].get(id, {}).get("owner", ""))


static func _dueno_edificio(ctx: Dictionary, id: int) -> String:
	return String(ctx["edificios"].get(id, {}).get("owner", ""))
