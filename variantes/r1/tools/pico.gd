extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]).split("\n",false)[int(a[1])])
	var s := GameSession.new()
	s.new_match(int(g["seed"]), g["players"], String(g["map"]), 72)
	var l: Array = []
	while not s.is_over() and s.state.turn < 130:
		var t := Time.get_ticks_msec(); s.end_turn(); l.append(Time.get_ticks_msec() - t)
	l.sort()
	print("PICO ", g["players"].map(func(p): return p["ai"]), " media ", l.reduce(func(x, y): return x + y) / l.size(), " p90 ", l[l.size() * 9 / 10], " max ", l[-1])
	quit()
