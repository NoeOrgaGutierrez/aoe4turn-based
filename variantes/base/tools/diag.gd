extends SceneTree
func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var s: GameSession = GameSession.new()
	s.new_match(int(a[0]), [{"civ": a[1], "ai": a[4]}, {"civ": a[2], "ai": a[4]}], a[3], 72, {})
	var last: Dictionary = {}
	while not s.is_over() and s.state.turn < int(a[5]):
		s.end_turn()
		if s.state.turn % 15 != 0: continue
		for who in s.state.players:
			var g: Dictionary = s.state.stats[who]["gathered"]
			var sum: int = 0
			for v in g.values(): sum += int(v)
			var worth: int = 0
			var men: int = 0
			var vil: int = 0
			var idle: int = 0
			for u: Unit in s.state.units.values():
				if u.owner != who or u.dead: continue
				if u.kind == "villager":
					vil += u.figures()
					if u.is_idle(): idle += u.figures()
				elif s.data.is_military(u.kind):
					men += u.figures()
					for n in s.data.unit_cost(u.kind).values(): worth += int(n)
			var bs: Dictionary = {}
			for b: Building in s.state.buildings.values():
				if b.owner == who: bs[b.kind] = int(bs.get(b.kind, 0)) + 1
			print(s.state.turn, " ", who.left(3), " e", s.state.age_of(who), " ald ", vil, " paradas ", idle, " tropas ", men, " (", worth, ") recoge/t ", (sum - int(last.get(who, 0))) / 15, " reservas ", s.state.stocks_of(who).values(), " hechas/perd ", s.state.stats[who]["produced"], "/", s.state.stats[who]["lost"], " ", bs)
			last[who] = sum
	quit()
