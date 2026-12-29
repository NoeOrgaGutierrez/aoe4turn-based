class_name JuegoRed
extends Node
## Une una partida en red (`PartidaRed`) con la sesión de juego (#230, partes 5 a 7): empieza o reconstruye la partida
## con lo que manda el servidor, envía las órdenes del turno al pulsar «Terminar turno» (y las que se den después, mientras
## falte alguien), resuelve cuando llegan las de todos y avisa de lo que pasa (esperando, desconectado, desincronizada, rendición). No dibuja nada: dice qué
## mostrar con `estado_texto` y `aviso`.

## Texto para la línea de estado de arriba ("" = nada).
signal estado_texto(texto: String)
## Avisos que piden una decisión: "desincronizada" o "fuera" (te has rendido y los demás siguen).
signal aviso(tipo: String, turno: int)

var session: GameSession
var partida: PartidaRed
## Suma de control del inicio del turno actual (la que se envía con las órdenes).
var suma: String = ""
var esperando: bool = false
## Órdenes apuntadas en el último envío de este turno.
var _mandadas: int = 0
var _reconstruyendo: bool = false
## Bando de cada plaza: las máquinas ocupan bandos, pero no plazas.
var _bandos: Array[String] = []
## Turnos cerrados que han llegado mientras se animaba el anterior: turno -> [órdenes, fuera].
var _cola: Dictionary = {}
var _animando: bool = false


func _init(game_session: GameSession = null, red: PartidaRed = null) -> void:
	session = game_session
	partida = red


func _ready() -> void:
	partida.turno_cerrado.connect(on_turno)
	partida.amigo_ha_terminado.connect(func(_t: int) -> void: _actualizar_estado())
	partida.presencia_cambiada.connect(func(_c: Array) -> void: _actualizar_estado())
	partida.conexion_cambiada.connect(func(_ok: bool) -> void: _actualizar_estado())
	partida.sala_recibida.connect(_on_sala)
	partida.desincronizada.connect(func(t: int) -> void:
		RedGuardado.borrar_estado(partida.config.prefijo, partida.codigo)
		aviso.emit("desincronizada", t))
	partida.rendicion.connect(on_rendicion)
	session.turn_started.connect(_on_turn_started)
	session.state_changed.connect(_on_state_changed)
	session.game_over.connect(func(_w: String) -> void:
		estado_texto.emit("")
		RedGuardado.recordar(partida.config.prefijo, partida.codigo, {"terminada": true}))


## La lista para `GameSession.new_match` de una sala: cada persona, en su sitio de la mesa por orden de llegada, con lo que
## ha elegido (y su `plaza`), y las máquinas, todos con su equipo y su `sitio` en la mesa. Los sitios que sobran no juegan. Un color ya cogido se cambia por el del sitio.
static func jugadores(sala: Dictionary, palette: Array[String]) -> Array:
	var nombres: Array = sala.get("nombres", [])
	var mesa: Variant = sala.get("mesa")
	var sitios: Array = (mesa as Dictionary).get("jugadores", []) if mesa is Dictionary else []
	var out: Array = []
	var plaza: int = 0
	var usados: Array = []
	for i in sitios.size():
		var s: Variant = sitios[i]
		var sitio: Dictionary = s if s is Dictionary else {}
		var ai: String = String(sitio.get("ai", ""))
		var p: Dictionary = {"ai": ai, "civ": String(sitio.get("civ", "")), "color": String(sitio.get("color", "")),
			"team": int(sitio.get("team", 0)), "sitio": i}
		if ai == "":
			if plaza >= nombres.size() or nombres[plaza] == null:
				continue
			p["plaza"] = plaza
			p["name"] = String(nombres[plaza])
			p["civ"] = String(sala["civs"][plaza])
			plaza += 1
		else:
			usados.append(p["color"])
		out.append(p)
	for p: Dictionary in out:
		if not p.has("plaza"):
			continue
		var libres: Array = [String(sala["colores"][p["plaza"]]), p["color"]] + palette
		p["color"] = libres.filter(func(c: String) -> bool: return palette.has(c) and not usados.has(c))[0]
		usados.append(p["color"])
	return out


## Bando de la simulación de una plaza.
func owner_de(plaza: int) -> String:
	return _bandos[plaza] if plaza >= 0 and plaza < _bandos.size() else ""


## Las personas empiezan con el reparto automático de aldeanos encendido. Va antes de las órdenes del turno 1: no se apunta.
func _repartir_aldeanos() -> void:
	var apunta: String = session.log_owner
	session.log_owner = ""
	for who: String in _bandos:
		session.set_work_split(1, who)
	session.log_owner = apunta
	session._begin_turn_log()


## Prepara la sesión para la sala recibida y la lleva al turno actual: desde la copia local del inicio de un turno si
## la hay (parte 7) o desde el turno 1 con la semilla, aplicando las órdenes de cada turno cerrado sin animar.
func empezar(sala: Dictionary) -> void:
	var datos := GameData.new()
	datos.load_all()
	var con_mesa: bool = sala.get("mesa") is Dictionary
	var lista: Array = jugadores(sala, datos.player_palette()) if con_mesa else [{"plaza": 0}, {"plaza": 1}]
	_bandos.clear()
	for i in lista.size():
		if lista[i].has("plaza"):
			_bandos.append(GameState.SEATS[i])
	session.me = owner_de(int(sala.get("plaza", 0)))
	session.rival_ai_enabled = con_mesa
	session.log_owner = session.me
	session.hold_resolution = false
	_reconstruyendo = true
	var turnos: Array = sala.get("turnos", [])
	var desde: int = 1
	var copia: Dictionary = RedGuardado.leer_estado(partida.config.prefijo, partida.codigo)
	var cargada: bool = false
	if not copia.is_empty() and int(copia["turno"]) >= 1 and int(copia["turno"]) <= turnos.size() + 1:
		var st: GameState = GameState.from_dict(copia["estado"])
		if st != null and st.turn == int(copia["turno"]) and st.seed == int(sala.get("semilla", 0)):
			cargada = session.load_game(st)
			desde = st.turn
	if not cargada:
		var semilla: int = int(sala.get("semilla", 0))
		if con_mesa:
			var mesa: Dictionary = sala["mesa"]
			session.new_match(semilla, lista, String(mesa.get("mapa", "")), int(mesa.get("tam", 0)),
				mesa["opciones"] if mesa.get("opciones") is Dictionary else {})
		else: # salas de antes de la lista de jugadores
			var civs: Array = sala.get("civs", ["", ""])
			session.new_game(semilla, "normal", String(civs[0]), String(civs[1]))
		_repartir_aldeanos()
	for t: Variant in turnos:
		var td: Dictionary = t
		if int(td.get("turno", 0)) >= desde:
			_resolver(td.get("ordenes", []), td.get("fuera", []))
	session.hold_resolution = true
	_reconstruyendo = false
	suma = session.checksum()
	_guardar_copia()
	var rendido: int = int(sala.get("rendido", -1))
	if rendido >= 0:
		session.concede(owner_de(rendido))
		return
	_acabar_si_no_queda_nadie()
	_avisar_eliminados()
	if bool(sala.get("enviadas", false)) and not _estoy_fuera(): # lo que ya había mandado, para verlo y seguir desde ahí
		OrderLog.from_variant(sala.get("mias")).apply(session, session.me)
		_esperar()
	elif _estoy_fuera():
		_esperar()
	_actualizar_estado()


## «Terminar turno» en red: envía las órdenes del turno y espera las de los demás. Hasta que lleguen se puede seguir jugando.
func terminar_turno() -> void:
	if session.state == null or session.is_resolving or session.is_over() or esperando:
		return
	_enviar()
	_esperar()


func _enviar() -> void:
	partida.enviar_ordenes(session.state.turn, _ordenes().duplicate(), suma)


func _ordenes() -> Array:
	return session.order_log.entries if session.order_log != null else []


func _esperar() -> void:
	if session.is_over():
		return
	esperando = true
	_mandadas = _ordenes().size()
	if _estoy_fuera():
		session.is_resolving = true # solo mira: nada de órdenes
	_actualizar_estado()


## Con el turno ya terminado, cada orden nueva se manda enseguida: el turno puede cerrarse en cualquier momento. Las que se dan
## en el mismo gesto van juntas.
func _on_state_changed() -> void:
	if esperando and not session.is_resolving and _ordenes().size() != _mandadas:
		_mandar_cambios.call_deferred()


func _mandar_cambios() -> void:
	if not esperando or session.is_resolving or session.is_over() or _ordenes().size() == _mandadas:
		return
	_mandadas = _ordenes().size()
	_enviar()


## Llegan las órdenes de todos para el turno `n`: se resuelve (y se anima) como siempre, en cuanto acabe el anterior.
func on_turno(n: int, ordenes: Array, fuera: Array = []) -> void:
	if session.state == null or n < session.state.turn or session.is_over():
		return
	_cola[n] = [ordenes, fuera]
	_avanzar()


func _avanzar() -> void:
	if _animando or session.is_over() or not _cola.has(session.state.turn):
		return
	var t: Array = _cola[session.state.turn]
	_cola.erase(session.state.turn)
	esperando = false
	_animando = true
	session.is_resolving = false
	estado_texto.emit("")
	_resolver(t[0], t[1])
	_avisar_eliminados()


func _resolver(ordenes: Array, fuera: Array) -> void:
	var por_bando: Dictionary = {}
	for i in mini(ordenes.size(), _bandos.size()):
		por_bando[_bandos[i]] = ordenes[i]
	session.resolve_orders(por_bando, fuera.map(func(p: Variant) -> String: return owner_de(int(p))))


## Al volver la conexión: los turnos que se cerraron mientras tanto.
func _on_sala(sala: Dictionary) -> void:
	if session.state == null or _bandos.is_empty() or _reconstruyendo:
		return
	for t: Variant in sala.get("turnos", []):
		on_turno(int(t.get("turno", 0)), t.get("ordenes", []), t.get("fuera", []))


## Quien ha perdido su última base no manda más órdenes: se lo dice al servidor cualquiera de los que siguen, por si ya no está.
func _avisar_eliminados() -> void:
	if session.is_over():
		return
	for i in _bandos.size():
		if session.state.eliminated.has(_bandos[i]) and not partida.fuera.has(i):
			partida.avisar_eliminado(i)


func _estoy_fuera() -> bool:
	return session.state.eliminated.has(session.me) or partida.fuera.has(partida.plaza)


## Se rinde alguien. Si con eso la partida se decide, acaba ya; si no, los demás siguen y su baja entra al cerrarse el turno.
func on_rendicion(plaza: int) -> void:
	if session.state == null or session.is_over():
		return
	if not partida.fuera.has(plaza):
		partida.fuera.append(plaza)
	if _acabar_si_no_queda_nadie():
		return
	if plaza == partida.plaza:
		_esperar()
		aviso.emit("fuera", session.state.turn)
	_actualizar_estado()


func _acabar_si_no_queda_nadie() -> bool:
	var fuera: Array = partida.fuera.map(func(p: int) -> String: return owner_de(p))
	var siguen: Array = session.state.active_players().filter(func(who: String) -> bool: return not fuera.has(who))
	if siguen.size() > 1 and siguen.any(func(who: String) -> bool: return not session.state.ai.has(who)):
		return false
	if session.is_over() or fuera.is_empty():
		return false
	esperando = false
	for who: String in fuera:
		session.concede(who)
	return true


func rendirse() -> void:
	partida.rendirse()


func _on_turn_started(_turn: int) -> void:
	if _reconstruyendo:
		return
	_animando = false
	suma = session.checksum()
	_guardar_copia()
	if _estoy_fuera():
		_esperar()
	_actualizar_estado()
	_avanzar.call_deferred()


func _guardar_copia() -> void:
	if partida.codigo != "" and not session.turn_start.is_empty():
		RedGuardado.guardar_estado(partida.config.prefijo, partida.codigo, session.state.turn, session.turn_start)


## Texto de la línea de estado. `faltan`: nombres de los que no han terminado el turno; `ausentes`: los que además no están
## conectados; `listos`: los que ya han terminado.
static func texto_estado(conectado: bool, esperando_ordenes: bool, faltan: Array, ausentes: Array, listos: Array) -> String:
	if not conectado:
		return "Sin conexión, reintentando…"
	if esperando_ordenes:
		if faltan.is_empty():
			return ""
		var t: String = "Esperando a %s" % PartidaRed.enumerar(faltan)
		if ausentes.is_empty():
			return t + "…"
		if faltan.size() == 1:
			return t + " (no está conectado; puede jugar su turno más tarde)"
		return t + " (%s sin conexión)" % PartidaRed.enumerar(ausentes)
	if not listos.is_empty():
		return PartidaRed.enumerar(listos) + (" ya ha terminado su turno" if listos.size() == 1 else " ya han terminado su turno")
	if not ausentes.is_empty():
		return "%s no %s; puedes terminar tu turno y seguir otro día" % [PartidaRed.enumerar(ausentes),
			"está conectado" if ausentes.size() == 1 else "están conectados"]
	return ""


## Vuelve a mandar la línea de estado (al montar la HUD).
func refrescar_estado() -> void:
	_actualizar_estado()


func _actualizar_estado() -> void:
	if session.state == null or session.is_over():
		estado_texto.emit("")
		return
	if _animando:
		return
	var faltan: Array = []
	var ausentes: Array = []
	var listos: Array = []
	for i in _bandos.size():
		if i == partida.plaza or partida.fuera.has(i) or session.state.eliminated.has(_bandos[i]):
			continue
		var nombre: String = String(partida.nombres[i])
		if bool(partida.listos[i]):
			listos.append(nombre)
			continue
		faltan.append(nombre)
		if not bool(partida.conectados[i]):
			ausentes.append(nombre)
	var texto: String = texto_estado(partida.cliente != null and partida.cliente.esta_abierta(), esperando, faltan, ausentes, listos)
	if _estoy_fuera():
		texto = "Ya no juegas; puedes mirar. " + texto
	elif esperando and not faltan.is_empty():
		texto += "\nMientras tanto puedes seguir dando órdenes"
	estado_texto.emit(texto)
