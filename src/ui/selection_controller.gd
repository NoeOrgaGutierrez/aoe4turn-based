class_name SelectionController
extends Node2D
## Selección y órdenes con el ratón (FR-005, FR-006): clic o arrastre izquierdo selecciona,
## clic en vacío deselecciona, clic derecho ordena mover o, sobre un recurso, recolectar. Solo envía órdenes a la sesión.

signal selection_changed(ids: Array[int])
signal building_selected(id: int)
signal center_selected_requested(ids: Array[int])
## Obra que se está colocando: `{kind, crew, max, turns}`, con los grupos que irían ({} = ninguna).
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
	"farm_taken": "Esa granja ya la cultiva otro grupo",
	"unexplored": "No has explorado esa zona",
	"cannot_attack": "Esas unidades no pueden atacar",
	"not_enemy": "Eso no es un enemigo",
	"cannot_heal": "Esas unidades no pueden curar",
	"not_ally": "Solo se cura a los tuyos y a tus aliados",
	"machine": "Las máquinas no se pueden curar",
	"healthy": "No le hace falta: está al completo",
	"not_found": "Ese objetivo ya no está",
	"in_progress": "Ya tienes un monumento en obras",
	"max_owned": "Ya tienes el máximo de ese edificio",
	"no_vein": "Tiene que estar a 2 casillas de una veta de piedra",
	"max_age": "Ya has alcanzado la última edad",
	"dynasty_choice_pending": "Elige antes la dinastía de esta edad",
}

const CLICK_RADIUS := 16.0
const DRAG_THRESHOLD := 6.0
## Desde aquí, arrastrar al mandar a las tropas a un sitio dice hacia dónde miran.
const AIM_THRESHOLD := 24.0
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
## Edificio en modo colocación de traslado.
var relocate_building_id: int = -1
## Modo "Mover": el siguiente clic izquierdo en el mapa da la orden (y solo entonces se dibuja la ruta).
var move_mode: bool = false
## En tiempo real, el sitio que se elija en ese modo es para avanzar peleando.
var advancing: bool = false
## En ese modo ya se ha encolado algo: se sigue encolando hasta soltar Mayús.
var _chaining: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _pressing: bool = false
## Botón que se mantiene para mandar a las tropas a `_aim_pos` y orientarlas; MOUSE_BUTTON_NONE si ninguno. La orden se da al soltarlo.
var _aim_button: MouseButton = MOUSE_BUTTON_NONE
var _aim_pos: Vector2 = Vector2.ZERO
var _aim_shift: bool = false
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
		_stop_aim()
		queue_redraw()
		return
	if _aim_button != MOUSE_BUTTON_NONE and _aim_input(event):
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
			var to: int = _building_at(m)
			if to >= 0 and Trade.is_market(session.data, session.state.buildings[selected_building]) \
					and session.set_trade_route(selected_building, to):
				view.add_marker("rally", session.state.buildings[to].origin)
				message.emit("Este mercado comercia ahora con %s." % OrderList.route_name(session.state, session.data, session.state.buildings[to]))
			elif rid >= 0:
				if session.set_rally_point(selected_building, session.state.resources[rid].pos, rid):
					view.add_marker("rally", session.state.resources[rid].pos)
			elif session.state.map.in_bounds(c):
				if session.set_rally_point(selected_building, c):
					view.add_marker("rally", c)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and not selected.is_empty():
			if mb.ctrl_pressed and _can_advance():
				_advance_to(get_global_mouse_position())
				cancel_move()
			elif not _start_aim(mb):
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


## Modo «Atacar al avanzar» (solo en tiempo real): el clic siguiente dice hasta dónde.
func start_advance() -> void:
	if _can_advance():
		start_move()
		advancing = true
		message.emit("Pulsa en el mapa hasta dónde avanzan peleando (clic derecho o Esc cancela)")


func _can_advance() -> bool:
	return session is RtsSession and selected.any(func(id: int) -> bool:
		return session.state.units.has(id) and session.data.is_military(session.state.units[id].kind))


func _advance_to(mouse: Vector2) -> void:
	var cell: Vector2i = view.world_to_cell(mouse)
	if session.state.map.in_bounds(cell):
		(session as RtsSession).order_advance(selected, cell)
		view.add_marker("attack", cell)
		_sonar_orden()


## Activa el modo "Mover" con las unidades seleccionadas.
func start_move() -> void:
	if session == null or selected.is_empty() or session.is_resolving:
		return
	move_mode = true
	message.emit("Pulsa en el mapa para mover, o arrastra para que se formen mirando hacia allí; con Mayús encolas (clic derecho o Esc cancela)")


func cancel_move() -> void:
	_chaining = false
	advancing = false
	if not move_mode:
		return
	move_mode = false
	_preview_key = []
	message.emit("")


## Entrada en modo Mover; true si consume el evento.
func _move_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var button: int = (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_LEFT and advancing:
			_advance_to(get_global_mouse_position())
			cancel_move()
			return true
		if button == MOUSE_BUTTON_LEFT:
			if _start_aim(event as InputEventMouseButton):
				return true
			if (event as InputEventMouseButton).shift_pressed and _queue_at(get_global_mouse_position()):
				_chaining = true
				return true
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


## Clic derecho, o el de «Mover», con tropas elegidas donde se las mandaría andar: la orden espera a que se suelte el botón. Si antes se
## arrastra, las tropas se forman mirando hacia allí; si no, van sin más. false si ahí se ordena otra cosa.
func _start_aim(mb: InputEventMouseButton) -> bool:
	var mouse: Vector2 = get_global_mouse_position()
	if not selected.any(func(id: int) -> bool: return session.state.units.has(id) and session.data.is_military(session.state.units[id].kind)) \
			or not _walks_to(mouse):
		return false
	_aim_button = mb.button_index
	_aim_pos = mouse
	_aim_shift = mb.shift_pressed
	return true


## Entrada mientras se apunta; true si la consume.
func _aim_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if (event as InputEventMouseButton).button_index == _aim_button and not (event as InputEventMouseButton).pressed:
			_finish_aim()
		elif (event as InputEventMouseButton).pressed: # el otro botón lo deja
			_stop_aim()
			cancel_move()
		return true
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		_stop_aim()
		cancel_move()
		get_viewport().set_input_as_handled()
		return true
	return false


func _finish_aim() -> void:
	var look: Vector2i = _aim_look()
	var at: Vector2 = _aim_pos
	var shift: bool = _aim_shift
	var moving: bool = move_mode
	_stop_aim()
	if selected.is_empty():
		return
	if shift and _queue_at(at, look):
		_chaining = moving
		if moving:
			return
	else:
		_order_at(at, look)
	cancel_move()


func _stop_aim() -> void:
	if _aim_button == MOUSE_BUTTON_NONE:
		return
	_aim_button = MOUSE_BUTTON_NONE
	_preview_key = []
	if view != null and not view.aim.is_empty():
		view.aim = {}
		view.drawer.queue_redraw()


## Hacia dónde se apunta, una de las 8 direcciones; cero si aún no se ha arrastrado.
func _aim_look() -> Vector2i:
	var way: Vector2 = get_global_mouse_position() - _aim_pos
	if _aim_button == MOUSE_BUTTON_NONE or way.length() < AIM_THRESHOLD:
		return Vector2i.ZERO
	var from: Vector2 = view.cell_to_world(Vector2i.ZERO)
	var grid := Transform2D(view.cell_to_world(Vector2i(1, 0)) - from, view.cell_to_world(Vector2i(0, 1)) - from, Vector2.ZERO)
	return Ranks.toward(Vector2i(grid.affine_inverse() * way * 100.0))


## ¿Manda andar la orden en `mouse` (`_order_at`), en vez de atacar, comerciar o trabajar?
func _walks_to(mouse: Vector2) -> bool:
	var market: int = _building_at(mouse)
	return session.state.map.in_bounds(view.world_to_cell(mouse)) and _enemy_at(mouse) < 0 and _enemy_building_at(mouse) < 0 \
		and _farm_at(mouse) < 0 and _site_at(mouse) < 0 and _resource_at(mouse) < 0 \
		and not (market >= 0 and _trades_at(session.state.buildings[market]))


## Entra en modo colocación de `kind` para los aldeanos seleccionados; sin ninguno no hace nada.
func start_build(kind: String) -> void:
	if session == null or session.is_resolving or _builders().is_empty():
		return
	cancel_move()
	_select_building(-1)
	build_kind = kind
	_tell_placing()
	message.emit(("Arrastra para trazar la muralla" if kind == "wall" else "Pulsa en el mapa para colocar")
		+ " (clic derecho o Esc cancela)%s" % ("" if kind == "wall" else ". Con Mayús encolas varias obras"))
	_update_ghost()


## Aldeanos seleccionados, que son los que construyen.
func _builders() -> Array[int]:
	return session._workers(session._own_units(selected, session.me))


func _stop_placing_without_builders() -> void:
	if build_kind != "" and _builders().is_empty():
		cancel_build_mode()
		message.emit("")


## Cuenta cuántos grupos irían a la obra y cuántos turnos tardarían.
func _tell_placing() -> void:
	var kind: String = GameData.base_kind(build_kind)
	var most: int = session.data.max_builders(kind)
	var groups: int = _builders().size()
	if kind != WallBuilder.WALL_KIND:
		groups = mini(groups, most)
	var effort: int = session.data.build_effort(kind)
	if session.data.is_monument(kind):
		effort = session.state.mods_of(session.me, session.data).age_effort(Progress.next_age(session.state, session.data, session.me))
	placing_changed.emit({"kind": build_kind, "crew": groups, "max": groups if kind == WallBuilder.WALL_KIND else most,
		"turns": 0 if kind == WallBuilder.WALL_KIND else session.data.group_turns(effort, groups)})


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
	_chaining = false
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
			_place_build(view.world_to_cell(get_global_mouse_position()), _chaining or mb.shift_pressed)
	elif _chaining and event is InputEventKey and not (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_SHIFT:
		cancel_build_mode()
		message.emit("")
	elif event is InputEventKey and (event as InputEventKey).pressed \
			and (event as InputEventKey).keycode == KEY_ESCAPE:
		cancel_build_mode()
		message.emit("")
		get_viewport().set_input_as_handled() # Esc cancela esto primero; no abre la pausa (#225)


## La casilla pulsada es la esquina superior izquierda de la huella. Con `later`, va detrás de lo que ya tengan mandado y se sigue
## colocando.
func _place_build(origin: Vector2i, later: bool = false) -> void:
	var result: Dictionary = session.build_next(_builders(), build_kind, origin) if later \
		else session.order_build(_builders(), build_kind, origin)
	if not result["ok"]:
		message.emit(BUILD_REASONS.get(result["reason"], String(result["reason"])))
		return
	var kind: String = GameData.base_kind(build_kind)
	view.add_marker("build", origin)
	for id: int in result["gather_ids"]: # los que no caben van al recurso de al lado
		var work: Order = HandWork.work_order(session.state.units[id])
		if work != null:
			view.add_marker("gather", work.target_pos)
	_sonar_obra(result["ids"])
	if later:
		_chaining = true
		_tell_placing()
		_update_ghost()
		return
	cancel_build_mode()
	if session.data.building_population(kind) > 0 \
			and int(session.population()["max"]) >= session.data.population_cap():
		message.emit("Aviso: ya estás en el tope de población (%d); esta casa no aumentará el máximo" \
			% session.data.population_cap())
	else:
		message.emit("")


func _place_wall_line(from: Vector2i, to: Vector2i) -> void:
	var result: Dictionary = session.build_wall_line(_builders(), from, to)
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
	view.set_build_preview(cells, session.can_place(build_kind, origin, "", _builders()) == "", build_kind)


func _update_wall_ghost(to: Vector2i) -> void:
	_show_wall_ghost(_wall_start if _wall_dragging else to, to)


func _show_wall_ghost(from: Vector2i, to: Vector2i) -> void:
	var preview: Dictionary = session.preview_wall_line(_builders()[0], from, to)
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
	if _aim_button != MOUSE_BUTTON_NONE and not Input.is_mouse_button_pressed(_aim_button):
		_finish_aim() # lo ha soltado encima de un panel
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
		ids = SelectionRules.troops_first(session.state, session.data, ids)
		if _shift_click: # con Mayús, la caja suma a lo que ya estaba
			ids = SelectionRules.added(selected, ids)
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
				ids = [best.id]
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


## ¿Se puede seleccionar `u`? Las propias que se ven (FR-006/FR-007).
func _unit_seen(u: Unit) -> bool:
	return u.owner == session.me and not u.dead and view.unit_shown(u)


## Distancia del ratón a la figura más cercana de `u`. En su casilla siempre se acierta, aunque le falten figuras.
func _distance(u: Unit, world: Vector2) -> float:
	var best: float = CLICK_RADIUS - 0.1 if view.world_to_cell(world) == u.pos else INF
	for spot in view.figure_spots(u):
		best = minf(best, (spot + BODY_OFFSET).distance_to(world))
		if u.flying: # o en el propio avión, que va muy por encima de su sombra
			best = minf(best, (spot + AIR_OFFSET).distance_to(world))
	return best


## Grupo de aldeanos propio bajo el ratón, o -1.
func villager_at(world: Vector2) -> int:
	for u in WorkSplit.villagers(session.state, session.me):
		if _distance(u, world) < CLICK_RADIUS:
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


## Id de la tropa que curaría un clic derecho en `world`: un herido tuyo o de un aliado, si todo lo elegido son curanderos. -1 si ninguno.
## También una máquina dañada, para decir que no se cura.
func patient_at(world: Vector2) -> int:
	var healers: Array[Unit] = []
	for id in selected:
		var h: Unit = session.state.units.get(id)
		if h == null or not Healing.is_healer(session.data, h.kind):
			return -1
		healers.append(h)
	var best: int = -1
	var best_d: float = CLICK_RADIUS
	for u: Unit in session.state.units.values() if not healers.is_empty() else []:
		var d: float = _distance(u, world)
		if d < best_d and view.unit_shown(u) and u.hp < u.max_hp and healers.any(func(h: Unit) -> bool:
				return Healing.refusal(session.state, session.data, h, u) in ["", "machine"]):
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
	over_map = false
	selected = ids
	_stop_placing_without_builders()
	_preview_key = []
	selection_changed.emit(selected)



## Encola detrás de lo que ya tienen mandado atacar lo que hay en `mouse`, trabajar en ello (aldeanos) o ir hasta ahí.
## false si ahí no se puede encolar nada: vale la orden normal.
func _queue_at(mouse: Vector2, look: Vector2i = Vector2i.ZERO) -> bool:
	var cell: Vector2i = view.world_to_cell(mouse)
	var foe: int = _enemy_at(mouse)
	var foe_building: int = _enemy_building_at(mouse)
	var kind: String = Order.TYPE_MOVE
	var place: int = _building_at(mouse)
	var goal: int = maxi(foe, foe_building)
	if goal >= 0:
		kind = Order.TYPE_ATTACK
	elif patient_at(mouse) >= 0:
		goal = patient_at(mouse)
		kind = Order.TYPE_HEAL
	elif not _builders().is_empty() and maxi(maxi(_site_at(mouse), _farm_at(mouse)), _resource_at(mouse)) >= 0:
		goal = _site_at(mouse)
		kind = Order.TYPE_BUILD
		if goal < 0:
			goal = _farm_at(mouse)
			kind = Order.TYPE_FARM
		if goal < 0:
			goal = _resource_at(mouse)
			kind = Order.TYPE_GATHER
	elif _resource_at(mouse) >= 0 or (place >= 0 and _trades_at(session.state.buildings[place])):
		return false
	if kind == Order.TYPE_MOVE and not session.state.map.in_bounds(cell):
		return false
	var done: Dictionary = session.order_next(selected, kind, cell, goal, "", look)
	message.emit("" if done["ok"] else String(BUILD_REASONS.get(done["reason"], "")))
	if done["ok"]:
		view.add_marker({Order.TYPE_MOVE: "move", Order.TYPE_ATTACK: "attack", Order.TYPE_GATHER: "gather", Order.TYPE_HEAL: "heal"}.get(kind, "build"), cell)
		_sonar_orden()
	return true


## Orden contextual sobre el punto `mouse` del mapa: atacar, cultivar, ayudar a construir, recolectar o mover (mirando a `look` al llegar).
func _order_at(mouse: Vector2, look: Vector2i = Vector2i.ZERO) -> void:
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
		_strike(enemy_id)
	elif patient_at(mouse) >= 0:
		_cure(patient_at(mouse))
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
			var late: String = _late_text()
			session.order_move(selected, cell, "", look)
			if late != "":
				message.emit(late)
			view.add_marker("move", cell)
			_sonar_orden()


## Con las tropas por orden: atacan ya, de una en una, hasta que el enemigo cae; las que no han hecho falta siguen elegidas.
func _strike(enemy_id: int) -> void:
	var late: String = _late_text()
	var men: Array[int] = selected.duplicate()
	var at: Vector2i = session.state.units[enemy_id].pos
	var done: Dictionary = session.order_attack(men, enemy_id)
	message.emit(late if done["ok"] else String(BUILD_REASONS.get(done["reason"], "")))
	if not done["ok"]:
		return
	view.add_marker("attack", at)
	_sonar_orden()
	var free: Array[int] = []
	for id in men:
		var u: Unit = session.state.units.get(id)
		if u != null and not u.dead and u.acted == Unit.ACT_FREE and u.spent == 0:
			free.append(id)
	if not free.is_empty() and free.size() < men.size() and (session.state.units[enemy_id] as Unit).dead:
		_set_selected(free)
		message.emit("Ha caído. Te %s sin mover." % ("queda 1 tropa" if free.size() == 1 else "quedan %d tropas" % free.size()))


## Los curanderos elegidos van a curar a `patient_id`; si acaba de pelear, dice cuándo lo harán.
func _cure(patient_id: int) -> void:
	var late: String = _late_text()
	var t: Unit = session.state.units[patient_id]
	if Healing.in_fight(session.state, t):
		late = "Está peleando: %s" % ("lo curará cuando pare" if session is RtsSession else "lo curará cuando lleve un turno sin pelear")
	var done: Dictionary = session.order_heal(selected, patient_id)
	message.emit(late if done["ok"] else String(BUILD_REASONS.get(done["reason"], "")))
	if done["ok"]:
		view.add_marker("heal", t.pos)
		_sonar_orden()


## Aviso si ninguna de las tropas elegidas puede hacer nada más este turno; "" si alguna puede.
func _late_text() -> String:
	if not session.my_turn():
		return "" if selected.all(func(id: int) -> bool: return session.state.units.has(id) \
			and not TroopTurns.is_troop(session.data, session.state.units[id])) else "Mueven otros: lo %s cuando te toque." % (
			"hará" if selected.size() == 1 else "harán")
	for id in selected:
		var u: Unit = session.state.units.get(id)
		if u == null or not TroopTurns.is_troop(session.data, u) or (u.acted != Unit.ACT_STRUCK and u.steps_left() > 0):
			return ""
	return "Ya %s este turno: lo %s en el siguiente." % (["ha actuado", "hará"] if selected.size() == 1 else ["han actuado", "harán"])


## ¿Mandar aquí a los comerciantes seleccionados es volver a su ruta? En su mercado, en un puesto o en el de un aliado.
func _trades_at(b: Building) -> bool:
	return selected.all(func(id: int) -> bool: return session.state.units.has(id) and Trade.is_trader(session.data, session.state.units[id].kind)) \
		and b.complete and (Trade.is_post(session.data, b) or (Trade.is_market(session.data, b) and session.state.allied(b.owner, session.me)))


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
		var mouse: Vector2 = get_global_mouse_position() if _aim_button == MOUSE_BUTTON_NONE else _aim_pos
		cell = view.world_to_cell(mouse)
		ids.assign(selected.filter(func(id: int) -> bool:
			return session.state.units.has(id) and session.state.units[id].owner == session.me))
		if ids.is_empty() or not session.state.map.in_bounds(cell) or _enemy_at(mouse) >= 0 or _enemy_building_at(mouse) >= 0 or patient_at(mouse) >= 0:
			cell = Vector2i(-1, -1)
	# Con Mayús y algo ya mandado, el clic encola: en vez de la ruta desde donde está, la línea desde su último destino.
	var chain: bool = cell.x >= 0 and Input.is_key_pressed(KEY_SHIFT) \
		and ids.any(func(id: int) -> bool: return not (session.state.units[id] as Unit).is_idle())
	var look: Vector2i = _aim_look()
	if session is RtsSession and not chain and look == Vector2i.ZERO:
		cell = Vector2i(-1, -1) # van ya: la ruta solo se enseña al ponerlas en formación
	var key: Array = [cell, ids, chain, look]
	if key == _preview_key:
		return
	_preview_key = key
	view.aim = {"cell": cell, "look": look} if cell.x >= 0 and look != Vector2i.ZERO else {}
	view.queue_hint = cell if chain else Vector2i(-1, -1)
	if cell.x < 0 or chain:
		view.set_preview(-1, [] as Array[Vector2i], 0)
		return
	var pv: Dictionary = session.preview_group(ids, cell, look)
	if session is RtsSession:
		view.set_preview(pv["unit_id"], [] as Array[Vector2i], 0, [] as Array[int], pv["places"])
		return
	view.set_preview(pv["unit_id"], pv["path"], pv["turns"], pv["stops"], pv["places"])


func _on_state_changed() -> void:
	var kept: Array[int] = []
	for id in selected:
		if session.state.units.has(id):
			kept.append(id)
	selected = kept
	_stop_placing_without_builders()
	if selected_building >= 0 and not session.state.buildings.has(selected_building):
		_select_building(-1)
	_preview_key = []
	selection_changed.emit(selected)
