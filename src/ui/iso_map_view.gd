class_name IsoMapView
extends Node2D
## Vista isométrica del estado (solo lectura). La lógica usa casillas cuadradas;
## aquí se proyectan con TileMapLayer (TILE_SHAPE_ISOMETRIC).

const TILE_SIZE := Vector2i(64, 32)
const RESOURCE_COLORS := {
	"wood": Color(0.1, 0.45, 0.15),
	"food": Color(0.8, 0.2, 0.35),
	"gold": Color(0.95, 0.8, 0.2),
	"stone": Color(0.6, 0.6, 0.65),
}

## Color de equipo del jugador local (el mismo tono azul que sus aldeanos).
const TEAM_COLOR := Color(0.2, 0.35, 0.8)

## Color de selección de lo que no es del jugador local.
func other_select_color(owner: String) -> Color:
	return ALLY_SELECT_COLOR if session.state.allied(owner, session.me) else ENEMY_SELECT_COLOR


## Color de selección de un edificio de `owner`: los propios, en verde.
func building_select_color(owner: String) -> Color:
	return OWN_BUILDING_SELECT_COLOR if owner == session.me else other_select_color(owner)


## Color de equipo de `owner` (`data/players.json`, #222); sin datos o sin jugador (neutrales), el del jugador local.
func team_color(owner: String) -> Color:
	if session == null or session.data == null or session.state == null or not session.state.players.has(owner):
		return TEAM_COLOR
	return session.state.color_of(owner, session.data)

## Fotogramas por segundo de la animación discreta de los edificios terminados (FR-014).
const BUILDING_FPS := 2.0

## Tinte de lo recordado (explorado sin visión actual): equivale al velo oscurecido de la niebla,
## que va por debajo de las entidades y ya no las oscurece.
const REMEMBERED_TINT := Color(0.55, 0.55, 0.55)
## Silueta de la unidad en el sitio al que llegará este turno.
const GOAL_TINT := Color(0.75, 0.95, 1.0, 0.55)
## Silueta con el color del equipo de una unidad tapada por un edificio o recurso.
const OCCLUDED_TINT := Color(0.55, 0.75, 1.0, 0.7)

## Menos partículas en web para mantener los fps (FR-029).
var reduced_effects: bool = OS.has_feature("web")

signal animation_finished
## Empieza una escena del turno con este rótulo ("" = ya no hay).
signal scene_changed(title: String)
## Empieza (o acaba) un turno con combates enseñado por la cámara: la pantalla se queda sin paneles.
signal cinema_changed(on: bool)
## Lo que ha pasado hasta ahora en el combate que enseña la cámara (`FightLog.lines`).
signal fight_told(lines: Array[Dictionary])

## Color de la elipse de selección: el del jugador (FR-024).
const SELECT_COLOR := Color(0.4, 0.55, 0.95)
## Selección de un edificio propio.
const OWN_BUILDING_SELECT_COLOR := Color(0.2, 1.0, 0.4)
## Selección de algo que no es del jugador local (rival o neutral): rojo, nunca verde (parece aliado).
const ENEMY_SELECT_COLOR := Color(0.95, 0.25, 0.25)
## Selección de algo de un aliado.
const ALLY_SELECT_COLOR := Color(0.95, 0.85, 0.35)

var layer: TileMapLayer
## Suelo y niebla de guerra, debajo de edificios, recursos y unidades.
var ground: GroundLayer
var art: ArtCatalog
var visual: VisualState
## Recursos, edificios y unidades, de fondo a frente.
var depth: DepthLayer
var drawer: _EntityDrawer
var session: GameSession = null
var selected_ids: Array[int] = []
var selected_building_id: int = -1
var preview_unit_id: int = -1
## Puesto en la formación de cada tropa que se va a mandar, id -> casilla (`GameSession.preview_group`).
var preview_places: Dictionary = {}
var preview_cells: Array[Vector2i] = []
var preview_turns: int = 0
## Casilla que se encolaría con un clic (Mayús pulsado); (-1, -1) = ninguna.
var queue_hint: Vector2i = Vector2i(-1, -1)
## Casillas de `preview_cells` andadas al acabar cada turno.
var preview_stops: Array[int] = []
## Plan del turno siguiente de las unidades seleccionadas: id -> {turn, rest} (#205).
var plans: Dictionary = {}
var build_cells: Array[Vector2i] = []
var build_valid: bool = true
var build_cell_validity: Array[bool] = []
## Animación del turno en curso (null si no hay). Solo lee eventos; nunca escribe en la sesión.
var animator: TurnAnimator = null
## Cámara que enseña lo interesante del turno (`TurnShow`); null = el turno se anima sin moverla.
var camera: CameraController = null
## Con `false` la cámara no se mueve al resolver (opción del jugador).
var guided_camera: bool = true
## La animación del turno se queda donde está (pausa de quien solo mira).
var frozen: bool = false
## Eventos y escenas del último turno, para volver a verlo.
var _last_events: Array[Dictionary] = []
## Todo lo del último turno, también lo que ya se vio al dar la orden (para el parte de combates).
var _all_events: Array[Dictionary] = []
var _told: int = 0
var _last_scenes: Array[Dictionary] = []
var _last_hints: Dictionary = {}
## Golpes del turno que se está animando: `[{attacker, victim, building, damage, ranged}]`. La vida baja al recibirlos.
var _hits: Array[Dictionary] = []
var _scene: Dictionary = {}
var _shot_at: float = -1.0
var _shown_title: String = ""
var _fight_lines: Array[Dictionary] = [] # todas las de la escena; se cuentan según salen los golpes
## Lo que harán este turno las órdenes dadas (`TurnResolver.preview_side`): dónde acaba cada tropa y el daño a los atacados.
var _planned: Dictionary = {}
## Siluetas de esas órdenes: id -> el recorrido y el golpe de la unidad, que se repiten hasta terminar el turno.
var _loops: Dictionary = {}
## Sonidos sincronizados con la animación actual.
var _sound_cues: Array[Dictionary] = []
var _sound_cue_index: int = 0
## Unidades muertas que ya no están en el estado y aún deben dibujarse durante una animación.
var ghosts: Dictionary = {}
# Caídos del último turno -> casilla en la que se les ha visto caer (su `pos` es a donde iban).
var _fallen: Dictionary = {}
## Velocidad elegida (`normal|fast|skip`, FR-022); la guarda quien la cambia (HUD/main).
var anim_speed: String = "normal"
var _animating: bool = false
## Marcadores de orden temporales (FR-026) y casilla bajo el ratón (FR-024).
var markers := WorldMarkers.new()
var hover_cell := Vector2i(-1, -1)
## Al mantener el botón para orientar a las tropas: destino (`cell`) y hacia dónde mirarán (`look`). Vacío si no se está apuntando.
var aim: Dictionary = {}
## Hasta dónde llega lo seleccionado y qué casillas están a tiro del enemigo (`CombatForecast.reach`); {} = no se dibuja.
var reach: Dictionary = {}
# unit_id -> fila de dirección del último movimiento u objetivo.
var _facing: Dictionary = {}
# Reloj de la animación discreta de los edificios; solo redibuja al cambiar de fotograma.
var _clock: float = 0.0
## Reloj de los gestos que se repiten (andar, picar, talar): sigue de un turno a otro, para que no vuelvan a empezar en cada fase.
var _gesture_clock: float = 0.0
var _idle_frame: int = 0
# Tipo de edificio de la previsualización de colocación ("" = solo casillas).
var build_kind: String = ""
# Recursos tal como se muestran: id -> {type, pos, remaining, amount}. Durante la animación del
# turno se conserva el estado previo; la etapa nueva se aplica al terminar (FR-010).
var _shown_resources: Dictionary = {}
## Picos de las montañas conocidas: [{type, pos, variant}]. Solo dibujo; se rehace cuando cambia lo explorado.
var _peaks: Array[Dictionary] = []
# Redibujado de los aldeanos en reposo (trabajando) y último fotograma dibujado.
const UNIT_REDRAW_FPS := 8.0
## Con siluetas en marcha, para que anden sin saltos.
const LOOP_REDRAW_FPS := 30.0
## Segundos que la silueta se queda al final antes de volver a empezar, y los que tarda en aparecer o irse.
const LOOP_REST := 0.7
const LOOP_FADE := 0.25
## Fotogramas por segundo del fuego y el humo de los edificios dañados.
const FIRE_FPS := 8.0
var _unit_frame: int = 0
## Movimiento de las unidades en reposo y si se ve alguna en vuelo (que se mueve sin parar).
var _rest := UnitRest.new()
var _airborne: bool = false


func _ready() -> void:
	art = ArtCatalog.load_default()
	visual = VisualState.load_default()
	# Orden de profundidad (FR-012): el dibujante ordena por la parte inferior de la huella.
	y_sort_enabled = true
	layer = TileMapLayer.new()
	layer.tile_set = _build_tile_set()
	add_child(layer)
	ground = GroundLayer.new()
	ground.setup(art, cell_to_world(Vector2i.ZERO))
	add_child(ground)
	depth = DepthLayer.new()
	depth.view = self
	add_child(depth)
	drawer = _EntityDrawer.new()
	drawer.view = self
	add_child(drawer)
	set_process(true)


func bind(game_session: GameSession) -> void:
	session = game_session
	show_final_state() # al cargar una partida no hay transición (edge case)
	session.state_changed.connect(refresh)
	session.turn_resolved.connect(_on_turn_resolved)
	session.troops_acted.connect(_on_troops_acted)
	session.phase_empty.connect(_on_phase_empty)
	refresh()


func set_selection(ids: Array[int]) -> void:
	selected_ids = ids.duplicate()
	_update_plans()
	drawer.queue_redraw()


## Qué hará cada unidad seleccionada el turno siguiente (#205): ruta de este turno y el resto. Se calcula
## sobre una copia del estado (`TurnResolver.preview_unit`): no cambia nada hasta terminar el turno.
func _update_plans() -> void:
	plans.clear()
	reach = {}
	if session == null or session.state == null:
		return
	if not session.is_resolving and SelectionRules.shows_reach(session.state, session.data, selected_ids, session.me):
		reach = CombatForecast.reach(session.state, session.data, selected_ids, session.me)
	for id in selected_ids:
		var u: Unit = session.state.units.get(id)
		if u != null and u.order != null and u.order.is_active():
			plans[id] = TurnResolver.preview_unit(session.state, session.data, id)


## Golpes sin repartir de la única tropa elegida: `{id, need, men, targets}` (`TurnResolver.preview_side`); {} si no le sobra ninguno o
## no hay a quién más pegar.
func spare_blows() -> Dictionary:
	if _animating or selected_ids.size() != 1:
		return {}
	var id: int = selected_ids[0]
	var out: Dictionary = (_planned.get("spare", {}) as Dictionary).get(id, {})
	if out.is_empty() or int(out["men"]) <= 0 or (out["targets"] as Dictionary).is_empty():
		return {}
	return out.merged({"id": id})


## Edificio resaltado (-1 = ninguno).
func set_selected_building(id: int) -> void:
	selected_building_id = id
	drawer.queue_redraw()


## Casillas a las que dispara el edificio seleccionado, tal como lo conoce el jugador; vacío si no dispara.
func building_reach() -> Rect2i:
	if session == null or session.state == null or not session.state.buildings.has(selected_building_id):
		return Rect2i()
	for b: Building in known_buildings():
		if b.id == selected_building_id:
			var shot: Dictionary = Defensas.shot_of(session.state, session.data, b)
			return Rect2i() if shot.is_empty() else Defensas.reach_rect(b, shot["range"], session.state.map)
	return Rect2i()


## Ruta prevista de la unidad `unit_id` (FR-007), con lo andado al acabar cada turno. `cells` vacío la oculta.
func set_preview(unit_id: int, cells: Array[Vector2i], turns: int, stops: Array[int] = [], places: Dictionary = {}) -> void:
	preview_places = places
	preview_stops = stops
	preview_unit_id = unit_id
	preview_cells = cells.duplicate()
	preview_turns = turns
	drawer.queue_redraw()


## Huella 2×2 fantasma al colocar un edificio (verde si es válida, roja si no). Vacío la oculta.
func set_build_preview(cells: Array[Vector2i], valid: bool, kind: String = "") -> void:
	build_cells = cells.duplicate()
	build_valid = valid
	build_cell_validity.clear()
	build_kind = kind
	drawer.queue_redraw()


## Previsualización por tramo de una línea de muralla; las casillas inválidas se marcan en rojo.
func set_wall_preview(cells: Array[Vector2i], validity: Array[bool]) -> void:
	build_cells = cells.duplicate()
	build_cell_validity = validity.duplicate()
	build_valid = true
	for valid: bool in validity:
		if not valid:
			build_valid = false
			break
	build_kind = "wall"
	drawer.queue_redraw()


## Barra de vida de una casilla: ancho y alto.
const CELL_BAR := Vector2(48, 8)
## Altura de la barra de quien vuela: por encima de su dibujo, no de su casilla.
const FLYING_BAR := -96.0


## Una sola barra por casilla y bando: la vida sumada de quienes están en ella. `hits`: id de unidad -> daño previsto. Mientras se
## mueven, solo van juntos los que andan pegados. Devuelve {at, hp, max, hit, defends}.
func health_groups(hits: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var by_cell: Dictionary = {}
	for u: Unit in session.state.units.values():
		if not unit_shown(u):
			continue
		var hp: int = shown_unit_hp(u) # quien muere este turno la lleva hasta que se le ve caer
		if hp <= 0:
			continue
		var at: Vector2 = unit_world_pos(u) + flight_offset(u) + Vector2(0, FLYING_BAR if u.flying else -46.0 if u.squad > 1 else -42.0)
		var group: Dictionary = {}
		var key: Array = [u.owner, u.pos]
		for g: Dictionary in by_cell.get(key, []):
			if (g["at"] as Vector2).distance_to(at) < 28.0:
				group = g
		if group.is_empty():
			group = {"at": at, "hp": 0, "max": 0, "hit": 0, "defends": false}
			by_cell.get_or_add(key, []).append(group)
			out.append(group)
		group["hp"] += hp
		group["max"] += u.max_hp
		group["hit"] += int(hits.get(u.id, 0))
		group["defends"] = group["defends"] or (u.defending and session.data.is_military(u.kind))
	return out


## Posición en pantalla de la unidad (con animación en curso si la hay).
func unit_world_pos(u: Unit) -> Vector2:
	if animator != null:
		var a: TurnAnimator = animator
		var p: Vector2 = a.position_of(u.id)
		if p == Vector2.INF:
			p = cell_to_world(shown_cell(u))
		return p + (Vector2.ZERO if u.squad > 1 else a.nudge_of(u.id)) # en una escuadra se mueve cada figura
	return cell_to_world(shown_cell(u))


## Casilla en la que se enseña una unidad: por la que va si se está animando el turno; si no, la suya, o donde cayó si ha
## muerto este turno.
func shown_cell(u: Unit) -> Vector2i:
	if _animating and animator != null:
		var p: Vector2 = animator.position_of(u.id)
		if p != Vector2.INF:
			return layer.local_to_map(p)
	return _fallen.get(u.id, u.pos) if u.dead else u.pos


## Cambia la velocidad de animación; si el turno se está animando y se elige `skip`, termina ya.
func set_anim_speed(speed: String) -> void:
	if not TurnAnimator.SPEEDS.has(speed):
		return
	anim_speed = speed
	if speed == "skip":
		skip_animation()


## Termina de inmediato la animación en curso y deja el estado final.
func skip_animation() -> void:
	if animator != null and _animating:
		animator.skip()
		_reproducir_sonidos_hasta(INF, true)
		_finish_animation()


## Muestra edificios, recursos y unidades en su estado final, sin animación (p. ej. al cargar).
func show_final_state() -> void:
	if camera != null and camera.cinema:
		camera.cinema = false
		cinema_changed.emit(false)
	animator = null
	_fallen.clear()
	_animating = false
	_sound_cues.clear()
	_sound_cue_index = 0
	_facing.clear()
	_rest.clear()
	_sync_shown_resources()


static func _hit_of(ev: Dictionary) -> Dictionary:
	return {"attacker": int(ev.get("attacker_id", -1)), "victim": int(ev.get("victim_id", -1)),
		"building": int(ev.get("building_id", -1)) if String(ev["type"]) == "attacked" else -1, "damage": int(ev["damage"]), "n": int(ev.get("n", -1)),
		"ranged": bool(ev.get("ranged", false)) or String(ev["type"]) == "defense_shot", "was": int(ev.get("was", -1))}


## Animación de la hoja del aldeano: la del turno si la hay; si no, según lo que hace en reposo.
func unit_anim(u: Unit, sim: TurnAnimator = null) -> String:
	if sim != null:
		return sim.anim_of(u.id)
	var playing: TurnAnimator = animator
	if playing != null:
		var a: String = playing.anim_of(u.id)
		if a != "idle":
			return a
	return _rest_anim(u)


## Animación de trabajo de un aldeano parado junto a su objetivo; "idle" si no trabaja.
func _rest_anim(u: Unit) -> String:
	if session == null or session.state == null or u.order == null or not u.order.is_active():
		return "idle"
	var s: GameState = session.state
	match u.order.type:
		Order.TYPE_BUILD:
			var b: Building = s.buildings.get(u.order.target_building_id)
			if b != null and not b.complete and b.is_adjacent(u.pos):
				return "build"
		Order.TYPE_FARM:
			var f: Building = s.buildings.get(u.order.target_building_id)
			if f != null and f.occupies(u.pos):
				return "farm"
		Order.TYPE_GATHER:
			var r: ResourceNode = s.resources.get(u.order.target_resource_id)
			if r != null and maxi(absi(r.pos.x - u.pos.x), absi(r.pos.y - u.pos.y)) <= 1:
				return TurnAnimator.gather_action(r.type, r.id)
	return "idle"


## Fila de dirección del aldeano: la de su movimiento, o la de su objetivo si trabaja parado.
func unit_facing(u: Unit, sim: TurnAnimator = null, figure: int = 0) -> int:
	var playing: TurnAnimator = sim if sim != null else animator
	if playing != null:
		var d: Vector2i = playing.facing_of(u.id)
		if playing.anim_of(u.id) == "attack" and playing.strike_facing_of(u.id, figure) != Vector2i.ZERO:
			d = playing.strike_facing_of(u.id, figure)
		elif sim == null and not playing.anim_of(u.id).begins_with("walk") and playing.look_of(u.id) != Vector2i.ZERO:
			d = playing.look_of(u.id) # planta cara a quien le ataca
		elif sim == null and not playing.anim_of(u.id).begins_with("walk") and _asked_look(u) != Vector2i.ZERO:
			d = _asked_look(u)
		if sim != null and d == Vector2i.ZERO: # espera el momento de pegar mirando a su objetivo
			d = sim.strike_facing_of(u.id, figure)
		if sim != null:
			return SpriteAnimator.direction_index(d)
		if d != Vector2i.ZERO and figure != 0:
			return SpriteAnimator.direction_index(d)
		if d != Vector2i.ZERO:
			_facing[u.id] = SpriteAnimator.direction_index(d)
			return _facing[u.id]
	var target: Variant = _work_target(u)
	if target != null:
		var v: Vector2i = (target as Vector2i) - u.pos
		if v != Vector2i.ZERO:
			_facing[u.id] = SpriteAnimator.direction_index(v)
	elif _asked_look(u) != Vector2i.ZERO:
		_facing[u.id] = SpriteAnimator.direction_index(_asked_look(u))
	return int(_facing.get(u.id, 0))


## Hacia dónde le ha pedido el jugador que mire, si ya ha llegado (`Order.look`).
func _asked_look(u: Unit) -> Vector2i:
	return u.order.look if u.order != null and u.is_idle() else Vector2i.ZERO


func _work_target(u: Unit) -> Variant:
	if _rest_anim(u) == "idle":
		return null
	var s: GameState = session.state
	match u.order.type:
		Order.TYPE_BUILD:
			return (s.buildings[u.order.target_building_id] as Building).origin + Vector2i(1, 1)
		Order.TYPE_GATHER:
			return (s.resources[u.order.target_resource_id] as ResourceNode).pos
	return null


## Con las tropas por orden: enseña ya lo que acaba de hacer una orden, golpe a golpe y sin mover la cámara; se puede seguir jugando.
func _on_troops_acted(events: Array[Dictionary]) -> void:
	skip_animation()
	_at_once = true
	_on_turn_resolved(events)
	_at_once = false


var _at_once: bool = false
## Lo que se anima es una orden recién dada, no un turno.
var _acting: bool = false
## La animación acaba de empezar: su primer fotograma no cuenta lo que se ha tardado en calcular el turno, que se saltaría.
var _fresh: bool = false
const FIRST_STEP := 1.0 / 30.0


## ¿Hay alguien andando por una orden recién dada? Antes de acabar el turno se le deja llegar; los golpes no se esperan.
func walking_now() -> bool:
	return _animating and _acting and animator.groups.is_empty()


func _on_phase_empty() -> void:
	animator = null
	_animating = false
	_finish_next_frame()


## Avisa de que se ha acabado de enseñar, después de dibujar: lo que se calcula entonces para el juego, y así no van dos cálculos seguidos
## sin que la pantalla se mueva.
func _finish_next_frame() -> void:
	if is_inside_tree():
		get_tree().process_frame.connect(func() -> void: animation_finished.emit(), CONNECT_ONE_SHOT)
	else:
		animation_finished.emit.call_deferred()


func _on_turn_resolved(events: Array[Dictionary]) -> void:
	_acting = _at_once
	# El nacido ya está en `state.units` (seleccionable y con órdenes como los iniciales).
	var hints: Dictionary = {}
	ghosts.clear()
	corpses.clear()
	_ranks.clear()
	_wheel.clear()
	_fallen.clear()
	_evolved_from.clear()
	for i in events.size():
		events[i]["n"] = i
	events = TurnAnimator.halt_fallen(events)
	_all_events = events
	for ev: Dictionary in events:
		if ev.has("evolved"):
			_evolved_from.merge(ev["evolved"])
		if String(ev["type"]) == "died":
			_fallen[int(ev["victim_id"])] = ev["pos"]
		if String(ev["type"]) in ["died", "sheltered"]: # ya no están en el estado: se dibujan hasta que caen o entran
			var g := Unit.new()
			g.id = TurnAnimator.event_unit(ev)
			if session.state.units.has(g.id):
				continue
			g.kind = String(ev["kind"])
			g.pos = ev["pos"]
			g.owner = String(ev.get("owner", Unit.OWNER_PLAYER))
			g.dead = ev["type"] == "died"
			g.squad = session.data.squad(g.kind) if not g.dead else 1
			ghosts[g.id] = g
	for u: Unit in session.state.units.values():
		if u.carry_amount > 0:
			hints[u.id] = {"carry": u.carry_type}
		if u.squad > 1:
			hints.get_or_add(u.id, {})["squad"] = u.squad
	_last_events = events
	_last_scenes = _pick_scenes(events)
	_hits.clear()
	for ev: Dictionary in events:
		if String(ev["type"]) in ["attacked", "defense_shot"]:
			_hits.append(_hit_of(ev))
	_last_hints = hints
	_play(events, hints)
	if animator.duration <= 0.0: # sin eventos o velocidad `skip`: estado final directo
		_reproducir_sonidos_hasta(INF, true)
		animator = null
		ghosts.clear()
		_animating = false
		_sync_shown_resources()
		if _at_once:
			animation_finished.emit.call_deferred()
		else:
			_finish_next_frame()
	else:
		_animating = true
		_fresh = true


## Escenas del turno que enseñará la cámara; ninguna si no hay cámara o el jugador la ha quitado.
func _pick_scenes(events: Array[Dictionary]) -> Array[Dictionary]:
	if camera == null or not guided_camera or anim_speed == "skip" or _at_once:
		return []
	var v: Vision = _shown_vision if _shown_vision != null else session.screen_vision()
	var after: Vision = session.screen_vision()
	return TurnScenes.pick(events, session.state, session.data, session.me,
		func(cell: Vector2i) -> bool: return v == null or v.is_visible(cell),
		func(cell: Vector2i) -> bool: return after == null or after.is_visible(cell))


## ¿Se ve algo de lo que pasa en `events`?
func _any_seen(events: Array[Dictionary]) -> bool:
	var after: Vision = session.screen_vision()
	if after == null:
		return true
	var before: Vision = _shown_vision if _shown_vision != null else after
	for ev in events:
		var cells: Array = [ev.get("from"), ev.get("to"), ev.get("pos")]
		cells.append_array(ev.get("path", []))
		if cells.any(func(c: Variant) -> bool: return c is Vector2i and (before.is_visible(c) or after.is_visible(c))):
			return true
	return false


## Prepara la animación y el sonido de `events`, por escenas si las hay.
func _play(events: Array[Dictionary], hints: Dictionary) -> void:
	var seconds: float = visual.turn_duration(anim_speed)
	var ctx: Dictionary = GuionSonoro.contexto(session)
	_scene = {}
	_lit.clear()
	_open_ground.clear()
	_sound_cue_index = 0
	if _last_scenes.is_empty():
		if camera != null and camera.cinema: # el turno anterior no llegó a acabar su combate: sin esto los paneles no volverían
			camera.leave_cinema(0.4)
			cinema_changed.emit(false)
		if not _any_seen(events):
			seconds = 0.0 # un bando que se mueve donde no lo ves no te hace esperar
		animator = TurnAnimator.build(events, cell_to_world, anim_speed, seconds, hints, true, 0.14 if anim_speed == "fast" else 0.2) # los golpes, uno detrás de otro
		_sound_cues = GuionSonoro.construir(events, animator, cell_to_world, ctx,
			GuionSonoro.trabajo_en_reposo(session.state, animator), Enganches.PASOS_ACTIVOS)
		return
	camera.cinema = not session.watching and _last_scenes.any(func(scene: Dictionary) -> bool: return scene.has("fight"))
	cinema_changed.emit(camera.cinema)
	var show: TurnShow = TurnShow.build_show(events, _last_scenes, cell_to_world, anim_speed, seconds, hints, camera.is_set_for)
	animator = show
	_sound_cues = []
	var parts: Array[Dictionary] = show.parts()
	for i in parts.size():
		var part: TurnAnimator = parts[i]["animator"]
		var last: bool = i == parts.size() - 1
		var resting: Array[Dictionary] = []
		if last:
			resting = GuionSonoro.trabajo_en_reposo(session.state, show)
		for cue in GuionSonoro.construir(parts[i]["events"], part, cell_to_world, ctx, resting, Enganches.PASOS_ACTIVOS):
			cue["t"] += float(parts[i]["start"])
			_sound_cues.append(cue)
	_sound_cues.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["t"] < b["t"])
	camera.start_following()


## Combates del último turno que ha visto el jugador: `[{title, lines}]`.
func fights() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var v: Vision = session.screen_vision()
	for scene in TurnScenes.pick(_all_events, session.state, session.data, session.me,
			func(cell: Vector2i) -> bool: return v == null or v.is_visible(cell)):
		if not scene.has("fight"):
			continue
		var mine: Array[Dictionary] = _all_events.filter(func(ev: Dictionary) -> bool:
			return (scene["units"] as Dictionary).has(int(ev.get("attacker_id", ev.get("victim_id", -1)))))
		out.append({"title": scene["title"], "lines": FightLog.lines(mine, session.state, session.data, session.me)})
	return out


## ¿Se puede volver a ver el último turno? Solo si tuvo algo que enseñar.
func can_replay() -> bool:
	return not _animating and not _last_scenes.is_empty() and camera != null and anim_speed != "skip"


## Vuelve a enseñar el último turno. No cambia nada de la partida.
func replay() -> void:
	if not can_replay():
		return
	_acting = false
	_play(_last_events, _last_hints)
	_sound_cues.clear()
	_animating = true


## Lleva la cámara a la escena que toca y avisa de su rótulo.
func _follow_scene() -> void:
	if not animator is TurnShow:
		return
	var now: Dictionary = (animator as TurnShow).scene_now()
	var changed: bool = now.get("part", -1) != _scene.get("part", -1)
	var title: String = (animator as TurnShow).title_now()
	if title != _shown_title:
		_shown_title = title
		scene_changed.emit(title)
	if changed:
		_fight_lines = FightLog.lines(now.get("events", [] as Array[Dictionary]), session.state, session.data, session.me)
	var blows: int = (animator as TurnShow).blows_so_far(now).size()
	if blows != _told or changed:
		_told = blows
		fight_told.emit(_fight_lines.slice(0, _told))
	if not changed:
		var shot: Dictionary = (animator as TurnShow).shot_now()
		if not shot.is_empty() and shot["at"] != _shot_at:
			_shot_at = shot["at"]
			if camera.worth_moving(shot["area"]):
				camera.travel_to(shot["area"], shot["pan"])
		return
	_scene = now
	_shot_at = -1.0
	if not now.is_empty() and (now["pan"] > 0.0 or not camera.is_set_for(null, now["area"])):
		camera.travel_to(now["area"], maxf(now["pan"], 0.3))


## Daño que aún no se ha visto llegar a una unidad (o a un edificio): la barra de vida baja con cada golpe.
func pending_damage(unit_id: int, building_id: int = -1) -> int:
	var out: int = _pending(animator, _hits, unit_id, building_id) if animator != null else 0
	return out


static func _pending(anim: TurnAnimator, hits: Array[Dictionary], unit_id: int, building_id: int) -> int:
	var out: int = 0
	for h in hits:
		var mine: bool = h["victim"] == unit_id if building_id < 0 else h["building"] == building_id
		if mine and not anim.landed(h):
			out += h["damage"]
	return out


## Vida de una unidad tal y como se está enseñando.
func shown_unit_hp(u: Unit) -> int:
	if animator == null:
		return u.hp
	var start: int = -1
	var landed: int = 0
	var waiting: int = 0
	for h in _hits:
		if h["victim"] == u.id:
			start = maxi(start, h["was"])
			if animator.landed(h):
				landed += h["damage"]
			else:
				waiting += h["damage"]
	if waiting == 0:
		return u.hp
	return mini(u.hp + waiting, u.max_hp) if start < 0 else maxi(start - landed, 0)


## Figuras de `u` que se dibujan en pie: durante la animación, las que aún no han recibido el golpe que las tumba.
func standing(u: Unit) -> int:
	if u.squad <= 1 or (u.dead and animator != null and not _hits.any(func(h: Dictionary) -> bool: return h["victim"] == u.id)):
		return u.men()
	return u.figures(shown_unit_hp(u))


## Cuánto se separan en una granja las figuras del grupo que la cultiva, sobre su formación, y lo que tardan en hacerlo.
const FARM_SPREAD := 2.6
const FARM_SPREAD_TIME := 0.5
var _apart: Dictionary = {} # grupo que cultiva -> lo que se ha separado ya, 0..1


func _spread_farmers(delta: float) -> void:
	for u: Unit in session.state.units.values():
		var tills: bool = u.squad > 1 and u.order != null and u.order.type == Order.TYPE_FARM and unit_anim(u) == "farm"
		var now: float = move_toward(_apart.get(u.id, 0.0), float(tills), delta / FARM_SPREAD_TIME)
		if now > 0.0:
			_apart[u.id] = now
		else:
			_apart.erase(u.id)


## Hacia dónde mira la escuadra `u` entera, en casillas (`UnitSlots.heading_of`).
func _front(u: Unit, sim: TurnAnimator = null) -> float:
	return UnitSlots.heading_of(unit_facing(u, sim, -1))


## Sitio de cada figura de `u` con la escuadra completa: dos jinetes giran con ella para ir siempre uno al lado del otro.
func formation_of(u: Unit) -> Array[Vector2]:
	return UnitSlots.formation(u.men(), _wheel[u.id] if _wheel.has(u.id) else _front(u))


## Dónde se dibuja cada figura en pie de `u`.
func figure_spots(u: Unit) -> Array[Vector2]:
	var at: Vector2 = unit_world_pos(u) + flight_offset(u)
	var out: Array[Vector2] = []
	var spots: Array = _ranks.get(u.id, formation_of(u)).slice(0, standing(u))
	var apart: float = _apart.get(u.id, 0.0)
	if apart > 0.0: # cultivan: cada uno en una parte de la granja, esté el grupo en la casilla que esté
		var farm: Building = session.state.buildings.get(u.order.target_building_id) if u.order != null else null
		if farm != null:
			var middle: Vector2 = (cell_to_world(farm.origin) + cell_to_world(farm.origin + farm.size - Vector2i.ONE)) / 2.0
			for i in spots.size():
				spots[i] = (spots[i] as Vector2).lerp(middle - at + UnitSlots.OFFSETS[i % UnitSlots.OFFSETS.size()] * FARM_SPREAD, apart)
	for i in spots.size():
		out.append(at + spots[i] + (animator.nudge_of(u.id, i) if animator != null and u.squad > 1 else Vector2.ZERO))
	return out


## La vuelta que está dando una unidad en vuelo (`UnitRest.advance`); {} si no vuela o su hoja no la tiene.
func orbit_of(u: Unit) -> Dictionary:
	if not u.flying:
		return {}
	var kind: String = shown_kind(u)
	var civ: String = session.state.civ_of(u.owner)
	var sheet: String = VisualState.unit_sheet(session.data.sprite_kind(kind, civ), "idle", art, civ, session.state.age_of(u.owner), kind)
	if art.get_entry(sheet).get("rest", "") != "orbit":
		return {}
	var resting: bool = not u.dead and unit_anim(u) == "idle"
	return _rest.advance(u.id, _clock, resting, 0 if resting else unit_facing(u))


## Lo que se aparta del centro de su casilla una unidad que da vueltas en el aire, en píxeles.
func flight_offset(u: Unit) -> Vector2:
	if orbit_of(u).is_empty():
		return Vector2.ZERO
	var cells: Vector2 = _rest.offset(u.id)
	return Vector2(cells.x - cells.y, cells.x + cells.y) * Vector2(TILE_SIZE) / 2.0


## Radios del aro de `u` en el suelo.
static func ring_of(u: Unit) -> Vector2:
	return Vector2(14, 7) if u.squad <= 1 else (Vector2(26, 13) if u.squad == 2 else Vector2(30, 15))


## Figuras caídas en el turno que se está viendo, `{u, pos, row, at}`: se quedan en el suelo hasta que acaba la animación.
var corpses: Array[Dictionary] = []
var _ranks: Dictionary = {} # escuadra -> sitio de cada figura en pie, desde el centro de la casilla, mientras se ve el turno
## Lo que corre una figura para ocupar el sitio de otra que ha caído, en píxeles por segundo.
const CLOSE_RANKS := 45.0
var _wheel: Dictionary = {} # pareja de jinetes -> hacia dónde está formada mientras se ve el turno: gira poco a poco
## Lo que gira una pareja de jinetes al cambiar de rumbo, en radianes por segundo.
const WHEEL := 8.0


## Apunta las figuras de `u` que caen en este fotograma: las que están del lado del golpe. Las demás cierran filas.
func _drop_fallen(u: Unit) -> void:
	var now: int = standing(u)
	if not _ranks.has(u.id):
		_ranks[u.id] = formation_of(u).slice(0, now)
	var spots: Array[Vector2] = _ranks[u.id]
	var push: Vector2 = animator.last_push(u.id) if spots.size() > now else Vector2.ZERO
	while spots.size() > now:
		var hit: int = spots.size() - 1
		for i in range(spots.size() - 2, -1, -1):
			if spots[i].dot(push) < spots[hit].dot(push) - 0.01:
				hit = i
		corpses.append({"u": u, "pos": unit_world_pos(u) + spots[hit], "row": unit_facing(u), "at": animator.time})
		spots.remove_at(hit)


func _close_ranks(delta: float) -> void:
	for id: int in _ranks:
		var u: Unit = session.state.units.get(id)
		if u == null:
			continue
		if u.squad == 2:
			_wheel[id] = rotate_toward(_wheel.get(id, _front(u)), _front(u), WHEEL * delta)
			if _ranks[id].size() == 2:
				_ranks[id] = formation_of(u)
				continue
		if animator.anim_of(id) == "attack":
			continue
		var form: Array[Vector2] = formation_of(u)
		for i in (_ranks[id] as Array[Vector2]).size():
			_ranks[id][i] = (_ranks[id][i] as Vector2).move_toward(form[i], CLOSE_RANKS * delta)


## Vida de un edificio tal y como se está enseñando.
func shown_hp(b: Building) -> int:
	return mini(b.hp + pending_damage(-1, b.id), b.max_hp)


func _finish_animation() -> void:
	if animator is TurnShow:
		camera.stop_following()
		camera.leave_cinema(0.4)
		cinema_changed.emit(false)
		_shown_title = ""
		scene_changed.emit("")
		_told = 0
		fight_told.emit([] as Array[Dictionary])
	animator = null
	_evolved_from.clear()
	ghosts.clear()
	corpses.clear()
	_ranks.clear()
	_wheel.clear()
	_animating = false
	_sound_cues.clear()
	_sound_cue_index = 0
	_sync_shown_resources() # la etapa nueva del recurso se aplica al terminar el turno
	animation_finished.emit()
	drawer.queue_redraw()


## Marcador animado de una orden en `cell` (se elimina solo).
func add_marker(kind: String, cell: Vector2i) -> void:
	markers.add(kind, cell)
	drawer.queue_redraw()


func _update_hover() -> void:
	if session == null or session.state == null:
		return
	var c: Vector2i = world_to_cell(get_global_mouse_position())
	if not session.state.map.in_bounds(c) or (camera != null and camera.cinema):
		c = Vector2i(-1, -1)
	if c != hover_cell:
		hover_cell = c
		drawer.queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	_update_hover()
	if session != null and session.state != null:
		_spread_farmers(delta)
	if not markers.is_empty():
		markers.advance(delta)
		drawer.queue_redraw()
	if not _animating:
		_gesture_clock += delta
		var f: int = int(_clock * BUILDING_FPS)
		var uf: int = int(_clock * (UNIT_REDRAW_FPS if _loops.is_empty() and not _airborne else LOOP_REDRAW_FPS))
		if f != _idle_frame or uf != _unit_frame:
			_idle_frame = f
			_unit_frame = uf
			drawer.queue_redraw()
		return
	if frozen:
		drawer.queue_redraw()
		return
	if _fresh:
		_fresh = false
		delta = minf(delta, FIRST_STEP)
	var step: float = delta * ((animator as TurnShow).pace() if animator is TurnShow else 1.0)
	_gesture_clock += step
	animator.advance(step)
	_close_ranks(delta)
	_follow_scene()
	_open_fog()
	_reproducir_sonidos_hasta(animator.time)
	if animator.is_finished():
		_finish_animation()
		return
	drawer.queue_redraw()


func _reproducir_sonidos_hasta(tiempo: float, solo_avisos: bool = false) -> void:
	while _sound_cue_index < _sound_cues.size() \
			and float(_sound_cues[_sound_cue_index]["t"]) <= tiempo:
		var cue: Dictionary = _sound_cues[_sound_cue_index]
		if not solo_avisos or bool(cue.get("aviso", false)):
			AudioHub.reproducir(StringName(cue["sonido"]), cue.get("pos"))
		_sound_cue_index += 1


## Mapa y semilla de lo que se está enseñando: si cambian, `refresh` vuelve a copiar los recursos.
var _shown_key: Array = []
var _site_turns: Dictionary = {} # obra propia -> turnos que le faltan (`WorkSplit.turns_left`)


func refresh() -> void:
	if session == null or session.state == null:
		_shown_key = []
		_synced = []
		ground.clear()
		depth.clear()
		return
	var m: GameMap = session.state.map
	var key: Array = [m.get_instance_id(), session.state.seed, m.width, m.height, m.terrain, m.biome]
	if key != _shown_key:
		_shown_key = key
		_synced = []
		depth.clear()
		_sync_shown_resources()
	elif not _animating:
		_sync_shown_resources()
	_site_turns.clear()
	for b: Building in session.state.buildings.values():
		if b.owner == session.me and not b.complete and not b.is_ruined():
			_site_turns[b.id] = WorkSplit.turns_left(session.state, session.data, b)
	# A mitad de ronda no se dibuja lo que hará cada una, y calcularlo pararía la pantalla.
	_planned = {} if session.watching or session.mid_round() else TurnResolver.preview_side(session.state, session.data, session.me)
	for id: int in _planned.get("ends", {}): # mira hacia donde va
		_facing[id] = SpriteAnimator.direction_index(_planned["ends"][id] - (session.state.units[id] as Unit).pos)
	_loops.clear()
	for id: int in _planned.get("events", {}):
		var events: Array[Dictionary] = _planned["events"][id]
		var steps: int = 0
		for i in events.size():
			events[i]["n"] = i
			steps += (events[i].get("path", []) as Array).size()
		_loops[id] = TurnAnimator.build(events, cell_to_world, "normal", 2.0 + steps * TurnAnimator.STEP_TIME,
			{id: {"squad": (session.state.units[id] as Unit).men()}}, true)
	_airborne = session.state.units.values().any(func(u: Unit) -> bool: return u.flying and unit_shown(u))
	_update_plans()
	drawer.queue_redraw()


## Tropas que han evolucionado en el turno que se está viendo -> lo que eran: luchan y andan así hasta que acaba la animación.
var _evolved_from: Dictionary = {}


## Tipo con el que se dibuja ahora una unidad.
func shown_kind(u: Unit) -> String:
	return String(_evolved_from.get(u.id, u.kind)) if _animating else u.kind


## Pone la silueta de `id` en el momento del bucle que toca y devuelve su opacidad: aparece, hace lo suyo, espera y se va.
func _advance_loop(id: int) -> float:
	var sim: TurnAnimator = _loops[id]
	var length: float = sim.duration + LOOP_REST
	var t: float = fmod(_clock, length)
	sim.time = minf(t, sim.duration)
	return clampf(minf(t, length - t) / LOOP_FADE, 0.0, 1.0)


## Casillas de tierra pisada que el jugador conoce: bajo las minas y bajo los edificios. Con `v`, las que conoce esa visión.
func _dirt_cells(v: Vision = null) -> Dictionary:
	var out := {}
	for r: Dictionary in (v.seen_resources if v != null else _shown_resources).values():
		if r["type"] == "gold" or r["type"] == "stone":
			out[r["pos"]] = true
	var places: Array = v.seen_buildings.values() if v != null else known_buildings()
	for b in places:
		for y in b["size"].y:
			for x in b["size"].x:
				out[b["origin"] + Vector2i(x, y)] = true
	return out


## Visión que se dibuja. Durante la animación del turno es una copia de la del turno anterior que se va abriendo según andan las
## unidades propias (`_open_fog`); al terminar, la real. Lo que se deja de ver no se tapa hasta entonces.
var _shown_vision: Vision = null
## Unidad propia -> casilla desde la que ya ha abierto la niebla en esta animación; `escena N` -> true.
var _lit: Dictionary = {}
## Suelo tal y como quedará al acabar el turno, del que se copian las casillas que se abren.
var _open_ground := PackedByteArray()
## Casillas que se destapan alrededor de un enemigo avistado cuando la cámara llega a él.
const SIGHTED_RADIUS := 3


## Abre la niebla alrededor de las unidades propias según andan y, al llegar a su escena, alrededor de los enemigos avistados.
func _open_fog() -> void:
	var after: Vision = session.screen_vision()
	if _shown_vision == null or after == null:
		return
	var lit: Array = []
	for u: Unit in session.state.units.values():
		if u.owner != session.me or u.dead or animator.position_of(u.id) == Vector2.INF:
			continue
		var cell: Vector2i = shown_cell(u)
		if _lit.get(u.id) != cell:
			_lit[u.id] = cell
			lit.append([cell, session.state.mods_of(u.owner, session.data).vision_radius(u.kind, session.data.vision_radius(u.kind))])
	if not _scene.is_empty() and animator.time >= float(_scene["play"]) and not _lit.has("escena %d" % _scene["part"]):
		_lit["escena %d" % _scene["part"]] = true
		for c: Vector2i in _last_scenes[_scene["part"]].get("seen", []):
			for y in range(-SIGHTED_RADIUS, SIGHTED_RADIUS + 1):
				for x in range(-SIGHTED_RADIUS, SIGHTED_RADIUS + 1):
					if x * x + y * y <= SIGHTED_RADIUS * SIGHTED_RADIUS and after.is_visible(c + Vector2i(x, y)):
						lit.append([c + Vector2i(x, y), 0])
	var opened: PackedInt32Array = _shown_vision.open(lit, after, session.state)
	if opened.is_empty():
		return
	_synced = []
	for id in _shown_vision.seen_resources:
		if not _shown_resources.has(id):
			_show_resource(id, _shown_vision.seen_resources[id])
	if _open_ground.is_empty():
		_open_ground = GroundLayer.build_cells(session.state.map, after, _dirt_cells(after))
	ground.open(opened, _open_ground)
	for i in opened:
		if session.state.map.terrain[i] == GameMap.TERRAIN_MOUNTAIN:
			_place_peaks()
			break
	depth.open(opened, session.state.map.width)


func _show_resource(id: int, seen: Dictionary) -> void:
	_shown_resources[id] = {"type": seen["type"], "pos": seen["pos"], "remaining": seen["remaining"],
		"kind": seen.get("kind", ""), "amount": session.data.resource_amount(seen["type"], seen.get("kind", ""))}


func _drawn_vision() -> Vision:
	if _animating and _shown_vision != null:
		return _shown_vision
	return session.screen_vision()


## Color de la barra de vida: verde (> 50 %), amarillo (> 25 %) o rojo.
static func hp_color(ratio: float) -> Color:
	if ratio > 0.5:
		return Color(0.3, 0.85, 0.3)
	if ratio > 0.25:
		return Color(0.95, 0.8, 0.2)
	return Color(0.9, 0.2, 0.2)


## Si se dibuja (y se puede seleccionar) la unidad. Fuera de la animación, solo las vivas y donde hay visión actual (FR-007).
## Durante la animación las propias se dibujan siempre y las demás, mientras la casilla por la que van se ve.
func unit_shown(u: Unit) -> bool:
	if u.dead and not _animating: # sigue en el estado hasta el turno siguiente, pero ya ha caído
		return false
	var v: Vision = _drawn_vision()
	if u.owner == session.me and _animating:
		return true
	return v == null or v.is_visible(shown_cell(u))


## ¿Ha llegado ya a la puerta quien se pone a salvo este turno?
func has_entered(id: int) -> bool:
	return animator == null or float(animator.step_of(id).get("move_time", 0.0)) <= 0.0 or animator.time >= animator.action_start(id)


## Id del bioma de una casilla (`meadow`, `forest`, `desert`, `snow`): elige el árbol que se dibuja.
func biome_id_at(p: Vector2i) -> String:
	var m: GameMap = session.state.map
	var ids: Array[String] = session.data.biome_ids()
	if m == null or not m.in_bounds(p):
		return "meadow"
	var i: int = m.get_biome(p)
	return ids[i] if i >= 0 and i < ids.size() else "meadow"


## Dibujo de un recurso, un hallazgo o una montaña de los que se enseñan (`_shown_resources`, `_peaks`).
func resource_key(shown: Dictionary) -> String:
	return ArtVariation.resource_art_key(shown["type"], session.state.seed, shown["pos"], biome_id_at(shown["pos"]),
		String(shown.get("kind", "")))


## Columna de su hoja: su variante o, si se gasta, la etapa en la que está (`VisualState.resource_stage`).
func resource_frame(shown: Dictionary, key: String) -> int:
	if shown.has("variant"):
		return int(shown["variant"])
	var stage: String = visual.resource_stage(ArtVariation.resource_stage_kind(shown["type"]), int(shown["remaining"]),
		int(shown["amount"]))
	return mini(int(ArtVariation.STAGE_FRAME[stage]), int(art.get_entry(key)["frames"]) - 1)


func _knows_resource(id: int) -> bool:
	var v: Vision = _drawn_vision()
	return v == null or v.knows_resource(id)


## Unidades que se resaltan bajo el ratón en `cell` (FR-024): solo las que el jugador ve ahora. Sobre una zona sin
## descubrir no se resalta nada.
func hovered_units(cell: Vector2i) -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in session.state.units.values():
		if u.pos == cell and not selected_ids.has(u.id) and unit_shown(u):
			out.append(u)
	return out


## Edificios que se resaltan bajo el ratón en `cell`: solo los que el jugador ve o recuerda.
func hovered_buildings(cell: Vector2i) -> Array[Building]:
	var out: Array[Building] = []
	for b: Building in known_buildings():
		if b.occupies(cell) and b.id != selected_building_id:
			out.append(b)
	return out


func _knows_building(id: int) -> bool:
	var v: Vision = _drawn_vision()
	if v == null or v.knows_building(id):
		return true
	var b: Building = session.state.buildings.get(id)
	return b != null and b.owner == session.me


## Edificios a dibujar: el estado real donde hay visión actual y la instantánea recordada donde no
## (FR-007). Los propios salen siempre del estado: una obra se ve en cuanto se coloca y se va en cuanto se cancela.
## Sin visión (tests antiguos) se muestra todo el estado.
func known_buildings() -> Array[Building]:
	var out: Array[Building] = []
	var v: Vision = _drawn_vision()
	if v == null:
		for b: Building in session.state.buildings.values():
			out.append(b)
		return out
	var ids: Array = v.seen_buildings.keys()
	for b: Building in session.state.buildings.values():
		if b.owner == session.me and not v.knows_building(b.id):
			ids.append(b.id)
	ids.sort()
	for id in ids:
		var live: Building = session.state.buildings.get(id)
		if live != null and live.owner == session.me:
			out.append(live)
			continue
		var snap: Dictionary = v.seen_buildings[id]
		if live == null and not _animating and String(snap.get("owner", Unit.OWNER_PLAYER)) == session.me:
			continue
		if live != null and v._any_visible(live.origin, live.size):
			out.append(live)
			continue
		var g: Building = _remembered(id, snap)
		if live != null:
			g.walkable = live.walkable
		out.append(g)
	return out


## Edificio recordado -> [la instantánea de la que sale, el edificio que se dibuja]. La visión hace otra instantánea si cambia
## algo, y así no se crean decenas de edificios en cada fotograma.
var _memories: Dictionary = {}


func _remembered(id: int, snap: Dictionary) -> Building:
	var kept: Array = _memories.get(id, [])
	if not kept.is_empty() and is_same(kept[0], snap):
		return kept[1]
	var g := Building.new()
	g.id = id
	g.kind = snap["kind"]
	g.owner = String(snap.get("owner", Unit.OWNER_PLAYER))
	g.origin = snap["origin"]
	g.size = snap["size"]
	g.complete = snap["complete"]
	g.progress = snap["progress"]
	g.effort = snap["effort"]
	g.monument_age = int(snap.get("monument_age", 0))
	g.repairing = bool(snap.get("repairing", false))
	g.hp = int(snap.get("hp", 0))
	g.max_hp = int(snap.get("max_hp", 0))
	_memories[id] = [snap, g]
	return g


## De qué visión salió la última copia de los recursos: con la misma no hay nada que volver a copiar. Pasa en cada orden, y son miles.
var _synced: Array = []
## Tierra pisada con la que se dibujó el suelo por última vez.
var _dirt: Dictionary = {}


## Copia los recursos del estado a lo que se muestra (también al cargar: sin transición, FR-010).
func _sync_shown_resources() -> void:
	var mine: Vision = session.screen_vision() if session != null else null
	var key: Array = [] if mine == null else [mine, mine._revision, mine.visible, mine.explored, mine.seen_resources.size()]
	if mine != null and key == _synced:
		var now: Dictionary = _dirt_cells() # con la misma niebla, el suelo solo cambia bajo lo que se construye o se quita
		if now == _dirt:
			return
		_dirt = now
		if ground.update_from(session.state.map, mine, now):
			_place_peaks()
			depth.sync()
		return
	_synced = [] if mine == null else [mine, mine._revision, mine.visible.duplicate(), mine.explored.duplicate(), key[4]]
	_shown_resources.clear()
	if session == null or session.state == null:
		return
	# La niebla se lee al terminar la animación del turno (contrato «Señales y turno»).
	_shown_vision = mine.duplicate() if mine != null else null
	var v: Vision = mine
	if v == null:
		for r: ResourceNode in session.state.resources.values():
			_shown_resources[r.id] = {"type": r.type, "pos": r.pos, "remaining": r.remaining, "kind": r.kind,
				"amount": session.data.resource_amount(r.type, r.kind)}
	else:
		# Lo nunca visto no se dibuja (FR-006); lo recordado sale de la instantánea (FR-007).
		for id in v.seen_resources:
			_show_resource(id, v.seen_resources[id])
	_dirt = _dirt_cells()
	if ground.update_from(session.state.map, mine, _dirt):
		_place_peaks()
	depth.sync()
	if drawer != null:
		drawer.queue_redraw()


## Un pico en casi todas las casillas de montaña conocidas: altos en el centro de la cordillera y bajos en el borde, para
## no tapar lo que hay detrás.
func _place_peaks() -> void:
	_peaks.clear()
	var m: GameMap = session.state.map
	var rock: int = GroundLayer.OF_TERRAIN[GameMap.TERRAIN_MOUNTAIN]
	for i in m.terrain.size():
		if m.terrain[i] != GameMap.TERRAIN_MOUNTAIN:
			continue
		var p := Vector2i(i % m.width, i / m.width)
		if ground.ground_at(p) != rock:
			continue
		var inside: bool = true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			inside = inside and ground.ground_at(p + d) == rock
		var h: int = ArtVariation.hash_cell(session.state.seed + 307, p.x, p.y)
		if h % 5 != 0:
			var high: bool = inside and (h >> 3) % 5 < 3
			_peaks.append({"type": "mountain", "pos": p, "variant": (h >> 6) % 2 + (0 if high else 2),
				"shift": Vector2((h >> 8) % 25 - 12, (h >> 13) % 11 - 5)})


func cell_to_world(p: Vector2i) -> Vector2:
	return layer.map_to_local(p)


func world_to_cell(world: Vector2) -> Vector2i:
	return layer.local_to_map(layer.to_local(world))


## Punto del mundo de un punto continuo del mapa en casillas (el centro de la casilla (x, y) es
## (x + 0.5, y + 0.5)). Lo usa el minimapa.
func point_to_world(p: Vector2) -> Vector2:
	var o: Vector2 = layer.map_to_local(Vector2i.ZERO)
	var ax: Vector2 = layer.map_to_local(Vector2i(1, 0)) - o
	var ay: Vector2 = layer.map_to_local(Vector2i(0, 1)) - o
	return o + ax * (p.x - 0.5) + ay * (p.y - 0.5)


## Punto continuo del mapa bajo una posición del mundo (inversa de `point_to_world`).
func world_to_point(world: Vector2) -> Vector2:
	var o: Vector2 = layer.map_to_local(Vector2i.ZERO)
	var ax: Vector2 = layer.map_to_local(Vector2i(1, 0)) - o
	var ay: Vector2 = layer.map_to_local(Vector2i(0, 1)) - o
	var w: Vector2 = layer.to_local(world) - o
	var det: float = ax.x * ay.y - ax.y * ay.x
	var a: float = (w.x * ay.y - w.y * ay.x) / det
	var b: float = (ax.x * w.y - ax.y * w.x) / det
	return Vector2(a + 0.5, b + 0.5)


## Rectángulo del mapa en coordenadas del mundo (para límites de cámara).
func world_bounds() -> Rect2:
	var m: GameMap = session.state.map
	var pts: Array[Vector2] = [
		cell_to_world(Vector2i(0, 0)), cell_to_world(Vector2i(m.width - 1, 0)),
		cell_to_world(Vector2i(0, m.height - 1)), cell_to_world(Vector2i(m.width - 1, m.height - 1)),
	]
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r.grow_individual(TILE_SIZE.x / 2.0, TILE_SIZE.y / 2.0, TILE_SIZE.x / 2.0, TILE_SIZE.y / 2.0)


func _diamond(center: Vector2, half_w: float, half_h: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, -half_h), center + Vector2(half_w, 0),
		center + Vector2(0, half_h), center + Vector2(-half_w, 0)])


## Contorno en el suelo de las casillas que ocupa algo de tamaño `size` desde `origin`: esquinas de arriba, derecha, abajo
## e izquierda.
func footprint(origin: Vector2i, size: Vector2i) -> PackedVector2Array:
	var half: Vector2 = Vector2(TILE_SIZE) / 2.0
	var last: Vector2i = origin + size - Vector2i.ONE
	return PackedVector2Array([
		cell_to_world(origin) + Vector2(0, -half.y), cell_to_world(Vector2i(last.x, origin.y)) + Vector2(half.x, 0),
		cell_to_world(last) + Vector2(0, half.y), cell_to_world(Vector2i(origin.x, last.y)) + Vector2(-half.x, 0)])


## Rejilla isométrica sin dibujo: solo sirve para pasar de casilla a mundo y al revés.
func _build_tile_set() -> TileSet:
	var ts := TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	ts.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	ts.tile_size = TILE_SIZE
	return ts


## Dibuja recursos, centro urbano y aldeanos con el arte del catálogo (sin formas provisionales, SC-001).
class _EntityDrawer extends Node2D:
	## Margen (px) alrededor de la pantalla al descartar lo que no se ve: más que el sprite más grande (192 px).
	const CULL_MARGIN := 256.0
	## Dónde arde un edificio cuyo dibujo antiguo no tiene hoja de daños (píxeles desde el centro de la huella).
	const GENERIC_FIRES := [[10, -26], [-20, -30], [4, -52]]
	## De dónde salen los disparos de fuego de un edificio: a esta parte de su alto, contando desde arriba.
	const MUZZLE_DEPTH := 0.28

	var view: IsoMapView
	# Dónde se está dibujando: una fila de `DepthLayer` o, para lo que va encima de todo, este nodo.
	var _target: RID
	# Edificios que se ven y granjas con alguien trabajando, en el fotograma que se dibuja.
	var _known: Array[Building] = []
	var _worked_farms: Dictionary = {}
	# Hojas ya elegidas (`VisualState`): buscarlas prueba muchos nombres y se pide para todo lo que se ve en cada fotograma.
	var _sheets: Dictionary = {}

	func _building_sheet(b: Building, animated: bool) -> String:
		var civ: String = view.session.state.civ_of(b.owner)
		var age: int = _sprite_age(b)
		var id: Array = [b.kind, age, animated, civ]
		if not _sheets.has(id):
			_sheets[id] = VisualState.building_sheet(b.kind, age, animated, view.art, civ)
		return _sheets[id]

	func _unit_sheet(u: Unit, anim: String) -> String:
		var civ: String = view.session.state.civ_of(u.owner)
		var age: int = view.session.state.age_of(u.owner)
		var kind: String = view.shown_kind(u)
		var id: Array = [kind, anim, age, civ]
		if not _sheets.has(id):
			_sheets[id] = VisualState.unit_sheet(view.session.data.sprite_kind(kind, civ), anim, view.art, civ, age, kind)
		return _sheets[id]

	func _draw() -> void:
		if view == null or view.session == null or view.session.state == null:
			return
		var s: GameState = view.session.state
		# Solo lo que cae en pantalla (con margen de sobra para el sprite más grande): fuera no se ve y dibujarlo
		# todo, con el mapa explorado, cuesta mucho en cada fotograma.
		var screen: Rect2 = get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
		screen = screen.grow(CULL_MARGIN)
		# Orden de profundidad (FR-012): de fondo a frente según la parte inferior de la huella
		# (cuarto elemento). Los recursos y las montañas ya están dibujados en `DepthLayer`.
		_known = view.known_buildings()
		_worked_farms = _find_worked_farms(s)
		var depth: DepthLayer = view.depth
		depth.begin()
		_target = depth.row(DepthLayer.UNDER)
		var items: Array = []
		# Tesoros de las casillas ya exploradas (`Treasures`), con el dibujo de los alijos.
		var seen: Vision = view._drawn_vision()
		for t in s.treasures:
			if Treasures.taken_by(t, view.session.me):
				continue
			var tp: Vector2 = view.cell_to_world(t["pos"])
			if screen.has_point(tp) and (seen == null or seen.is_explored(t["pos"])):
				items.append([tp, 0, {"type": t["type"], "kind": "cache", "pos": t["pos"], "variant": 0}, tp.y])
		for site in s.holy_sites:
			var hp: Vector2 = view.cell_to_world(site)
			if screen.has_point(hp) and (seen == null or seen.is_explored(site)):
				items.append([hp, 5, {"kind": "holy_site", "pos": site, "type": "", "variant": 0}, hp.y - 36.0]) # quien lo pisa, siempre delante
		# Las granjas son planas y transitables: van siempre a ras de suelo, por debajo de
		# los aldeanos y del resto de entidades (si no, el orden por y los dejaba "detrás").
		var known: Array[Building] = []
		for b: Building in _known:
			var bc: Vector2 = (view.cell_to_world(b.origin) + view.cell_to_world(b.origin + b.size - Vector2i.ONE)) / 2.0
			if screen.has_point(bc):
				known.append(b)
		for b: Building in known:
			if b.kind == "farm":
				var fc: Vector2 = (view.cell_to_world(b.origin) + view.cell_to_world(b.origin + b.size - Vector2i.ONE)) / 2.0
				_draw_building(fc, b, _tint_for(b.origin, b.size))
		for b: Building in known:
			if b.kind == "farm":
				continue
			var center: Vector2 = (view.cell_to_world(b.origin) + view.cell_to_world(b.origin + b.size - Vector2i.ONE)) / 2.0
			# Origen de profundidad: la casilla más baja de la huella.
			items.append([center, 0, b, view.cell_to_world(b.origin + b.size - Vector2i.ONE).y])
		for u: Unit in s.units.values():
			# Sin unidades donde no hay visión actual (FR-007).
			if not view.unit_shown(u):
				continue
			var up: Vector2 = view.unit_world_pos(u)
			if not screen.has_point(up):
				continue
			if view._animating and u.squad > 1:
				view._drop_fallen(u)
			if u.squad > 1 and view.selected_ids.has(u.id):
				items.append([up, 3, u, up.y - 9.0])
			var spots: Array[Vector2] = view.figure_spots(u)
			for i in spots.size():
				items.append([spots[i], 1, u, spots[i].y, i])
		for c in view.corpses:
			if screen.has_point(c["pos"]):
				items.append([c["pos"], 4, c["u"], (c["pos"] as Vector2).y, c])
		# Las que tienen orden se quedan en su sitio hasta que acabe el turno: su silueta anda hasta el destino y pega, en bucle.
		var goals: Dictionary = {} if view._animating else view._planned.get("ends", {})
		for id: int in ({} if view._animating else view._loops):
			if not s.units.has(id):
				continue
			var fade: float = view._advance_loop(id)
			var sim: TurnAnimator = view._loops[id]
			var u: Unit = s.units[id]
			var gp: Vector2 = sim.position_of(id)
			if gp == Vector2.INF:
				gp = view.cell_to_world(u.pos) # pega desde donde está
			if screen.has_point(gp):
				var form: Array[Vector2] = UnitSlots.formation(u.men(), view._front(u, sim))
				for i in u.figures():
					items.append([gp + form[i], 2, u, gp.y + form[i].y, Color(IsoMapView.GOAL_TINT, IsoMapView.GOAL_TINT.a * fade), i])
		for g: Unit in view.ghosts.values():
			if not g.dead and view.has_entered(g.id):
				continue
			var gp: Vector2 = view.unit_world_pos(g)
			if screen.has_point(gp) and view.unit_shown(g):
				for spot in UnitSlots.formation(1 if g.dead else g.men()):
					items.append([gp + spot, 1, g, gp.y + spot.y, 0])
		items.sort_custom(func(a: Array, c: Array) -> bool:
			if a[3] != c[3]:
				return a[3] < c[3]
			return a[1] < c[1])
		_draw_reach(s)
		_draw_building_reach(s)
		for it in items:
			_target = depth.row(it[3])
			var pos: Vector2 = it[0]
			var e: Variant = it[2]
			if e is Dictionary:
				_draw_resource(pos, e, _tint_for(e["pos"], Vector2i.ONE))
			elif e is Building:
				_draw_building(pos, e, _tint_for(e.origin, e.size))
			elif it[1] == 2:
				_draw_unit(pos, e as Unit, it[4], true, view._loops[(e as Unit).id], it[5])
			elif it[1] == 3:
				_draw_selected(pos, e as Unit)
			elif it[1] == 4:
				_draw_corpse(it[4])
			elif not (e as Unit).flying:
				_draw_unit(pos, e as Unit, Color.WHITE, false, null, it[4])
				if (e as Unit).squad <= 1 and view.selected_ids.has((e as Unit).id):
					_draw_selected(pos, e as Unit)
		# Unidad tapada por algo dibujado delante: silueta encima para poder localizarla.
		_target = depth.row(DepthLayer.OVER)
		var obstacles: Array = []
		for it in items:
			if it[1] == 0:
				obstacles.append([it[3], _obstacle_rect(it)])
		for it in items:
			if it[1] == 1 and (it[2] as Unit).flying: # va por encima de árboles y edificios; su aro no sale de la casilla
				if view.selected_ids.has((it[2] as Unit).id):
					_draw_selected(view.unit_world_pos(it[2]), it[2] as Unit)
				_draw_unit(it[0], it[2] as Unit, Color.WHITE, false, null, it[4])
			elif it[1] == 1 and _is_occluded(it, obstacles):
				_draw_unit(it[0], it[2] as Unit, IsoMapView.OCCLUDED_TINT, true, null, it[4])
		depth.finish()
		_target = get_canvas_item() # lo demás, encima de todo
		_draw_treasure_marks(s)
		_draw_holy_marks(s)
		_draw_hover()
		_draw_health_bars(s)
		_draw_preview(s)
		_draw_site_bars(s)
		_draw_production(s)
		_draw_build_ghost()
		_draw_plans(s)
		_draw_queues(s)
		_draw_rally(s)
		_draw_relics(s)
		_draw_targets(s)
		_draw_markers()
		_draw_effects()
		_draw_shots()

	func _draw_selected(pos: Vector2, u: Unit) -> void:
		var ring: Vector2 = IsoMapView.ring_of(u)
		_draw_ellipse(pos, ring.x, ring.y, IsoMapView.SELECT_COLOR if u.owner == view.session.me else view.other_select_color(u.owner))

	## Suelo al que llega este turno lo seleccionado: azul, o rojo donde un enemigo le puede pegar después. Los enemigos que ya
	## tiene a tiro llevan un aro rojo.
	func _draw_reach(s: GameState) -> void:
		if view.reach.is_empty() or view._animating:
			return
		for c: Vector2i in view.reach["safe"]:
			RenderingServer.canvas_item_add_polygon(_target, view._diamond(view.cell_to_world(c), 30, 15), PackedColorArray([Color(0.35, 0.65, 1.0, 0.16)]))
		for c: Vector2i in view.reach["danger"]:
			RenderingServer.canvas_item_add_polygon(_target, view._diamond(view.cell_to_world(c), 30, 15), PackedColorArray([Color(1.0, 0.25, 0.15, 0.24)]))
		for id: int in view.reach["targets"]:
			if s.units.has(id) and view.unit_shown(s.units[id]):
				_draw_ellipse(view.unit_world_pos(s.units[id]), IsoMapView.ring_of(s.units[id]).x + 2.0, IsoMapView.ring_of(s.units[id]).y + 1.0, Color(1.0, 0.3, 0.2, 0.9))

	## Aro en el suelo hasta donde dispara el edificio seleccionado: rodea justo las casillas a las que llega.
	func _draw_building_reach(s: GameState) -> void:
		var area: Rect2i = view.building_reach()
		if not area.has_area():
			return
		var owner: String = (s.buildings[view.selected_building_id] as Building).owner
		var col: Color = view.building_select_color(owner)
		var ring: PackedVector2Array = view.footprint(area.position, area.size)
		RenderingServer.canvas_item_add_polygon(_target, ring, PackedColorArray([Color(col, 0.07)]))
		ring.append(ring[0])
		_line(ring, Color(0, 0, 0, 0.4), 6.0)
		_line(ring, col, 3.0)

	## Blanco si hay visión actual; tinte oscuro si solo se recuerda (la niebla va por debajo).
	func _tint_for(origin: Vector2i, size: Vector2i) -> Color:
		var v: Vision = view._drawn_vision()
		if v == null or v._any_visible(origin, size):
			return Color(1, 1, 1)
		return IsoMapView.REMEMBERED_TINT

	## Lo que ocupa el dibujo de un edificio o un tesoro (item del dibujante).
	func _obstacle_rect(it: Array) -> Rect2:
		var e: Variant = it[2]
		return view.art.body_rect(_building_sheet(e, false) if e is Building else view.resource_key(e), it[0])

	## ¿Se solapa el sprite de la unidad con el de algo que se dibuja después (delante)? `obstacles`: [altura, lo que ocupa] de
	## edificios y tesoros, ordenados por altura. Las granjas son planas y no tapan.
	func _is_occluded(unit_item: Array, obstacles: Array) -> bool:
		var up: Vector2 = unit_item[0]
		var ur := Rect2(up + Vector2(-12, -34), Vector2(24, 34)) # caja aproximada del aldeano
		for i in range(obstacles.size() - 1, -1, -1):
			if (obstacles[i][0] as float) <= (unit_item[3] as float):
				break
			if (obstacles[i][1] as Rect2).intersects(ur):
				return true
		return view.depth.hides(ur, unit_item[3])

	## Elipse sobre el suelo con relleno translúcido y borde.
	func _draw_ellipse(c: Vector2, rx: float, ry: float, col: Color, width: float = 2.0) -> void:
		var pts := PackedVector2Array()
		for i in 25:
			var a: float = i * TAU / 24.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		RenderingServer.canvas_item_add_polygon(_target, pts, PackedColorArray([Color(col, 0.18)]))
		_line(pts, col, width)

	func _line(pts: PackedVector2Array, col: Color, width: float) -> void:
		RenderingServer.canvas_item_add_polyline(_target, pts, PackedColorArray([col]), width)

	func _blit(tex: Texture2D, dest: Rect2, src: Rect2, tint: Color) -> void:
		RenderingServer.canvas_item_add_texture_rect_region(_target, dest, tex.get_rid(), src, tint)

	## Rombo dorado bajo cada tesoro conocido, para que no pase por una piedra; con el ratón encima, lo que da.
	func _draw_treasure_marks(s: GameState) -> void:
		var v: Vision = view._drawn_vision()
		for t in s.treasures:
			if Treasures.taken_by(t, view.session.me) or (v != null and not v.is_explored(t["pos"])):
				continue
			var p: Vector2 = view.cell_to_world(t["pos"])
			var d: PackedVector2Array = view._diamond(p, 24.0, 12.0)
			draw_polyline(d + PackedVector2Array([d[0]]), Color(1.0, 0.84, 0.35, 0.8), 1.5)
			if view.hover_cell == t["pos"]:
				_draw_note(p + Vector2(0, -40), "Tesoro: %d de %s" % [t["amount"], Hud.BAR_NAMES[t["type"]].to_lower()])

	func _draw_note(at: Vector2, text: String) -> void:
		at.x -= 200.0
		draw_string_outline(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 400, 14, 5, Color(0, 0, 0, 0.85))
		draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 400, 14, Color(1.0, 0.88, 0.5))

	## Sobre cada lugar sagrado conocido, la bandera de quien se ve que lo ocupa y el oro que le da; disputado, las de todos y sin oro. Con el
	## ratón encima, para qué sirve.
	func _draw_holy_marks(s: GameState) -> void:
		if s.holy_sites.is_empty():
			return
		var v: Vision = view._drawn_vision()
		var held: Dictionary = HolySites.presence(s, view.session.data, view.unit_shown)
		var gold: int = int(HolySites.rules(view.session.data)["gold"])
		for i in s.holy_sites.size():
			var site: Vector2i = s.holy_sites[i]
			if v != null and not v.is_explored(site):
				continue
			var p: Vector2 = view.cell_to_world(site)
			var who: Array = held.get(i, [])
			var fight: bool = not who.is_empty() and HolySites.contested(s, who)
			for n in who.size():
				var foot: Vector2 = p + Vector2((n - (who.size() - 1) / 2.0) * 24.0, -72)
				var wave: float = sin(view._clock * 3.0 + n + i) * 2.0
				var flag := PackedVector2Array([foot + Vector2(1, -32), foot + Vector2(11, -31 + wave), foot + Vector2(21, -32 - wave),
					foot + Vector2(21, -19 - wave), foot + Vector2(11, -18 + wave), foot + Vector2(1, -19)])
				draw_line(foot, foot + Vector2(0, -34), Color(0.2, 0.14, 0.08), 3.0)
				draw_colored_polygon(flag, view.team_color(who[n]))
				draw_polyline(flag + PackedVector2Array([flag[0]]), Color(0, 0, 0, 0.6), 1.0)
			if not who.is_empty() and not fight:
				_draw_note(p + Vector2(0, -110), "+%d" % gold)
			if HolySites.at(s, view.hover_cell) == i:
				_draw_note(p + Vector2(0, 66), "Lugar sagrado: disputado, no da oro" if fight \
					else IconText.in_time("Lugar sagrado: %d de oro por turno con una tropa encima" % gold))

	## Casilla bajo el ratón marcada y resaltado de la unidad o edificio que hay en ella (FR-024). Sobre un edificio se marcan
	## todas las casillas que ocupa, en vez de la del ratón.
	func _draw_hover() -> void:
		var hc: Vector2i = view.hover_cell
		if hc.x < 0:
			return
		if not _known.any(func(b: Building) -> bool: return b.occupies(hc)):
			var base: PackedVector2Array = view.footprint(hc, Vector2i.ONE)
			draw_polyline(base + PackedVector2Array([base[0]]), Color(1, 1, 1, 0.45), 1.5)
		for u: Unit in view.hovered_units(hc):
			_draw_ellipse(view.unit_world_pos(u), IsoMapView.ring_of(u).x, IsoMapView.ring_of(u).y, Color(1, 1, 1, 0.8), 1.5)
		for b: Building in view.hovered_buildings(hc):
			var edge: PackedVector2Array = view.footprint(b.origin, b.size)
			draw_colored_polygon(edge, Color(1, 1, 1, 0.1))
			draw_polyline(edge + PackedVector2Array([edge[0]]), Color(1, 1, 1, 0.9), 2.0)

	## Marcador animado por tipo de orden: anillo que se encoge (mover), rombo (recolectar),
	## martillo que golpea (construir) y bandera que ondea (punto de reunión) (FR-026).
	func _draw_markers() -> void:
		for m in view.markers.active():
			var t: float = m["t"]
			var p: Vector2 = view.cell_to_world(m["cell"])
			var a: float = 1.0 - t
			match String(m["kind"]):
				"move":
					_draw_ellipse(p, 22.0 * (1.0 - 0.6 * t), 11.0 * (1.0 - 0.6 * t), Color(0.4, 1.0, 0.5, a), 2.5)
				"gather":
					var d: PackedVector2Array = view._diamond(p, 22.0 - 8.0 * t, 11.0 - 4.0 * t)
					draw_polyline(d + PackedVector2Array([d[0]]), Color(1.0, 0.9, 0.3, a), 2.5)
				"attack":
					var r: float = 24.0 - 8.0 * t
					_draw_ellipse(p, r, r / 2.0, Color(1.0, 0.25, 0.2, a), 2.5)
					draw_line(p + Vector2(-r, -r / 2.0), p + Vector2(r, r / 2.0), Color(1.0, 0.25, 0.2, a), 2.0)
					draw_line(p + Vector2(-r, r / 2.0), p + Vector2(r, -r / 2.0), Color(1.0, 0.25, 0.2, a), 2.0)
				"heal":
					var green := Color(0.45, 1.0, 0.45, a)
					_draw_ellipse(p, 24.0 - 8.0 * t, 12.0 - 4.0 * t, green, 2.5)
					draw_rect(Rect2(p + Vector2(-8, -38 - 6 * t), Vector2(16, 5)), green)
					draw_rect(Rect2(p + Vector2(-2.5, -43.5 - 6 * t), Vector2(5, 16)), green)
				"build":
					var o: Vector2 = p + Vector2(0, -14 - absf(sin(t * TAU * 2.0)) * 8.0)
					draw_rect(Rect2(o + Vector2(-8, -3), Vector2(16, 6)), Color(1.0, 0.7, 0.2, a))
					draw_rect(Rect2(o + Vector2(-1.5, 3), Vector2(3, 12)), Color(0.6, 0.4, 0.2, a))
				"rally":
					var col := Color(0.3, 0.8, 1.0, a)
					var wave: float = sin(t * TAU * 3.0) * 3.0
					draw_line(p, p + Vector2(0, -30), col, 2.0)
					draw_colored_polygon(PackedVector2Array([p + Vector2(0, -30), p + Vector2(14, -25 + wave),
						p + Vector2(0, -20)]), col)

	## Plan de las unidades seleccionadas (#205): rastro hasta la casilla a la que llegarán el turno siguiente
	## (el resto de la ruta, atenuado).
	func _draw_plans(s: GameState) -> void:
		if view._animating:
			return
		for id in view.selected_ids:
			var u: Unit = s.units.get(id)
			if u == null or not view.plans.has(id):
				continue
			var plan: Dictionary = view.plans[id]
			var col := Color(1.0, 0.85, 0.3, 0.9)
			var pts := PackedVector2Array([view.cell_to_world(u.pos)])
			for c: Vector2i in plan["turn"]:
				pts.append(view.cell_to_world(c))
			var rest := PackedVector2Array([pts[pts.size() - 1]])
			for c: Vector2i in plan["rest"]:
				rest.append(view.cell_to_world(c))
			if rest.size() > 1:
				draw_polyline(rest, Color(col, 0.4), 2.0)
			if pts.size() > 1:
				draw_polyline(pts, col, 3.0)
				var edge: PackedVector2Array = view._diamond(pts[pts.size() - 1], 30, 15)
				draw_polyline(edge + PackedVector2Array([edge[0]]), col, 2.0)
			if plan.get("target") != null:
				_draw_plan_target(pts[pts.size() - 1], plan["target"])
			if plan.has("zoc_stop"):
				_draw_zoc_stop(view.cell_to_world(plan["zoc_stop"]))

	## Órdenes encoladas de lo seleccionado: una línea a rayas de cada destino al siguiente, con su número (rojo si es atacar o
	## moverse). En un grupo, el número sale una vez por destino.
	func _draw_queues(s: GameState) -> void:
		if view._animating:
			return
		var labels: Array = [] # [punto, número, color]
		for id in view.selected_ids:
			var u: Unit = s.units.get(id)
			if u == null or u.is_idle() or u.owner != view.session.me or (u.queue.is_empty() and view.queue_hint.x < 0):
				continue
			var from: Vector2 = _order_point(s, u.order)
			_add_queue_label(labels, from, 1, u.order)
			for i in u.queue.size():
				var to: Vector2 = _order_point(s, u.queue[i])
				draw_dashed_line(from, to, Color(0, 0, 0, 0.45), 5.0, 10.0)
				draw_dashed_line(from, to, _order_color(u.queue[i]), 2.5, 10.0)
				_add_queue_label(labels, to, i + 2, u.queue[i])
				from = to
			if view.queue_hint.x >= 0:
				draw_dashed_line(from, view.cell_to_world(view.queue_hint), Color(1, 1, 1, 0.7), 2.0, 10.0)
		var font: Font = ThemeDB.fallback_font
		for l: Array in labels:
			var p: Vector2 = l[0]
			draw_circle(p, 11.0, Color(0.05, 0.05, 0.07, 0.9))
			draw_circle(p, 9.0, l[2])
			draw_string(font, p + Vector2(-10, 5), str(l[1]), HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Color(0.05, 0.05, 0.07))

	func _add_queue_label(labels: Array, p: Vector2, number: int, o: Order) -> void:
		for l: Array in labels:
			if l[1] == number and (l[0] as Vector2).distance_to(p) < 160.0:
				return
		labels.append([p, number, _order_color(o)])

	func _order_color(o: Order) -> Color:
		return {Order.TYPE_ATTACK: Color(1.0, 0.45, 0.35), Order.TYPE_HEAL: Color(0.45, 1.0, 0.45)}.get(o.type, Color(1.0, 0.85, 0.3))

	## Dónde se hace una orden: el objetivo si se ve; si no, donde se vio por última vez.
	func _order_point(s: GameState, o: Order) -> Vector2:
		var foe: Unit = s.units.get(o.target_unit_id)
		if o.type in [Order.TYPE_ATTACK, Order.TYPE_HEAL] and foe != null and view.unit_shown(foe):
			return view.unit_world_pos(foe)
		var b: Building = s.buildings.get(o.target_building_id)
		if o.type == Order.TYPE_ATTACK and b != null:
			return view.point_to_world(Vector2(b.origin) + Vector2(b.size - Vector2i.ONE) / 2.0)
		return view.cell_to_world(o.target_pos)

	## Objetivo del ataque en el plan (#220): círculo rojo en el enemigo y una línea desde donde acabará la unidad
	## (continua si le golpeará este turno, discontinua si aún no llega).
	func _draw_plan_target(from: Vector2, target: Dictionary) -> void:
		var red := Color(1.0, 0.25, 0.2, 0.95)
		var p: Vector2 = view.cell_to_world(target["pos"])
		_draw_ellipse(p, 20.0, 10.0, red, 2.5)
		var reach: int = int(target.get("range", 1))
		if reach > 1:
			# Arquero (#221): se marca su alcance alrededor del punto de disparo.
			var n: float = float(2 * reach + 1)
			var edge: PackedVector2Array = view._diamond(from, 32.0 * n, 16.0 * n)
			draw_polyline(edge + PackedVector2Array([edge[0]]), Color(red, 0.35), 1.5)
		if bool(target["hits"]):
			draw_line(from + Vector2(0, -14), p + Vector2(0, -14), red, 2.0)
		else:
			draw_dashed_line(from + Vector2(0, -14), p + Vector2(0, -14), Color(red, 0.6), 2.0, 6.0)

	## «Aquí te paras» (#243, parte 3): la unidad entra en la zona de control de un soldado enemigo y se detiene en
	## esa casilla este turno. Rombo naranja con una barra, distinto del final de ruta.
	func _draw_zoc_stop(p: Vector2) -> void:
		var orange := Color(1.0, 0.55, 0.1, 0.95)
		var edge: PackedVector2Array = view._diamond(p, 22, 11)
		draw_colored_polygon(edge, Color(orange, 0.35))
		draw_polyline(edge + PackedVector2Array([edge[0]]), orange, 2.5)
		draw_line(p + Vector2(-8, 0), p + Vector2(8, 0), Color(1, 1, 1, 0.95), 3.0)

	## Marca el recurso que están recolectando los aldeanos seleccionados.
	func _draw_targets(s: GameState) -> void:
		for id in view.selected_ids:
			var u: Unit = s.units.get(id)
			if u == null or u.order == null or not u.order.is_active() or u.order.type != Order.TYPE_GATHER:
				continue
			var r: ResourceNode = s.resources.get(u.order.target_resource_id)
			if r != null:
				draw_polyline(view._diamond(view.cell_to_world(r.pos), 22, 11) \
					+ PackedVector2Array([view.cell_to_world(r.pos) + Vector2(0, -11)]), Color(1, 0.9, 0.3), 2.0)
		# A quién se pueden mandar los golpes que sobran, con lo que le quitarían.
		var spare: Dictionary = view.spare_blows()
		for id: int in spare.get("targets", {}):
			var col := Color(1.0, 0.8, 0.25)
			var at: Vector2
			var size := Vector2(30, 15)
			if s.units.has(id):
				at = view.unit_world_pos(s.units[id])
			else:
				var b: Building = s.buildings[id]
				at = (view.cell_to_world(b.origin) + view.cell_to_world(b.origin + b.size - Vector2i.ONE)) / 2.0
				size *= float(b.size.x)
			var ring: PackedVector2Array = view._diamond(at, size.x, size.y)
			draw_colored_polygon(ring, Color(col, 0.18))
			ring.append(ring[0])
			draw_polyline(ring, col, 2.0)

	## Marcador del punto de reunión, solo con el edificio seleccionado.
	func _draw_rally(s: GameState) -> void:
		var b: Building = s.buildings.get(view.selected_building_id)
		if b == null or b.rally.is_empty():
			return
		var p: Vector2 = view.cell_to_world(Vector2i(int(b.rally["pos"][0]), int(b.rally["pos"][1])))
		var col := Color(0.3, 0.8, 1.0)
		draw_line(p, p + Vector2(0, -30), col, 2.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -30), p + Vector2(14, -25), p + Vector2(0, -20)]), col)

	## Reliquias por recoger en las casillas ya exploradas; solo las ve quien puede usarlas. Dibujo provisional.
	func _draw_relics(s: GameState) -> void:
		var v: Vision = view._drawn_vision()
		if s.relics.is_empty() or s.mods_of(view.session.me, view.session.data).relics().is_empty():
			return
		for cell in s.relics:
			if v != null and not v.is_explored(cell):
				continue
			var p: Vector2 = view.cell_to_world(cell)
			var gold := Color(0.96, 0.78, 0.25)
			draw_rect(Rect2(p + Vector2(-8, -10), Vector2(16, 10)), Color(0.25, 0.14, 0.06))
			draw_rect(Rect2(p + Vector2(-7, -9), Vector2(14, 8)), gold)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-9, -10), p + Vector2(0, -18), p + Vector2(9, -10)]), gold.darkened(0.25))
			draw_line(p + Vector2(0, -25), p + Vector2(0, -17), gold, 2.0)
			draw_line(p + Vector2(-3, -22), p + Vector2(3, -22), gold, 2.0)

	func _draw_effects() -> void:
		if view.animator == null:
			return
		# Polvo, astillas y chispas (FR-029); en web con menos partículas.
		var v: Vision = view._drawn_vision()
		for e in view.animator.active_effects():
			# Nada de efectos sobre la niebla: solo donde hay visión actual.
			if v != null and not v.is_visible(view.layer.local_to_map(e["pos"] as Vector2)):
				continue
			for pt in WorldEffects.particles(String(e["type"]), float(e["t"]), view.reduced_effects):
				var at: Vector2 = (e["pos"] as Vector2) + (pt["offset"] as Vector2)
				var r: float = pt["radius"]
				if pt.has("cross"):
					draw_rect(Rect2(at - Vector2(r, r / 3.0), Vector2(r, r / 3.0) * 2.0), pt["color"])
					draw_rect(Rect2(at - Vector2(r / 3.0, r), Vector2(r / 3.0, r) * 2.0), pt["color"])
				else:
					draw_circle(at, r, pt["color"])

	## Qué dispara una unidad: "piedra", "flecha", "bala" (armas de fuego), "obus" (asedio y blindados),
	## "misil" (aviación), "cohetes" (nido de abejas) o "bolaño" (gran bombarda).
	func _shot_kind(unit_id: int) -> String:
		if view.session == null or not view.session.state.units.has(unit_id):
			return "flecha"
		var kind: String = view.shown_kind(view.session.state.units[unit_id])
		var own: Dictionary = {"slinger": "piedra", "nest_of_bees": "cohetes", "great_bombard": "bolaño"}
		if own.has(kind):
			return own[kind]
		if view.session.data.units[kind].has("shot"):
			return String(view.session.data.units[kind]["shot"])
		return {"gun": "bala", "siege": "obus", "armor": "obus", "air": "misil"}.get(view.session.data.unit_class(kind), "flecha")

	## Disparos en vuelo (#221): la flecha es una línea de madera con punta clara y plumas que sigue el arco; las armas de
	## pólvora dejan un fogonazo al salir. Solo donde hay visión actual (en la niebla no se ve ni el disparo).
	func _draw_shots() -> void:
		var shots: Array[Dictionary] = []
		if view.animator != null:
			shots = view.animator.active_shots()
		else:
			for sim: TurnAnimator in view._loops.values():
				shots.append_array(sim.active_shots())
		var v: Vision = view._drawn_vision()
		for sh in shots:
			if v != null and not v.is_visible(view.layer.local_to_map(sh["from"] as Vector2)) \
					and not v.is_visible(view.layer.local_to_map(sh["to"] as Vector2)):
				continue
			var shot: String = String(sh["kind"]) if sh.has("kind") else _shot_kind(int(sh["unit_id"]))
			if shot != "flecha" and sh.has("building"):
				_shoot_from_top(sh)
			var dir: Vector2 = sh["dir"]
			for off: Vector2 in sh["offs"]: # un disparo por figura
				var one: Dictionary = sh.duplicate()
				one["from"] += off
				if shot != "flecha":
					_draw_powder_shot(shot, one, (sh["pos"] as Vector2) + off, dir)
				else:
					_draw_arrow((sh["pos"] as Vector2) + off, dir)

	## Las armas de fuego de un edificio disparan desde lo alto de su dibujo, no desde el pie, y las balas van rectas.
	func _shoot_from_top(sh: Dictionary) -> void:
		var b: Building = view.session.state.buildings.get(int(sh["building"])) if view.session != null else null
		if b == null:
			return
		var entry: Dictionary = view.art.get_entry(_building_sheet(b, false))
		if not entry.has("body"):
			return
		var body: Array = entry["body"]
		var top: float = float(entry["anchor"][1]) - float(body[1]) - float(body[3]) * MUZZLE_DEPTH
		var mouth: Vector2 = (view.cell_to_world(b.origin) + view.cell_to_world(b.origin + b.size - Vector2i.ONE)) / 2.0 + Vector2(0, -top)
		sh["mouth"] = mouth
		sh.merge(TurnAnimator.flight(mouth, (sh["to"] as Vector2) + Vector2(0, -14), sh["t"],
			0.05 if sh["kind"] == "obus" else 0.0), true)

	func _draw_arrow(tip: Vector2, dir: Vector2) -> void:
		var tail: Vector2 = tip - dir * 15.0
		draw_line(tail, tip, Color(0.08, 0.05, 0.03, 0.75), 2.6, true)
		draw_line(tail, tip, Color(0.62, 0.44, 0.26), 1.3, true)
		var side := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([tip + dir * 3.5, tip + side * 1.6, tip - side * 1.6]), Color(0.70, 0.73, 0.77))
		draw_line(tail, tail - dir * 2.5 + side * 1.8, Color(0.85, 0.84, 0.76), 1.0, true)
		draw_line(tail, tail - dir * 2.5 - side * 1.8, Color(0.85, 0.84, 0.76), 1.0, true)

	func _draw_powder_shot(shot: String, sh: Dictionary, tip: Vector2, dir: Vector2) -> void:
		var t: float = sh["t"]
		if shot != "piedra" and t < 0.25: # fogonazo y humo en la boca del arma
			var small: bool = shot in ["bala", "rafaga"]
			var boca: Vector2 = (sh.get("mouth", (sh["from"] as Vector2) + Vector2(0, -22)) as Vector2) + dir * (14.0 if small else 24.0)
			var r: float = 4.0 if small else 7.0
			draw_circle(boca, r * (1.0 + t * 4.0), Color(0.85, 0.84, 0.80, 0.55 * (1.0 - t * 4.0)))
			if t < 0.12:
				draw_circle(boca, r, Color(1.0, 0.72, 0.20, 0.95))
				draw_circle(boca, r * 0.5, Color(1.0, 0.97, 0.80))
		match shot:
			"piedra":
				draw_circle(tip, 3.0, Color(0.10, 0.09, 0.08))
				draw_circle(tip, 2.0, Color(0.62, 0.60, 0.56))
			"bala":
				draw_line(tip - dir * 14.0, tip, Color(1.0, 0.80, 0.35, 0.55), 2.0)
				draw_line(tip - dir * 5.0, tip, Color(1.0, 0.96, 0.78), 2.0)
			"rafaga": # trazadoras seguidas
				for i in 4:
					var p: Vector2 = tip - dir * (i * 20.0)
					if sh.has("mouth") and (p - (sh["mouth"] as Vector2)).dot(dir) < 0.0:
						break # aún no ha salido
					draw_line(p - dir * 9.0, p, Color(1.0, 0.80, 0.35, 0.6), 2.0)
					draw_line(p - dir * 4.0, p, Color(1.0, 0.96, 0.78), 2.0)
			"obus":
				draw_circle(tip, 4.5, Color(0.05, 0.05, 0.06))
				draw_circle(tip + Vector2(-1.2, -1.2), 1.4, Color(0.55, 0.56, 0.60))
			"bolaño":
				draw_circle(tip, 7.0, Color(0.10, 0.09, 0.08))
				draw_circle(tip, 6.0, Color(0.55, 0.53, 0.49))
				draw_circle(tip + Vector2(-1.8, -1.8), 2.4, Color(0.74, 0.72, 0.67))
			"cohetes":
				var lado := Vector2(-dir.y, dir.x)
				for i in 7:
					var p: Vector2 = tip - dir * float((i * 11) % 27) + lado * ((i - 3) * 3.6 + sin(t * 9.0 + i) * 1.5)
					draw_line(p - dir * 16.0, p - dir * 8.0, Color(0.88, 0.87, 0.84, 0.35), 2.0)
					draw_line(p - dir * 9.0, p - dir * 5.0, Color(1.0, 0.66, 0.20), 2.0)
					draw_line(p - dir * 5.0, p, Color(0.55, 0.16, 0.10), 1.6)
			"misil":
				for i in 5:
					draw_circle(tip - dir * (14.0 + i * 7.0), 2.0 + i * 0.7, Color(0.88, 0.87, 0.85, 0.5 - i * 0.09))
				draw_circle(tip - dir * 11.0, 3.0, Color(1.0, 0.66, 0.20))
				draw_line(tip - dir * 10.0, tip, Color(0.12, 0.13, 0.14), 4.0)
				draw_line(tip - dir * 9.0, tip, Color(0.82, 0.84, 0.86), 2.0)

	func _draw_preview(s: GameState) -> void:
		if s.units.has(view.preview_unit_id):
			_draw_places(s)
		if not view.aim.is_empty():
			_draw_aim(view.aim["cell"], view.aim["look"])
		if view.preview_cells.is_empty() or not s.units.has(view.preview_unit_id):
			return
		var unit: Unit = s.units[view.preview_unit_id]
		var pts := PackedVector2Array([view.cell_to_world(unit.pos)])
		for c in view.preview_cells:
			pts.append(view.cell_to_world(c))
		# Este turno, en verde; los siguientes, en blanco y a rayas. Un punto con su número donde acaba cada turno.
		var now: int = view.preview_stops[0] if not view.preview_stops.is_empty() else pts.size() - 1
		for i in pts.size() - 1:
			var mine: bool = i < now
			var to: Vector2 = pts[i + 1] if mine else pts[i].lerp(pts[i + 1], 0.6)
			draw_line(pts[i], to, Color(0, 0, 0, 0.45), 6.0, true)
			draw_line(pts[i], to, Color(0.45, 1.0, 0.55, 0.95) if mine else Color(1, 1, 1, 0.8), 3.0, true)
		var font: Font = ThemeDB.fallback_font
		for n in view.preview_stops.size():
			var p: Vector2 = pts[view.preview_stops[n]]
			if view.preview_stops[n] == 0 or n == view.preview_stops.size() - 1:
				continue
			draw_circle(p, 9.0, Color(0.05, 0.05, 0.07, 0.9))
			draw_circle(p, 7.5, Color(0.45, 1.0, 0.55) if n == 0 else Color(1, 1, 1))
			draw_string(font, p + Vector2(-8, 4.5), str(n + 1), HORIZONTAL_ALIGNMENT_CENTER, 16, 12, Color(0.05, 0.05, 0.07))
		var end: Vector2 = pts[pts.size() - 1]
		var edge: PackedVector2Array = view._diamond(end, 30, 15)
		draw_polyline(edge + PackedVector2Array([edge[0]]), Color(0.45, 1.0, 0.55) if view.preview_turns <= 1 else Color(1, 1, 1), 2.5)
		var label: String = "Llega este turno" if view.preview_turns <= 1 else "Llega en %d turnos" % view.preview_turns
		draw_string_outline(font, end + Vector2(-80, 32), label, HORIZONTAL_ALIGNMENT_CENTER, 160, 15, 6, Color(0.05, 0.05, 0.07, 0.9))
		draw_string(font, end + Vector2(-80, 32), label, HORIZONTAL_ALIGNMENT_CENTER, 160, 15, Color(1, 1, 1))

	## Flecha hacia donde mirarán las tropas al llegar a `cell`.
	func _draw_aim(cell: Vector2i, look: Vector2i) -> void:
		var from: Vector2 = view.cell_to_world(cell)
		var way: Vector2 = view.cell_to_world(cell + look) - from
		var tip: Vector2 = from + way.normalized() * 90.0
		var dir: Vector2 = way.normalized()
		var side := Vector2(-dir.y, dir.x)
		var head := PackedVector2Array([tip + dir * 16.0, tip + side * 11.0 - dir * 6.0, tip - side * 11.0 - dir * 6.0])
		draw_line(from, tip, Color(0, 0, 0, 0.5), 9.0, true)
		draw_line(from, tip, Color(1.0, 0.85, 0.3), 5.0, true)
		draw_colored_polygon(head, Color(1.0, 0.85, 0.3))
		draw_polyline(head + PackedVector2Array([head[0]]), Color(0, 0, 0, 0.6), 1.5, true)

	## La formación en la que quedarán: en cada casilla, una espada (delante) o un arco (detrás).
	func _draw_places(s: GameState) -> void:
		for id: int in view.preview_places:
			if not s.units.has(id):
				continue
			var at: Vector2 = view.cell_to_world(view.preview_places[id])
			var back: bool = Ranks.is_back(view.session.data, s.units[id])
			var tint: Color = Color(0.55, 0.8, 1.0) if back else Color(1.0, 0.85, 0.3)
			var edge: PackedVector2Array = view._diamond(at, 28, 14)
			draw_colored_polygon(edge, Color(tint, 0.25))
			draw_polyline(edge + PackedVector2Array([edge[0]]), tint, 1.5)
			var icon: Texture2D = view.art.get_texture("ui/range" if back else "ui/attack")
			if icon != null:
				draw_texture_rect(icon, Rect2(at - Vector2(9, 9), Vector2(18, 18)), false)

	func _draw_resource(pos: Vector2, rs: Dictionary, tint: Color = Color(1, 1, 1)) -> void:
		var key: String = view.resource_key(rs)
		var sprite: Array = view.depth.atlas.sprite(key, view.resource_frame(rs, key))
		if not sprite.is_empty():
			_blit(view.depth.atlas.texture, Rect2((sprite[0] as Rect2).position + pos, (sprite[0] as Rect2).size), sprite[1], tint)

	## Previsualización: con tipo, el sprite del edificio semitransparente teñido de verde o rojo
	## (sin color de equipo, para distinguirse de él); sin tipo, solo las casillas (FR-015).
	func _draw_build_ghost() -> void:
		if view.build_cells.is_empty():
			return
		if view.build_kind == "wall":
			_draw_wall_ghost()
			return
		var tint: Color = Color(0.4, 1.0, 0.5, 0.55) if view.build_valid else Color(1.0, 0.35, 0.35, 0.55)
		var first: Vector2 = view.cell_to_world(view.build_cells[0])
		var last: Vector2 = view.cell_to_world(view.build_cells[view.build_cells.size() - 1])
		var center: Vector2 = (first + last) / 2.0
		var age: int = view.session.state.age_of(view.session.me)
		if view.session.data.is_monument(view.build_kind):
			age += 1 # se dibuja como en la edad a la que da paso
		var key: String = VisualState.art_key("building/" + GameData.base_kind(view.build_kind),
				view.session.state.civ_of(view.session.me), age, "", view.art)
		if view.build_kind == "" or not view.art.has_entry(key):
			for c in view.build_cells:
				draw_colored_polygon(view._diamond(view.cell_to_world(c), 32, 16), Color(tint, 0.45))
			return
		var e: Dictionary = view.art.get_entry(key)
		_draw_frame(view.art.get_texture(key), e, center, int(e["frames"]) - 1, tint)
		# Huella exacta marcada en el suelo, del mismo tono.
		var hw: float = float(e["frame_size"][0]) / 2.0
		var base: PackedVector2Array = view._diamond(center, hw, hw / 2.0)
		draw_polyline(base + PackedVector2Array([base[0]]), Color(tint, 0.9), 2.0)

	func _draw_wall_ghost() -> void:
		var key: String = VisualState.art_key("building/wall", view.session.state.civ_of(view.session.me),
				view.session.state.age_of(view.session.me), "", view.art)
		var has_art: bool = view.art.has_entry(key)
		var e: Dictionary = view.art.get_entry(key) if has_art else {}
		for i in view.build_cells.size():
			var valid: bool = view.build_cell_validity[i] if i < view.build_cell_validity.size() else view.build_valid
			var tint: Color = Color(0.4, 1.0, 0.5, 0.55) if valid else Color(1.0, 0.35, 0.35, 0.55)
			var pos: Vector2 = view.cell_to_world(view.build_cells[i])
			if has_art:
				_draw_frame(view.art.get_texture(key), e, pos, int(e["frames"]) - 1, tint)
			else:
				draw_colored_polygon(view._diamond(pos, 32, 16), Color(tint, 0.45))
			var edge: PackedVector2Array = view._diamond(pos, 32, 16)
			draw_polyline(edge + PackedVector2Array([edge[0]]), Color(tint, 0.9), 2.0)

	## Dibuja el fotograma `frame` de una hoja con su anclaje en `pos` y un tinte opcional.
	func _draw_frame(tex: Texture2D, e: Dictionary, pos: Vector2, frame: int, tint: Color = Color(1, 1, 1)) -> void:
		if tex == null:
			return
		var fs: Array = e["frame_size"]
		var anchor: Array = e["anchor"]
		_blit(tex, Rect2(pos - Vector2(int(anchor[0]), int(anchor[1])), Vector2(int(fs[0]), int(fs[1]))),
			Rect2(frame * int(fs[0]), 0, int(fs[0]), int(fs[1])), tint)

	## Edad con la que se dibuja un edificio: la de su dueño; un monumento, siempre la edad a la que da paso.
	func _sprite_age(b: Building) -> int:
		return b.monument_age if b.monument_age > 0 else view.session.state.age_of(b.owner)

	## Clave de hoja y fotograma de un edificio: etapa de obra (`VisualState.build_stage`); la
	## granja terminada muestra su estado de cultivo; el resto, su animación discreta (FR-013/014/018).
	func _building_sprite(b: Building) -> Array:
		var key: String = _building_sheet(b, false)
		var frames: int = int(view.art.get_entry(key)["frames"])
		var stage: int = view.visual.build_stage(b.kind, b.progress, b.effort, b.complete)
		var level: int = view.visual.damage_level(view.shown_hp(b), b.max_hp)
		if level > 0 and (b.complete or level == 3) and view.art.has_entry(key + "_dano"):
			return [key + "_dano", level - 1]
		if not b.complete:
			return [key, mini(stage, frames - 1)]
		var anim: String = _building_sheet(b, true)
		if b.barrier != "" and anim != key and view.art.has_entry(anim):
			return [anim, b.wall_neighbours(view.session.state.buildings, view.session.data)]
		if b.kind == "farm":
			# La simulación no guarda crecimiento: libre = sembrada, con aldeano = creciendo.
			var crop: String = view.visual.farm_stage(0.5 if _worked_farms.has(b.id) else 0.0)
			if view.art.has_entry(key + "_cultivo"):
				return [key + "_cultivo", VisualState.FARM_STAGES.find(crop)]
			return ["building/farm_" + crop, 0]
		if anim != key and view.art.has_entry(anim):
			return [anim, view._idle_frame % int(view.art.get_entry(anim)["frames"])]
		return [key, mini(stage, frames - 1)]

	## Muralla o puerta por piezas (`<hoja>_tramos`): los brazos hacia los vecinos y el centro, de atrás adelante. false si su
	## hoja no tiene piezas o está en obras.
	func _draw_barrier(pos: Vector2, b: Building, tint: Color) -> bool:
		var level: int = view.visual.damage_level(view.shown_hp(b), b.max_hp)
		if b.barrier == "" or not (b.complete or level == 3):
			return false
		var key: String = _building_sheet(b, false) + "_tramos"
		if not view.art.has_entry(key):
			return false
		var entry: Dictionary = view.art.get_entry(key)
		var tex: Texture2D = view.art.team_texture(key, view.team_color(b.owner))
		for piece: int in VisualState.barrier_pieces(b.wall_neighbours(view.session.state.buildings, view.session.data)):
			_draw_frame(tex, entry, pos, level * int(entry["tramos"]) + piece, tint)
		if level > 0:
			_draw_fires(b, pos, level, entry["focos"][level - 1], tint)
		return true

	func _draw_building(pos: Vector2, b: Building, tint: Color = Color(1, 1, 1)) -> void:
		if view.art.has_entry("building/" + b.kind) and not _draw_barrier(pos, b, tint):
			var spr: Array = _building_sprite(b)
			var key: String = spr[0]
			var entry: Dictionary = view.art.get_entry(key)
			var level: int = view.visual.damage_level(view.shown_hp(b), b.max_hp)
			var own: bool = entry.has("focos")
			if level == 3 and not own:
				tint = tint * Color(0.3, 0.27, 0.27) # sin dibujo propio de ruinas, a oscuras
			_draw_frame(view.art.team_texture(key, view.team_color(b.owner)), entry, pos, int(spr[1]), tint)
			if entry.has("giros") and b.complete:
				for g: Array in entry["giros"]:
					_draw_effect(g[2], pos + Vector2(g[0], g[1]), b.id * 3, tint)
			if entry.has("humos") and b.complete:
				for h: Array in entry["humos"]:
					_draw_effect("effect/humo_claro", pos + Vector2(h[0], h[1]), b.id * 3, tint, float(h[2]))
			if level > 0 and (b.complete or level == 3):
				var spots: Array = entry["focos"][level - 1] if own else GENERIC_FIRES.slice(0, mini(level, b.size.x - 1))
				_draw_fires(b, pos, level, spots, tint)
		if b.id == view.selected_building_id:
			var hw: float = IsoMapView.TILE_SIZE.x / 2.0 * (b.size.x + b.size.y) / 2.0
			var base: PackedVector2Array = view._diamond(pos, hw, hw / 2.0)
			_line(base + PackedVector2Array([base[0]]), view.building_select_color(b.owner), 3.0)

	## Humo (tocado y ruinas) o fuego (ardiendo) en los puntos que marca la hoja de daños.
	func _draw_fires(b: Building, pos: Vector2, level: int, spots: Array, tint: Color) -> void:
		for i in spots.size():
			if level == 3 and i % 2 == 1:
				continue # las ruinas humean en menos sitios
			_draw_effect("effect/fuego" if level == 2 and i < 3 and b.barrier == "" else "effect/humo", pos + Vector2(spots[i][0], spots[i][1]),
					b.id * 3 + i * 5, tint)

	## Fotograma actual de un efecto en bucle; `offset` desfasa unos de otros.
	func _draw_effect(key: String, pos: Vector2, offset: int, tint: Color, size: float = 1.0) -> void:
		var e: Dictionary = view.art.get_entry(key)
		var fs := Vector2(int(e["frame_size"][0]), int(e["frame_size"][1]))
		var frame: int = (int(view._clock * FIRE_FPS) + offset) % int(e["frames"])
		_blit(view.art.get_texture(key),
				Rect2(pos - Vector2(int(e["anchor"][0]), int(e["anchor"][1])) * size, fs * size), Rect2(Vector2(frame * fs.x, 0), fs), tint)

	## Indicador del trabajo actual (unidad, mejora o edad) y su barra de progreso.
	## Se dibuja tras las entidades para no quedar tapado por ellas (FR-016/028).
	func _draw_production(_s: GameState) -> void:
		for b: Building in _known:
			if b.owner != view.session.me or not b.complete or b.queue.is_empty() \
					or not view.art.has_entry("building/" + b.kind):
				continue # la producción del rival no se ve
			var center: Vector2 = (view.cell_to_world(b.origin) + view.cell_to_world(b.origin + b.size - Vector2i.ONE)) / 2.0
			var key: String = _building_sheet(b, false)
			var top: float = center.y - _sprite_height(view.art.get_entry(key)) + 4.0
			var item: Dictionary = b.queue[0]
			var data: GameData = view.session.data
			var icon: String
			var model: String = ""
			var total: int
			if item.has("tech"):
				var tech_id: String = String(item["tech"])
				icon = data.tech_icon(tech_id)
				total = data.tech_turns(tech_id)
			else:
				var unit_kind: String = String(item.get("unit_kind", ""))
				icon = "icon/" + data.sprite_kind(unit_kind)
				var s: GameState = view.session.state
				model = VisualState.portrait_key(unit_kind, s.civ_of(b.owner), s.age_of(b.owner), view.art,
					data.sprite_kind(unit_kind, s.civ_of(b.owner)))
				total = data.train_turns(unit_kind)
			if not view.art.has_entry(icon):
				icon = "icon/villager"
			total = maxi(total, 1)
			var ratio: float = clampf(1.0 - (float(item.get("remaining", 0)) - b.ticked) / float(total), 0.0, 1.0)
			var bar := Rect2(Vector2(center.x - 20, top + 12), Vector2(40, 6))
			if model != "":
				draw_texture(view.art.portrait_texture(model, view.team_color(b.owner), 28), Vector2(center.x - 14, top - 18))
			elif view.art.has_entry(icon):
				_draw_frame(view.art.team_texture(icon, IsoMapView.TEAM_COLOR), view.art.get_entry(icon),
					Vector2(center.x, top + 6), 0)
			draw_rect(bar, Color(0, 0, 0, 0.7))
			draw_rect(Rect2(bar.position + Vector2(1, 1), Vector2(38 * ratio, 4)), Color(0.5, 0.9, 0.4))
			draw_rect(bar, Color(1, 1, 1), false, 1.0)

	## Altura del dibujo sobre su ancla: los modelos 3D dicen dónde empieza lo macizo (`body`); el resto, todo el fotograma.
	func _sprite_height(e: Dictionary) -> float:
		return float(e["anchor"][1]) - (float(e["body"][1]) if e.has("body") else 0.0)

	## Barras de vida (#220): de unidades y edificios dañados o por recibir un golpe, y del edificio seleccionado. Verde > 50 %, amarilla > 25 %, roja.
	## Los muertos y las ruinas no la llevan.
	func _draw_health_bars(s: GameState) -> void:
		var plan: Dictionary = {} if view._animating else view._planned
		for g: Dictionary in view.health_groups(plan.get("units", {})):
			if int(g["hp"]) > 0 and (int(g["hp"]) < int(g["max"]) or int(g["hit"]) > 0):
				_draw_hp_bar(g["at"], IsoMapView.CELL_BAR.x, g["hp"], g["max"], g["hit"], IsoMapView.CELL_BAR.y)
			if bool(g["defends"]): # escudo de quien se defiende, a la izquierda de donde va su barra
				draw_texture_rect(view.art.get_texture("ui/stance_defensive"),
					Rect2((g["at"] as Vector2) - Vector2(IsoMapView.CELL_BAR.x / 2.0 + 14.0, 7.0), Vector2(18, 18)), false)
		for b: Building in _known:
			if b.is_ruined() or not view.art.has_entry("building/" + b.kind):
				continue
			var hp: int = view.shown_hp(b)
			var hit: int = int(plan.get("buildings", {}).get(b.id, 0))
			if hp < b.max_hp or hit > 0 or b.id == view.selected_building_id:
				var center: Vector2 = (view.cell_to_world(b.origin) + view.cell_to_world(b.origin + b.size - Vector2i.ONE)) / 2.0
				var key: String = _building_sheet(b, false)
				var top: float = center.y - _sprite_height(view.art.get_entry(key)) + 2.0
				_draw_hp_bar(Vector2(center.x, top), 48.0, hp, b.max_hp, hit)

	## `hit`: daño previsto de los ataques ordenados; su trozo de barra sale en claro y encima dice cuánto quitan, o que cae.
	func _draw_hp_bar(top_center: Vector2, width: float, hp: int, max_hp: int, hit: int = 0, height: float = 5.0) -> void:
		var ratio: float = clampf(float(hp) / float(maxi(max_hp, 1)), 0.0, 1.0)
		var bar := Rect2(top_center - Vector2(width / 2.0, 0), Vector2(width, height))
		draw_rect(bar, Color(0, 0, 0, 0.8))
		draw_rect(Rect2(bar.position + Vector2(1, 1), Vector2((width - 2.0) * ratio, height - 2.0)), IsoMapView.hp_color(ratio))
		if hit > 0:
			var after: float = clampf(float(hp - hit) / float(maxi(max_hp, 1)), 0.0, 1.0)
			draw_rect(Rect2(bar.position + Vector2(1.0 + (width - 2.0) * after, 1), Vector2((width - 2.0) * (ratio - after), height - 2.0)),
				Color(1.0, 0.95, 0.85))
		draw_rect(bar, Color(1, 1, 1, 0.9), false, 1.0)
		if hit > 0:
			var text: String = "Cae" if hit >= hp else "−%d" % hit
			var at: Vector2 = bar.position + Vector2(width / 2.0 - 30.0, -4)
			draw_string_outline(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 60, 13, 4, Color(0, 0, 0, 0.85))
			draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 60, 13, Color(1.0, 0.55, 0.45))

	## Barra de avance de una obra propia, sobre el sprite (sin tapar unidades; FR-028). De las ajenas solo se ve la fase.
	func _draw_site_bars(_s: GameState) -> void:
		for b: Building in _known:
			if b.complete or b.is_ruined() or b.owner != view.session.me or not view.art.has_entry("building/" + b.kind):
				continue
			var center: Vector2 = (view.cell_to_world(b.origin) + view.cell_to_world(b.origin + b.size - Vector2i.ONE)) / 2.0
			var key: String = _building_sheet(b, false)
			var top: float = center.y - _sprite_height(view.art.get_entry(key)) + 30.0
			var ratio: float = float(b.progress) / float(maxi(b.effort, 1))
			var bar := Rect2(Vector2(center.x - 24, top), Vector2(48, 8))
			draw_rect(bar, Color(0, 0, 0, 0.7))
			draw_rect(Rect2(bar.position + Vector2(1, 1), Vector2(46 * ratio, 6)), Color(1.0, 0.85, 0.2))
			draw_rect(bar, Color(1, 1, 1), false, 1.0)
			if view._site_turns.has(b.id) and not view._animating:
				draw_string(ThemeDB.fallback_font, bar.position + Vector2(12, -4), str(view._site_turns[b.id]),
					HORIZONTAL_ALIGNMENT_CENTER, 36, 12, Color(1, 1, 1))
				draw_texture_rect(view.art.get_texture("ui/turn"), Rect2(bar.position + Vector2(6, -17), Vector2(16, 16)), false)

	func _find_worked_farms(s: GameState) -> Dictionary:
		var out: Dictionary = {}
		for u: Unit in s.units.values():
			if u.order != null and u.order.is_active() and u.order.type == Order.TYPE_FARM and view.unit_shown(u):
				out[u.order.target_building_id] = true
		return out

	var _outline_cache: Dictionary = {}
	## Opacidad desde la que un píxel es de la figura y no de su sombra.
	const OPAQUE := 0.75

	## Textura con solo el contorno exterior (1 px) de la hoja, en el color del equipo.
	func _outline_texture(key: String, tex: Texture2D, color: Color) -> Texture2D:
		if tex == null:
			return null
		key += color.to_html(false)
		if not _outline_cache.has(key):
			# Con copias nativas: una a una, los píxeles de una hoja paran el juego una décima. La sombra es translúcida y no
			# cuenta: solo lo opaco. Cada bit de la máscara pasa a dos bytes iguales, que leídos como RGBA4444 son un píxel.
			var mask := BitMap.new()
			mask.create_from_image_alpha(tex.get_image(), OPAQUE)
			var shape: Image = mask.convert_to_image()
			shape.resize(shape.get_width() * 2, shape.get_height(), Image.INTERPOLATE_NEAREST)
			shape = Image.create_from_data(shape.get_width() / 2, shape.get_height(), false, Image.FORMAT_RGBA4444, shape.get_data())
			shape.convert(Image.FORMAT_RGBA8)
			var all := Rect2i(Vector2i.ZERO, shape.get_size())
			var out := Image.create_empty(all.size.x, all.size.y, false, Image.FORMAT_RGBA8)
			var blank: Image = out.duplicate()
			var solid: Image = out.duplicate()
			solid.fill(color.lightened(0.3))
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				out.blit_rect_mask(solid, shape, all, d)
			out.blit_rect_mask(blank, shape, all, Vector2i.ZERO)
			_outline_cache[key] = ImageTexture.create_from_image(out)
		return _outline_cache[key]

	## Figura de una escuadra que ha caído: su animación de muerte desde que recibió el golpe, y se queda en el suelo.
	func _draw_corpse(c: Dictionary) -> void:
		var u: Unit = c["u"]
		var key: String = _unit_sheet(u, "die")
		if not view.art.has_entry(key):
			return
		var e: Dictionary = view.art.get_entry(key)
		var done: float = clampf((view.animator.time - float(c["at"])) / FALL_TIME, 0.0, 1.0)
		var lies: bool = key.ends_with("_die")
		var frame: int = mini(int(done * float(e["frames"])), int(e["frames"]) - 1) if lies else 0
		var size := Vector2(int(e["frame_size"][0]), int(e["frame_size"][1]))
		_blit(view.art.team_texture(key, view.team_color(u.owner)), Rect2((c["pos"] as Vector2) - Vector2(int(e["anchor"][0]), int(e["anchor"][1])), size),
			Rect2(Vector2(frame, int(c["row"])) * size, size), Color(1, 1, 1, 1.0 if lies else 1.0 - done))

	## Segundos que tarda en caer una figura.
	const FALL_TIME := 0.6

	## Aldeano animado: 8 direcciones y animación según movimiento, trabajo o carga (FR-019/020).
	func _draw_unit(pos: Vector2, u: Unit, tint: Color = Color(1, 1, 1), outlined: bool = false,
			sim: TurnAnimator = null, figure: int = 0) -> void:
		var anim: String = view.unit_anim(u, sim)
		var key: String = _unit_sheet(u, anim)
		var orbit: Dictionary = view.orbit_of(u) if sim == null and anim != "die" else {}
		if not orbit.is_empty() and anim.begins_with("walk") and orbit["steers"]:
			key = _unit_sheet(u, "idle") # sale de su vuelta girando hacia donde va
		elif sim != null and u.flying and anim == "idle":
			key = _unit_sheet(u, "walk") # la silueta de su orden vuela recta
		if view.art.has_entry(key):
			var e: Dictionary = view.art.get_entry(key)
			var fs: Array = e["frame_size"]
			var anchor: Array = e["anchor"]
			var playing: TurnAnimator = sim if sim != null else view.animator
			var t: float = sim.time if sim != null else view._gesture_clock
			var frame: int = int((t + figure * 0.31) * float(e["fps"])) % int(e["frames"]) # no van todas al mismo paso
			if e.has("rest"): # en reposo sigue el reloj del mapa: el turno no le corta el gesto
				frame = UnitRest.frame(e, view.visual.rules["rest_sequence"], view._clock, u.id, figure)
			elif playing != null and anim in ["attack", "die"]:
				# Golpe y muerte no se repiten: avanzan con la fase de acción del turno.
				var p: float = playing.action_progress(u.id)
				if view.session.data.unit_range(u) <= 1: # cuerpo a cuerpo no levantan todos el arma a la vez
					p = clampf((p - 0.06 * figure) / 0.82, 0.0, 1.0)
				frame = mini(int(p * float(e["frames"])), int(e["frames"]) - 1)
			if anim == "die" and not key.ends_with("_die"):
				tint.a *= 1.0 - playing.action_progress(u.id) if playing != null else 1.0
			var row: int = view.unit_facing(u, sim, figure)
			if e.get("rest", "") == "orbit" and not orbit.is_empty():
				var cell: Vector2i = UnitRest.orbit_cell(orbit["turn"], int(e["frames"]))
				frame = cell.x
				row = cell.y
			var tex: Texture2D = view.art.team_texture(key, view.team_color(u.owner))
			var dest := Rect2(pos - Vector2(int(anchor[0]), int(anchor[1])), Vector2(int(fs[0]), int(fs[1])))
			var src := Rect2(frame * int(fs[0]), row * int(fs[1]), int(fs[0]), int(fs[1]))
			if outlined:
				var otex: Texture2D = _outline_texture(key, tex, view.team_color(u.owner))
				if otex != null:
					_blit(otex, dest, src, Color(1, 1, 1, tint.a) if sim != null else Color.WHITE)
			_blit(tex, dest, src, tint)
			return
