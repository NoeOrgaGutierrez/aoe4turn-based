extends SceneTree
## Partidas entre máquinas de 2 a 8 jugadores para medir la IA y sus dificultades (docs/diseño/ia.md). Uso:
##   godot --headless --script tools/equilibrio/ias.gd -- partidas.jsonl salida.jsonl
## Cada línea de `partidas.jsonl`: {"seed": 1, "map": "continental", "turns": 160, "players": [{"civ": "rus", "ai": "normal", "team": 1}, ...]}.
## Un jugador con "ai" vacío es una persona que no hace nada.


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: FileAccess = FileAccess.open(args[1], FileAccess.WRITE)
	for line in FileAccess.get_file_as_string(args[0]).split("\n", false):
		out.store_line(JSON.stringify(_play(JSON.parse_string(line))))
		out.flush()
	quit()


func _play(game: Dictionary) -> Dictionary:
	var t0: int = Time.get_ticks_msec()
	var s: GameSession = GameSession.new()
	s.new_match(int(game["seed"]), game["players"], String(game.get("map", "continental")), int(game.get("size", 72)), game.get("options", {}))
	var ages: Dictionary = {} # bando -> turno en que llega a cada edad desde la 2
	var trace: Array = []
	var techs: Dictionary = {} # bando -> {mejora: turno}
	var fell: Dictionary = {} # bando -> turno en que cae
	for who in s.state.players:
		ages[who] = []
		techs[who] = {}
	while not s.is_over() and s.state.turn < int(game["turns"]):
		s.end_turn()
		for who in s.state.players:
			if s.state.age_of(who) > ages[who].size() + 1:
				ages[who].append(s.state.turn)
			for t: String in s.state.techs_of(who):
				if not techs[who].has(t):
					techs[who][t] = s.state.turn
			if not fell.has(who) and not s.state.active_players().has(who):
				fell[who] = s.state.turn
		if s.state.turn % 10 == 0:
			trace.append([s.state.turn, s.state.players.map(func(w: String) -> Array: return _look(s, w))])
	return {"game": game, "winner": s.state.winner, "turn": s.state.turn, "ages": ages.values(), "techs": techs.values(), "gathered": s.state.players.map(func(w: String) -> Dictionary: return s.state.stats[w]["gathered"]), "fell": s.state.players.map(func(w: String) -> int: return int(fell.get(w, 0))),
		"trace": trace, "ms": Time.get_ticks_msec() - t0}


## Foto de un bando: [edad, aldeanos, tropas, [comida, madera, oro, piedra], edificios por tipo, recogido, reparto de aldeanos, amenazas cerca].
func _look(s: GameSession, who: String) -> Array:
	var villagers: int = 0
	var troops: int = 0
	for u: Unit in s.state.units.values():
		if u.owner == who and u.kind == "villager":
			villagers += u.men()
		elif u.owner == who and s.data.is_military(u.kind):
			troops += u.men()
	var kinds: Dictionary = {}
	for b: Building in s.state.buildings.values():
		if b.owner == who and not b.is_ruined():
			var k: String = b.kind if b.complete else b.kind + "*"
			kinds[k] = int(kinds.get(k, 0)) + 1
	var got: int = 0
	for n: Variant in s.state.stats[who]["gathered"].values():
		got += int(n)
	return [s.state.age_of(who), villagers, troops, ["food", "wood", "gold", "stone"].map(func(t: String) -> int: return int(s.state.stocks_of(who).get(t, 0))),
		kinds, got, s.state.work_split.get(who, {}), int(s.state.stats[who]["lost"])]
