extends SceneTree
## Amigo de mentira para probar el multijugador (#230) jugando: crea una sala contra un servidor de verdad, escribe su
## código en `user://amigo_bot.txt` (y lo imprime) y juega solo: cada turno manda a su explorador a explorar y termina
## enseguida. Si recibe un código (y un nombre) como argumentos, se une a esa sala en vez de crearla. Sale al acabar la partida.
##   AOE_SERVIDOR=ws://127.0.0.1:8787 godot --headless --script tools/red/amigo_bot.gd -- [CODIGO [NOMBRE]]
## Con BOT_ESPERA=N tarda N segundos en terminar cada turno, para probar lo que se ve mientras se le espera.

var _p: PartidaRed
var _s: GameSession
var _j: JuegoRed
var _jugando: bool = false


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	RedGuardado.archivo = "user://amigo_bot.cfg"
	RedGuardado.carpeta = "user://amigo_bot"
	_p = PartidaRed.new()
	root.add_child(_p)
	_s = GameSession.new()
	_j = JuegoRed.new(_s, _p)
	root.add_child(_j)
	_p.fallo.connect(func(t: String) -> void: print("bot: ", t))
	_p.sala_recibida.connect(_on_sala)
	_p.amigo_entra.connect(func(n: String) -> void:
		print("bot: entra ", n)
		_on_sala(_p.sala))
	_p.empieza.connect(func() -> void: _on_sala(_p.sala))
	_s.turn_started.connect(func(_t: int) -> void: _jugar.call_deferred())
	_s.game_over.connect(func(w: String) -> void:
		print("bot: fin, gana ", w)
		quit())
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		_p.crear("Bot", 777)
	else:
		_p.unirse(args[0], args[1] if args.size() > 1 else "Bot")


func _on_sala(sala: Dictionary) -> void:
	if _jugando:
		return
	print("bot: sala ", sala.get("codigo"))
	var f := FileAccess.open("user://amigo_bot.txt", FileAccess.WRITE)
	f.store_string(String(sala.get("codigo", "")))
	f.close()
	if _p.completa():
		_empezar(sala)


func _empezar(sala: Dictionary) -> void:
	_jugando = true
	_j.empezar(sala)
	_s.hold_resolution = false
	_jugar()


func _jugar() -> void:
	if _s.is_over() or _s.is_resolving:
		return
	for u: Unit in _s.state.units.values():
		if u.owner == _s.me and u.kind == "scout" and (u.order == null or not u.order.is_active()):
			_s.order_explore([u.id] as Array[int])
	var espera: float = float(OS.get_environment("BOT_ESPERA"))
	if espera > 0.0:
		await create_timer(espera).timeout
	print("bot: termina el turno ", _s.state.turn)
	_j.terminar_turno()
