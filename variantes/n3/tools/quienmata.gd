extends SceneTree
# de qué muere cada nivel, por tramo de 20 turnos: golpe de tropa / respuesta / edificio, y si a menos de 14 de su centro (casa) o fuera
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]).split("\n",false)[int(a[1])])
	var s := GameSession.new()
	s.new_match(int(g["seed"]), g["players"], String(g["map"]), 72)
	var inf: Dictionary = {}; var sum: Dictionary = {}
	var note := func() -> void:
		for u: Unit in s.state.units.values(): inf[u.id] = [u.owner, u.kind, u.pos]
	s.turn_resolved.connect(func(evs: Array) -> void:
		for ev: Dictionary in evs:
			if ev.get("type") == "attacked" and ev.has("victim_id") and inf.has(ev["victim_id"]) and int(ev.get("fell",0)) > 0:
				var v: Array = inf[ev["victim_id"]]
				var w: String = String(s.state.ai.get(v[0], "?"))
				var how: String = "respuesta" if ev.has("counter") else ("golpe" if ev.has("attacker_id") and inf.has(ev["attacker_id"]) else "edificio")
				var casa: bool = s.state.buildings.values().any(func(b: Building) -> bool: return b.owner == v[0] and b.kind == "town_center" and RivalAI._dist_to(b, v[2]) <= 14)
				var k: String = "%s %s %s %s" % [w, "civil" if not s.data.is_military(v[1]) else "tropa", "casa" if casa else "fuera", how]
				var t: int = s.state.turn / 30
				if not sum.has(k): sum[k] = [0,0,0,0,0,0]
				sum[k][mini(t,5)] += int(ev["fell"])
		note.call())
	while not s.is_over() and s.state.turn < int(g["turns"]):
		note.call(); s.end_turn()
	var ks: Array = sum.keys(); ks.sort()
	print("== ", g["map"], " ", g["players"].map(func(p): return p["ai"] + " " + p["civ"]), " ", s.state.turn, s.state.winner)
	for k in ks: print("   %-32s %s" % [k, sum[k]])
	quit()
