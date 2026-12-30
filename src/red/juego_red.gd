class_name JuegoRed
extends Node
## Une una partida en red (`PartidaRed`) con la sesión de juego (#230): empieza o reconstruye la partida con lo que manda el
## servidor, manda cada orden en cuanto se da y aplica las de los demás en cuanto llegan. No dibuja nada: dice qué mostrar con
## `estado_texto`, `mensaje` y `aviso`.
##
## Todos los navegadores aplican la misma lista de jugadas en el orden en que las numera el servidor. Las propias se hacen ya, sin
## esperar a que vuelvan; si antes llega una de otro, se deshacen, se hace la suya y se repiten (`_deshacer`, `_rehacer`).

## Texto para la línea de estado de arriba ("" = nada).
signal estado_texto(texto: String)
## Algo que decir a quien juega en esta pantalla (otro ha llegado antes a la casilla).
signal mensaje(texto: String)
## Avisos que piden una decisión: "desincronizada" o "fuera" (te has rendido y los demás siguen).
signal aviso(tipo: String, turno: int)
## Quien juega en esta pantalla termina o puede volver a terminar, o le toca a otro equipo.
signal turno_cambiado

## Jugadas que no son órdenes.
const FIN := "fin"
const RENDIRSE := "rendirse"

var session: GameSession
var partida: PartidaRed
## Bando de cada plaza: las máquinas ocupan bandos, pero no plazas.
var _bandos: Array[String] = []
## Jugadas recibidas que aún no se han aplicado (se está animando algo).
var _cola: Array = []
## Cuántas jugadas en firme lleva la partida, y las de desde que empezó a mover el equipo de ahora.
var _hechas: int = 0
var _de_la_fase: Array = []
## Propias, ya hechas en esta pantalla y que aún no han vuelto del servidor: `{id, j, antes}` (`antes`: `_casillas` antes de hacerla).
var _adelantadas: Array[Dictionary] = []
## Quién ha terminado, del equipo que mueve.
var _listos: Dictionary = {}
## Casilla -> [jugada, bando] de la última tropa que ha llegado a ella mientras mueve este equipo.
var _llegadas: Dictionary = {}
var _suma: String = ""
var _reconstruyendo: bool = false
var _aplicando: bool = false
var _roto: bool = false
var _terminando: bool = false
## ¿Se está viendo aún la última jugada? La pone la pantalla: las de los demás esperan a que se vea la anterior, hasta `ESPERA_MAX` s.
var ocupada: Callable = Callable()
const ESPERA_MAX := 3.0
var _espera: float = 0.0


func _init(game_session: GameSession = null, red: PartidaRed = null) -> void:
	session = game_session
	partida = red


func _ready() -> void:
	partida.jugadas_recibidas.connect(func(lista: Array) -> void:
		_cola.append_array(lista)
		_vaciar())
	partida.al_dia.connect(_al_dia)
	partida.presencia_cambiada.connect(func(_c: Array) -> void: _actualizar_estado())
	partida.conexion_cambiada.connect(func(_ok: bool) -> void: _actualizar_estado())
	session.net = true
	session.ordered.connect(_on_ordered)
	session.phase_opened.connect(_on_phase_opened)
	session.turn_started.connect(_guardar_copia)
	session.game_over.connect(func(_w: String) -> void:
		estado_texto.emit("")
		_recordar({"terminada": true}))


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


## Prepara la sesión para la sala recibida: desde la copia local del inicio de un turno, si la hay y vale, o desde el turno 1 con la
## semilla. Las jugadas que falten llegan después (`PartidaRed.jugadas_recibidas`) y se hacen sin animar.
func empezar(sala: Dictionary) -> void:
	var datos := GameData.new()
	datos.load_all()
	var con_mesa: bool = sala.get("mesa") is Dictionary
	var lista: Array = jugadores(sala, datos.player_palette()) if con_mesa else [{"plaza": 0}, {"plaza": 1}]
	_bandos.clear()
	for i in lista.size():
		if lista[i].has("plaza"):
			_bandos.append(GameState.SEATS[i])
	session.net = true
	session.me = owner_de(int(sala.get("plaza", 0)))
	session.rival_ai_enabled = con_mesa
	session.hold_resolution = false
	_reconstruyendo = partida.recibidas > 0 or partida.poniendose_al_dia()
	session.set_block_signals(_reconstruyendo)
	var semilla: int = int(sala.get("semilla", 0))
	var copia: Dictionary = RedGuardado.leer_estado(partida.config.prefijo, partida.codigo) if partida.recibidas > 0 else {}
	var st: GameState = GameState.from_dict(copia["estado"]) if not copia.is_empty() else null
	if st != null and st.seed == semilla and st.turn == int(copia["turno"]) and session.load_game(st):
		_hechas = int(copia["jugadas"])
	else:
		if partida.recibidas > 0:
			partida.pedir_todas()
		_hechas = 0
		if con_mesa:
			var mesa: Dictionary = sala["mesa"]
			session.new_match(semilla, lista, String(mesa.get("mapa", "")), int(mesa.get("tam", 0)),
				mesa["opciones"] if mesa.get("opciones") is Dictionary else {})
		else:
			var civs: Array = sala.get("civs", ["", ""])
			session.new_game(semilla, "normal", String(civs[0]), String(civs[1]))
			session.state.ai = {}
	session.open_round()
	if _reconstruyendo: # sin señales no se ha enterado
		_on_phase_opened()
	session.hold_resolution = not _reconstruyendo
	_actualizar_estado()


## Ya están todas las jugadas que había: a partir de ahora se ve lo que pasa.
func _al_dia() -> void:
	if not _reconstruyendo:
		return
	_reconstruyendo = false
	session.set_block_signals(false)
	session.hold_resolution = true
	session.state_changed.emit()
	if session.is_over():
		session.game_over.emit(session.state.winner)
	else:
		session.turn_started.emit(session.state.turn)
		turno_cambiado.emit()
	_actualizar_estado()


## Le toca a otro equipo (o al mismo, en la ronda siguiente).
func _on_phase_opened() -> void:
	_de_la_fase = []
	_adelantadas = []
	_listos = {}
	_llegadas = {}
	_suma = ""
	_terminando = false
	if _reconstruyendo:
		return
	turno_cambiado.emit()
	_actualizar_estado()
	_vaciar.call_deferred()


## Al empezar cada ronda, para no tener que rehacer la partida entera al volver.
func _guardar_copia(turno: int) -> void:
	if partida.codigo != "" and not session.is_over():
		RedGuardado.guardar_estado(partida.config.prefijo, partida.codigo, turno, session.state.to_dict(), _hechas)
		_recordar({"turno": turno})


# --- Lo que hace quien juega en esta pantalla ---

## «Terminar turno»: solo cuando le toca a su equipo. Hasta que terminen sus compañeros puede seguir dando órdenes.
func terminar_turno() -> void:
	if session.state == null or session.is_over() or not session.my_turn() or terminado():
		return
	partida.enviar_jugada({"f": FIN, "turno": session.state.turn, "suma": suma()})
	_terminando = true
	turno_cambiado.emit()
	_actualizar_estado()


## ¿Ha terminado ya, y falta alguien de su equipo?
func terminado() -> bool:
	return _terminando or _listos.has(session.me)


## Suma de control de cuando empezó a mover el equipo de ahora: va con cada «he terminado», para saber si todos juegan lo mismo.
func suma() -> String:
	if _suma == "":
		_suma = JSON.stringify(session.phase_start(), "", true).sha256_text()
	return _suma


func rendirse() -> void:
	if not session.state.eliminated.has(session.me):
		partida.enviar_jugada({"f": RENDIRSE})


## Una orden recién dada: se manda y ya se está haciendo aquí. `v`: las jugadas que se habían visto al darla.
func _on_ordered(f: String, args: Array) -> void:
	if _reconstruyendo:
		return
	var log := OrderLog.new()
	log.add(f, args)
	if log.is_empty():
		return
	var j: Dictionary = log.entries[0]
	j["v"] = _hechas
	_adelantadas.append({"id": partida.enviar_jugada(j), "j": j, "antes": _casillas(j)})


# --- Lo que llega del servidor ---

func _process(delta: float) -> void:
	if not _cola.is_empty():
		_espera += delta
		_vaciar()


func _vaciar() -> void:
	if _aplicando:
		return
	_aplicando = true
	while not _cola.is_empty() and session.state != null and not session.is_resolving and not session.is_over():
		var e: Array = _cola[0]
		var mia: bool = int(e[0]) == partida.plaza and not _adelantadas.is_empty() and int(_adelantadas[0]["id"]) == int(e[1])
		if not mia and not _reconstruyendo and _espera < ESPERA_MAX and ocupada.is_valid() and ocupada.call():
			break
		_cola.pop_front()
		if mia: # ya está hecha
			for cell: Vector2i in _nuevas_casillas(_adelantadas.pop_front()["antes"]):
				_llegadas[cell] = [_hechas, session.me]
			_de_la_fase.append([e[0], e[2]])
			_hechas += 1
		else:
			_espera = 0.0
			_hacer(int(e[0]), e[2])
	_aplicando = false
	_actualizar_estado()


## Hace la jugada de otro (o una propia que no se había adelantado).
func _hacer(plaza: int, j: Dictionary) -> void:
	if not _adelantadas.is_empty():
		_deshacer()
	_de_la_fase.append([plaza, j])
	_aplicar(plaza, j, _hechas)
	_hechas += 1
	if not session.is_over() and _faltan().is_empty():
		_adelantadas = [] # al volver del servidor se harán detrás de esto, como en las demás pantallas
		session.close_phase()
		if _reconstruyendo and not session.is_over():
			_on_phase_opened()
	elif not _adelantadas.is_empty():
		_rehacer()


## Vuelve a como estaba antes de lo adelantado: el inicio de la fase y lo que ya es firme.
func _deshacer() -> void:
	session.set_block_signals(true)
	session.rewind()
	_llegadas = {}
	var n: int = _hechas - _de_la_fase.size()
	for e: Array in _de_la_fase:
		match String(e[1].get("f", "")):
			FIN:
				pass
			RENDIRSE:
				TurnResolver.give_up(session.state, owner_de(e[0]))
			_:
				_aplicar(e[0], e[1], n, false)
		n += 1
	session.set_block_signals(_reconstruyendo)


func _rehacer() -> void:
	session.set_block_signals(true)
	var firmes: Dictionary = _llegadas.duplicate()
	for mia in _adelantadas:
		mia["antes"] = _casillas(mia["j"])
		_aplicar(partida.plaza, mia["j"], _hechas)
	_llegadas = firmes
	session.set_block_signals(_reconstruyendo)
	session.state_changed.emit()


## Hace en la partida la jugada número `n`, de esa plaza. Igual en todos los navegadores.
func _aplicar(plaza: int, j: Dictionary, n: int, avisar: bool = true) -> void:
	var who: String = owner_de(plaza)
	if who == "" or session.state.eliminated.has(who):
		return
	match String(j.get("f", "")):
		FIN:
			_terminando = _terminando and who != session.me
			if int(j.get("turno", 0)) != session.state.turn or not session.moving.has(who):
				return
			_listos[who] = true
			if String(j.get("suma", "")) != suma() and not _roto:
				_roto = true
				RedGuardado.borrar_estado(partida.config.prefijo, partida.codigo)
				aviso.emit("desincronizada", session.state.turn)
		RENDIRSE:
			session.concede(who)
			if session.is_over():
				return
			if who == session.me:
				_recordar({"terminada": true})
				if not _reconstruyendo:
					aviso.emit("fuera", session.state.turn)
		_:
			var otro: String = _ha_llegado_antes(who, j)
			if otro != "":
				if avisar and who == session.me and not _reconstruyendo:
					mensaje.emit("%s ha llegado antes a esa casilla: tu orden no se ha hecho." % session.state.name_of(otro, session.data))
				return
			var antes: Dictionary = _casillas(j)
			session.replaying = true
			OrderLog.from_variant([j]).apply(session, who)
			session.replaying = false
			for cell: Vector2i in _nuevas_casillas(antes):
				_llegadas[cell] = [n, who]


## Bando que ha ocupado la casilla a la que manda `j` después de lo que había visto quien la dio; "" si ninguno. Quien mueve antes se
## la queda (Noe, 30 dic 2026).
func _ha_llegado_antes(who: String, j: Dictionary) -> String:
	var a: Variant = j.get("a")
	if String(j["f"]) != "order_move" or not a is Array or (a as Array).size() != 2 or not a[1] is Array or (a[1] as Array).size() != 2:
		return ""
	var cell := Vector2i(int(a[1][0]), int(a[1][1]))
	var llegada: Array = _llegadas.get(cell, [])
	if llegada.is_empty() or llegada[1] == who or int(llegada[0]) < int(j.get("v", 0)):
		return ""
	for u: Unit in session.state.units.values():
		if u.pos == cell and u.owner == llegada[1] and not u.dead:
			return u.owner
	return ""


## Dónde está cada tropa a la que manda `j`.
func _casillas(j: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var a: Variant = j.get("a")
	if a is Array and not (a as Array).is_empty() and a[0] is Array:
		for id: Variant in a[0]:
			var u: Unit = session.state.units.get(int(id)) if id is int or id is float else null
			if u != null:
				out[u.id] = u.pos
	return out


func _nuevas_casillas(antes: Dictionary) -> Array:
	var out: Array = []
	for id: int in antes:
		var u: Unit = session.state.units.get(id)
		if u != null and u.pos != antes[id]:
			out.append(u.pos)
	return out


## Personas del equipo que mueve que no han terminado.
func _faltan() -> Array:
	return session.moving.filter(func(who: String) -> bool:
		return not session.state.ai.has(who) and not session.state.eliminated.has(who) and not _listos.has(who))


func _recordar(datos: Dictionary) -> void:
	if partida.codigo != "" and partida.ficha != "":
		RedGuardado.recordar(partida.config.prefijo, partida.codigo, datos)


# --- Línea de estado ---

## Texto de la línea de estado. `faltan`: nombres de los que tienen que terminar para que siga la partida; `ausentes`: los que además
## no están conectados; `me_toca`: mueve su equipo; `he_terminado`: ya ha terminado, a la espera de sus compañeros.
static func texto_estado(conectado: bool, me_toca: bool, he_terminado: bool, faltan: Array, ausentes: Array) -> String:
	if not conectado:
		return "Sin conexión, reintentando…"
	if faltan.is_empty() or (me_toca and not he_terminado):
		return ""
	var t: String = "%s %s" % ["Esperando a" if me_toca else "Juega" if faltan.size() == 1 else "Juegan", PartidaRed.enumerar(faltan)]
	if not ausentes.is_empty():
		t += " (no está conectado; puede jugar más tarde)" if faltan.size() == 1 else " (%s sin conexión)" % PartidaRed.enumerar(ausentes)
	return t + ("\nPuedes seguir dando órdenes" if me_toca else "\nMientras tanto puedes mandar a tus aldeanos y edificios")


## Vuelve a mandar la línea de estado (al montar la HUD).
func refrescar_estado() -> void:
	_actualizar_estado()


func _actualizar_estado() -> void:
	if session.state == null or session.is_over() or _reconstruyendo:
		estado_texto.emit("Poniéndose al día…" if _reconstruyendo else "")
		return
	if session.is_resolving:
		estado_texto.emit("")
		return
	var faltan: Array = []
	var ausentes: Array = []
	for who: String in _faltan():
		if who == session.me:
			continue
		var plaza: int = _bandos.find(who)
		faltan.append(String(partida.nombres[plaza]))
		if not bool(partida.conectados[plaza]):
			ausentes.append(String(partida.nombres[plaza]))
	var texto: String = texto_estado(partida.cliente != null and partida.cliente.esta_abierta(), session.my_turn(), terminado(), faltan, ausentes)
	if session.state.eliminated.has(session.me):
		texto = "Ya no juegas; puedes mirar. " + texto.get_slice("\n", 0)
	estado_texto.emit(texto)
