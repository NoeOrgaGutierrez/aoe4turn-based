extends SceneTree
## Amigo de mentira para probar el multijugador (#230) jugando: crea una sala contra un servidor de verdad, escribe su
## código en `user://amigo_bot.txt` (y lo imprime) y juega solo como lo haría la IA, dando una orden cada medio segundo (`BOT_RITMO=N`
## la cambia). Si recibe un código (y un nombre) como argumentos, se une a esa sala en vez de crearla. Sale al acabar la partida.
##   AOE_SERVIDOR=ws://127.0.0.1:8787 godot --headless --script tools/red/amigo_bot.gd -- [CODIGO [NOMBRE]]
## Con BOT_ESPERA=N tarda N segundos más en terminar cada turno, para probar lo que se ve mientras se le espera.
## Con BOT_RTS=1 la sala que crea es en tiempo real (y si se une a una que lo sea, también juega).
## Con BOT_ALIADO=easy|normal|hard la sala que crea es de los dos juntos contra una máquina de esa dificultad.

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
	_p.fallo.connect(func(t: String) -> void: print("bot: ", t))
	_p.sala_recibida.connect(_on_sala)
	_p.amigo_entra.connect(func(n: String) -> void:
		print("bot: entra ", n)
		if _p.plaza == 0 and not _p.nombres.has(null):
			_p.empezar_ya()
		_on_sala(_p.sala))
	_p.empieza.connect(func() -> void: _on_sala(_p.sala))
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		var mesa: Array = [{"ai": "", "civ": "", "color": "", "team": 1}, {"ai": "", "civ": "", "color": "", "team": 2}]
		if OS.get_environment("BOT_ALIADO") != "":
			mesa[1]["team"] = 1
			mesa.append({"ai": OS.get_environment("BOT_ALIADO"), "civ": "", "color": "", "team": 2})
		_p.crear("Bot", 777, mesa, "llanura", 48, {"start_age": 2, "resources": "high"}.merged(
			{"mode": "rts"} if OS.get_environment("BOT_RTS") != "" else {}))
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
	var vivo: bool = String(sala.get("mesa", {}).get("opciones", {}).get("mode", "")) == "rts"
	_s = RtsSession.new() if vivo else GameSession.new()
	_j = JuegoRts.new(_s, _p) if vivo else JuegoRed.new(_s, _p)
	root.add_child(_j)
	_j.turno_cambiado.connect(func() -> void: _jugar.call_deferred())
	_s.game_over.connect(func(w: String) -> void:
		print("bot: fin, gana ", w)
		quit())
	_j.empezar(sala)
	if vivo:
		_j.aviso.connect(func(tipo: String, turno: int) -> void: print("bot: aviso ", tipo, " ", turno))
		_jugar_vivo()
		return
	_s.hold_resolution = false
	_j._al_dia()
	_jugar()


## En tiempo real: cada 2 s manda a los aldeanos parados a lo más cercano, encarga otro grupo y dice por dónde va.
func _jugar_vivo() -> void:
	while not _s.is_over():
		await create_timer(2.0).timeout
		var town: Building = null
		for b: Building in _s.state.buildings.values():
			if b.owner == _s.me and b.kind == "town_center":
				town = b
		if town != null and town.queue.size() < 2:
			_s.queue_unit(town.id, "villager")
		var tipo: int = 0
		for u: Unit in _s.state.units.values():
			if u.owner != _s.me or u.kind != "villager" or not u.is_idle():
				continue
			var cerca: Array = _s.state.resources.values().filter(func(r: ResourceNode) -> bool: return r.type == ["food", "wood"][tipo % 2])
			tipo += 1
			cerca.sort_custom(func(a: ResourceNode, b: ResourceNode) -> bool: return (a.pos - u.pos).length_squared() < (b.pos - u.pos).length_squared())
			if not cerca.is_empty():
				_s.order_gather([u.id] as Array[int], cerca[0].id)
		print("bot: pulso %d, suma %d, %s" % [_s.state.rts.tick, _s.state.rts.checksum(_s.state), _j._estado()])


var _turno_hecho: int = 0


func _jugar() -> void:
	if _s.is_over() or not _s.my_turn() or _turno_hecho == _s.state.turn:
		return
	_turno_hecho = _s.state.turn
	var ritmo: float = float(OS.get_environment("BOT_RITMO")) if OS.get_environment("BOT_RITMO") != "" else 0.5
	for o: Array in ordenes_de_la_ia(_s):
		if not _s.my_turn():
			break
		var log := OrderLog.new()
		log.add(o[0], o[1])
		log.apply(_s, _s.me)
		await create_timer(ritmo).timeout
	var espera: float = float(OS.get_environment("BOT_ESPERA"))
	if espera > 0.0:
		await create_timer(espera).timeout
	print("bot: termina el turno ", _s.state.turn)
	_j.terminar_turno()


## Lo que haría la IA por `s.me`, `[función, argumentos]`. La IA apunta cosas en el estado, así que juega sobre una copia.
static func ordenes_de_la_ia(s: GameSession) -> Array:
	var copia := GameSession.new()
	copia.load_game(GameState.from_dict(s.state.to_dict(), s.data))
	copia.me = s.me
	copia.net = true
	copia.moving = s.moving.duplicate()
	var out: Array = []
	copia.ordered.connect(func(f: String, a: Array) -> void: out.append([f, a.duplicate(true)]))
	RivalAI.play(copia, s.me)
	# A sus aldeanos la IA les reparte el trabajo sin órdenes: aquí, los que siguen parados van a por lo más cercano, por turnos.
	var tipos: Array = ["food", "wood", "food", "gold"]
	for u: Unit in copia.state.units.values():
		if u.owner != s.me or not s.data.can_work(u.kind) or not u.is_idle():
			continue
		var cerca: Array = copia.state.resources.values().filter(func(r: ResourceNode) -> bool:
			return r.type == tipos[u.id % 4] and copia.state.vision_of(s.me).knows_resource(r.id))
		cerca.sort_custom(func(a: ResourceNode, b: ResourceNode) -> bool: return a.pos.distance_squared_to(u.pos) < b.pos.distance_squared_to(u.pos))
		if not cerca.is_empty():
			copia.order_gather([u.id] as Array[int], (cerca[0] as ResourceNode).id)
	return out
