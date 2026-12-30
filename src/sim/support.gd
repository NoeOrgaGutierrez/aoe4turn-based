class_name Support
extends RefCounted
## Apoyo (`docs/diseño/turnos_por_orden.md`): cuando atacan a una unidad, las tropas de su dueño y de sus aliados que se defienden y tienen
## al atacante a su alcance, sin moverse, le pegan también, con el `support_pct` de su golpe (`defend` de `data/game_config.json`) y una vez
## por ronda cada una. A quien tira de lejos no se le apoya: medido, un grupo de arqueros quietos no perdía con nadie. Va a la vez que el golpe y la respuesta, y no provoca otra.


## Golpes de apoyo a los ataques `hits`, contando con las respuestas `answers`: quien ya cae con ellas no gasta más.
static func plan(state: GameState, data: GameData, hits: Array[Dictionary], answers: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var left: Dictionary = {} # atacante -> vida que le quedará
	for h in answers:
		var a: Unit = h["unit"]
		left[a.id] = int(left.get(a.id, a.hp)) - int(h["damage"])
	for h in hits:
		if not h.has("unit") or h.has("splash"):
			continue
		var a: Unit = h["a"]
		var got: Array[Dictionary] = spend(state, data, a, h["unit"], a.pos, int(left.get(a.id, a.hp)))
		for g in got:
			left[a.id] = int(left.get(a.id, a.hp)) - int(g["damage"])
		out.append_array(got)
	return out


## Los que apoyan a `t` si `a` le pega desde `at` y le quedan `life` de vida. Los deja apuntados: no vuelven a apoyar en la ronda.
static func spend(state: GameState, data: GameData, a: Unit, t: Unit, at: Vector2i, life: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for u in _ready(state, data, a, t, at):
		if life <= 0:
			break
		var damage: int = blow(state, data, u, a)
		u.helped = true
		life -= damage
		out.append({"a": u, "unit": a, "damage": damage, "men": u.figures(), "support": t.id})
	return out


## Daño que haría el apoyo si `a` pegara a `t` desde `at`.
static func expected(state: GameState, data: GameData, a: Unit, t: Unit, at: Vector2i) -> int:
	var sum: int = 0
	for u in _ready(state, data, a, t, at):
		sum += blow(state, data, u, a)
	return sum


static func blow(state: GameState, data: GameData, u: Unit, a: Unit) -> int:
	return maxi(UnitTraits.damage(state, data, u, a) * int(data.defend_rules()["support_pct"]) / 100, data.min_damage())


## Casilla a la que iría `a` para pegar a `t`; la suya si no puede llegar.
static func landing(state: GameState, data: GameData, a: Unit, t: Unit) -> Vector2i:
	var counts: Dictionary = TurnResolver._counts(state.units)
	var goals: Array[Vector2i] = TurnResolver._goals_for_unit(state, data, a, t.pos, counts)
	var path: Array[Vector2i] = TurnResolver._best_path(state, a.pos, goals, counts, false, a.owner)
	return a.pos if path.is_empty() else path[-1]


## Las que pueden apoyar a `t` ahora, por id.
static func _ready(state: GameState, data: GameData, a: Unit, t: Unit, at: Vector2i) -> Array[Unit]:
	var out: Array[Unit] = []
	if Ranks.is_back(data, t) or int(data.defend_rules()["support_pct"]) <= 0:
		return out
	for u: Unit in state.units.values():
		if state.allied(u.owner, t.owner) and u != t and u.defending and not u.helped and not u.dead and u.hp > 0 and u.attack > 0 \
				and data.is_military(u.kind) and data.can_target(u, a) and TurnResolver._can_hit(state, data, u, at):
			out.append(u)
	out.sort_custom(func(x: Unit, y: Unit) -> bool: return x.id < y.id)
	return out
