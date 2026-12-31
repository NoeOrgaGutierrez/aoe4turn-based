class_name Score
extends RefCounted
## Puntuación de cada jugador: economía, ejército e imperio. Solo informa: no decide quién gana. Pesos en `score` de
## `data/game_config.json`.

const PARTS: Array[String] = ["economy", "army", "empire"]


## `{economy, army, empire, total}` de `who`.
static func of(state: GameState, data: GameData, who: String) -> Dictionary:
	var w: Dictionary = data.config["score"]
	var stats: Dictionary = state.stats.get(who, GameState.new_stats())
	var troops: int = 0
	for u: Unit in state.units.values():
		if u.owner == who and not u.dead and data.is_military(u.kind):
			troops += _sum(data.unit_cost(u.kind))
	var built: int = 0
	for b: Building in state.buildings.values():
		if b.owner == who and b.complete and not b.is_ruined():
			built += _sum(data.buildings[b.kind].get("cost", {}))
	for id: String in state.techs_of(who):
		built += _sum(data.tech_cost(id))
	var out: Dictionary = {
		"economy": _sum(stats["gathered"]) / int(w["per_resources"]),
		"army": troops / int(w["per_resources"]) + int(stats["killed"]) * int(w["per_kill"]),
		"empire": built / int(w["per_resources"]) + (state.age_of(who) - 1) * int(w["per_age"]),
	}
	out["total"] = int(out["economy"]) + int(out["army"]) + int(out["empire"])
	return out


static func _sum(amounts: Dictionary) -> int:
	var out: int = 0
	for t in amounts:
		out += int(amounts[t])
	return out
