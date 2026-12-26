class_name JuegoRed
extends Node
## Une una partida en red (`PartidaRed`) con la sesión de juego (#230, partes 5 a 7): empieza o reconstruye la partida
## con lo que manda el servidor, envía las órdenes del turno al pulsar «Terminar turno», resuelve cuando llegan las de
## los dos y avisa de lo que pasa (esperando, desconectado, desincronizada, rendición). No dibuja nada: dice qué
## mostrar con `estado_texto` y `aviso`.

## Texto para la línea de estado de arriba ("" = nada).
signal estado_texto(texto: String)
## Avisos que piden una decisión: "desincronizada" o "version".
signal aviso(tipo: String, turno: int)

var session: GameSession
var partida: PartidaRed
## Suma de control del inicio del turno actual (la que se envía con las órdenes).
var suma: String = ""
var esperando: bool = false
var _amigo_listo: bool = false
var _reconstruyendo: bool = false


func _init(game_session: GameSession = null, red: PartidaRed = null) -> void:
	session = game_session
	partida = red


func _ready() -> void:
	partida.turno_cerrado.connect(on_turno)
	partida.amigo_ha_terminado.connect(func(_t: int) -> void:
		_amigo_listo = true
		_actualizar_estado())
	partida.presencia_cambiada.connect(func(_c: Array) -> void: _actualizar_estado())
	partida.conexion_cambiada.connect(func(_ok: bool) -> void: _actualizar_estado())
	partida.desincronizada.connect(func(t: int) -> void:
		RedGuardado.borrar_estado(partida.config.prefijo, partida.codigo)
		aviso.emit("desincronizada", t))
	partida.rendicion.connect(on_rendicion)
	session.turn_started.connect(_on_turn_started)


## Jugador de la simulación de una plaza.
static func owner_de(plaza: int) -> String:
	return Unit.OWNER_PLAYER if plaza == 0 else Unit.OWNER_RIVAL


## Los dos empiezan con el reparto automático de aldeanos encendido. Va antes de las órdenes del turno 1: no se apunta.
func _repartir_aldeanos() -> void:
	var apunta: String = session.log_owner
	session.log_owner = ""
	for who: String in [Unit.OWNER_PLAYER, Unit.OWNER_RIVAL]:
		session.set_work_split(1, who)
	session.log_owner = apunta
	session._begin_turn_log()


## Prepara la sesión para la sala recibida y la lleva al turno actual: desde la copia local del inicio de un turno si
## la hay (parte 7) o desde el turno 1 con la semilla, aplicando las órdenes de cada turno cerrado sin animar.
func empezar(sala: Dictionary) -> void:
	session.me = owner_de(int(sala.get("plaza", 0)))
	session.rival_ai_enabled = false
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
		var civs: Array = sala.get("civs", ["", ""])
		session.new_game(int(sala.get("semilla", 0)), "normal", String(civs[0]), String(civs[1]))
		_repartir_aldeanos()
	for t: Variant in turnos:
		var td: Dictionary = t
		if int(td.get("turno", 0)) < desde:
			continue
		var o: Array = td.get("ordenes", [[], []])
		session.resolve_with_orders(o[0], o[1])
	session.hold_resolution = true
	_reconstruyendo = false
	suma = session.checksum()
	_guardar_copia()
	var rendido: int = int(sala.get("rendido", -1))
	if rendido >= 0:
		session.concede(owner_de(rendido))
		return
	if bool(sala.get("enviadas", false)):
		_esperar()
	_actualizar_estado()


## «Terminar turno» en red: envía las órdenes del turno y espera las del otro.
func terminar_turno() -> void:
	if session.state == null or session.is_resolving or session.is_over() or esperando:
		return
	var ordenes: Array = session.order_log.entries if session.order_log != null else []
	partida.enviar_ordenes(session.state.turn, ordenes, suma)
	_esperar()


func _esperar() -> void:
	esperando = true
	session.is_resolving = true # nada de órdenes hasta resolver
	_actualizar_estado()


## Llegan las órdenes de los dos para el turno `n`: se resuelve (y se anima) como siempre.
func on_turno(n: int, ordenes: Array) -> void:
	if session.state == null or n != session.state.turn or session.is_over():
		return
	esperando = false
	_amigo_listo = false
	session.is_resolving = false
	estado_texto.emit("")
	session.resolve_with_orders(ordenes[0] if ordenes.size() > 0 else [], ordenes[1] if ordenes.size() > 1 else [])


func on_rendicion(plaza: int) -> void:
	esperando = false
	estado_texto.emit("")
	session.concede(owner_de(plaza))


func rendirse() -> void:
	partida.rendirse()


func _on_turn_started(_turn: int) -> void:
	if _reconstruyendo:
		return
	suma = session.checksum()
	_amigo_listo = false
	_guardar_copia()
	_actualizar_estado()


func _guardar_copia() -> void:
	if partida.codigo != "" and not session.turn_start.is_empty():
		RedGuardado.guardar_estado(partida.config.prefijo, partida.codigo, session.state.turn, session.turn_start)


## Texto de la línea de estado según la conexión, si se espera y lo que se sabe del amigo.
static func texto_estado(conectado: bool, esperando_ordenes: bool, amigo: String, amigo_conectado: bool, amigo_listo: bool) -> String:
	if not conectado:
		return "Sin conexión, reintentando…"
	if esperando_ordenes:
		return "Esperando a %s…" % amigo if amigo_conectado else "Esperando a %s (no está conectado; puede jugar su turno más tarde)" % amigo
	if amigo_listo:
		return "%s ya ha terminado su turno" % amigo
	if not amigo_conectado:
		return "%s no está conectado; puedes terminar tu turno y seguir otro día" % amigo
	return ""


## Vuelve a mandar la línea de estado (al montar la HUD).
func refrescar_estado() -> void:
	_actualizar_estado()


func _actualizar_estado() -> void:
	if session.is_over():
		estado_texto.emit("")
		return
	var otro: int = 1 - maxi(partida.plaza, 0)
	estado_texto.emit(texto_estado(partida.cliente != null and partida.cliente.esta_abierta(), esperando,
			partida.nombre_amigo(), bool(partida.conectados[otro]), _amigo_listo))
