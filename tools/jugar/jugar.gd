extends SceneTree
## Juega una partida de verdad a partir de un guion y guarda capturas, para que Claude pruebe lo que ha hecho.
## Arranca `src/ui/main.tscn` con ventana (hace falta pantalla: en el runner, xvfb-run) y manda clics y teclas
## reales, como un jugador. Ver docs/PROBAR.md.
##
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##         --script tools/jugar/jugar.gd -- .jugar/guion.txt
##
## La dificultad del rival es `normal`; con la variable de entorno JUGAR_DIFICULTAD=easy|hard se cambia. Con
## JUGAR_JUGADORES=1..8 se juega contra más (o menos) máquinas. JUGAR_EQUIPOS=1,2,1 pone el equipo de cada uno, por orden.
## JUGAR_SEMILLA=N fija el mapa y JUGAR_MAPA=TIPO elige su tipo (`data/map_types.json`: rios, montanas, arido...).
## JUGAR_OPCIONES=pace=fast pone opciones de la partida (`data/match_options.json`).
## Con JUGAR_COMO=rival se juega como el segundo jugador (zona 2, su niebla y sus recursos; sin IA), como el invitado en red (#230).
##
## El guion tiene una orden por línea (`#` comenta). Las capturas van a `.jugar/<nombre>.png`.
##   info                         turno, recursos, unidades (id, tipo, casilla, orden, posición en pantalla) y edificios
##   botones                      botones visibles del HUD (nombre, texto, ayuda, centro en pantalla)
##   captura NOMBRE               guarda la pantalla
##   esperar N                    deja pasar N fotogramas (60 ≈ 1 s)
##   (ID de unidad: su número, o `explorador`, `aldeano`, `aldeano2`... por orden de id; los números cambian en cada partida)
##   centrar_unidad ID | centrar_casilla X Y
##   clic X Y | clic_der X Y      clic en un punto de la pantalla
##   raton X Y                    lleva el ratón a un punto de la pantalla, sin clic (ayudas de los botones)
##   arrastrar X1 Y1 X2 Y2        arrastre izquierdo (selección por caja)
##   arrastrar_unidades ID1 ID2 ...   caja de selección alrededor de esas unidades
##   clic_unidad ID | clic_der_unidad ID | clic_casilla X Y | clic_der_casilla X Y   (centra y hace clic)
##   clic_shift_unidad ID | doble_clic_unidad ID   selección modificada y doble clic
##   clic_der_shift_casilla X Y | clic_der_shift_unidad ID | clic_shift_casilla X Y   lo mismo con Mayús (encolar órdenes)
##   apuntar X1 Y1 X2 Y2         mantiene el clic derecho en la casilla X1 Y1 y apunta hacia X2 Y2, sin soltarlo (con `izq` detrás, el izquierdo, para «Mover»); `soltar` da la orden
##   mayus 1|0                  deja Mayús pulsado o lo suelta
##   raton_casilla X Y           centra la cámara y deja el ratón sobre esa casilla, sin clic (resaltados y rutas al pasar el ratón)
##   raton_animal TIPO           como raton_casilla, sobre el primer animal o hallazgo de ese tipo (bison, deer, ruins...)
##   clic_der_recurso TIPO       clic derecho en el recurso conocido de ese tipo (wood, food, gold, stone) más cercano al centro urbano
##   boton TEXTO                  pulsa el primer botón visible cuyo nombre, texto o ayuda contiene TEXTO
##   elegir NODO TEXTO            elige esa entrada de un desplegable (p. ej. `elegir Option_pace Rápido`)
##   tecla NOMBRE                 pulsa una tecla (ESCAPE, SPACE, A...)
##   edad N [BANDO]               coloca a ese bando (tú; o rival, p3...) en esa edad y materializa sus eventos; vista rápida de arte y mundo
##   civilizacion ID [rival]      cambia la civilización propia (o la del rival) para preparar una prueba
##   estado_edad                  muestra si el centro urbano puede avanzar y el motivo si no puede
##   agotar TIPO                  quita del mapa todo lo que haya de ese recurso (food, wood, gold, stone)
##   recursos TIPO CANTIDAD        fija los recursos del jugador para preparar una prueba
##   crear_unidad TIPO X Y [neutral]   coloca una unidad (p. ej. `crear_unidad clubman 30 30 rival`); sirve para probar combate
##   crear_edificio TIPO X Y [N] [rival]  coloca un edificio terminado para preparar una prueba, o en obra con N de avance (99 = terminado)
##   defender BANDO               pone a defenderse a las tropas de ese bando
##   ver_mapa                     descubre todo el mapa, para mirar el arte
##   zoom N                       acerca o aleja la cámara (1 = normal, 0.5 = lejos)
##   ventana ANCHO ALTO           cambia el tamaño de la ventana en marcha (la interfaz se amplía sola en las grandes)
##   centrar_suelo NOMBRE [N]     centra en la casilla número N de ese suelo que esté rodeada de otras iguales (hierba, agua, roca...)
##   sin_ataque ID                la unidad deja de atacar (blanco quieto que no se defiende; para probar disparos a distancia)
##   crear_junto_a TIPO UNIDAD DX DY [neutral]   como crear_unidad pero relativo a otra unidad (p. ej. a un `clubman`)
##   terminar_turno               termina el turno con Mayús+Intro (aunque queden tropas sin órdenes; `boton EndTurn` pulsa el botón de verdad) y espera a que acaben las animaciones
##   iniciar_turno                como terminar_turno pero SIN esperar: con `esperar N` y `captura` se ve a mitad de la animación
##   esperar_turno                espera a que acabe el turno iniciado con `iniciar_turno`
##   saltar_turnos N              pasa N turnos sin animaciones (la IA del rival juega; para llegar a la parte que se quiere ver)
##   pasar_segundos N             tiempo real: pasan N segundos de juego de golpe, sin dibujarlos
##   clic_der_ctrl_casilla X Y    tiempo real: avanzar peleando (Ctrl y clic derecho)
##   mi_turno                     da mis órdenes de este turno como las daría la IA, una a una y por el camino del jugador (con sus animaciones)
##   jugar_solo N                 pasa N turnos sin animaciones dando mis órdenes con `mi_turno`: para llegar a una partida avanzada de verdad
##   danar TIPO FRACCION         deja los edificios (0 = ruinas) o las unidades de ese tipo con esa parte de su vida
##   derrotar_rival               deja al rival sin centro urbano ni aldeanos (pierde al acabar el turno; prueba la pantalla final)
##   escribir TEXTO               escribe en el campo de texto visible de un menú (semilla, nombre de ranura)
##   escribir_en NOMBRE TEXTO     escribe en el campo de texto con ese nombre de nodo (NameEdit, CodeEdit, SeedEdit…)
##   borrar_guardados             borra todas las ranuras de guardado (para empezar limpio)
##   fin                          termina
##
## Con JUGAR_MENU=1 la partida arranca en el menú principal (#225) en vez de empezar directamente: `boton Nueva partida`,
## `boton Empezar`, `tecla ESCAPE` (pausa), `boton Guardar`, `boton Continuar`... Al volver al menú o cargar desde la
## pausa la escena se recrea; el guion sigue con la nueva.

const SALIDA := "res://.jugar"
const MAX_ESPERA_TURNO := 60 * 120

var _main: Node = null
var _errores: int = 0
var _soltar_en: Vector2 = Vector2.ZERO
var _apunta_izq: bool = false


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Falta el guion: -- ruta/guion.txt")
		quit(2)
		return
	var texto: String = FileAccess.get_file_as_string(args[0])
	if texto == "":
		push_error("No se puede leer el guion %s" % args[0])
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SALIDA))
	_main = (load("res://src/ui/main.tscn") as PackedScene).instantiate()
	if OS.get_environment("JUGAR_MENU") != "1":
		if OS.get_environment("JUGAR_JUGADORES") != "":
			_main.set_meta("jugadores", int(OS.get_environment("JUGAR_JUGADORES")))
		if OS.get_environment("JUGAR_EQUIPOS") != "":
			_main.set_meta("equipos", OS.get_environment("JUGAR_EQUIPOS"))
		_main.set_meta("dificultad", OS.get_environment("JUGAR_DIFICULTAD") if OS.get_environment("JUGAR_DIFICULTAD") != "" else "normal")
	if OS.get_environment("JUGAR_OPCIONES") != "":
		_main.set_meta("opciones", OS.get_environment("JUGAR_OPCIONES"))
	if OS.get_environment("JUGAR_COMO") != "":
		_main.set_meta("como", OS.get_environment("JUGAR_COMO"))
	if OS.get_environment("JUGAR_SEMILLA") != "":
		_main.set_meta("semilla", int(OS.get_environment("JUGAR_SEMILLA")))
	if OS.get_environment("JUGAR_MAPA") != "":
		_main.set_meta("mapa", OS.get_environment("JUGAR_MAPA"))
	root.add_child(_main)
	_jugar(texto.split("\n"))


func _jugar(lineas: PackedStringArray) -> void:
	await _frames(30)
	if _main.session.state != null:
		print("SEMILLA %d" % _main.session.state.seed)
	for n in lineas.size():
		var l: String = lineas[n].strip_edges()
		if l == "" or l.begins_with("#"):
			continue
		print("> ", l)
		var p: PackedStringArray = l.split(" ", false)
		var ok: bool = await _orden(p)
		if not ok:
			_errores += 1
			print("  ⚠️ línea %d: no se ha podido hacer «%s»" % [n + 1, l])
		if p[0] == "fin":
			break
	print("FIN (%d órdenes fallidas)" % _errores)
	quit(1 if _errores > 0 else 0)


## Termina el turno con Mayús+Intro; si no hay partida en pantalla que lo oiga, directamente.
func _terminar(s: GameSession) -> void:
	var turno: int = s.state.turn
	await _orden(PackedStringArray(["tecla", "MAYUS+Enter"]))
	while _main._ending >= 0: # se espera a que lleguen los que andan
		await _frames(1)
	if not s.is_resolving and not s.is_over() and s.state.turn == turno and not _esperando_a_otros():
		s.end_turn()


## En red, ya he terminado o mueve otro equipo.
func _esperando_a_otros() -> bool:
	return _main._juego_red != null and (_main._juego_red.terminado() or not _main.session.my_turn())


func _orden(p: PackedStringArray) -> bool:
	var nuevo: Node = get_first_node_in_group("main") # la escena se recrea al volver al menú o cargar desde la pausa
	if nuevo != null and nuevo != _main:
		_main = nuevo
	var s: GameSession = _main.session
	match p[0]:
		"fin":
			return true
		"info":
			_info()
			return true
		"botones":
			for b: BaseButton in _botones():
				print("  %s · \"%s\" · ayuda \"%s\" · %s%s" % [b.name, _texto(b), b.tooltip_text,
					_centro(b).round(), " (desactivado)" if b.disabled else ""])
			return true
		"captura":
			await _frames(2)
			var ruta: String = "%s/%s.png" % [SALIDA, p[1] if p.size() > 1 else "captura"]
			root.get_texture().get_image().save_png(ruta)
			print("CAPTURA ", ProjectSettings.globalize_path(ruta))
			return true
		"esperar":
			await _frames(int(p[1]) if p.size() > 1 else 30)
			return true
		"centrar_unidad":
			var idc: int = _unidad(p[1])
			if idc < 0:
				return false
			_main.camera.center_on(_main.view.unit_world_pos(s.state.units[idc]))
			await _frames(5)
			return true
		"centrar_casilla":
			_main.camera.center_on(_main.view.cell_to_world(Vector2i(int(p[1]), int(p[2]))))
			await _frames(5)
			return true
		"clic", "clic_der":
			await _clic(Vector2(float(p[1]), float(p[2])), p[0] == "clic_der")
			return true
		"arrastrar":
			await _arrastrar(Vector2(float(p[1]), float(p[2])), Vector2(float(p[3]), float(p[4])))
			return true
		"arrastrar_unidades":
			# arrastrar_unidades ID1 ID2 ...: caja de selección que rodea a esas unidades (centra la cámara en la primera)
			var box := Rect2()
			var first_unit: bool = true
			for n in range(1, p.size()):
				var idn: int = _unidad(p[n])
				if idn < 0:
					return false
				var un: Unit = s.state.units[idn]
				if first_unit:
					_main.camera.center_on(_main.view.unit_world_pos(un))
					await _frames(5)
				var sp: Vector2 = _a_pantalla(_main.view.unit_world_pos(un) + SelectionController.BODY_OFFSET)
				box = Rect2(sp, Vector2.ZERO) if first_unit else box.expand(sp)
				first_unit = false
			box = box.grow(30.0)
			await _arrastrar(box.position, box.end)
			return true
		"apuntar":
			var from: Vector2 = _main.view.cell_to_world(Vector2i(int(p[1]), int(p[2])))
			_main.camera.center_on(from)
			await _frames(5)
			await _mover_raton(_a_pantalla(from))
			_apunta_izq = p.size() > 5 and p[5] == "izq"
			await _boton_raton(_a_pantalla(from), MOUSE_BUTTON_LEFT if _apunta_izq else MOUSE_BUTTON_RIGHT, true)
			_soltar_en = _a_pantalla(_main.view.cell_to_world(Vector2i(int(p[3]), int(p[4]))))
			await _mover_raton(_soltar_en, MOUSE_BUTTON_MASK_LEFT if _apunta_izq else MOUSE_BUTTON_MASK_RIGHT)
			await _frames(3)
			return true
		"soltar":
			await _boton_raton(_soltar_en, MOUSE_BUTTON_LEFT if _apunta_izq else MOUSE_BUTTON_RIGHT, false)
			await _frames(3)
			return true
		"mayus":
			var mayus := InputEventKey.new()
			mayus.keycode = KEY_SHIFT
			mayus.physical_keycode = KEY_SHIFT
			mayus.pressed = p[1] == "1"
			Input.parse_input_event(mayus)
			await _frames(3)
			return true
		"clic_unidad", "clic_der_unidad", "clic_der_shift_unidad":
			var idu: int = _unidad(p[1])
			if idu < 0:
				return false
			var u: Unit = s.state.units[idu]
			_main.camera.center_on(_main.view.unit_world_pos(u))
			await _frames(5)
			# El clic va al cuerpo de la unidad, no a sus pies.
			var w: Vector2 = _main.view.unit_world_pos(u) + SelectionController.BODY_OFFSET
			await _clic(_a_pantalla(w), p[0].begins_with("clic_der"), p[0].contains("shift"))
			return true
		"clic_shift_unidad", "doble_clic_unidad":
			var id_multi: int = _unidad(p[1])
			if id_multi < 0:
				return false
			var multi_unit: Unit = s.state.units[id_multi]
			_main.camera.center_on(_main.view.unit_world_pos(multi_unit))
			await _frames(5)
			var multi_pos: Vector2 = _a_pantalla(_main.view.unit_world_pos(multi_unit) + SelectionController.BODY_OFFSET)
			if p[0] == "clic_shift_unidad":
				await _clic(multi_pos, false, true)
			else:
				await _clic(multi_pos, false)
				await _mover_raton(multi_pos)
				await _boton_raton(multi_pos, MOUSE_BUTTON_LEFT, true, false, true)
				await _boton_raton(multi_pos, MOUSE_BUTTON_LEFT, false)
			return true
		"clic_casilla", "clic_der_casilla", "clic_shift_casilla", "clic_der_shift_casilla":
			var w2: Vector2 = _main.view.cell_to_world(Vector2i(int(p[1]), int(p[2])))
			_main.camera.center_on(w2)
			await _frames(5)
			await _clic(_a_pantalla(w2), p[0].begins_with("clic_der"), p[0].contains("shift"))
			return true
		"clic_der_ctrl_casilla":
			var w9: Vector2 = _main.view.cell_to_world(Vector2i(int(p[1]), int(p[2])))
			_main.camera.center_on(w9)
			await _frames(5)
			var at9: Vector2 = _a_pantalla(w9)
			await _mover_raton(at9)
			for pressed: bool in [true, false]:
				var e9 := InputEventMouseButton.new()
				e9.position = at9
				e9.global_position = at9
				e9.button_index = MOUSE_BUTTON_RIGHT
				e9.pressed = pressed
				e9.ctrl_pressed = true
				Input.parse_input_event(e9)
				await _frames(2)
			return true
		"pasar_segundos":
			for i in int(float(p[1]) * 10.0):
				(_main.session as RtsSession).step()
			_main.session.state_changed.emit()
			await _frames(5)
			return true
		"raton":
			await _mover_raton(Vector2(float(p[1]), float(p[2])))
			await _frames(3)
			return true
		"raton_casilla":
			var w4: Vector2 = _main.view.cell_to_world(Vector2i(int(p[1]), int(p[2])))
			_main.camera.center_on(w4)
			await _frames(5)
			await _mover_raton(_a_pantalla(w4))
			await _frames(3)
			return true
		"clic_der_recurso":
			# Recurso conocido del tipo pedido más cercano al centro urbano del jugador.
			var tc: Building = ScoutExplorer.town_center(s.state)
			var best: ResourceNode = null
			var best_d: int = 0
			for r: ResourceNode in s.state.resources.values():
				if r.type != p[1] or not s.state.vision.knows_resource(r.id):
					continue
				var d: int = (r.pos - tc.origin).length_squared()
				if best == null or d < best_d or (d == best_d and r.id < best.id):
					best = r
					best_d = d
			if best == null:
				return false
			print("  recurso %d %s en %s" % [best.id, best.type, best.pos])
			var w3: Vector2 = _main.view.cell_to_world(best.pos)
			_main.camera.center_on(w3)
			await _frames(5)
			await _clic(_a_pantalla(w3), true)
			return true
		"boton":
			var buscado: String = " ".join(p.slice(1)).to_lower()
			for b: BaseButton in _botones():
				if buscado in b.name.to_lower() or buscado in _texto(b).to_lower() or buscado in b.tooltip_text.to_lower():
					await _clic(_centro(b), false)
					return true
			return false
		"elegir": # un desplegable: por nombre de nodo y texto de lo elegido
			for b: BaseButton in _botones():
				if not b is OptionButton or b.name.to_lower() != p[1].to_lower():
					continue
				var menu: OptionButton = b
				for k in menu.item_count:
					if " ".join(p.slice(2)).to_lower() == menu.get_item_text(k).to_lower():
						menu.select(k)
						menu.item_selected.emit(k)
						await _frames(3)
						return true
			return false
		"escribir":
			for e: Node in _main.find_children("*", "LineEdit", true, false):
				if (e as LineEdit).is_visible_in_tree():
					(e as LineEdit).text = " ".join(p.slice(1))
					(e as LineEdit).text_changed.emit((e as LineEdit).text)
					return true
			return false
		"escribir_en":
			# Como `escribir`, pero en el campo con ese nombre de nodo (p. ej. `escribir_en CodeEdit KMTRQ`).
			for e: Node in _main.find_children(p[1], "LineEdit", true, false):
				if (e as LineEdit).is_visible_in_tree():
					(e as LineEdit).text = " ".join(p.slice(2))
					(e as LineEdit).text_changed.emit((e as LineEdit).text)
					return true
			return false
		"borrar_guardados":
			for slot in SaveManager.slots():
				SaveManager.delete(slot)
			return true
		"tecla":
			var key_parts: PackedStringArray = p[1].split("+")
			var key_name: String = key_parts[-1]
			var shift: bool = key_parts.has("SHIFT") or key_parts.has("MAYUS")
			var ctrl: bool = key_parts.has("CTRL") or key_parts.has("CONTROL")
			var alt: bool = key_parts.has("ALT")
			var k: Key = OS.find_keycode_from_string(key_name)
			if k == KEY_NONE:
				return false
			for down in [true, false]:
				var ev := InputEventKey.new()
				ev.keycode = k
				ev.physical_keycode = k
				ev.pressed = down
				ev.shift_pressed = shift
				ev.ctrl_pressed = ctrl
				ev.alt_pressed = alt
				Input.parse_input_event(ev)
				await _frames(2)
			return true
		"edad":
			if p.size() < 2:
				return false
			var edad: int = int(p[1])
			if edad < 1 or edad > s.data.age_count():
				return false
			var quien: String = p[2] if p.size() > 2 else s.me
			if not s.state.players.has(quien):
				return false
			s.state.ages[quien] = edad
			WorldProgression.apply(s.state, s.data)
			s.state.update_visions(s.data)
			s.state_changed.emit()
			print("  edad %d (%s)" % [edad, s.data.age_name(edad)])
			return true
		"civilizacion":
			if p.size() < 2 or not s.data.civ_ids().has(p[1]):
				return false
			var de: String = s.opponent_of(s.me) if p.size() > 2 and p[2] == "rival" else s.me
			s.state.civs[de] = p[1]
			s.state._mods.erase(de)
			s.state.refresh_units(de, s.data)
			s.state.update_visions(s.data)
			s.state_changed.emit()
			print("  civilización %s" % s.data.civ_name(p[1]))
			return true
		"estado_edad":
			print("  ", s.can_advance_age())
			return true
		"agotar":
			if p.size() < 2:
				return false
			for r: ResourceNode in s.state.resources.values():
				if r.type == p[1]:
					s.state.resources.erase(r.id)
			s.state_changed.emit()
		"recursos":
			if p.size() < 3 or not s.state.stocks.has(p[1]):
				return false
			var cantidad: int = int(p[2])
			if cantidad < 0:
				return false
			s.state.stocks[p[1]] = cantidad
			s.state_changed.emit()
			print("  %s=%d" % [p[1], cantidad])
			return true
		"crear_edificio":
			if p.size() < 4 or not s.data.buildings.has(p[1]):
				return false
			var building := Building.new()
			building.id = s.state.new_id()
			building.kind = p[1]
			building.owner = p[5] if p.size() > 5 else s.me
			building.origin = Vector2i(int(p[2]), int(p[3]))
			building.size = s.data.building_size(building.kind)
			building.walkable = s.data.is_walkable_building(building.kind)
			building.barrier = s.data.barrier(building.kind)
			building.init_hp(s.data, s.state.mods_of(s.me, s.data))
			if p.size() > 4:
				building.effort = s.data.build_effort(building.kind)
				building.progress = int(p[4])
				building.complete = building.progress >= building.effort
			s.state.buildings[building.id] = building
			s.state.rebuild_occupancy()
			s.state.update_visions(s.data)
			s.state_changed.emit()
			print("  creado edificio %d %s en %s" % [building.id, building.kind, building.origin])
			return true
		"raton_animal":
			for r: ResourceNode in s.state.resources.values():
				if r.kind == p[1]:
					return await _orden(PackedStringArray(["raton_casilla", str(r.pos.x), str(r.pos.y)]))
			return false
		"crear_unidad":
			var u: Unit = Unit.create(s.state.new_id(), p[1], Vector2i(int(p[2]), int(p[3])), _main.session.data)
			u.owner = p[4] if p.size() > 4 else Unit.OWNER_PLAYER
			s.state.units[u.id] = u
			s.state.update_visions(_main.session.data)
			_main.session.state_changed.emit()
			print("  creada unidad %d %s (%s)" % [u.id, u.kind, u.owner])
			return true
		"defender":
			for u: Unit in s.state.units.values():
				if u.owner == p[1] and _main.session.data.is_military(u.kind):
					u.defending = true
			_main.session.state_changed.emit()
			return true
		"ver_mapa":
			var vis: Vision = s.state.vision_of(s.me)
			vis.visible.fill(1)
			vis.explored.fill(1)
			for res: ResourceNode in s.state.resources.values():
				vis.seen_resources[res.id] = {"type": res.type, "pos": res.pos, "remaining": res.remaining, "kind": res.kind}
			_main.view.refresh()
			return true
		"ventana":
			if p.size() < 3:
				return false
			root.size = Vector2i(int(p[1]), int(p[2]))
			await _frames(5)
			return true
		"zoom":
			_main.camera._set_zoom(float(p[1]))
			return true
		"centrar_suelo":
			var suelo: int = GroundLayer.GROUNDS.find(p[1])
			var salta: int = int(p[2]) if p.size() > 2 else 0
			for y in s.state.map.height:
				for x in s.state.map.width:
					var c := Vector2i(x, y)
					var iguales: int = 0
					for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						iguales += int(_main.view.ground.ground_at(c + d) == suelo)
					if iguales == 5:
						if salta == 0:
							print("  %s en %s" % [p[1], c])
							_main.camera.center_on(_main.view.cell_to_world(c))
							return true
						salta -= 1
			return false
		"crear_reliquia":
			s.state.relics.append(Vector2i(int(p[1]), int(p[2])))
			s.state_changed.emit()
			return true
		"sin_ataque":
			# sin_ataque ID: la unidad deja de atacar (un blanco quieto que no se defiende; solo para probar disparos)
			var dummy: int = _unidad(p[1])
			if dummy < 0:
				push_error("No encuentro la unidad %s" % p[1])
				return false
			s.state.units[dummy].attack = 0
			return true
		"crear_junto_a":
			# crear_junto_a TIPO UNIDAD DX DY [bando]: como crear_unidad, pero relativo a otra unidad (p. ej. `clubman`)
			var ref: int = _unidad(p[2])
			if ref < 0:
				push_error("No encuentro la unidad %s" % p[2])
				return false
			var at: Vector2i = s.state.units[ref].pos + Vector2i(int(p[3]), int(p[4]))
			var nu: Unit = Unit.create(s.state.new_id(), p[1], at, _main.session.data)
			nu.owner = p[5] if p.size() > 5 else Unit.OWNER_PLAYER
			s.state.units[nu.id] = nu
			s.state.update_visions(_main.session.data)
			_main.session.state_changed.emit()
			print("  creada unidad %d %s en %s (%s)" % [nu.id, nu.kind, at, nu.owner])
			return true
		"iniciar_turno":
			await _terminar(s)
			return true
		"esperar_turno":
			var espera: int = 0
			while (s.is_resolving or _esperando_a_otros()) and espera < MAX_ESPERA_TURNO:
				await _frames(10)
				espera += 10
			print("  turno %d" % s.state.turn)
			return not s.is_resolving
		"saltar_turnos":
			s.hold_resolution = false
			for i in int(p[1]):
				s.end_turn()
			s.hold_resolution = true
			s.state_changed.emit()
			print("  turno %d" % s.state.turn)
			return true
		"mi_turno":
			if s.net: # la IA apunta cosas en el estado que los demás no verían
				for o: Array in preload("res://tools/red/amigo_bot.gd").ordenes_de_la_ia(s):
					var log := OrderLog.new()
					log.add(o[0], o[1])
					log.apply(s, s.me)
			else:
				RivalAI.play(s, s.me)
			return true
		"jugar_solo":
			s.hold_resolution = false
			for i in int(p[1]):
				if s.is_over():
					break
				RivalAI.play(s, s.me)
				s.end_turn()
			s.hold_resolution = true
			s.state_changed.emit()
			print("  turno %d" % s.state.turn)
			return true
		"terminar_turno":
			var turno: int = s.state.turn
			await _terminar(s)
			var esperado: int = 0
			while (s.is_resolving or s.state.turn == turno or _esperando_a_otros()) and esperado < MAX_ESPERA_TURNO:
				if s.is_over() and _pantalla_final():
					break # partida acabada (#223): se queda congelada y sale la pantalla final
				await _frames(10)
				esperado += 10
			print("  turno %d" % s.state.turn)
			return not s.is_resolving or s.is_over()
		"danar":
			for b: Building in s.state.buildings.values():
				if b.kind == p[1]:
					b.hp = int(b.max_hp * float(p[2]))
			for u: Unit in s.state.units.values():
				if u.kind == p[1] and not u.dead:
					u.hp = maxi(int(u.max_hp * float(p[2])), 1)
			s.state.update_visions(s.data)
			s.state_changed.emit()
			return true
		"derrotar_rival":
			# Deja al rival sin centro urbano (en ruinas) y sin aldeanos: pierde al acabar el turno (#223)
			for b: Building in s.state.buildings.values():
				if b.kind == "town_center" and b.owner == Unit.OWNER_RIVAL:
					b.hp = 0
			for id: int in s.state.units.keys():
				if s.state.units[id].owner == Unit.OWNER_RIVAL and s.state.units[id].kind == "villager":
					s.state.units.erase(id)
			s.state_changed.emit()
			return true
	push_error("Orden desconocida: %s" % p[0])
	return false


func _pantalla_final() -> bool:
	return not _main.find_children("*", "EndScreen", false, false).is_empty()


## Unidad por id (`967`) o por tipo y orden (`explorador`, `aldeano2`: el segundo aldeano por id), primero las del
## jugador de la pantalla. -1 si no hay.
func _unidad(ref: String) -> int:
	var s: GameState = _main.session.state
	if ref.is_valid_int():
		return int(ref) if s.units.has(int(ref)) else -1
	var tipos := {"aldeano": "villager", "explorador": "scout"}
	var nombre: String = ref.rstrip("0123456789")
	var n: int = int(ref.substr(nombre.length())) if ref.length() > nombre.length() else 1
	var kind: String = tipos.get(nombre, nombre)
	var ids: Array = s.units.keys().filter(func(i: int) -> bool: return s.units[i].kind == kind)
	# Primero las del jugador de la pantalla (con JUGAR_COMO=rival, las del rival); si no tiene, las de todos.
	var mias: Array = ids.filter(func(i: int) -> bool: return s.units[i].owner == _main.session.me)
	if not mias.is_empty():
		ids = mias
	ids.sort()
	return ids[n - 1] if n >= 1 and n <= ids.size() else -1


func _info() -> void:
	var s: GameState = _main.session.state
	if s == null:
		print("  (sin partida: menú)")
		return
	print("  turno %d · recursos %s · (rival, solo depuración) %s" % [s.turn, s.stocks, s.rival_stocks])
	print("  lugares sagrados %s · quién los ocupa %s" % [s.holy_sites, HolySites.presence(s, _main.session.data)])
	var vp := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for id: int in s.units:
		var u: Unit = s.units[id]
		var sp: Vector2 = _a_pantalla(_main.view.unit_world_pos(u) + SelectionController.BODY_OFFSET)
		print("  unidad %d %s en %s · estado %s · orden %s · carga %s %d · vida %d/%d · %s%s%s" % [id, u.kind, u.pos,
			Unit.State.keys()[u.state], _orden_txt(u.order), u.carry_type, u.carry_amount, u.hp, u.max_hp, u.owner,
			" · MUERTA" if u.dead else "",
			" · pantalla %s" % sp.round() if vp.has_point(sp) else ""])
	for id: int in s.buildings:
		var b: Object = s.buildings[id]
		print("  edificio %d %s" % [id, _campos(b, ["kind", "owner", "origin", "pos", "progress", "complete",
			"built", "hp", "relocate_remaining", "relocate_target"])])


func _orden_txt(o: Order) -> String:
	if o == null:
		return "-"
	return _campos(o, ["type", "target_pos", "target_resource_id", "target_building_id", "status"])


## Resume las propiedades que tenga el objeto (sin fallar si alguna no existe).
func _campos(o: Object, nombres: Array) -> String:
	var r: PackedStringArray = []
	for n: String in nombres:
		if n in o:
			r.append("%s=%s" % [n, o.get(n)])
	return " ".join(r)


func _botones() -> Array[BaseButton]:
	var r: Array[BaseButton] = []
	var raices: Array[Node] = []
	var menus: Array[Node] = _main.find_children("*", "MenuLayer", true, false) # menús (#225), el de más arriba primero
	menus.reverse()
	raices.append_array(menus)
	raices.append_array(_main.find_children("*", "EndScreen", false, false)) # pantalla final (#223)
	if _main.hud.visible:
		raices.append(_main.hud)
	var nodos: Array[Node] = []
	for raiz: Node in raices:
		nodos.append_array(raiz.find_children("*", "BaseButton", true, false))
	for n: Node in nodos:
		var b := n as BaseButton
		if b.is_visible_in_tree():
			r.append(b)
	return r


func _texto(b: BaseButton) -> String:
	return (b as Button).text if b is Button else ""


func _centro(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _a_pantalla(w: Vector2) -> Vector2:
	return root.get_canvas_transform() * w


## Con la interfaz ampliada (UiScale), el ratón va en píxeles de la ventana.
func _a_ventana(pos: Vector2) -> Vector2:
	return pos * root.content_scale_factor


func _mover_raton(pos: Vector2, mascara: int = 0) -> void:
	pos = _a_ventana(pos)
	Input.warp_mouse(pos)
	var m := InputEventMouseMotion.new()
	m.position = pos
	m.global_position = pos
	m.button_mask = mascara
	Input.parse_input_event(m)
	await _frames(2)


func _boton_raton(pos: Vector2, boton: MouseButton, pulsado: bool, shift: bool = false,
		double_click: bool = false) -> void:
	pos = _a_ventana(pos)
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = boton
	ev.pressed = pulsado
	ev.shift_pressed = shift
	ev.double_click = double_click
	ev.button_mask = (MOUSE_BUTTON_MASK_LEFT if boton == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if pulsado else 0
	Input.parse_input_event(ev)
	await _frames(2)


func _clic(pos: Vector2, derecho: bool, shift: bool = false) -> void:
	var b: MouseButton = MOUSE_BUTTON_RIGHT if derecho else MOUSE_BUTTON_LEFT
	await _mover_raton(pos)
	await _boton_raton(pos, b, true, shift)
	await _boton_raton(pos, b, false, shift)
	await _frames(3)


func _arrastrar(desde: Vector2, hasta: Vector2) -> void:
	await _mover_raton(desde)
	await _boton_raton(desde, MOUSE_BUTTON_LEFT, true)
	for i in range(1, 9):
		await _mover_raton(desde.lerp(hasta, i / 8.0), MOUSE_BUTTON_MASK_LEFT)
	await _boton_raton(hasta, MOUSE_BUTTON_LEFT, false)
	await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
