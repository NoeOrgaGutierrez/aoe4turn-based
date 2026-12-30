extends SceneTree
## dist.gd lista nº turnos nivel : por recurso, lo que saca un grupo por turno y a cuánto tiene el depósito
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var game: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]).split("\n", false)[int(a[1])])
	var s := GameSession.new()
	s.new_match(int(game["seed"]), game["players"], String(game["map"]), 72, {})
	var n: Dictionary = {}
	var d: Dictionary = {}
	var prev: Dictionary = {}
	while not s.is_over() and s.state.turn < int(a[2]):
		s.end_turn()
		for u: Unit in s.state.units.values():
			if u.kind != "villager" or u.dead or u.owner != "player": continue
			var t: String = WorkSplit.work_of(u)
			if t == "food" and u.order.type == Order.TYPE_FARM: t = "granja"
			if u.order != null and u.order.is_active() and u.order.type == Order.TYPE_BUILD: t = "obra"
			if t == "": t = "otro"
			n[t] = int(n.get(t, 0)) + 1
			if s.state.resources.has(u.order.target_resource_id if u.order != null else -1) and t in ["food", "wood", "gold", "stone"]:
				var p: Vector2i = s.state.resources[u.order.target_resource_id].pos
				var best: int = 999
				for b: Building in s.state.buildings.values():
					if b.owner == u.owner and b.complete and not b.is_ruined() and s.state.mods_of(u.owner, s.data).accepts_type(b.kind, t): best = mini(best, RivalAI._dist_to(b, p))
				if not d.has(t): d[t] = []
				d[t].append(best)
		if s.state.turn % 20 == 0:
			var now: Dictionary = s.state.stats["player"]["gathered"].duplicate()
			var o: String = ""
			for t in n:
				var k: String = "" if not d.has(t) else " d%.1f" % (d[t].reduce(func(x: int, y: int) -> int: return x + y, 0) / float(d[t].size()))
				o += "%s %.1fg%s  " % [t, n[t] / 20.0, k]
			var got: String = ""
			for t in now: got += "%s %d (%.0f/g·t)  " % [t, int(now[t]) - int(prev.get(t, 0)), (int(now[t]) - int(prev.get(t, 0))) / float(maxi(int(n.get(t, 0)) + (int(n.get("granja", 0)) if t == "food" else 0), 1))]
			print("D ", s.state.civ_of("player").left(5), " ", s.state.turn, " ", o, " | ", got)
			prev = now; n = {}; d = {}
	quit()
