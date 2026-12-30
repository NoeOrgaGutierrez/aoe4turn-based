extends SceneTree
## Prueba de punta a punta del multijugador (#230) contra un servidor de salas de verdad (p. ej. `wrangler dev` en
## server/): dos «navegadores» en el mismo proceso crean y se unen a una sala, juegan N rondas por bandos como la IA,
## uno se desconecta y vuelve a mitad, y se comprueba que los dos acaban con la misma suma de control.
##   AOE_SERVIDOR=ws://127.0.0.1:8787 godot --headless --script tools/red/prueba_red.gd -- [turnos]

const Bot := preload("res://tools/red/amigo_bot.gd")

var _fallos: int = 0


func _init() -> void:
	_run.call_deferred()


func _esperar(cond: Callable, segundos: float = 10.0) -> bool:
	var t: float = 0.0
	while not cond.call():
		await process_frame
		t += 1.0 / 60.0
		if t > segundos:
			return false
	return true


func _ok(c: bool, msg: String) -> void:
	print(("OK     " if c else "FALLO  ") + msg)
	if not c:
		_fallos += 1


func _navegador(nombre: String) -> Dictionary:
	var p := PartidaRed.new()
	p.name = nombre
	root.add_child(p)
	var s := GameSession.new()
	var j := JuegoRed.new(s, p)
	root.add_child(j)
	var d: Dictionary = {"p": p, "s": s, "j": j, "sala": {}, "entra": false}
	p.sala_recibida.connect(func(sala: Dictionary) -> void: d["sala"] = sala)
	p.amigo_entra.connect(func(_n: String) -> void: d["entra"] = true)
	p.fallo.connect(func(t: String) -> void: print("  fallo en %s: %s" % [nombre, t]))
	return d


func _empezar(d: Dictionary) -> void:
	(d["j"] as JuegoRed).empezar(d["sala"])
	(d["s"] as GameSession).hold_resolution = false
	(d["s"] as GameSession).state_changed.emit()


func _ordenes(s: GameSession) -> void:
	for o: Array in Bot.ordenes_de_la_ia(s):
		var log := OrderLog.new()
		log.add(o[0], o[1])
		log.apply(s, s.me)


func _run() -> void:
	var turnos: int = int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 6
	RedGuardado.archivo = "user://prueba_red.cfg"
	RedGuardado.carpeta = "user://prueba_red"
	var a: Dictionary = _navegador("Ana")
	var b: Dictionary = _navegador("Luis")
	_ok((a["p"] as PartidaRed).disponible(), "hay servidor configurado (%s)" % (a["p"] as PartidaRed).config.servidor)
	(a["p"] as PartidaRed).crear("Ana", 4242, [{"ai": "", "civ": "francia", "color": ""}, {"ai": "", "civ": "", "color": ""},
		{"ai": "easy", "civ": "", "color": ""}], "llanura", 48,
		{"resources": "high", "pace": "fast", "start_age": 2, "end_age": 3})
	_ok(await _esperar(func() -> bool: return not (a["sala"] as Dictionary).is_empty()), "Ana crea la sala")
	var codigo: String = (a["p"] as PartidaRed).codigo
	print("  código: ", codigo)
	(b["p"] as PartidaRed).unirse(codigo.to_lower(), "Luis", "rus")
	_ok(await _esperar(func() -> bool: return not (b["sala"] as Dictionary).is_empty() and a["entra"]), "Luis se une y Ana se entera")
	a["sala"] = (a["p"] as PartidaRed).sala
	_ok(a["sala"]["civs"] == ["francia", "rus"] and b["sala"]["civs"] == ["francia", "rus"], "cada uno con su civilización")
	(a["p"] as PartidaRed).empezar_ya()
	_ok(await _esperar(func() -> bool: return (a["p"] as PartidaRed).completa() and (b["p"] as PartidaRed).completa()), "Ana da la salida")
	_empezar(a)
	_empezar(b)
	var sa: GameSession = a["s"]
	var sb: GameSession = b["s"]
	_ok(sa.me == "player" and sb.me == "rival", "Ana es el jugador 1 y Luis el 2")
	_ok(sa.checksum() == sb.checksum(), "mismo mapa en los dos")
	_ok(sa.state.options.size() == 4 and sa.state.options == sb.state.options and sb.data.last_age() == 3, "las opciones que eligió Ana valen para los dos")
	for t in range(1, turnos + 1):
		_ok(sa.my_turn() and not sb.my_turn(), "ronda %d: empieza Ana" % t)
		_ordenes(sa)
		_ordenes(sb) # fuera de su turno: lo de la base cuenta ya y lo de las tropas se guarda
		_ok(await _esperar(func() -> bool: return _iguales(a, b)), "ronda %d: cada uno ve ya lo que hace el otro" % t)
		if t == 3:
			# Luis cierra el navegador a mitad y vuelve con su ficha en otro.
			var ficha: String = (b["p"] as PartidaRed).ficha
			(b["p"] as PartidaRed).salir()
			(b["j"] as JuegoRed).queue_free()
			(b["p"] as PartidaRed).queue_free()
			_ok(await _esperar(func() -> bool: return not bool((a["p"] as PartidaRed).conectados[1])), "Ana ve que Luis se ha ido")
			b = _navegador("Luis2")
			var b2: Dictionary = b
			(b["p"] as PartidaRed).sala_recibida.connect(func(_d: Dictionary) -> void: _empezar(b2))
			(b["p"] as PartidaRed).volver(codigo, ficha)
			_ok(await _esperar(func() -> bool: return (b2["s"] as GameSession).state != null and _iguales(a, b2)), "Luis vuelve con su ficha y lo encuentra igual")
			sb = b["s"]
			sb.hold_resolution = false
		(a["j"] as JuegoRed).terminar_turno()
		_ok(await _esperar(func() -> bool: return sb.my_turn() and not sa.my_turn() and not sa.is_resolving), "ronda %d: le toca a Luis" % t)
		_ordenes(sb)
		(b["j"] as JuegoRed).terminar_turno()
		_ok(await _esperar(func() -> bool: return sa.state.turn == t + 1 and sb.state.turn == t + 1 and _iguales(a, b)),
			"ronda %d resuelta igual en los dos (%s)" % [t, sa.checksum().substr(0, 8)])
	(b["j"] as JuegoRed).rendirse()
	_ok(await _esperar(func() -> bool: return sa.state.eliminated == ["rival"] and _iguales(a, b)), "Ana ve que Luis se rinde")
	(a["j"] as JuegoRed).terminar_turno()
	_ok(await _esperar(func() -> bool: return sa.state.turn == turnos + 2 and _iguales(a, b)), "Ana sigue sin él contra la máquina; Luis, que mira, ve lo mismo")
	(a["j"] as JuegoRed).rendirse()
	_ok(await _esperar(func() -> bool: return sa.is_over() and sb.is_over()), "Ana también se rinde: los dos ven el final")
	print("Prueba de red: %s" % ("BIEN" if _fallos == 0 else "%d fallos" % _fallos))
	quit(1 if _fallos > 0 else 0)


## ¿Les han llegado las mismas jugadas y ven lo mismo?
func _iguales(a: Dictionary, b: Dictionary) -> bool:
	return (a["p"] as PartidaRed).recibidas == (b["p"] as PartidaRed).recibidas and (a["p"] as PartidaRed)._sin_confirmar.is_empty() \
		and (b["p"] as PartidaRed)._sin_confirmar.is_empty() and (a["s"] as GameSession).checksum() == (b["s"] as GameSession).checksum()
