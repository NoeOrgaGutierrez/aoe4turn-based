extends SceneTree
func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var s: GameSession = GameSession.new()
	s.new_match(int(a[0]), [{"civ": a[1], "ai": a[4]}, {"civ": a[2], "ai": a[4]}], a[3], 72, {})
	while not s.is_over() and s.state.turn < int(a[5]):
		s.end_turn()
		if s.state.turn % 20 != 0: continue
		for who in s.state.players:
			var ai: RivalAI = RivalAI.new()
			ai._s = s; ai._state = s.state; ai._data = s.data; ai.who = who; ai._vision = s.state.vision_of(who)
			var tcs: Array = ai._own_buildings("town_center")
			if tcs.is_empty(): continue
			ai._tc = tcs[0]
			var m: Dictionary = ai._mem()
			var sol: Array[Unit] = ai._soldiers()
			var wave: int = (m.get("wave_ids", []) as Array).size()
			print(s.state.turn, " ", s.state.civ_of(who).left(4), " tropas ", Squads.men(sol), " fit ", Squads.men(RivalAIGuerra._fit(ai, sol)), " meta ", ai._army_goal(), " oleada ", m.get("wave_active", false), "/", wave, " n", m.get("wave_number", 0), " fin ", m.get("wave_end", 0), " reliquia ", RivalAICivs.relic_target(ai), " amenazas ", ai._threats().size(), " fuerza ", RivalAIGuerra.ratio(ai, sol, RivalAIGuerra._remembered_army(ai)), " centros ", tcs.map(func(b: Building) -> int: return b.hp), " centro tropas ", (RivalAIGuerra._center(sol) if not sol.is_empty() else null), " enemigo ", ai._enemy_start(), " rel ", s.state.relics)
	quit()
