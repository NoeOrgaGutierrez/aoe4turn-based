class_name SelectionController
extends Node2D
## Selección y órdenes con el ratón (FR-005, FR-006): clic o arrastre izquierdo selecciona,
## clic en vacío deselecciona, clic derecho ordena mover o, sobre un recurso, recolectar. Solo envía órdenes a la sesión.

signal selection_changed(ids: Array[int])
signal building_selected(id: int)
signal center_selected_requested(ids: Array[int])
## Obra que se está colocando: `{kind, crew, max, turns}` ({} = ninguna).
signal placing_changed(info: Dictionary)
## Rechazos y avisos de construcción para mostrar en el HUD ("" borra el mensaje).
signal message(text: String)

const BUILD_REASONS := {
	"resolving": "Resolviendo turno",
	"not_buildable": "No se puede construir eso",
	"age": "Necesitas avanzar de edad",
	"no_resources": "Sin recursos suficientes",
	"out_of_bounds": "Fuera del mapa",
	"blocked": "Zona ocupada o no transitable",
	"no_room_to_displace": "Sin sitio para apartar las unidades",
	"unreachable": "Los aldeanos no pueden llegar a esa zona",
	"not_a_site": "Esa obra ya no existe o está terminada",
	"site_full": "Obra llena",
	"queue_full": "Esas tropas ya tienen demasiadas órdenes encoladas",
	"not_a_farm": "Eso no es una granja terminada",
	"sheltering": "Tus aldeanos están a salvo: antes mándalos volver al trabajo",
	"cannot_work": "No te quedan aldeanos",
	"not_a_builder": "El explorador no puede construir",
	"farm_taken": "Esa granja ya la está cultivando otro aldeano",
	"unexplored": "No has explorado esa zona",
	"cannot_attack": "Esas unidades no pueden atacar",
	"not_enemy": "Eso no es un enemigo",
	"not_found": "Ese objetivo ya no está",
	"in_progress": "Ya tienes un monumento en obras",
	"max_owned": "Ya tienes el máximo de ese edificio",
	"no_vein": "Tiene que estar a 2 casillas de una veta de piedra",
	"max_age": "Ya has alcanzado la última edad",
	"dynasty_choice_pending": "Elige antes la dinastía de esta edad",
}

const CLICK_RADIUS := 16.0
const DRAG_THRESHOLD := 6.0
const BODY_OFFSET := Vector2(0, -10)
## Lo mismo para quien vuela.
const AIR_OFFSET := Vector2(0, -56)
const RESOURCE_NAMES := {"food": "Comida", "wood": "Madera", "gold": "Oro", "stone": "Piedra"}

var session: GameSession = null
var view: IsoMapView = null
var selected: Array[int] = []
var selected_building: int = -1
var control_groups: ControlGroups = ControlGroups.new()
## Se ha hecho, cambiado o vaciado un grupo de control.
signal groups_changed
## Edificio en modo colocación ("" = no se está colocando nada).
var build_kind: String = ""
## Aldeanos que irán a la obra que se coloca; cada obra empieza con uno.
var crew: int = 1
## Edificio en modo colocación de traslado.
var relocate_building_id: int = -1
## Modo "Mover": el siguiente clic izquierdo en el mapa da la orden (y solo entonces se dibuja la ruta).
var move_mode: bool = false
## Con `move_mode`, el clic da la orden «avanzar atacando» (#243, parte 6) en vez de Mover.
var attack_move: bool = false
## En ese modo ya se ha encolado algo: se sigue encolando hasta soltar Mayús.
var _chaining: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _pressing: bool = false
var _dragging: bool = false
var _double_click: bool = false
var _shift_click: bool = false
var _wall_dragging: bool = false
var _wall_start: Vector2i = Vector2i.ZERO
var _last_group: int = -1
## Casilla y unidades de la ruta que se está enseñando; vacío = hay que recalcularla.
var _preview_key: Array = []
## El ratón se ha movido sobre el mapa desde la última selección (tras pulsar un botón del panel sigue sobre él).
var over_map: bool = false
var _last_group_at: int = 0


func bind(game_session: GameSession, map_view: IsoMapView) -> void:
	session = game_session
	view = map_view
	session.state_changed.connect(_on_state_changed)


func _unhandled_input(event: InputEvent) -> void:
	if session == null or session.state == null:
		return
	if session.is_resolving:
		_pressing = false
		_dragging = false
		_wall_dragging = false
		queue_redraw()
		return
	if event is InputEventKey and _control_group_input(event as InputEventKey):
		return
	if relocate_building_id >= 0:
		_relocate_input(event)
		return
	if build_kind != "":
		_build_input(event)
		return
	if move_mode:
		if _move_input(event):
			return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo \
			and (event as InputEventKey).keycode == KEY_A and not (event as InputEventKey).shift_pressed \
			and not (event as InputEventKey).ctrl_pressed and not (event as InputEventKey).alt_pressed and not move_mode:
		start_attack_move()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pressing = true
				_dragging = false
				_double_click = mb.double_click
				_shift_click = mb.shift_pressed
				_press_pos = get_global_mouse_position()
			elif _pressing:
				_shift_click = _shift_click or mb.shift_pressed
				_finish_select(get_global_mouse_position())
				_pressing = false
				_dragging = false
				queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and selected_building >= 0 \
				and session.state.buildings.has(selected_building):
			var m: Vector2 = get_global_mouse_position()
			var rid: int = _resource_at(m)
			var c: Vector2i = view.world_to_cell(m)
			var troop: int = _own_army_at(m)
			var to: int = _building_at(m)
			if to >= 0 and Trade.is_market(session.data, session.state.buildings[selected_building]) \
					and session.set_trade_route(selected_building, to):
				view.add_marker("rally", session.state.buildings[to].origin)
				message.emit("Este mercado comercia ahora con %s." % OrderList.route_name(session.state, session.data, session.state.buildings[to]))
			elif to >= 0 and Trade.is_market(session.data, session.state.buildings[selected_building]) \
					and Rares.is_rare(session.data, session.state.buildings[to]):
				message.emit(settle(session, selected_building, to))
			elif troop >= 0:
				if session.set_rally_army(selected_building, troop):
					view.add_marker("rally", session.state.units[troop].pos)
					message.emit("Las tropas nuevas se unirán a ese ejército.")
			elif rid >= 0:
				if session.set_rally_point(selected_building, session.state.resources[rid].pos, rid):
					view.add_marker("rally", session.state.resources[rid].pos)
			elif session.state.map.in_bounds(c):
				if session.set_rally_point(selected_building, c):
					view.add_marker("rally", c)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and not selected.is_empty():
			if not (mb.shift_pressed and _queue_at(get_global_mouse_position())):
				_order_at(get_global_mouse_position())
			cancel_move()
	elif event is InputEventMouseMotion:
		over_map = true
		_update_cursor()
		if _pressing and get_global_mouse_position().distance_to(_press_pos) > DRAG_THRESHOLD:
			_dragging = true
			queue_redraw()


## Cursor de mira sobre un enemigo visible cuando hay unidades propias con ataque seleccionadas (#220).
func _update_cursor() -> void:
	var aim: bool = false
	if not selected.is_empty() and not move_mode and build_kind == "":
		for id in selected:
			var u: Unit = session.state.units.get(id)
			if u != null and u.attack > 0:
				var mouse: Vector2 = get_global_mouse_position()
				aim = _enemy_at(mouse) >= 0 or _enemy_building_at(mouse) >= 0
				break
	Input.set_default_cursor_shape(Input.CURSOR_CROSS if aim else Input.CURSOR_ARROW)


## Activa el modo "Mover" con las unidades seleccionadas.
func start_move() -> void:
	if session == null or selected.is_empty() or session.is_resolving:
		return
	move_mode = true
	message.emit("Pulsa en el mapa para mover; con Mayús encolas varios destinos (clic derecho o Esc cancela)")


## Modo «avanzar atacando» (botón o tecla A): el siguiente clic izquierdo en el mapa da la orden a los soldados.
func start_attack_move() -> void:
	if session == null or selected.is_empty() or session.is_resolving:
		return
	var any: bool = false
	for id in selected:
		var u: Unit = session.state.units.get(id)
		if u != null and u.attack > 0 and session.data.is_military(u.kind):
			any = true
	if not any:
		return
	move_mode = true
	attack_move = true
	message.emit("Pulsa en el mapa para avanzar atacando; con Mayús encolas varios destinos (clic derecho o Esc cancela)")


func cancel_move() -> void:
	attack_move = false
	_chaining = false
	if not move_mode:
		return
	move_mode = false
	_preview_key = []
	message.emit("")


## Entrada en modo Mover; true si consume el evento.
func _move_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var button: int = (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_LEFT:
			if (event as InputEventMouseButton).shift_pressed and _queue_at(get_global_mouse_position()):
				_chaining = true
				return true
			if attack_move:
				var cell: Vector2i = view.world_to_cell(get_global_mouse_position())
				if session.order_attack_move(selected, cell)["ok"]:
					view.add_marker("attack", cell)
					_sonar_orden()
			else:
				_order_at(get_global_mouse_position())
			cancel_move()
			return true
		if button == MOUSE_BUTTON_RIGHT:
			cancel_move()
			return true
	elif _chaining and event is InputEventKey and not (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_SHIFT:
		cancel_move()
		return true
	elif event is InputEventKey and (event as InputEventKey).pressed \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		cancel_move()
		get_viewport().set_input_as_handled() # Esc cancela esto primero; no abre la pausa (#225)
		return true
	return false


## Entra en modo colocación de `kind`; los aldeanos (`crew`) se eligen solos al colocarlo.
func start_build(kind: String) -> void:
	if session == null or session.is_resolving:
		return
	cancel_move()
	_select_building(-1)
	build_kind = kind
	_ghost_posts = ""
	set_crew(1)
	message.emit(("Arrastra para trazar la muralla" if kind == "wall" else "Pulsa en el mapa para colocar")
		+ " (clic derecho o Esc cancela). Con 1 a 9 eliges cuántos aldeanos van")
	_update_ghost()


## Aldeanos para la obra que se coloca, entre 1 y los que caben.
func set_crew(count: int) -> void:
	var most: int = WorkSplit.max_crew(session.state, session.data, session.me, build_kind)
	crew = clampi(count, 1, most)
	var kind: String = GameData.base_kind(build_kind)
	var effort: int = session.data.build_effort(kind)
	if session.data.is_monument(kind):
		effort = session.state.mods_of(session.me, session.data).age_effort(Progress.next_age(session.state, session.data, session.me))
	placing_changed.emit({"kind": build_kind, "crew": crew, "max": most, "posts": _ghost_posts,
		"turns": 0 if kind == WallBuilder.WALL_KIND else ceili(float(effort) / float(crew))})


func start_relocate(building_id: int) -> void:
	if session == null or session.is_resolving or not session.state.buildings.has(building_id):
		return
	var b: Building = session.state.buildings[building_id]
	if b.owner != session.me or session.state.mods_of(b.owner, session.data).relocation_turns(b.kind) <= 0:
		return
	cancel_move()
	relocate_building_id = building_id
	message.emit("Pulsa en el mapa para reubicar (clic derecho o Esc cancela)")
	_update_relocation_ghost()


func _relocate_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_relocation_ghost()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var button: int = (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_RIGHT:
			cancel_relocation_mode()
			message.emit("")
		elif button == MOUSE_BUTTON_LEFT:
			_place_relocation(view.world_to_cell(get_global_mouse_position()))
	elif event is InputEventKey and (event as InputEventKey).pressed \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		cancel_relocation_mode()
		message.emit("")
		get_viewport().set_input_as_handled()


func _update_relocation_ghost() -> void:
	if not session.state.buildings.has(relocate_building_id):
		cancel_relocation_mode()
		return
	var b: Building = session.state.buildings[relocate_building_id]
	var origin: Vector2i = view.world_to_cell(get_global_mouse_position())
	var cells: Array[Vector2i] = []
	for y in b.size.y:
		for x in b.size.x:
			cells.append(origin + Vector2i(x, y))
	var valid: bool = bool(session.can_relocate(b.id, origin)["ok"])
	view.set_build_preview(cells, valid, b.kind)


func _place_relocation(origin: Vector2i) -> void:
	if not session.relocate_building(relocate_building_id, origin):
		message.emit("No se puede reubicar en esa casilla o faltan recursos")
		return
	view.add_marker("build", origin)
	cancel_relocation_mode()
	message.emit("")


func cancel_relocation_mode() -> void:
	relocate_building_id = -1
	view.set_build_preview([] as Array[Vector2i], true)


func cancel_build_mode() -> void:
	build_kind = ""
	placing_changed.emit({})
	_wall_dragging = false
	view.set_build_preview([] as Array[Vector2i], true)


func _build_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if build_kind == "wall" and _wall_dragging:
			_update_wall_ghost(view.world_to_cell(get_global_mouse_position()))
		else:
			_update_ghost()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			cancel_build_mode()
			message.emit("")
		elif mb.button_index == MOUSE_BUTTON_LEFT and build_kind == "wall":
			if mb.pressed:
				_wall_start = view.world_to_cell(get_global_mouse_position())
				_wall_dragging = true
				_update_wall_ghost(_wall_start)
			elif _wall_dragging:
				var finish: Vector2i = view.world_to_cell(get_global_mouse_position())
				_wall_dragging = false
				_place_wall_line(_wall_start, finish)
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_place_build(view.world_to_cell(get_global_mouse_position()))
	elif event is InputEventKey and (event as InputEventKey).pressed \
			and (event as InputEventKey).keycode >= KEY_1 and (event as InputEventKey).keycode <= KEY_9:
		set_crew(int((event as InputEventKey).keycode - KEY_0))
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and (event as InputEventKey).pressed \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		cancel_build_mode()
		message.emit("")
		get_viewport().set_input_as_handled() # Esc cancela esto primero; no abre la pausa (#225)


## La casilla pulsada es la esquina superior izquierda de la huella.
func _place_build(origin: Vector2i) -> void:
	var result: Dictionary = session.order_site(build_kind, origin, crew)
	if not result["ok"]:
		message.emit(BUILD_REASONS.get(result["reason"], String(result["reason"])))
		return
	var kind: String = GameData.base_kind(build_kind)
	view.add_marker("build", origin)
	_sonar_obra(result["ids"])
	cancel_build_mode()
	if session.data.building_population(kind) > 0 \
			and int(session.population()["max"]) >= session.data.population_cap():
		message.emit("Aviso: ya estás en el tope de población (%d); esta casa no aumentará el máximo" \
			% session.data.population_cap())
	else:
		message.emit("")


func _place_wall_line(from: Vector2i, to: Vector2i) -> void:
	var result: Dictionary = session.order_wall(from, to, crew)
	if not result["ok"]:
		message.emit(BUILD_REASONS.get(result["reason"], String(result["reason"])))
		_show_wall_ghost(from, to)
		return
	for id: int in result["building_ids"]:
		var site: Building = session.state.buildings.get(id)
		if site != null:
			view.add_marker("build", site.origin)
	_sonar_obra(result["ids"])
	var skipped: int = result["skipped"].size()
	cancel_build_mode()
	message.emit("Muralla construida; se omitieron %d casillas" % skipped if skipped > 0 else "")


## Puestos que daría el depósito que se coloca, donde está el ratón ("" si no es un depósito de los que tienen).
var _ghost_posts: String = ""


func _update_ghost() -> void:
	var origin: Vector2i = view.world_to_cell(get_global_mouse_position())
	if build_kind == "wall":
		_update_wall_ghost(origin)
		return
	var size: Vector2i = session.data.building_size(GameData.base_kind(build_kind))
	var cells: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			cells.append(origin + Vector2i(x, y))
	view.set_build_preview(cells, session.can_place(build_kind, origin) == "", build_kind)
	var posts: String = SelectionSummary.new_posts_text(session.state, session.data, session.me, GameData.base_kind(build_kind), origin)
	if posts != _ghost_posts:
		_ghost_posts = posts
		set_crew(crew)


func _update_wall_ghost(to: Vector2i) -> void:
	_show_wall_ghost(_wall_start if _wall_dragging else to, to)


func _show_wall_ghost(from: Vector2i, to: Vector2i) -> void:
	var builder_id: int = session._builder_near(from, session.me)
	var preview: Dictionary = session.preview_wall_line(builder_id, from, to)
	var cells: Array[Vector2i] = preview["cells"]
	var reasons: Array[String] = preview["reasons"]
	var valid: Array[bool] = []
	for reason: String in reasons:
		valid.append(reason == "")
	view.set_wall_preview(cells, valid)
	message.emit(wall_preview_message(preview))


## Resumen visible mientras se arrastra: coste y número de tramos que realmente se pueden levantar.
static func wall_preview_message(preview: Dictionary) -> String:
	var cost: Dictionary = preview.get("cost", {})
	var parts: Array[String] = []
	for resource: String in ["food", "wood", "gold", "stone"]:
		var amount: int = int(cost.get(resource, 0))
		if amount > 0:
			parts.append("%d %s" % [amount, RESOURCE_NAMES[resource]])
	var cost_text: String = ", ".join(parts) if not parts.is_empty() else "0 recursos"
	var reasons: Array = preview.get("reasons", [])
	var buildable: int = 0
	for reason: Variant in reasons:
		if String(reason) == "":
			buildable += 1
	return "Coste previsto: %s (%d/%d tramos válidos)" % [cost_text, buildable, reasons.size()]


func _draw() -> void:
	if _dragging:
		var r := Rect2(_press_pos, get_global_mouse_position() - _press_pos).abs()
		draw_rect(r, Color(0.2, 1.0, 0.4, 0.15))
		draw_rect(r, Color(0.2, 1.0, 0.4, 0.9), false, 1.5)


func _process(_delta: float) -> void:
	_update_preview()
	if _dragging:
		queue_redraw()


func _finish_select(release_pos: Vector2) -> void:
	var ids: Array[int] = []
	if _dragging:
		var r := Rect2(_press_pos, release_pos - _press_pos).abs()
		for u: Unit in session.state.units.values():
			if not _unit_seen(u):
				continue
			if r.has_point(view.unit_world_pos(u) + BODY_OFFSET):
				ids.append(u.id)
	else:
		var best: Unit = null
		var best_d: float = CLICK_RADIUS
		for u: Unit in session.state.units.values():
			if not _unit_seen(u):
				continue
			var d: float = _distance(u, release_pos)
			if d < best_d or (d == best_d and best != null and u.id < best.id):
				best = u
				best_d = d
		if best != null:
			if _double_click:
				ids = SelectionRules.same_kind(session.state, _visible_unit_ids(), best.id, session.me)
			elif _shift_click:
				ids.append(best.id)
			else:
				ids = SelectionRules.with_army(session.state, best.id, session.me)
			if _shift_click:
				_toggle_selection(ids)
				return
		elif ids.is_empty():
			if _shift_click:
				return
			var bid: int = _building_at(release_pos)
			if bid >= 0:
				_select_building(bid)
				return
	ids.sort()
	_select_building(-1)
	_set_selected(ids)


func _control_group_input(key: InputEventKey) -> bool:
	if not key.pressed or key.echo or build_kind != "" or move_mode or key.ctrl_pressed or key.alt_pressed:
		return false
	var key_code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if key_code < KEY_1 or key_code > KEY_9:
		return false
	var group: int = int(key_code - KEY_0)
	if key.shift_pressed:
		control_groups.assign(group, selected, session.state, session.me)
		groups_changed.emit()
		message.emit("Grupo %d asignado (%d unidades)" % [group, selected.size()])
		return true
	return recall_group(group)


## Selecciona el grupo de control; dos veces seguidas, además lleva la cámara. false si está vacío.
func recall_group(group: int) -> bool:
	var ids: Array[int] = control_groups.members(group, session.state, session.me)
	if ids.is_empty():
		return false
	_select_building(-1)
	var now: int = Time.get_ticks_msec()
	if _last_group == group and now - _last_group_at <= 500:
		center_selected_requested.emit(ids)
	_last_group = group
	_last_group_at = now
	_set_selected(ids)
	return true


func _toggle_selection(ids: Array[int]) -> void:
	_select_building(-1)
	_set_selected(SelectionRules.toggle(selected, ids))


func _visible_unit_ids() -> Array[int]:
	var ids: Array[int] = []
	var bounds: Rect2 = get_viewport().get_visible_rect()
	var canvas: Transform2D = get_viewport().get_canvas_transform()
	for unit: Unit in session.state.units.values():
		if not _unit_seen(unit):
			continue
		var screen_pos: Vector2 = canvas * (view.unit_world_pos(unit) + BODY_OFFSET)
		if bounds.has_point(screen_pos):
			ids.append(unit.id)
	return ids


## Id del edificio cuya casilla está bajo el ratón, o -1.
func _building_at(world: Vector2) -> int:
	var cell: Vector2i = view.world_to_cell(world)
	for b: Building in session.state.buildings.values():
		if b.occupies(cell) and view._knows_building(b.id):
			return b.id
	return -1


## Los aldeanos van solos y no se seleccionan. Lo desconocido tampoco: las unidades solo donde hay visión actual (FR-006/FR-007).
func _unit_seen(u: Unit) -> bool:
	return u.owner == session.me and not session.data.can_work(u.kind) and not u.dead and view.unit_shown(u)


## Distancia del ratón a la figura más cercana de `u`. En su casilla siempre se acierta a una escuadra, aunque le falten figuras.
func _distance(u: Unit, world: Vector2) -> float:
	var best: float = CLICK_RADIUS - 0.1 if u.squad > 0 and view.world_to_cell(world) == u.pos else INF
	for spot in view.figure_spots(u):
		best = minf(best, (spot + BODY_OFFSET).distance_to(world))
		if u.flying: # o en el propio avión, que va muy por encima de su sombra
			best = minf(best, (spot + AIR_OFFSET).distance_to(world))
	return best


## Aldeano propio bajo el ratón (solo para contar qué hace: no se seleccionan), o -1.
func villager_at(world: Vector2) -> int:
	for u in WorkSplit.villagers(session.state, session.me):
		if (view.unit_world_pos(u) + BODY_OFFSET).distance_to(world) < CLICK_RADIUS:
			return u.id
	return -1


## Id de la unidad enemiga visible bajo el ratón (la más cercana al clic), o -1 (#220). Con `allies`, también las de los aliados.
func _enemy_at(world: Vector2, allies: bool = false) -> int:
	var best: int = -1
	var best_d: float = CLICK_RADIUS
	for u: Unit in session.state.units.values():
		if u.owner == session.me or u.dead or not view.unit_shown(u) \
				or (not allies and session.state.allied(u.owner, session.me)):
			continue
		var d: float = _distance(u, world)
		if d < best_d or (d == best_d and best >= 0 and u.id < best):
			best = u.id
			best_d = d
	return best


## Id de una tropa propia con ejército bajo el ratón (la más cercana al clic), o -1.
func _own_army_at(world: Vector2) -> int:
	var best: int = -1
	var best_d: float = CLICK_RADIUS
	for u: Unit in session.state.units.values():
		if u.army == 0 or not _unit_seen(u):
			continue
		var d: float = _distance(u, world)
		if d < best_d:
			best = u.id
			best_d = d
	return best


## Id de un edificio enemigo visible o recordado bajo el ratón, o -1. Con `allies`, también los de los aliados y los neutrales.
func _enemy_building_at(world: Vector2, allies: bool = false) -> int:
	var id: int = _building_at(world)
	if id < 0:
		return -1
	var building: Building = session.state.buildings.get(id)
	if building == null or building.owner == session.me or building.is_ruined() \
			or (not allies and (building.owner == Unit.OWNER_NEUTRAL or session.state.allied(building.owner, session.me))):
		return -1
	return id


## Id de la obra (edificio sin terminar) bajo el ratón, o -1.
func _site_at(world: Vector2) -> int:
	var id: int = _building_at(world)
	if id >= 0 and not session.state.buildings[id].complete:
		return id
	return -1


## Id de la granja terminada bajo el ratón, o -1.
func _farm_at(world: Vector2) -> int:
	var id: int = _building_at(world)
	if id >= 0 and session.state.buildings[id].complete and session.data.is_farm(session.state.buildings[id].kind):
		return id
	return -1


## Selecciona un edificio (excluyente con las unidades) o lo deselecciona con -1.
func _select_building(id: int) -> void:
	if id >= 0:
		_set_selected([] as Array[int])
	if id != selected_building:
		selected_building = id
		building_selected.emit(id)


## Id del recurso bajo el ratón (por su dibujo o por su casilla), o -1.
func _resource_at(world: Vector2) -> int:
	var cell: Vector2i = view.world_to_cell(world)
	var ids: Array = session.state.resources.keys()
	ids.sort()
	var best: int = -1
	var best_d: float = CLICK_RADIUS + 4.0
	for id in ids:
		if not view._knows_resource(id):
			continue
		var r: ResourceNode = session.state.resources[id]
		if r.pos == cell:
			return r.id
		var d: float = (view.cell_to_world(r.pos) + BODY_OFFSET).distance_to(world)
		if d < best_d:
			best = r.id
			best_d = d
	return best


## Selecciona una sola unidad (p. ej. desde el icono de inactivos).
func select_unit(id: int) -> void:
	_select_building(-1)
	_set_selected([id] as Array[int])


## Selecciona un grupo de unidades o un edificio propios (lo que pide órdenes al terminar el turno).
func select_units(ids: Array[int]) -> void:
	_select_building(-1)
	_set_selected(ids)


func select_building(id: int) -> void:
	_select_building(id)


func _set_selected(ids: Array[int]) -> void:
	move_mode = false
	attack_move = false
	over_map = false
	selected = ids
	_preview_key = []
	selection_changed.emit(selected)



## Encola detrás de lo que ya tienen mandado atacar lo que hay en `mouse` o ir hasta ahí (avanzando si es lo que se está eligiendo).
## false si ahí no se puede encolar nada: vale la orden normal.
func _queue_at(mouse: Vector2) -> bool:
	var cell: Vector2i = view.world_to_cell(mouse)
	var foe: int = _enemy_at(mouse)
	var foe_building: int = _enemy_building_at(mouse)
	var kind: String = Order.TYPE_ATTACK_MOVE if attack_move else Order.TYPE_MOVE
	var place: int = _building_at(mouse)
	if attack_move:
		foe = -1
		foe_building = -1
	elif foe >= 0 or foe_building >= 0:
		kind = Order.TYPE_ATTACK
	elif _resource_at(mouse) >= 0 or (place >= 0 and _trades_at(session.state.buildings[place])):
		return false
	if kind != Order.TYPE_ATTACK and not session.state.map.in_bounds(cell):
		return false
	var done: Dictionary = session.order_next(selected, kind, cell, foe if foe >= 0 else foe_building)
	message.emit("" if done["ok"] else String(BUILD_REASONS.get(done["reason"], "")))
	if done["ok"]:
		view.add_marker("move" if kind == Order.TYPE_MOVE else "attack", cell)
		_sonar_orden()
	return true


## Orden contextual sobre el punto `mouse` del mapa: atacar, cultivar, ayudar a construir, recolectar o mover.
func _order_at(mouse: Vector2) -> void:
	var res_id: int = _resource_at(mouse)
	var cell: Vector2i = view.world_to_cell(mouse)
	var site_id: int = _site_at(mouse)
	var farm_id: int = _farm_at(mouse)
	var enemy_id: int = _enemy_at(mouse)
	var enemy_building_id: int = _enemy_building_at(mouse)
	var market_id: int = _building_at(mouse)
	if market_id >= 0 and _trades_at(session.state.buildings[market_id]) and session.order_trade(selected):
		var post: Building = session.state.buildings[market_id]
		session.set_trader_route(selected, -1 if post.owner == session.me else market_id)
		view.add_marker("rally", session.state.buildings[market_id].origin)
		_sonar_orden()
	elif _send_spare(enemy_id if enemy_id >= 0 else enemy_building_id):
		_sonar_orden()
	elif enemy_id >= 0:
		var going: Array[int] = CombatForecast.enough(session.state, session.data, selected, enemy_id, session.me)
		var attacked: Dictionary = session.order_attack(going, enemy_id)
		message.emit("" if attacked["ok"] else String(BUILD_REASONS.get(attacked["reason"], "")))
		if attacked["ok"]:
			view.add_marker("attack", session.state.units[enemy_id].pos)
			_sonar_orden()
			_keep_spare(going)
			if going.size() == selected.size():
				_tell_spare()
	elif enemy_building_id >= 0:
		var attacked: Dictionary = session.order_attack_building(selected, enemy_building_id)
		message.emit("" if attacked["ok"] else String(BUILD_REASONS.get(attacked["reason"], "")))
		if attacked["ok"]:
			view.add_marker("attack", session.state.buildings[enemy_building_id].origin)
			_sonar_orden()
	elif farm_id >= 0:
		var tilled: Dictionary = session.order_farm(selected, farm_id)
		message.emit("" if tilled["ok"] else String(BUILD_REASONS.get(tilled["reason"], "")))
		if tilled["ok"]:
			view.add_marker("build", session.state.buildings[farm_id].origin)
			_sonar_orden()
	elif site_id >= 0:
		var help: Dictionary = session.order_help_build(selected, site_id)
		message.emit("" if help["ok"] else String(BUILD_REASONS.get(help["reason"], "")))
		if help["ok"]:
			view.add_marker("build", session.state.buildings[site_id].origin)
			_sonar_orden()
	elif res_id >= 0:
		var gathered: Dictionary = session.order_gather(selected, res_id)
		message.emit("" if gathered["ok"] else String(BUILD_REASONS.get(gathered["reason"], "")))
		if gathered["ok"]:
			view.add_marker("gather", session.state.resources[res_id].pos)
			_sonar_orden()
	else:
		if session.state.map.in_bounds(cell):
			session.order_move(selected, cell)
			view.add_marker("move", cell)
			_sonar_orden()


## Instala en el recurso raro `rare_id` al comerciante libre más cercano del mercado `market_id` y dice qué ha pasado.
static func settle(game: GameSession, market_id: int, rare_id: int) -> String:
	var b: Building = game.state.buildings[rare_id]
	var u: Unit = Rares.free_trader(game.state, game.data, game.state.buildings[market_id], b)
	if u == null:
		return "No queda ningún comerciante libre en este mercado: entrena otro."
	if not Trade.is_trading(u):
		game.order_trade([u.id] as Array[int])
	return "Un comerciante va a instalarse en %s." % OrderList.route_name(game.state, game.data, b) \
		if game.set_trader_route([u.id] as Array[int], rare_id) else "Ese recurso raro aún no se conoce."


## ¿Mandar aquí a los comerciantes seleccionados es volver a su ruta? En su mercado, en un puesto, en el de un aliado o en un recurso raro.
func _trades_at(b: Building) -> bool:
	return selected.all(func(id: int) -> bool: return session.state.units.has(id) and Trade.is_trader(session.data, session.state.units[id].kind)) \
		and b.complete and (Trade.is_post(session.data, b) or Rares.is_rare(session.data, b) or (Trade.is_market(session.data, b) and session.state.allied(b.owner, session.me)))


## Si a la tropa elegida le sobran golpes y `target_id` está a su alcance, se los manda.
func _send_spare(target_id: int) -> bool:
	var spare: Dictionary = view.spare_blows()
	var same: bool = not spare.is_empty() and session.state.units[spare["id"]].order.target_unit_id == target_id
	if target_id < 0 or spare.is_empty() or not (same or (spare["targets"] as Dictionary).has(target_id)) \
			or not session.order_spare(spare["id"], target_id)["ok"]:
		return false
	var u: Unit = session.state.units.get(target_id)
	view.add_marker("attack", u.pos if u != null else session.state.buildings[target_id].origin)
	if view.spare_blows().is_empty():
		message.emit("Pegan todos al mismo." if same else "Golpes repartidos. Otro clic en un enemigo y van todos a por él.")
	else:
		_tell_spare()
	return true


## Si a la tropa elegida le sobran golpes, dice cuántos y cómo elegir a quién van.
func _tell_spare() -> void:
	var spare: Dictionary = view.spare_blows()
	if spare.is_empty():
		return
	var men: int = spare["men"]
	message.emit("%s Te %s: haz clic en otro enemigo marcado para elegir a quién van, o déjalo y se reparten solos" % [
		"Con %d basta para que caiga." % int(spare["need"]) if int(spare["need"]) > 0 else "Ya cae sin ella.",
		"sobra 1 golpe" if men == 1 else "sobran %d golpes" % men])


## Si bastan las de `going` para tumbar al enemigo, las demás siguen seleccionadas y libres para mandarles otra cosa.
func _keep_spare(going: Array[int]) -> void:
	var spare: Array[int] = []
	spare.assign(selected.filter(func(id: int) -> bool: return not going.has(id)))
	if spare.is_empty():
		return
	_set_selected(spare)
	message.emit("Con %d basta para que caiga, si no se retira. Te %s: mándale%s otra cosa, o repite el clic para que también ataque%s" % [going.size(),
		"queda 1 tropa libre" if spare.size() == 1 else "quedan %d tropas libres" % spare.size(),
		"" if spare.size() == 1 else "s", "" if spare.size() == 1 else "n"])


## Suena la orden de los aldeanos elegidos.
func _sonar_obra(ids: Array[int]) -> void:
	Enganches.al_dar_orden_de_seleccion(ids, session.state, session.data)


func _sonar_orden() -> void:
	Enganches.al_dar_orden_de_seleccion(selected, session.state, session.data)


## Con unidades propias seleccionadas, la ruta y los turnos hasta la casilla del ratón: lo que haría el clic derecho. Sobre un
## enemigo no sale (lo cuenta `CombatTip`). Solo se recalcula al cambiar de casilla, de selección o el estado.
func _update_preview() -> void:
	if view == null:
		return
	var cell := Vector2i(-1, -1)
	var ids: Array[int] = []
	if session != null and session.state != null and not selected.is_empty() and not session.is_resolving and not view._animating \
			and not _pressing and build_kind == "" and over_map and get_viewport().gui_get_hovered_control() == null:
		var mouse: Vector2 = get_global_mouse_position()
		cell = view.world_to_cell(mouse)
		ids.assign(selected.filter(func(id: int) -> bool:
			return session.state.units.has(id) and session.state.units[id].owner == session.me))
		if ids.is_empty() or not session.state.map.in_bounds(cell) or _enemy_at(mouse) >= 0 or _enemy_building_at(mouse) >= 0:
			cell = Vector2i(-1, -1)
	# Con Mayús y algo ya mandado, el clic encola: en vez de la ruta desde donde está, la línea desde su último destino.
	var chain: bool = cell.x >= 0 and Input.is_key_pressed(KEY_SHIFT) \
		and ids.any(func(id: int) -> bool: return not (session.state.units[id] as Unit).is_idle())
	var key: Array = [cell, ids, chain]
	if key == _preview_key:
		return
	_preview_key = key
	view.queue_hint = cell if chain else Vector2i(-1, -1)
	if cell.x < 0 or chain:
		view.set_preview(-1, [] as Array[Vector2i], 0)
		return
	var pv: Dictionary = session.preview_group(ids, cell)
	view.set_preview(pv["unit_id"], pv["path"], pv["turns"], pv["stops"])


func _on_state_changed() -> void:
	var kept: Array[int] = []
	for id in selected:
		if session.state.units.has(id):
			kept.append(id)
	selected = kept
	if selected_building >= 0 and not session.state.buildings.has(selected_building):
		_select_building(-1)
	_preview_key = []
	selection_changed.emit(selected)
