class_name UnitTraits
extends RefCounted
## Rasgos de combate de las unidades propias de una civilización (`data/units.json`, `docs/diseño/combate.md`):
## `still` (suma el turno que no se mueve), `aura` (suma a las tropas cercanas), `shots` (varios disparos) y `splash`
## (daño alrededor del objetivo), `pair` (suma junto a otra igual) y `deflect` (reduce el primer golpe del turno). La carga propia (`charge`) está en `Modifiers` y `shoots_moving` en `TurnResolver`.


## Daño del golpe de `a` a la unidad `t` con los rasgos de las dos: cada disparo resta la armadura por separado.
static func damage(state: GameState, data: GameData, a: Unit, t: Unit) -> int:
	var shots: int = int(data.units.get(a.kind, {}).get("shots", 1))
	return shots * data.damage_vs(a.kind, attack_of(state, data, a), t.kind, armor_of(state, data, t))


## Daño del golpe de `a` a un edificio.
static func building_damage(state: GameState, data: GameData, a: Unit, b: Building) -> int:
	var shots: int = int(data.units.get(a.kind, {}).get("shots", 1))
	return shots * data.damage_vs_building(a.kind, attack_of(state, data, a), b.armor)


static func attack_of(state: GameState, data: GameData, u: Unit) -> int:
	return u.attack + _bonus(state, data, u, "attack")


static func armor_of(state: GameState, data: GameData, u: Unit) -> int:
	return u.armor + _bonus(state, data, u, "armor")


## Unidades enemigas de `a` que alcanza de rebote su golpe a `t`, por id, con el daño que reciben.
static func splash_hits(state: GameState, data: GameData, a: Unit, t: Unit) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rule: Dictionary = data.units.get(a.kind, {}).get("splash", {})
	if rule.is_empty():
		return out
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var o: Unit = state.units[id]
		if o.id != t.id and not o.dead and o.owner != a.owner and data.can_target(a, o) \
				and _distance(o.pos, t.pos) <= int(rule["radius"]):
			out.append({"unit": o, "damage": maxi(int(damage(state, data, a, o) * float(rule["value"])), data.min_damage())})
	return out


static func _bonus(state: GameState, data: GameData, u: Unit, stat: String) -> int:
	var n: int = 0
	if u.steps_moved_this_turn == 0:
		n += int(data.units.get(u.kind, {}).get("still", {}).get(stat, 0))
	if not data.is_military(u.kind):
		return n
	var pair: Dictionary = data.units[u.kind].get("pair", {})
	if pair.has(stat) and state.units.values().any(func(o: Unit) -> bool:
			return o.id != u.id and o.kind == u.kind and o.owner == u.owner and not o.dead \
				and _distance(o.pos, u.pos) <= int(pair["radius"])):
		n += int(pair[stat])
	if stat == "attack":
		n += _alarm(state, data, u)
	var best: int = 0 # varias auras no se suman: cuenta la mayor
	for s: Unit in state.units.values():
		var aura: Dictionary = data.units.get(s.kind, {}).get("aura", {})
		if aura.is_empty() or s.id == u.id or s.dead or s.owner != u.owner \
				or _distance(s.pos, u.pos) > int(aura["radius"]):
			continue
		if bool(aura.get("when_attacking", false)) and s.attack_unit_id < 0 and s.attack_building_id < 0:
			continue
		best = maxi(best, int(aura.get(stat, 0)))
	return n + best


## Ataque de más cerca de un edificio que da la alarma. No hace falta mirar si hay enemigos a la vista: solo cuenta al
## golpear, y para golpear hay que ver a uno.
static func _alarm(state: GameState, data: GameData, u: Unit) -> int:
	var rule: Dictionary = state.mods_of(u.owner, data).alarm(u.kind)
	if rule.is_empty():
		return 0
	for b: Building in state.buildings.values():
		if b.owner == u.owner and b.complete and not b.is_ruined() and b.kind in rule["buildings"] \
				and CivIncome._distance(u.pos, b.origin, b.size) <= int(rule["radius"]):
			return int(rule["attack"])
	return 0


## Reduce el primer golpe que recibe este turno cada unidad con `deflect` (samurái): el del paso más temprano y, en el
## mismo paso, el del atacante de id menor.
static func deflect(data: GameData, hits: Array[Dictionary]) -> void:
	var first: Dictionary = {}
	for h in hits:
		if h.has("unit") and data.units.get(h["unit"].kind, {}).has("deflect"):
			var id: int = h["unit"].id
			if not first.has(id) or int(h["step"]) < int(first[id]["step"]):
				first[id] = h
	for h: Dictionary in first.values():
		h["damage"] = int(floor(int(h["damage"]) * float(data.units[h["unit"].kind]["deflect"])))


static func _distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
