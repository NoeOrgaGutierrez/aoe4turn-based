extends SceneTree
## Partidas entre máquinas sin pantalla para medir las civilizaciones. Uso (ver docs/diseño/equilibrio.md):
##   godot --headless --script tools/equilibrio/torneo.gd -- partidas=lista.txt salida=res.jsonl [turnos=220] [nivel=normal]
## `lista.txt`: una partida por línea, «semilla civ1 civ2 [mapa [nivel]]». Cada una da una línea JSON en `salida`.


func _init() -> void:
	var args: Dictionary = {"turnos": "220", "nivel": "normal", "partidas": "", "salida": "torneo.jsonl"}
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var out: FileAccess = FileAccess.open(String(args["salida"]), FileAccess.WRITE)
	for line in FileAccess.get_file_as_string(String(args["partidas"])).split("\n", false):
		var p: PackedStringArray = line.strip_edges().split(" ", false)
		if p.size() < 3:
			continue
		out.store_line(JSON.stringify(_play(int(p[0]), [p[1], p[2]], p[3] if p.size() > 3 else "", int(args["turnos"]), p[4] if p.size() > 4 else String(args["nivel"]))))
		out.flush()
	quit()


func _play(seed_value: int, civs: Array, map_type: String, max_turns: int, level: String) -> Dictionary:
	var t0: int = Time.get_ticks_msec()
	var s: GameSession = GameSession.new()
	s.new_match(seed_value, civs.map(func(c: String) -> Dictionary: return {"civ": c, "ai": level}), map_type, 72)
	var trace: Array = []
	while not s.is_over() and s.state.turn < max_turns:
		s.end_turn()
		if s.state.turn % 20 == 0:
			trace.append([s.state.turn, _look(s, s.state.players[0]), _look(s, s.state.players[1])])
	return {"seed": seed_value, "civs": civs, "map": map_type, "level": level, "winner": s.state.winner, "turn": s.state.turn, "trace": trace,
		"end": [_look(s, s.state.players[0]), _look(s, s.state.players[1])], "ms": Time.get_ticks_msec() - t0}


## Foto de un bando: [edad, aldeanos (personas, no grupos), tropas (hombres en pie, no escuadras), coste de las tropas, recursos guardados, edificios,
## recogido en total, tropas y aldeanos hechos, perdidos].
func _look(s: GameSession, who: String) -> Array:
	var villagers: int = 0
	var troops: int = 0
	var worth: int = 0
	for u: Unit in s.state.units.values():
		if u.owner != who:
			continue
		if u.kind == "villager":
			villagers += u.figures()
		elif bool(s.data.units[u.kind].get("military", false)):
			troops += u.figures()
			for n: Variant in (s.data.units[u.kind]["cost"] as Dictionary).values():
				worth += int(n) * u.figures()
	var stock: int = 0
	for n: Variant in s.state.stocks_of(who).values():
		stock += int(n)
	var got: int = 0
	for n: Variant in s.state.stats[who]["gathered"].values():
		got += int(n)
	var buildings: int = 0
	for b: Building in s.state.buildings.values():
		if b.owner == who:
			buildings += 1
	return [int(s.state.age_of(who)), villagers, troops, worth, stock, buildings, got,
		int(s.state.stats[who]["produced"]), int(s.state.stats[who]["lost"])]
