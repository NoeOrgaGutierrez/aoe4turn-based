class_name JuegoRts
extends JuegoRed
## Partida en red en tiempo real (`docs/diseño/tiempo_real.md`): el servidor numera las órdenes de todos y, entre ellas, los «pulso» de quien
## lleva el reloj, que dicen hasta qué pulso se puede jugar. Cada navegador juega la misma lista a su paso, así que cada orden cae en el mismo
## pulso en todos. El servidor no sabe nada de esto: para él son jugadas como las demás.

## Jugadas que no son órdenes: `n`, hasta qué pulso se juega; `si`, parar o seguir; `t` y `s`, suma de control en el pulso `t`.
const PULSO := "pulso"
const PAUSA := "pausa"
const SUMA := "suma"
## Segundos sin pulsos hasta que se hace cargo del reloj el siguiente de la lista, y que se espera a quien se queda atrás.
const RELEVO := 3.0
const PACIENCIA := 30.0
## Milisegundos de cálculo por fotograma como mucho, jugando y poniéndose al día.
const HUECO := 40
const HUECO_AL_DIA := 100

var _net: Dictionary = {}
## Último pulso al que ha dado permiso el reloj, y por dónde lo lleva esta pantalla si le toca llevarlo.
var _limite: int = 0
var _reloj: float = 0.0
var _desde_pulso: float = 0.0
var _silencio: float = 0.0
var _part: float = 0.0
## Plaza -> último pulso del que ha dado la suma.
var _vistos: Dictionary = {}
## Pulso -> suma de esta pantalla.
var _sumas: Dictionary = {}
var _todas: bool = false
var _pausa_auto: bool = false
var _pausa_pedida: bool = false
## Plazas a las que ya no se espera, hasta que vuelvan.
var _perdonados: Dictionary = {}
var _esperando: float = 0.0
var _texto: String = ""


func _ready() -> void:
	partida.jugadas_recibidas.connect(_recibir)
	partida.al_dia.connect(func() -> void: _todas = true)
	partida.presencia_cambiada.connect(func(_c: Array) -> void: _actualizar_estado())
	partida.conexion_cambiada.connect(func(_ok: bool) -> void: _actualizar_estado())
	session.net = true
	session.ordered.connect(_on_ordered)
	session.turn_started.connect(_guardar_copia)
	session.game_over.connect(func(_w: String) -> void:
		estado_texto.emit("")
		_recordar({"terminada": true}))


func empezar(sala: Dictionary) -> void:
	var datos := GameData.new()
	datos.load_all()
	_net = datos.rts["net"]
	super.empezar(sala)
	_live().paused = false
	_todas = not partida.poniendose_al_dia()
	_limite = maxi(_limite, _tick())
	_reloj = _limite


func _live() -> RtsSession:
	return session as RtsSession


func _tick() -> int:
	return session.state.rts.tick


# --- Lo que hace quien juega en esta pantalla ---

func terminar_turno() -> void:
	pass


func terminado() -> bool:
	return false


## Parar o seguir, para todos.
func pausar(si: bool, sola: bool = false) -> void:
	partida.enviar_jugada({"f": PAUSA, "si": si, "sola": sola})


func _on_ordered(f: String, args: Array) -> void:
	if _reconstruyendo:
		return
	var log := OrderLog.new()
	log.add(f, args)
	if not log.is_empty():
		partida.enviar_jugada(log.entries[0])


func _on_phase_opened() -> void:
	pass


func _al_dia() -> void:
	_part = 0.0
	_silencio = 0.0
	super._al_dia()


func _guardar_copia(turno: int) -> void:
	if turno % int(_net["save_turns"]) == 0 and not _roto:
		super._guardar_copia(turno)


# --- El tiempo ---

func _recibir(lista: Array) -> void:
	for e: Array in lista:
		if String(e[2].get("f", "")) == PULSO:
			_limite = maxi(_limite, int(e[2].get("n", 0)))
			if int(e[0]) != partida.plaza:
				_silencio = 0.0
	_reloj = maxf(_reloj, _limite) if _mandar() else float(_limite)
	_cola.append_array(lista)


func _process(delta: float) -> void:
	if session.state == null or session.state.rts == null or session.is_over():
		return
	if _reconstruyendo:
		_ponerse_al_dia()
		return
	if _limite - _tick() > int(_net["max_lag_ticks"]) * 4: # la pestaña ha estado parada
		_reconstruyendo = true
		session.set_block_signals(true)
		_actualizar_estado()
		return
	_llevar_reloj(delta)
	_avanzar(delta)
	_actualizar_estado()


## Juega lo que dejan los pulsos recibidos: a su paso, o algo más deprisa si se ha quedado atrás.
func _avanzar(delta: float) -> void:
	var live: RtsSession = _live()
	_ordenes()
	if session.is_over():
		return
	var atras: int = _limite - _tick() - int(_net["lead_ticks"]) - 2
	_part += delta * float(session.data.rts["ticks_per_second"]) * clampf(1.0 + atras * 0.15, 1.0, 8.0)
	var fin: int = Time.get_ticks_msec() + HUECO
	while _part >= 1.0:
		if not _puede() or Time.get_ticks_msec() > fin:
			_part = 1.0
			break
		_part -= 1.0
		_pulso()
		if session.is_over():
			return
	live.part = minf(_part, 1.0)
	live.refresh(delta)


func _ponerse_al_dia() -> void:
	var fin: int = Time.get_ticks_msec() + HUECO_AL_DIA
	_ordenes()
	while _puede() and Time.get_ticks_msec() < fin and not session.is_over():
		_pulso()
	if session.is_over() or (_todas and not _puede()):
		_al_dia()
	else:
		_actualizar_estado()


## ¿Queda algún pulso con permiso antes de la jugada siguiente?
func _puede() -> bool:
	return not _cola.is_empty()


func _pulso() -> void:
	_live().step()
	if session.is_over():
		return
	var t: int = _tick()
	if t % int(_net["report_ticks"]) == 0:
		_sumas[t] = session.state.rts.checksum(session.state)
		_sumas.erase(t - int(_net["report_ticks"]) * 20)
		if not _reconstruyendo:
			partida.enviar_jugada({"f": SUMA, "t": t, "s": _sumas[t]})
	_ordenes()


## Hace las jugadas que tocan en este pulso. Al acabar, la primera de la cola es un «pulso» por jugar, o no queda ninguna.
func _ordenes() -> void:
	while not _cola.is_empty() and not session.is_over():
		var e: Array = _cola[0]
		if String(e[2].get("f", "")) == PULSO and int(e[2].get("n", 0)) > _tick():
			return
		_cola.pop_front()
		_hechas += 1
		_hacer(int(e[0]), e[2])


func _hacer(plaza: int, j: Dictionary) -> void:
	var who: String = owner_de(plaza)
	if who == "":
		return
	match String(j.get("f", "")):
		PULSO:
			pass
		PAUSA:
			_live().paused = bool(j.get("si", false))
			_pausa_auto = _live().paused and bool(j.get("sola", false))
			_pausa_pedida = false
			_silencio = 0.0
			if not _live().paused:
				for ausente in _ausentes():
					_perdonados[ausente] = true
			session.state_changed.emit()
		SUMA:
			var t: int = int(j.get("t", 0))
			_vistos[plaza] = maxi(int(_vistos.get(plaza, 0)), t)
			if _sumas.has(t) and int(_sumas[t]) != int(j.get("s", 0)) and not _roto:
				_roto = true
				RedGuardado.borrar_estado(partida.config.prefijo, partida.codigo)
				if not _reconstruyendo:
					aviso.emit("desincronizada", session.state.turn)
		RENDIRSE:
			if not session.state.eliminated.has(who):
				_aplicar(plaza, j, _hechas)
		_:
			if not session.state.eliminated.has(who):
				_live().apply_order(j, who)


# --- El reloj, que lleva una de las pantallas ---

## Le toca a la primera plaza conectada; si se queda callada, a la siguiente.
func _mandar() -> bool:
	if partida.cliente == null or not partida.cliente.esta_abierta() or partida.poniendose_al_dia():
		return false
	var puesto: int = 0
	for i in mini(partida.plaza, partida.conectados.size()):
		if bool(partida.conectados[i]):
			puesto += 1
	return _silencio >= RELEVO * puesto


func _llevar_reloj(delta: float) -> void:
	for plaza: int in _perdonados.keys():
		if bool(partida.conectados[plaza]) and int(_vistos.get(plaza, 0)) >= _limite - _margen():
			_perdonados.erase(plaza)
	if not _live().paused:
		_silencio += delta
	if not _mandar():
		_reloj = _limite
		return
	var faltan: Array = _ausentes().filter(func(p: int) -> bool: return not _perdonados.has(p))
	if not _pausa_pedida and (not faltan.is_empty() and not _live().paused or faltan.is_empty() and _pausa_auto):
		_pausa_pedida = true
		pausar(not faltan.is_empty(), true)
	if _live().paused or not faltan.is_empty():
		return
	if not _rezagados().is_empty():
		_esperando += delta
		if _esperando < PACIENCIA:
			return
		for plaza: int in _rezagados():
			_perdonados[plaza] = true
	_esperando = 0.0
	_reloj += minf(delta, 0.5) * float(session.data.rts["ticks_per_second"])
	_desde_pulso += delta
	if _desde_pulso * 1000.0 >= float(_net["pulse_ms"]) and int(_reloj) > _limite:
		_desde_pulso = 0.0
		_limite = int(_reloj)
		partida.enviar_jugada({"f": PULSO, "n": _limite})


## Personas que siguen jugando y no están conectadas.
func _ausentes() -> Array:
	return range(_bandos.size()).filter(func(p: int) -> bool:
		return not session.state.eliminated.has(_bandos[p]) and not bool(partida.conectados[p]))


## Conectados que se han quedado atrás: el reloj los espera.
func _rezagados() -> Array:
	return range(_bandos.size()).filter(func(p: int) -> bool:
		if session.state.eliminated.has(_bandos[p]) or not bool(partida.conectados[p]) or _perdonados.has(p):
			return false
		return _limite - (_tick() if p == partida.plaza else int(_vistos.get(p, 0))) > _margen())


func _margen() -> int:
	return int(_net["max_lag_ticks"]) + int(_net["report_ticks"])


# --- Línea de estado ---

func _actualizar_estado() -> void:
	var texto: String = _estado()
	if texto != _texto:
		_texto = texto
		estado_texto.emit(texto)


func refrescar_estado() -> void:
	_texto = "·"
	_actualizar_estado()


func _estado() -> String:
	if session.state == null or session.is_over():
		return ""
	if _reconstruyendo:
		return "Poniéndose al día… %d %%" % (_tick() * 100 / maxi(_limite, 1))
	if partida.cliente == null or not partida.cliente.esta_abierta():
		return "Sin conexión, reintentando…"
	if _live().paused:
		var fuera: Array = _nombres_de(_ausentes())
		return "En pausa" if fuera.is_empty() else "En pausa: %s sin conexión" % PartidaRed.enumerar(fuera)
	var lentos: Array = _nombres_de(_rezagados().filter(func(p: int) -> bool: return p != partida.plaza))
	if not lentos.is_empty():
		return "Esperando a %s" % PartidaRed.enumerar(lentos)
	return "Ya no juegas; puedes mirar." if session.state.eliminated.has(session.me) else ""


func _nombres_de(plazas: Array) -> Array:
	return plazas.map(func(p: int) -> String: return String(partida.nombres[p]))
