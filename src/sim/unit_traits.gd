class_name UnitTraits
extends RefCounted
## Rasgos de combate de las unidades propias de una civilización (`data/units.json`, `docs/diseño/combate.md`):
## `still` (suma el turno que no se mueve), `aura` (suma a las tropas cercanas), `shots` (varios disparos) y `splash`
## (daño alrededor del objetivo). La carga propia (`charge`) está en `Modifiers` y `shoots_moving` en `TurnResolver`.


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


static func _distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
