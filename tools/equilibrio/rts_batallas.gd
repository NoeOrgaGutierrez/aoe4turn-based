extends SceneTree
## Batallas en tiempo real entre dos niveles de máquina, con las mismas tropas y los bandos cambiados, sin economía: mide cómo dirigen la pelea.
##   godot --headless --script tools/equilibrio/rts_batallas.gd -- devil hard 12 [nivel.regla=valor...]
## Saca la parte de la vida que le queda a cada nivel, y las ganadas por el primero.

const TROPAS := [["spearman", "spearman", "archer", "archer"], ["spearman", "archer", "archer", "archer"], ["spearman", "horseman", "horseman", "archer"]]


func _init() -> void:
	var args: Array = Array(OS.get_cmdline_user_args())
	var left: Dictionary = {args[0]: 0.0, args[1]: 0.0}
	var wins: int = 0
	var games: int = 0
	for n in int(args[2]):
		for turned in 2:
			var levels: Array = [args[turned], args[1 - turned]]
			var s := RtsSession.new()
			s.new_match(100 + n, levels.map(func(l: String) -> Dictionary: return {"ai": l}), "llanura", 0, {"start_age": 3})
			for c: String in args.slice(3):
				var level: Dictionary = s.data.rts["ai"][c.get_slice(".", 0)]
				var key: String = c.get_slice(".", 1).get_slice("=", 0)
				(level if level.has(key) else level.get_or_add("set", {}))[key] = int(c.get_slice("=", 1))
			var mid := Vector2i(s.state.map.width / 2, s.state.map.height / 2)
			var hp: Array = [0, 0]
			for i in 12:
				for side in 2:
					var kind: String = TROPAS[n % TROPAS.size()][i % 4]
					var at: Vector2i = Pathfinder.nearest_with_room(s.state.map, mid + Vector2i(i - 6, -4 if side == 0 else 4),
							s.state.units.values().reduce(func(o: Dictionary, u: Unit) -> Dictionary:
								o[u.pos] = 1
								return o, {}), s.state.players[side])
					var u := Unit.create(s.state.new_id(), kind, at, s.data)
					u.owner = s.state.players[side]
					s.state.units[u.id] = u
					hp[side] += u.hp
			for level: Dictionary in s.data.rts["ai"].values():
				level["think_ticks"] = 1000000 # sin retiradas ni oleadas: solo cómo pelean
			s.step()
			for side in 2:
				s.order_advance(Array(s.state.units.values().filter(func(u: Unit) -> bool:
					return u.owner == s.state.players[side] and hp[side] > 0 and u.id > s.state.next_id - 25).map(func(u: Unit) -> int: return u.id),
					TYPE_INT, "", null) as Array[int], mid + Vector2i(0, 5 if side == 0 else -5), s.state.players[side])
			var own: Array = s.state.units.keys().slice(-24)
			for t in 400:
				s.step()
			var now: Array = [0, 0]
			for id: int in own:
				if s.state.units.has(id):
					var u: Unit = s.state.units[id]
					now[s.state.players.find(u.owner)] += u.hp
			games += 1
			left[levels[0]] += float(now[0]) / hp[0]
			left[levels[1]] += float(now[1]) / hp[1]
			var mine: int = levels.find(args[0])
			wins += 1 if float(now[mine]) / hp[mine] > float(now[1 - mine]) / hp[1 - mine] else 0
	print("%s: gana %d de %d; vida que queda %s; cambios %s" % [args[0], wins, games, left, args.slice(3)])
	quit()
