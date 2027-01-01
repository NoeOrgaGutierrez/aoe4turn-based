extends Node2D
## Escena principal: crea la sesión, genera la partida y conecta vista, cámara, HUD y selección.

@onready var view: IsoMapView = $IsoMapView
@onready var camera: CameraController = $Camera
@onready var hud: Hud = $Hud
@onready var selection: SelectionController = $Selection

## Punto activo (punta) de la flecha dibujada en `ui/cursor`; el reloj lo tiene en el centro.
const ARROW_HOTSPOT := Vector2(5, 4)
const WAIT_HOTSPOT := Vector2(16, 16)
const LIVE_SHORTCUTS := "Espacio: parar el tiempo o seguir (parado también puedes dar órdenes)\nIntro: ir al siguiente grupo de aldeanos parado\nInicio: centrar en el centro urbano (otra vez: en el siguiente)\nF2: ver todas las mejoras\nCtrl y clic derecho: las tropas avanzan y pelean con lo que encuentran\nClic derecho mantenido y arrastrar: poner a las tropas en formación mirando hacia allí\nMayús y clic en una tropa: añadirla a la selección o quitarla\nMayús al dar una orden o colocar un edificio: encolarlo detrás de lo que ya tiene\nSupr: cancelar orden, cola u obra, o eliminar el edificio\nMayús+1..9: asignar grupo\n1..9: seleccionar grupo; doble pulsación: centrar"

var session: GameSession = GameSession.new()


## Semilla del mapa de fondo del menú (sin unidades ni niebla).
const BG_SEED := 20250101

var _menu: MainMenu = null
var _started: bool = false
var _last_center: int = -1 # último centro urbano al que llevó la tecla Inicio
var _situacion := Situacion.new()
## Turno en el que se quitó el último aviso (`_on_turn_resolved`).
var _message_turn: int = 0
## Termina el turno de verdad (en red, manda las órdenes).
var _end_turn: Callable
var _pending_ui_state: Dictionary = {}
## ¿Ha cambiado algo desde la última vez que se guardó (a mano o solo)? Sirve para avisar al salir al menú.
var _unsaved: bool = true
## Multijugador (#230): la conexión con la sala (siempre existe; sin uso contra la IA) y, en una partida en red, el
## que la une con la sesión.
var _red: PartidaRed = null
var _juego_red: JuegoRed = null
## Sala creada por nosotros a la espera de que entre el amigo.
## Sala a la que volver al recargar la escena (desincronización o enlace): {codigo, ficha}.
static var pending_room: Dictionary = {}


## Arranque (#225): menú principal sobre un mapa de fondo. `--dificultad=easy|normal|hard|devil` en la línea de órdenes, o
## el metadato `dificultad` de este nodo (lo usan scripts como `tools/jugar`), se saltan el menú y empiezan ya.
## Si se vuelve a cargar la escena desde la pausa con una ranura elegida (`SaveManager.pending_load`), carga esa.
func _ready() -> void:
	add_to_group("main")
	UiScale.fit(get_window())
	get_window().size_changed.connect(_on_window_resized)
	_set_cursors()
	var opts: Dictionary = SaveManager.load_options()
	SaveManager.apply_volume(float(opts["volume"]))
	AudioHub.instalar(self)
	view.set_anim_speed(String(opts["anim_speed"]))
	view.guided_camera = bool(opts["guided_camera"])
	view.camera = camera
	var level: String = String(get_meta("dificultad", ""))
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--dificultad="):
			level = a.substr("--dificultad=".length())
	# `--como=rival` (o el metadato `como`): la pantalla juega como el segundo jugador, sin IA (#230, parte 4; lo usa
	# `tools/jugar` para probar lo que verá el invitado en red).
	var como: String = String(get_meta("como", ""))
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--como="):
			como = a.substr("--como=".length())
	if como == Unit.OWNER_RIVAL:
		session.me = Unit.OWNER_RIVAL
		session.rival_ai_enabled = false
	if level != "":
		var players: Array = [{"civ": session.default_civ()}]
		for i in range(1, int(get_meta("jugadores", 2))):
			players.append({"ai": level})
		var teams: PackedStringArray = String(get_meta("equipos", "")).split(",", false) # `tools/jugar`
		for i in mini(teams.size(), players.size()):
			players[i]["team"] = int(teams[i])
		var chosen: Dictionary = {}
		for o: String in String(get_meta("opciones", "")).split(",", false):
			chosen[o.get_slice("=", 0)] = o.get_slice("=", 1)
		_start_new(int(get_meta("semilla", int(Time.get_unix_time_from_system()))), players, String(get_meta("mapa", "")), 72, chosen) # el tamaño normal del menú
		return
	_red = PartidaRed.new()
	_red.name = "PartidaRed"
	add_child(_red)
	_red.sala_recibida.connect(_on_sala_red)
	_red.amigo_entra.connect(func(_nombre: String) -> void: _on_sala_red(_red.sala))
	_red.empieza.connect(func() -> void: _on_sala_red(_red.sala))
	var room: Dictionary = pending_room if not pending_room.is_empty() else _room_from_url()
	pending_room = {}
	if String(room.get("ficha", "")) != "":
		_show_background()
		hud.visible = false
		hud.set_status("Volviendo a la partida…")
		_red.volver(String(room["codigo"]), String(room["ficha"]))
		_red.fallo.connect(_on_fallo_volver, CONNECT_ONE_SHOT)
		return
	var slot: int = SaveManager.pending_load
	SaveManager.pending_load = -1
	if slot >= 0 and _start_loaded(slot):
		return
	_show_menu()
	if SaveManager.pending_new_game:
		SaveManager.pending_new_game = false
		_open_new_game()
	elif String(room.get("codigo", "")) != "":
		_open_friend(String(room["codigo"]))


## Menú principal con el mapa de fondo.
func _show_menu() -> void:
	AudioHub.ambientar("", 1)
	_show_background()
	hud.visible = false
	_menu = MainMenu.new()
	add_child(_menu)
	_menu.new_game_pressed.connect(_open_new_game)
	_menu.continue_pressed.connect(func() -> void: _start_loaded(SaveManager.latest()))
	_menu.load_pressed.connect(func() -> void: _open_slots("load"))
	_menu.options_pressed.connect(_open_options)
	_menu.friend_pressed.connect(func() -> void: _open_friend(""))


## Vista del mapa generado con una semilla fija, sin unidades ni niebla; la cámara queda quieta.
func _show_background() -> void:
	var bg := GameSession.new()
	bg.new_game(BG_SEED, "normal")
	bg.state.units.clear()
	bg.state.visions.clear()
	view.bind(bg)
	camera.set_bounds(view.world_bounds())
	camera.make_current()
	camera.set_process(false)
	camera.set_process_unhandled_input(false)


## Cierra el menú principal (si está) y deja el HUD listo para jugar.
func _enter_game() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null
	camera.set_process(true)
	camera.set_process_unhandled_input(true)
	hud.visible = true


func _start_new(seed_value: int, players: Array, map_type: String = "", map_size: int = 0, options: Dictionary = {}) -> void:
	_enter_game()
	if String(options.get("mode", "")) == "rts":
		_go_live()
	session.hold_resolution = true # la vista libera la resolución al acabar las animaciones
	session.new_match(seed_value, players, map_type, map_size, options)
	_wire()


## Partida en tiempo real: otra sesión y otra forma de dibujar el mapa. Todo lo demás es lo mismo.
func _go_live() -> void:
	var live := RtsSession.new()
	live.me = session.me
	live.rival_ai_enabled = session.rival_ai_enabled
	session = live
	var fresh := RtsMapView.new()
	fresh.camera = camera
	var at: int = view.get_index()
	remove_child(view)
	view.queue_free()
	fresh.name = "IsoMapView"
	add_child(fresh)
	move_child(fresh, at)
	view = fresh


func _live() -> RtsSession:
	return session as RtsSession


## Carga la ranura y empieza a jugar con ella. Si no se puede (incompatible, vacía) avisa y se queda donde estaba.
func _start_loaded(slot: int) -> bool:
	var r: Dictionary = SaveManager.load_slot(slot)
	if not r["ok"]:
		_notify("No se puede cargar la ranura: guardado incompatible o vacío.")
		return false
	_enter_game()
	if r["state"].rts != null:
		_go_live()
	session.hold_resolution = true
	if not session.load_game(r["state"]):
		return false
	_pending_ui_state = r.get("ui_state", {}).duplicate(true)
	_wire()
	_unsaved = false
	return true


func _wire() -> void:
	_started = true
	_set_music()
	view.bind(session)
	hud.bind(session)
	selection.bind(session, view)
	selection.control_groups.from_dict(_pending_ui_state.get("control_groups", {}), session.state, session.me)
	_pending_ui_state.clear()
	camera.set_bounds(view.world_bounds())
	camera.make_current()
	_center_on_start()
	hud.minimap.bind(session, view, camera)
	hud.minimap.view_requested.connect(camera.center_on)
	if _live() == null: # cuenta el combate por turnos
		var tip := CombatTip.new()
		hud.add_child(tip)
		tip.bind(session, view, selection)
	selection.selection_changed.connect(_on_selection_changed)
	selection.building_selected.connect(_on_building_selected)
	selection.center_selected_requested.connect(_on_center_selected)
	if _juego_red != null:
		_end_turn = _juego_red.terminar_turno
	else:
		_end_turn = session.end_turn
	hud.end_turn_pressed.connect(_on_end_turn_pressed)
	hud.force_end_turn_pressed.connect(_on_force_end_turn_pressed)
	session.turn_started.connect(func(_turn: int) -> void: hud.pending.new_turn())
	hud.skip_ahead_pressed.connect(_on_skip_ahead_pressed)
	hud.undo_pressed.connect(_undo_move)
	if _juego_red == null:
		session.turn_started.connect(func(_turn: int) -> void: _ahead.turn_began())
	hud.build_requested.connect(selection.start_build)
	hud.relocate_requested.connect(selection.start_relocate)
	hud.demolish_requested.connect(_on_demolish_requested)
	hud.monument_requested.connect(_on_monument_requested)
	hud.send_requested.connect(_on_send_requested)
	hud.market_requested.connect(_on_market_requested)
	hud.exchange_requested.connect(_on_exchange_requested)
	hud.techs_pressed.connect(_open_techs)
	hud.army_panel.troops_requested.connect(func(ids: Array[int]) -> void: selection.select_units(ids.duplicate()))
	hud.selection_panel.troops_picked.connect(selection.select_units)
	hud.empire_queue.building_requested.connect(_go_to_building)
	hud.place_requested.connect(func(cell: Vector2i) -> void: camera.center_on(view.cell_to_world(cell)))
	hud.menu_pressed.connect(func() -> void:
		if not session.is_resolving or session.is_over():
			_open_pause())
	hud.group_bar.groups = selection.control_groups
	hud.group_bar.group_pressed.connect(selection.recall_group)
	selection.groups_changed.connect(hud.refresh_groups)
	hud.refresh_groups()
	hud.move_requested.connect(selection.start_move)
	hud.advance_requested.connect(selection.start_advance)
	selection.message.connect(hud.show_message)
	view.animation_finished.connect(session.finish_resolution)
	view.animation_finished.connect(func() -> void:
		hud.set_can_replay(view.can_replay())
		hud.set_has_fights(not view.fights().is_empty()))
	view.fight_told.connect(hud.show_fight)
	hud.fights_pressed.connect(func() -> void: _add_menu(FightReport.new(view.fights())))
	view.scene_changed.connect(hud.show_scene)
	view.cinema_changed.connect(hud.set_cinema)
	hud.skip_scenes_pressed.connect(view.skip_animation)
	hud.workers_requested.connect(_on_workers_requested)
	selection.placing_changed.connect(hud.set_placing)
	hud.replay_pressed.connect(func() -> void:
		hud.set_can_replay(false)
		view.replay())
	session.turn_resolved.connect(_on_turn_resolved)
	if _juego_red == null:
		session.turn_started.connect(func(_turn: int) -> void: _set_busy(false))
	else:
		session.troops_acted.connect(_on_others_acted)
	session.turn_started.connect(func(_turn: int) -> void: _set_music())
	session.turn_started.connect(_autosave)
	session.state_changed.connect(func() -> void: _unsaved = true)
	if _juego_red != null:
		hud.surrender_confirmed.connect(_juego_red.rendirse)
	else:
		hud.surrender_confirmed.connect(session.surrender)
	session.game_over.connect(_on_game_over)
	if _live() != null:
		_live().ticked.connect(_on_ticked)
		hud.rts_bar.pause_pressed.connect(_toggle_pause)
		if session.watching:
			hud.watch_table.player_pressed.connect(_center_on_base)
	elif session.watching:
		_wire_watch()


## Parar el tiempo o dejarlo correr; en línea, para todos.
func _toggle_pause() -> void:
	if session.is_over():
		return
	if _juego_red != null: # se para para todos
		(_juego_red as JuegoRts).pausar(not _live().paused)
		return
	_live().paused = not _live().paused
	hud.refresh()


## Lo que ha pasado en un pulso: novedades, mensajes y música.
func _on_ticked(events: Array[Dictionary]) -> void:
	if events.is_empty():
		return
	_situacion.apuntar(events, session.state, _music_player())
	if session.watching:
		return
	hud.feed(events)
	_tell(events)


## Partida entre máquinas: los turnos pasan solos y los mandos están en `WatchBar`.
func _wire_watch() -> void:
	var bar: WatchBar = hud.watch_bar
	bar.show_options(SaveManager.load_options())
	bar.turn_due.connect(func() -> void:
		view.skip_animation() # si estaba repitiendo el turno anterior
		session.end_turn())
	bar.speed_picked.connect(func(speed: String) -> void: _change_option("anim_speed", speed))
	bar.camera_picked.connect(func(guided: bool) -> void: _change_option("guided_camera", guided))
	session.turn_started.connect(func(_turn: int) -> void: bar.new_turn())
	hud.watch_table.player_pressed.connect(_center_on_base)


## Cambia la velocidad o la cámara solo de esta partida: las opciones de cuando se juega no se tocan.
func _change_option(key: String, value: Variant) -> void:
	var options: Dictionary = {"anim_speed": view.anim_speed, "guided_camera": view.guided_camera}
	options[key] = value
	_apply_view_options(options)


func _apply_view_options(options: Dictionary) -> void:
	view.guided_camera = bool(options["guided_camera"])
	view.set_anim_speed(String(options["anim_speed"]))
	if hud.watch_bar != null:
		hud.watch_bar.show_options(options)


func _process(delta: float) -> void:
	if _started and _live() != null:
		if not _menu_open():
			_live().advance(delta)
		return
	if _started:
		_end_if_arrived()
		_go_ahead(delta)
	if not _started or not session.watching:
		return
	var menu: bool = _menu_open()
	view.frozen = hud.watch_bar.frozen() or (menu and session.is_resolving)
	if not menu:
		hud.watch_bar.advance(delta)


func _menu_open() -> bool:
	return not find_children("*", "MenuLayer", false, false).is_empty() \
		or not find_children("*", "ConfirmDialog", false, false).is_empty() \
		or not find_children("*", "EndScreen", false, false).is_empty()


## Lleva la cámara al centro urbano de `who` o, si no le queda, a cualquiera de sus unidades.
func _center_on_base(who: String) -> void:
	for b: Building in session.state.buildings.values():
		if b.owner == who and b.kind == "town_center" and not b.is_ruined():
			camera.center_on(view.cell_to_world(b.origin + Vector2i(1, 1)))
			return
	for u: Unit in session.state.units.values():
		if u.owner == who and not u.dead:
			camera.center_on(view.unit_world_pos(u))
			return


## De quién son la música y sus momentos de lucha: del jugador de la pantalla o, mirando, del primero que siga en pie.
func _music_player() -> String:
	return session.state.active_players()[0] if session.watching and not session.state.active_players().is_empty() else session.me


## Clic en un recurso del panel: selecciona un grupo de los que trabajan en él y lleva la cámara allí. Otro clic, al siguiente.
func _on_workers_requested(type: String) -> void:
	if session.is_resolving:
		return
	var id: int = HandWork.next_in(session.state, session.me, type, selection.selected)
	if id < 0:
		hud.show_message("Ningún aldeano trabaja ahora en %s." % String(Hud.BAR_NAMES[type]).to_lower())
		return
	selection.select_units([id] as Array[int])
	camera.center_on(view.unit_world_pos(session.state.units[id]))


## La música de fondo es la de la civilización, la era y la situación (calma o lucha) de quien juega en esta pantalla.
func _set_music() -> void:
	var who: String = _music_player()
	AudioHub.ambientar(session.civ_of(who), session.age_of(who), _situacion.en_lucha(session.state, session.data, who))


func _on_turn_resolved(events: Array[Dictionary]) -> void:
	_set_busy(true)
	if not session.watching:
		hud.take_news(events)
	_ahead.take(events)
	_situacion.apuntar(events, session.state, _music_player())
	_set_music()
	hud.set_can_replay(false)
	hud.set_has_fights(false)
	if _message_turn != session.state.turn: # cada aviso dura un turno, aunque nadie pulse nada que lo quite
		_message_turn = session.state.turn
		hud.show_message("")
	_tell(events)


## Avisos de lo que ha pasado en `events`: avances de era, envíos, reliquias y dinastías.
func _tell(events: Array[Dictionary]) -> void:
	var news: String = Hud.ages_news(session.state, session.data, events, session.me)
	if news != "": # antes que lo propio, que manda si coinciden
		hud.show_message(news)
	for event in events:
		if String(event.get("type", "")) == "age_advanced" and String(event.get("owner", "")) == session.me:
			hud.show_message("Has avanzado a %s. Ventaja: %s" % [session.data.age_name(int(event["age"])),
				session.data.advantage_description(String(event["advantage"]))])
		elif String(event.get("type", "")) == "shipment" and session.me in [event["to"], event["owner"]]:
			var got: bool = event["to"] == session.me
			var what: String = "%d de %s" % [int(event["amount"]), String(OrderList.TYPE_NAMES[event["resource_type"]])]
			hud.show_message("Has recibido %s%s." % [what, session.state.of_whom(String(event["owner"]), session.data)] if got
				else "Tu envío ha llegado: %s para %s." % [what, session.state.name_of(String(event["to"]), session.data)])
		elif String(event.get("type", "")) == "relic" and String(event.get("owner", "")) == session.me:
			hud.show_message("Has recogido una reliquia: tus torres pegan más y da oro %s." % ("cada turno" if _live() == null else IconText.in_time("cada turno")))
		elif String(event.get("type", "")) == "dynasty_choice_required" \
				and String(event.get("owner", "")) == session.me:
			_show_dynasty_choice(int(event["age"]), event.get("options", []))


func _show_dynasty_choice(age: int, choices: Array) -> void:
	var menu := MenuLayer.new("Elige gobierno · %s" % session.data.age_name(age), 0.88, 380)
	menu.closable = false
	_add_menu(menu)
	menu.add_label("Su ventaja dura toda la partida.")
	for option in session.data.dynasty_choice_options(session.civ_of(), age):
		var choice_id: String = String(option["id"])
		if not choices.has(choice_id):
			continue
		menu.add_label(String(option["description"]))
		menu.add_button(String(option["name"]), func() -> void:
			if session.choose_dynasty(choice_id):
				menu.closed.emit()
		)


## Autoguardado de cada turno, en su ranura. Se guarda el estado ya resuelto, no uno a medias.
func _autosave(_turn: int) -> void:
	if session.is_over() or _juego_red != null: # en red la partida vive en el servidor
		return
	if _live() != null and session.state.turn % int(session.data.rts["autosave_turns"]) != 0:
		return
	if SaveManager.autosave(session.state, _ui_state()):
		_unsaved = false


func _ui_state() -> Dictionary:
	return {"control_groups": selection.control_groups.to_dict()} if _started else {}


# --- Menús ---

## «Avanzar de era»: ventana con los dos monumentos. Al elegir uno se coloca en el mapa.
func _on_monument_requested() -> void:
	if session.is_resolving or Progress.next_age(session.state, session.data, session.me) == 0:
		return
	var panel := MonumentPanel.new(session.state, session.data, session.me, hud.selection_panel.monument_model(),
		func(key: String) -> Texture2D: return hud.art.get_texture(key) if hud.art.has_entry(key) else null)
	_add_menu(panel)
	panel.chosen.connect(func(kind: String) -> void:
		panel.queue_free()
		selection.start_build(kind))


## «Comerciantes y rutas» en un mercado.
func _on_market_requested(building_id: int) -> void:
	if session.is_resolving:
		return
	var p := MarketPanel.new(session, building_id)
	_add_menu(p)
	p.send_requested.connect(func() -> void:
		p.queue_free()
		_on_send_requested(building_id))
	p.exchange_requested.connect(func() -> void:
		p.queue_free()
		_on_exchange_requested())
	p.unit_pressed.connect(func(id: int) -> void:
		p.queue_free()
		selection.select_units([id] as Array[int])
		camera.center_on(view.unit_world_pos(session.state.units[id])))
	p.building_pressed.connect(func(id: int) -> void:
		p.queue_free()
		var b: Building = session.state.buildings[id]
		camera.center_on(view.cell_to_world(b.origin + b.size / 2)))


## «Intercambiar» en un mercado.
func _on_exchange_requested() -> void:
	if not session.is_resolving:
		_add_menu(ExchangePanel.new(session))


## «Enviar a un aliado» en un mercado.
func _on_send_requested(building_id: int) -> void:
	if session.is_resolving or Trade.allies(session.state, session.me).is_empty():
		return
	_add_menu(TradePanel.new(session, building_id,
		func(key: String) -> Texture2D: return hud.art.get_texture(key) if hud.art.has_entry(key) else null))


## «Mejoras»: todas las de la partida, por edades; se piden desde ahí.
func _open_techs() -> void:
	_add_menu(TechPanel.new(session, hud.selection_panel.building_model,
		func(key: String) -> Texture2D: return hud.art.get_texture(key) if hud.art.has_entry(key) else null))


func _add_menu(m: MenuLayer, parent: Node = null) -> MenuLayer:
	(parent if parent != null else self).add_child(m)
	m.closed.connect(m.queue_free)
	return m


func _open_new_game() -> void:
	var p := NewGamePanel.new()
	_add_menu(p)
	p.start_requested.connect(func(seed_value: int, players: Array, map_type: String, map_size: int, options: Dictionary) -> void:
		p.queue_free()
		_start_new(seed_value, players, map_type, map_size, options))


func _open_options() -> void:
	var p := OptionsPanel.new()
	_add_menu(p)
	p.changed.connect(_apply_view_options)


## Panel de ranuras. Desde el menú principal carga en esta misma escena; desde la pausa recarga la escena con la ranura.
func _open_slots(mode: String) -> void:
	var p := SaveSlotsPanel.new(mode, session.state if _started else null, _ui_state())
	_add_menu(p)
	p.saved.connect(func(_slot: int) -> void:
		_unsaved = false
		for m: Node in find_children("*", "MenuLayer", false, false): # cierra también la pausa
			m.queue_free()
		hud.show_message("Partida guardada."))
	p.load_requested.connect(func(slot: int) -> void:
		if _started:
			SaveManager.pending_load = slot
			_reload()
		elif _start_loaded(slot):
			p.queue_free())


func _open_pause() -> void:
	var p := PauseMenu.new(session.is_over(), _juego_red != null)
	_add_menu(p)
	p.link_pressed.connect(func() -> void:
		var url: String = _red.enlace_para_volver(_base_url())
		DisplayServer.clipboard_set(url)
		_notify("Enlace para volver copiado (es personal: quien lo tenga juega por ti):\n" + url))
	p.save_pressed.connect(func() -> void: _open_slots("save"))
	p.load_pressed.connect(func() -> void: _open_slots("load"))
	p.options_pressed.connect(_open_options)
	p.menu_pressed.connect(_on_menu_pressed)


## «Salir al menú»: si hay cambios sin guardar, pregunta.
func _on_menu_pressed() -> void:
	if session.is_over() or not _unsaved or _juego_red != null:
		_reload()
		return
	var d := ConfirmDialog.new("Hay cambios sin guardar. ¿Salir al menú?",
			[["Guardar y salir", "save"], ["Salir sin guardar", "quit"], ["Cancelar", "cancel"]])
	add_child(d)
	d.answered.connect(func(id: String) -> void:
		d.queue_free()
		if id == "quit":
			_reload()
		elif id == "save":
			if SaveManager.save(_first_free_slot(), session.state, "", -1, _ui_state()):
				_reload()
			else:
				hud.show_message("No se ha podido guardar."))


## Primera ranura manual vacía; si están todas llenas, la más antigua.
func _first_free_slot() -> int:
	var oldest: int = 1
	var oldest_time: int = 1 << 60
	for i in range(1, SaveManager.MANUAL_SLOTS + 1):
		var info: Dictionary = SaveManager.slot_info(i)
		if info["status"] == "empty":
			return i
		if int(info["time"]) < oldest_time:
			oldest = i
			oldest_time = int(info["time"])
	return oldest


## Esc en partida abre la pausa (si antes no lo gastó otra cosa: colocar, mover, rendirse). Con un menú abierto,
## los menús se quedan las teclas.
func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo or not _started:
		return
	if not find_children("*", "MenuLayer", false, false).is_empty() \
			or not find_children("*", "EndScreen", false, false).is_empty():
		return
	if session.watching and k.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if hud.watch_bar != null:
			hud.watch_bar.toggle()
		get_viewport().set_input_as_handled()
		return
	if _live() != null:
		match k.keycode:
			KEY_SPACE:
				_toggle_pause()
			KEY_F1:
				hud.show_shortcuts(LIVE_SHORTCUTS)
			_:
				_order_key(k)
				return
		get_viewport().set_input_as_handled()
		return
	_order_key(k)


## Las demás teclas, iguales en los dos modos.
func _order_key(k: InputEventKey) -> void:
	if _ahead.active and k.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
		_stop_ahead()
		get_viewport().set_input_as_handled()
		return
	if k.is_command_or_control_pressed() and _live() == null and not session.watching and not view.animator is TurnShow \
			and k.keycode in [KEY_Z, KEY_ENTER, KEY_KP_ENTER]:
		if k.keycode == KEY_Z:
			_undo_move()
		else:
			_on_skip_ahead_pressed()
		get_viewport().set_input_as_handled()
		return
	if view.animator is TurnShow and not (session.watching and k.keycode == KEY_ESCAPE):
		if k.keycode == KEY_SPACE: # las demás teclas no hacen nada: así no se salta el turno sin querer
			view.skip_animation()
		get_viewport().set_input_as_handled()
		return
	if k.keycode == KEY_ESCAPE:
		if selection.build_kind != "" or selection.move_mode or selection.relocate_building_id >= 0:
			return # lo cancela `SelectionController`
		if session.is_resolving and not session.is_over() and not session.watching:
			return
		_open_pause()
		get_viewport().set_input_as_handled()
		return
	if session.is_resolving or k.ctrl_pressed or k.alt_pressed:
		return
	if not k.shift_pressed and hud.order_grid.visible and hud.order_grid.activate_hotkey(_key_letter(k)):
		get_viewport().set_input_as_handled()
		return
	match k.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			if k.shift_pressed:
				hud.force_end_turn_pressed.emit()
			else:
				hud.end_turn_pressed.emit()
		KEY_HOME:
			_center_on_town_center()
		KEY_DELETE:
			_cancel_selection()
		KEY_F2 when not session.watching:
			_open_techs()
		KEY_F1:
			hud.show_shortcuts("Intro: parar o seguir\nEspacio: saltar al final del turno\nInicio: centrar en un centro urbano (otra vez: en el siguiente)\nEsc: menú" if session.watching else "Intro: ir a lo que falta por ordenar o, si no falta nada, terminar turno\nMayús+Intro: terminar turno de todas formas\nCtrl+Intro: avanzar hasta que pase algo\nCtrl+Z: deshacer el último movimiento\nInicio: centrar en el centro urbano (otra vez: en el siguiente)\nF2: ver todas las mejoras\nClic derecho mantenido y arrastrar: poner a las tropas en formación mirando hacia allí\nMayús y clic en una tropa: añadirla a la selección o quitarla\nMayús al dar una orden o colocar un edificio: encolarlo detrás de lo que ya tiene\nSupr: cancelar orden, cola u obra, o eliminar el edificio\nMayús+1..9: asignar grupo\n1..9: seleccionar grupo; doble pulsación: centrar")
		_:
			return
	get_viewport().set_input_as_handled()


func _key_letter(key: InputEventKey) -> String:
	var code: int = key.unicode if key.unicode >= 65 and key.unicode <= 122 else key.keycode
	var letter: String = String.chr(code).to_lower() if code >= 65 and code <= 90 else \
		(String.chr(code) if code >= 97 and code <= 122 else "")
	return letter if letter.length() == 1 and "abcdefghijklmnopqrstuvwxyz".contains(letter) else ""


## Centra la cámara en un centro urbano propio; al repetir, en el siguiente.
func _center_on_town_center() -> void:
	var centers: Array[int] = []
	for building: Building in session.state.buildings.values():
		if building.kind == "town_center" and (building.owner == session.me or session.watching) and building.complete and building.hp > 0:
			centers.append(building.id)
	if centers.is_empty():
		return
	centers.sort()
	_last_center = centers[(centers.find(_last_center) + 1) % centers.size()]
	camera.center_on(view.cell_to_world((session.state.buildings[_last_center] as Building).origin + Vector2i(1, 1)))


## Pregunta antes de eliminar un edificio propio. Si no se puede, dice por qué.
func _on_demolish_requested(building_id: int) -> void:
	var b: Building = session.state.buildings.get(building_id)
	if session.watching or b == null or b.owner != session.me:
		return
	var reason: String = Demolition.can_demolish(session.state, session.data, b, session.is_resolving)
	if reason != "":
		hud.show_message(String(OrderList.REASONS.get(reason, "Ahora no se puede eliminar")))
		return
	var text: String = "¿Eliminar «%s»? Desaparece ahora mismo y no se devuelve su coste." % session.state.building_name(b, session.data)
	if not b.queue.is_empty():
		text += " Sí se devuelve lo que tiene en cola."
	var homes: int = session.data.building_population(b.kind)
	if homes > 0:
		text += " Perderás sitio para %d de población." % homes
	var d := ConfirmDialog.new(text, [["Eliminar", "yes"], ["Cancelar", "no"]])
	add_child(d)
	d.answered.connect(func(id: String) -> void:
		d.queue_free()
		if id == "yes" and not session.demolish_building(building_id):
			hud.show_message("Ya no se puede eliminar"))


func _cancel_selection() -> void:
	if selection.move_mode:
		selection.cancel_move()
	if selection.build_kind != "":
		selection.cancel_build_mode()
		hud.show_message("")
	if selection.selected_building >= 0:
		var building: Building = session.state.buildings.get(selection.selected_building)
		if building == null:
			return
		if not building.complete:
			session.cancel_construction(building.id)
		elif not building.queue.is_empty():
			session.cancel_queued(building.id, 0)
		else:
			_on_demolish_requested(building.id)
	elif not selection.selected.is_empty():
		session.cancel_orders(selection.selected)


func _notify(text: String) -> void:
	if hud.visible:
		hud.show_message(text)
		return
	var d := ConfirmDialog.new(text, [["Aceptar", "ok"]])
	add_child(d)
	d.answered.connect(func(_id: String) -> void: d.queue_free())


## Vuelve al menú principal: sustituye esta escena por una nueva (también vale si no es la escena actual).
func _reload() -> void:
	remove_from_group("main")
	if _live() != null:
		_live().close()
		IconText.turn_seconds = 0.0
	var fresh: Node = (load(scene_file_path) as PackedScene).instantiate()
	var was_current: bool = get_tree().current_scene == self
	get_parent().add_child.call_deferred(fresh)
	if was_current:
		get_tree().set_deferred("current_scene", fresh)
	queue_free()


## Partida acabada (#223): pantalla final con el resumen. El mapa se destapa entero; «Ver el mapa» la cierra (queda congelado) y
## «Nueva partida» y «Menú» vuelven al menú principal (la primera, con el panel de nueva partida abierto).
func _on_game_over(_winner: String) -> void:
	_set_busy(false)
	hud.set_game_over()
	session.reveal_map()
	Enganches.al_terminar_partida(session.watching or session.state.winner_for(session.me) == session.me)
	var screen := EndScreen.new(session.state, session.me, _red.nombre_amigo() if _juego_red != null and session.state.names.is_empty() else "", session.data)
	add_child(screen)
	screen.keep_watching.connect(screen.queue_free)
	screen.new_game_requested.connect(func() -> void:
		SaveManager.pending_new_game = true
		_reload())
	screen.menu_requested.connect(_reload)


## La cámara empieza sobre la base del jugador (no en el centro del mapa, que está en la niebla).
func _center_on_start() -> void:
	if session.watching:
		_center_on_base(session.state.players[0])
		return
	var ids: Array = session.state.units.keys()
	ids.sort()
	for id: int in ids:
		if session.state.units[id].owner == session.me:
			camera.center_on(view.unit_world_pos(session.state.units[id]))
			return


func _on_selection_changed(ids: Array[int]) -> void:
	view.set_selection(ids)
	hud.set_selection(ids)


func _on_center_selected(ids: Array[int]) -> void:
	for id in ids:
		if session.state.units.has(id):
			camera.center_on(view.unit_world_pos(session.state.units[id]))
			return


## Terminar turno: si queda algo por ordenar, no termina y lleva hasta ello.
func _on_end_turn_pressed() -> void:
	if session.is_resolving or session.is_over():
		return
	if not view.walking_now():
		view.skip_animation() # si estaba repitiendo el turno anterior
	var next: Dictionary = hud.pending.next(session.state, session.data, session.me, selection.selected)
	if next.has("units"):
		selection.select_units(next["units"])
		camera.center_on(view.unit_world_pos(session.state.units[next["units"][0]]))
	elif next.has("building"):
		_go_to_building(next["building"])
		hud.refresh()
	elif _live() == null:
		_end_when_arrived()


## Selecciona un edificio propio y lleva la cámara a él.
func _go_to_building(id: int) -> void:
	var b: Building = session.state.buildings.get(id)
	if b == null:
		return
	selection.select_building(id)
	camera.center_on(view.cell_to_world(b.origin + b.size / 2))


## Terminar turno de todas formas, aunque quede algo por ordenar.
func _on_force_end_turn_pressed() -> void:
	if session.is_resolving or session.is_over() or _live() != null:
		return
	_end_when_arrived()


## Turno que se acabará en cuanto lleguen los que andan por la última orden; -1 si ninguno.
var _ending: int = -1


## Acaba el turno; si alguien está andando por una orden recién dada, al llegar: si no, saltaría a su sitio. Pedirlo otra vez no espera.
func _end_when_arrived() -> void:
	if view.walking_now() and _ending != session.state.turn:
		_ending = session.state.turn
		return
	_ending = -1
	view.skip_animation()
	_end_turn.call()


func _end_if_arrived() -> void:
	if _ending < 0 or session.state == null or (view.walking_now() and _ending == session.state.turn and not session.is_resolving):
		return
	var due: bool = _ending == session.state.turn and not session.is_resolving and not session.is_over()
	_ending = -1
	if due:
		_end_when_arrived()


# --- Avanzar hasta que pase algo y deshacer ---

var _ahead := SkipAhead.new()


## Empieza a pasar turnos solos o, si ya pasan, lo deja. Con algo por ordenar lleva hasta ello.
func _on_skip_ahead_pressed() -> void:
	if _ahead.active:
		_stop_ahead()
		return
	if not session.my_turn() or session.is_over() or session.watching or _live() != null:
		return
	if hud.pending.text(session.state, session.data, session.me) != "":
		_on_end_turn_pressed()
		return
	_ahead.start(session)
	hud.skipping = true
	_end_when_arrived()


## Al empezar cada turno: sigue, o para y dice por qué.
func _go_ahead(delta: float) -> void:
	if not _ahead.due:
		return
	if session.is_over() or _menu_open():
		_stop_ahead()
		return
	_ahead.wait -= delta
	if _ahead.wait > 0.0 or not session.my_turn():
		return
	_ahead.due = false
	var why: Dictionary = _ahead.reason(session, hud.pending)
	if why.is_empty():
		_end_when_arrived()
		return
	_stop_ahead()
	if why.has("asks"):
		_on_end_turn_pressed() # lleva hasta quien las pide, como el «!»
	hud.show_message("Turno %d. %s." % [session.state.turn, why["text"]])
	if session.state.map.in_bounds(why["cell"]):
		camera.center_on(view.cell_to_world(why["cell"]))


func _stop_ahead() -> void:
	_ahead.stop()
	hud.skipping = false


## Un clic en el mapa deja de avanzar.
func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if _ahead.active and click != null and click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_stop_ahead()


## Deshace el último movimiento y deja elegida a la tropa, para darle otra orden; si no se puede, dice por qué.
func _undo_move() -> void:
	if session.is_resolving or _ahead.active:
		return
	var no: String = session.undo_refusal()
	if no != "":
		hud.show_message(UndoMove.REASONS[no] + ".")
		return
	_ending = -1 # si el turno esperaba a que llegara, ya no se acaba
	view.skip_animation()
	var back: Array[int] = session.undo_last()
	selection.select_units(back)
	var at: Vector2 = view.unit_world_pos(session.state.units[back[0]])
	if not get_viewport_rect().has_point(get_viewport().get_canvas_transform() * at):
		camera.center_on(at)
	hud.show_message("Movimiento deshecho.")


func _on_building_selected(id: int) -> void:
	view.set_selected_building(id)
	hud.set_building(id)


## Cursores propios (pixel art): flecha normal y reloj de espera, en lugar de los del sistema.
func _on_window_resized() -> void:
	if UiScale.fit(get_window()):
		_set_cursors()


func _set_cursors() -> void:
	var art: ArtCatalog = ArtCatalog.load_default()
	var f: float = UiScale.cursor_factor(get_window())
	for c: Array in [["ui/cursor", Input.CURSOR_ARROW, ARROW_HOTSPOT], ["ui/cursor_wait", Input.CURSOR_WAIT, WAIT_HOTSPOT]]:
		if art.has_entry(c[0]):
			var image: Image = art.get_texture(c[0]).get_image()
			if f > 1.0:
				image.resize(roundi(image.get_width() * f), roundi(image.get_height() * f), Image.INTERPOLATE_LANCZOS)
			Input.set_custom_mouse_cursor(ImageTexture.create_from_image(image), c[1], (c[2] as Vector2) * f)


## Bloquea la interfaz (botón y cursor de espera) mientras se resuelve el turno.
func _set_busy(busy: bool) -> void:
	hud.set_busy(busy)
	Input.set_default_cursor_shape(Input.CURSOR_WAIT if busy else Input.CURSOR_ARROW)


# --- Multijugador (#230) ---

var _was_my_turn: bool = false


## Le toca a otro equipo, o al mío, o ya he terminado. Aunque no me toque se pueden dar órdenes: las de la base cuentan igual.
func _on_red_turn_changed() -> void:
	if session.is_over():
		return
	_set_busy(session.is_resolving)
	if not session.is_resolving and (_juego_red.terminado() or not session.my_turn()):
		hud.set_turn_sent()
	var mine: bool = session.my_turn()
	if mine and not _was_my_turn:
		hud.show_news(true)
		hud.show_message("")
		hud.pending.new_turn()
		_ahead.turn_began()
		AudioHub.reproducir(Sonidos.AVISO_UNIDAD_LISTA)
	_was_my_turn = mine
	hud.refresh()


## En red: las tropas de otro han hecho algo mientras no me tocaba. Se cuenta ya en las novedades.
func _on_others_acted(events: Array[Dictionary]) -> void:
	if not session.my_turn():
		_ahead.take(events)
		hud.take_news(events)
		hud.show_news(false)


func _open_friend(codigo: String) -> void:
	var p := AmigoPanel.new(_red, _base_url(), codigo)
	_add_menu(p)
	# La partida empieza en `_on_sala_red`, que cierra los menús.


## Novedades de la sala: si ya están todos, empieza (o sigue) la partida en red.
func _on_sala_red(sala: Dictionary) -> void:
	if _red.completa():
		_start_network(sala)
	elif _menu == null and _juego_red == null: # se vuelve a una sala que aún espera gente
		hud.set_status("")
		_show_menu()
		_open_friend("")
		(find_children("*", "AmigoPanel", false, false)[0] as AmigoPanel)._on_sala(sala)


func _start_network(sala: Dictionary) -> void:
	if _juego_red != null:
		return # ya se juega: un `sala` de una reconexión no reinicia nada
	for m: Node in find_children("*", "MenuLayer", false, false):
		m.queue_free()
	_enter_game()
	var mesa: Dictionary = sala["mesa"] if sala.get("mesa") is Dictionary else {}
	var opciones: Dictionary = mesa["opciones"] if mesa.get("opciones") is Dictionary else {}
	if String(opciones.get("mode", "")) == "rts":
		_go_live()
		_juego_red = JuegoRts.new(session, _red)
	else:
		_juego_red = JuegoRed.new(session, _red)
	_juego_red.name = "JuegoRed"
	add_child(_juego_red)
	_juego_red.estado_texto.connect(hud.set_status)
	_juego_red.aviso.connect(_on_aviso_red)
	_juego_red.mensaje.connect(hud.show_message)
	_juego_red.empezar(sala)
	_wire()
	_juego_red.ocupada = func() -> bool: return view._animating
	_juego_red.turno_cambiado.connect(_on_red_turn_changed)
	_juego_red.refrescar_estado()
	_on_red_turn_changed()
	var v: String = String(sala.get("version", ""))
	if v != "" and v != _red.config.version:
		hud.show_message("La partida se creó con otra versión del juego; puede desincronizarse.")


func _on_aviso_red(tipo: String, turno: int) -> void:
	if tipo == "fuera":
		var f := ConfirmDialog.new("Te has rendido. Los demás siguen jugando.", [["Seguir mirando", "stay"], ["Salir al menú", "menu"]])
		add_child(f)
		f.answered.connect(func(id: String) -> void:
			f.queue_free()
			if id == "menu":
				_red.salir()
				_reload())
	if tipo != "desincronizada":
		return
	var d := ConfirmDialog.new("La partida se ha desincronizado en el turno %d." % turno,
			[["Volver a cargar", "reload"], ["Salir al menú", "menu"]])
	add_child(d)
	d.answered.connect(func(id: String) -> void:
		d.queue_free()
		if id == "reload":
			pending_room = {"codigo": _red.codigo, "ficha": _red.ficha}
		_red.salir()
		_reload())


func _on_fallo_volver(texto: String) -> void:
	if _juego_red != null:
		return
	hud.set_status("")
	_show_menu()
	_notify(texto)


## Página del juego sin parámetros (para los enlaces); "" fuera de la web.
static func _base_url() -> String:
	if not OS.has_feature("web"):
		return ""
	var v: Variant = JavaScriptBridge.eval("window.location.origin + window.location.pathname", true)
	return String(v) if v != null else ""


## `?sala=CODIGO[&ficha=...]` de la dirección de la página (en la web), o {}.
static func _room_from_url() -> Dictionary:
	if not OS.has_feature("web"):
		return {}
	var v: Variant = JavaScriptBridge.eval("window.location.search", true)
	var out: Dictionary = params_from_query(String(v) if v != null else "")
	if not out.is_empty():
		# Se quita de la barra de direcciones para que recargar no vuelva a abrir la sala.
		JavaScriptBridge.eval("window.history.replaceState(null, '', window.location.pathname)", true)
	return out


## Lee `sala` y `ficha` de una cadena `?a=b&c=d`.
static func params_from_query(query: String) -> Dictionary:
	var out: Dictionary = {}
	for par: String in query.trim_prefix("?").split("&", false):
		var kv: PackedStringArray = par.split("=", true, 1)
		if kv.size() == 2 and kv[0] in ["sala", "ficha"]:
			var clave: String = "codigo" if kv[0] == "sala" else "ficha"
			out[clave] = kv[1].uri_decode().strip_edges()
	if String(out.get("codigo", "")) == "":
		return {}
	out["codigo"] = String(out["codigo"]).to_upper()
	return out
