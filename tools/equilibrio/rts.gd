extends SceneTree
## Partidas en tiempo real entre máquinas, sin pantalla, para medir la IA, lo que duran y lo que tardan (docs/diseño/tiempo_real.md). Uso:
##   godot --headless --script tools/equilibrio/rts.gd -- semilla minutos nivel1 nivel2 [nivel3...] [traza] [nivel.regla=valor...]
## `traza` cuenta la partida minuto a minuto y los pulsos lentos; `devil.attack_pct=140` prueba otro valor de `ai.json` solo en tiempo real.


func _init() -> void:
	var args: Array = Array(OS.get_cmdline_user_args())
	var trace: bool = args.has("traza")
	args.erase("traza")
	var changes: Array = args.filter(func(a: String) -> bool: return a.contains("="))
	args = args.filter(func(a: String) -> bool: return not a.contains("="))
	var s := RtsSession.new()
	s.new_match(int(args[0]), args.slice(2).map(func(ai: String) -> Dictionary: return {"ai": ai}))
	for c: String in changes:
		var level: Dictionary = s.data.rts["ai"][c.get_slice(".", 0)]
		var key: String = c.get_slice(".", 1).get_slice("=", 0)
		(level if level.has(key) else level.get_or_add("set", {}))[key] = int(c.get_slice("=", 1))
	var most: int = int(float(args[1]) * 600.0)
	var worst: int = 0
	var slow: int = 0
	var t0: int = Time.get_ticks_msec()
	var ages: Array = s.state.players.map(func(_w: String) -> Array: return [])
	while not s.is_over() and s.state.rts.tick < most:
		var t: int = Time.get_ticks_usec()
		s.step()
		t = Time.get_ticks_usec() - t
		worst = maxi(worst, t)
		slow += 1 if t > 16000 else 0
		if trace and t > 100000:
			print("lento ", s.state.rts.tick, " fase ", s.state.rts.tick % s.state.rts.turn_ticks(), " ", t / 1000, " ms")
		for i in s.state.players.size():
			if s.state.age_of(s.state.players[i]) > ages[i].size() + 1:
				ages[i].append("%.1f" % (s.state.rts.tick / 600.0))
		if trace and s.state.rts.tick % 1200 == 0:
			print("min ", s.state.rts.tick / 600, " ", s.state.players.map(func(w: String) -> Array: return _look(s, w)))
	var ticks: int = s.state.rts.tick
	print(JSON.stringify({"seed": int(args[0]), "ai": args.slice(2), "changes": changes, "winner": s.state.winner, "min": ticks / 600.0, "ages": ages,
		"ms_tick": float(Time.get_ticks_msec() - t0) / ticks, "worst_ms": worst / 1000.0, "slow": slow, "units": s.state.units.size(),
		"end": s.state.players.map(func(w: String) -> Array: return _look(s, w))}))
	quit()


## [era, aldeanos, tropas, reservas, edificios, bajas].
func _look(s: RtsSession, who: String) -> Array:
	var men: Array = [0, 0]
	for u: Unit in s.state.units.values():
		if u.owner == who:
			men[0 if s.data.can_work(u.kind) else 1] += u.men()
	var b: int = s.state.buildings.values().filter(func(x: Building) -> bool: return x.owner == who and x.complete and not x.is_ruined()).size()
	return [s.state.age_of(who), men[0], men[1], s.state.stocks_of(who).values(), b, s.state.stats[who]["lost"]]
