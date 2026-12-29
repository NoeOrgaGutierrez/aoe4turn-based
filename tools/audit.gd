extends SceneTree
## Partidas entre máquinas para medir el ritmo (docs/diseño/turnos.md): godot --headless --script tools/audit.gd -- lista.txt salida.jsonl
# lista: semilla civ1 civ2 mapa nivel ritmo turnos
var kills: Array = []
var hits: Dictionary = {}
var turn_now: int = 0
func _ev(evs: Array[Dictionary]) -> void:
	for e in evs:
		var t: String = String(e.get("type", ""))
		if t == "killed" or t == "died": kills.append(turn_now)
		elif t == "attacked": hits[turn_now] = int(hits.get(turn_now, 0)) + 1
func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var out: FileAccess = FileAccess.open(a[1], FileAccess.WRITE)
	for line in FileAccess.get_file_as_string(a[0]).split("\n", false):
		var p: PackedStringArray = line.split(" ", false)
		kills = []; hits = {}
		var s: GameSession = GameSession.new()
		s.turn_resolved.connect(_ev)
		s.new_match(int(p[0]), [{"civ": p[1], "ai": p[4]}, {"civ": p[2], "ai": p[4]}], p[3], 72, {"pace": p[5]})
		var tr: Array = []
		var tcs: Array = []
		var prev: Dictionary = {}
		var dist: int = 0
		var pos: Array = []
		for b: Building in s.state.buildings.values(): pos.append(b.origin)
		if pos.size() >= 2: dist = maxi(absi(pos[0].x - pos[1].x), absi(pos[0].y - pos[1].y))
		while not s.is_over() and s.state.turn < int(p[6]):
			turn_now = s.state.turn
			s.end_turn()
			for b: Building in s.state.buildings.values():
				if b.kind != "town_center": continue
				var up: bool = b.complete and not b.is_ruined()
				if prev.has(b.id) and prev[b.id] != up: tcs.append([s.state.turn, b.owner, "cae" if not up else "vuelve"])
				prev[b.id] = up
			if s.state.turn % 20 == 0:
				var row: Array = [s.state.turn]
				for who in s.state.players:
					var c: Dictionary = {}
					for u: Unit in s.state.units.values():
						if u.owner == who: c[u.kind] = int(c.get(u.kind, 0)) + u.men()
					var posts := WorkPosts.new(s.state, s.data, who)
					row.append([s.state.age_of(who), c, {"idle": WorkSplit.villagers(s.state, who).filter(func(u: Unit) -> bool: return u.is_idle()).size(),
						"goals": s.state.work_split.get(who, {}).values(), "posts": [posts.total("wood"), posts.total("gold"), posts.total("stone")],
						"stocks": s.state.stocks_of(who).values(), "rares": Rares.held_kinds(s.state, who).size()}])
				tr.append(row)
		out.store_line(JSON.stringify({"l": line, "win": s.state.winner, "why": ("rinde" if s.state.players.any(func(o: String) -> bool: return TurnResolver.resigns(s.state, o)) else ("capital" if s.state.players.any(func(o: String) -> bool: return s.state.capital_lost.has(o)) else "")), "turn": s.state.turn, "dist": dist, "kills": kills, "hits": hits, "tcs": tcs, "tr": tr}))
		out.flush()
	quit()
