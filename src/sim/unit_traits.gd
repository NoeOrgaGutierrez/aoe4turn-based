class_name UnitTraits
extends RefCounted
## Rasgos de combate de las unidades propias de una civilización (`data/units.json`, `docs/diseño/combate.md`):
## `still` (suma el turno que no se mueve), `aura` (suma a las tropas cercanas), `shots` (varios disparos) y `splash`
## (daño alrededor del objetivo), `pair` (suma junto a otra igual) y `deflect` (reduce el primer golpe del turno). La carga propia (`charge`) está en `Modifiers` y `shoots_moving` en `TurnResolver`.


## Daño del golpe de `a` a la unidad `t` con los rasgos de las dos y el sitio en el que está (`Battleground`): el de cada figura en pie, y cada disparo resta la armadura por
## separado. Lo que salpica (`splash`) hiere también a otras figuras de la misma escuadra.
static func damage(state: GameState, data: GameData, a: Unit, t: Unit) -> int:
	var all: int = _one(state, data, a, t) * a.figures()
	var rule: Dictionary = data.units.get(a.kind, {}).get("splash", {})
	if not rule.is_empty():
		all += int(all * float(rule["value"])) * (_splashed(rule, t) - 1)
	if a.sprung:
		all = all * (100 + data.ambush_pct()) / 100
	return Battleground.scale(state, data, t, data.unit_range(a) > 1, all)


static func _one(state: GameState, data: GameData, a: Unit, t: Unit) -> int:
	var shots: int = int(data.units.get(a.kind, {}).get("shots", 1))
	return shots * data.damage_vs(a.kind, attack_of(state, data, a), t.kind, armor_of(state, data, t))


## Figuras de `t` a las que alcanza lo que salpica un golpe.
static func _splashed(rule: Dictionary, t: Unit) -> int:
	return clampi(int(rule.get("figures", 1)), 1, maxi(t.figures(), 1))


## Daño del golpe de `a` a un edificio.
static func building_damage(state: GameState, data: GameData, a: Unit, b: Building) -> int:
	var shots: int = int(data.units.get(a.kind, {}).get("shots", 1))
	return a.figures() * shots * data.damage_vs_building(a.kind, attack_of(state, data, a), b.armor)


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
		if o.id != t.id and not o.dead and not state.allied(o.owner, a.owner) and data.can_target(a, o) \
				and _distance(o.pos, t.pos) <= int(rule["radius"]):
			out.append({"unit": o, "damage": Battleground.scale(state, data, o, data.unit_range(a) > 1,
				int(_one(state, data, a, o) * a.figures() * float(rule["value"])) * _splashed(rule, o))})
	return out


## Recolección en milésimas de un aldeano: 1000, o más si tiene cerca a un prelado (`gather_aura`; varios no se suman).
static func gather_permille(state: GameState, data: GameData, u: Unit) -> int:
	var best: int = 1000
	for s: Unit in state.units.values():
		var aura: Dictionary = data.units.get(s.kind, {}).get("gather_aura", {})
		if not aura.is_empty() and s.owner == u.owner and not s.dead and _distance(s.pos, u.pos) <= int(aura["radius"]):
			best = maxi(best, int(round(float(aura["value"]) * 1000.0)))
	return best


## Fin de turno: quien tiene `heal` cura a las tropas propias cercanas (varios no se suman) y recoge una reliquia
## si está en ella o al lado y su civilización las usa.
static func end_turn(state: GameState, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = state.units.keys()
	ids.sort()
	var healed: Dictionary = {}
	for id in ids:
		var h: Unit = state.units[id]
		var rule: Dictionary = data.units.get(h.kind, {}).get("heal", {})
		if rule.is_empty() or h.dead:
			continue
		for u: Unit in state.units.values():
			if u.owner == h.owner and not u.dead and not healed.has(u.id) and data.is_military(u.kind) \
					and u.hp < u.max_hp and _distance(u.pos, h.pos) <= int(rule["radius"]):
				u.hp = mini(u.hp + int(rule["hp"]) * u.men(), u.max_hp)
				healed[u.id] = true
		if state.mods_of(h.owner, data).relics().is_empty():
			continue
		for cell: Vector2i in state.relics.duplicate():
			if _distance(cell, h.pos) <= 1:
				state.relics.erase(cell)
				state.relics_held[h.owner] = int(state.relics_held.get(h.owner, 0)) + 1
				out.append({"type": "relic", "owner": h.owner, "pos": cell})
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
	return n + aura(state, data, u, stat)


## Lo que suma a `stat` de `u` la mejor aura propia que le llega (varias no se suman): la del general, la del kan o la del monje guerrero.
static func aura(state: GameState, data: GameData, u: Unit, stat: String) -> int:
	var best: int = 0
	for s: Unit in state.units.values():
		var rule: Dictionary = data.units.get(s.kind, {}).get("aura", {})
		if rule.is_empty() or s.id == u.id or s.dead or s.owner != u.owner \
				or _distance(s.pos, u.pos) > int(rule["radius"]):
			continue
		if bool(rule.get("when_attacking", false)) and s.attack_unit_id < 0 and s.attack_building_id < 0:
			continue
		best = maxi(best, int(rule.get(stat, 0)))
	return best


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
